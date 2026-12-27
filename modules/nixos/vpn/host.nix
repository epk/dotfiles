# The WireGuard container on the server, its network isolation and management portal. hosts/server/default.nix imports it.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.vpn;
  quote = builtins.toJSON;
  interfaceType = lib.types.strMatching "[a-zA-Z0-9][a-zA-Z0-9_-]{0,14}";
  network = {
    interface = "vpn-tap";
    hostAddress = "10.78.0.1";
    guestAddress = "10.78.0.2";
    prefixLength = 30;
    tunnelPort = 51820;
    portalPort = 8888;
    stateDir = "/var/lib/wg-ez";
    # The container has no IPv6, so it uses only IPv4 resolvers.
    nameservers = [
      "1.1.1.1"
      "9.9.9.9"
    ];
    # Container traffic must not reach these ranges.
    nonPublicV4 = [
      "0.0.0.0/8"
      "10.0.0.0/8"
      "100.64.0.0/10"
      "127.0.0.0/8"
      "169.254.0.0/16"
      "172.16.0.0/12"
      "192.0.0.0/24"
      "192.0.2.0/24"
      "192.168.0.0/16"
      "198.18.0.0/15"
      "198.51.100.0/24"
      "203.0.113.0/24"
      "224.0.0.0/4"
      "240.0.0.0/4"
    ];
  };
in
{
  options.services.vpn = {
    enable = lib.mkEnableOption "the private WireGuard container";
    storageDirectory = lib.mkOption {
      type = lib.types.strMatching "/storage/(nvme|sata)/containers/vpn";
      default = "/storage/nvme/containers/vpn";
      description = "Directory for persistent WireGuard container data.";
    };
    uplink = lib.mkOption {
      type = interfaceType;
      default = "eno1";
      description = "Host interface for public container IPv4 traffic.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.uplink != network.interface;
        message = "Do not use the VPN interface as an internet uplink.";
      }
      {
        assertion = network.tunnelPort != config.services.tailscale.port;
        message = "Do not forward the host Tailscale port.";
      }
    ];

    boot.kernelModules = [ "wireguard" ];

    # networkd owns only the VPN interface. Preserve routes and rules from Tailscale and DHCP.
    systemd.network = {
      enable = true;
      wait-online.enable = lib.mkDefault config.networking.useNetworkd;
      config.networkConfig = {
        IPv4Forwarding = true;
        ManageForeignRoutes = false;
        ManageForeignRoutingPolicyRules = false;
        ManageForeignNextHops = false;
      };
      networks."30-vpn" = {
        matchConfig.Name = network.interface;
        linkConfig.RequiredForOnline = false;
        address = [ "${network.hostAddress}/${toString network.prefixLength}" ];
        networkConfig = {
          DHCP = "no";
          LinkLocalAddressing = "no";
          IPv6AcceptRA = false;
          ConfigureWithoutCarrier = true;
        };
        # Select the main table before Tailscale policy rules. The firewall also checks the output interface.
        routingPolicyRules = [
          {
            IncomingInterface = network.interface;
            Family = "ipv4";
            Priority = 5200;
            Table = "main";
          }
        ];
      };
    };

    networking.nftables = {
      enable = true;
      # Reload only our declared tables. Never remove Tailscale tables.
      flushRuleset = false;
      tables.vpn-filter = {
        family = "inet";
        content = ''
          set non_public_v4 {
            type ipv4_addr
            flags interval
            elements = { ${lib.concatStringsSep ", " network.nonPublicV4} }
          }
          chain input {
            type filter hook input priority -10; policy accept;
            iifname ${quote network.interface} jump vpn_input
          }
          chain vpn_input {
            ct state invalid counter drop
            iifname ${quote network.interface} ip saddr ${network.guestAddress} ct state { established, related } accept
            counter drop
          }
          chain forward {
            type filter hook forward priority -10; policy accept;
            iifname ${quote network.interface} jump vpn_egress
            oifname ${quote network.interface} jump vpn_return
          }
          chain vpn_egress {
            ct state invalid counter drop
            meta nfproto != ipv4 counter drop
            iifname ${quote network.interface} ip saddr ${network.guestAddress} oifname ${quote cfg.uplink} udp sport ${toString network.tunnelPort} ct status dnat ct direction reply ct state established accept
            fib daddr type local counter drop
            ip daddr @non_public_v4 counter drop
            iifname ${quote network.interface} ip saddr ${network.guestAddress} oifname ${quote cfg.uplink} accept
            counter drop
          }
          chain vpn_return {
            ct state invalid counter drop
            iifname ${quote cfg.uplink} oifname ${quote network.interface} ip daddr ${network.guestAddress} udp dport ${toString network.tunnelPort} ct status dnat ct direction original accept
            iifname ${quote cfg.uplink} oifname ${quote network.interface} ip daddr ${network.guestAddress} ct state { established, related } accept
            counter drop
          }
        '';
      };
      tables.vpn-nat = {
        family = "ip";
        content = ''
          chain prerouting {
            type nat hook prerouting priority dstnat; policy accept;
            iifname ${quote cfg.uplink} fib daddr type local udp dport ${toString network.tunnelPort} counter dnat to ${network.guestAddress}:${toString network.tunnelPort}
          }
          chain postrouting {
            type nat hook postrouting priority srcnat; policy accept;
            iifname ${quote network.interface} ip saddr ${network.guestAddress} oifname ${quote cfg.uplink} masquerade
          }
        '';
      };
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.storageDirectory} 0700 root root -"
      "d ${cfg.storageDirectory}/wireguard 0700 root root -"
    ];
    containers.vpn = {
      autoStart = true;
      ephemeral = true;
      privateNetwork = true;
      privateUsers = "pick";
      additionalCapabilities = [ "CAP_NET_ADMIN" ];
      # Preserve the existing firewall interface name. Map container root onto the private state directory.
      extraFlags = [
        "--network-veth-extra=${network.interface}:eth0"
        "--bind=${cfg.storageDirectory}/wireguard:${network.stateDir}:idmap"
      ];
      specialArgs = {
        inherit network;
      };
      config = {
        nixpkgs.pkgs = pkgs;
        imports = [ ./guest.nix ];
      };
    };
    systemd.services."container@vpn" = {
      requires = [ "nftables.service" ];
      bindsTo = [ "nftables.service" ];
      wants = [ "systemd-networkd.service" ];
      after = [
        "nftables.service"
        "systemd-networkd.service"
      ];
      unitConfig.RequiresMountsFor = [ cfg.storageDirectory ];
      serviceConfig = {
        CPUQuota = "200%";
        CPUWeight = 100;
        MemoryMax = "256M";
        TasksMax = 256;
      };
    };
    # Bind management to Tailscale. Keep the existing host-to-guest proxy and port.
    systemd.sockets.vpn-portal = {
      wantedBy = [ "sockets.target" ];
      listenStreams = [ "0.0.0.0:51821" ];
      socketConfig.BindToDevice = "tailscale0";
    };
    systemd.services.vpn-portal = {
      requires = [ "container@vpn.service" ];
      after = [ "container@vpn.service" ];
      serviceConfig = {
        ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd ${network.guestAddress}:${toString network.portalPort}";
        DynamicUser = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        NoNewPrivileges = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_UNIX"
        ];
      };
    };
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 51821 ];
  };
}
