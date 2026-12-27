# Asserts security settings of the server that a build cannot detect. checks/default.nix runs it.
{ self, pkgs }:
let
  inherit (pkgs) lib;
  config = self.nixosConfigurations.server.config;
  vpnNetwork = config.networking.nftables.tables.vpn-filter.content;
in
# Keep the initrd mount option. Without this option, remote access can fail.
assert builtins.all (mount: builtins.elem "x-initrd.mount" config.fileSystems.${mount}.options) [
  "/"
  "/nix"
];
assert config.fileSystems."/nix".neededForBoot;
assert config.fileSystems."/".device == config.fileSystems."/nix".device;
assert config.fileSystems."/".device != config.fileSystems."/storage/nvme".device;
# The store file holds only a file: reference. No secret reaches process arguments.
assert lib.hasPrefix builtins.storeDir config.services.tailscale.authKeyFile;
# The VPN container keeps its network isolation and Tailscale-only portal.
assert lib.all (net: lib.hasInfix net vpnNetwork) [
  "100.64.0.0/10"
  "192.168.0.0/16"
  "fib daddr type local counter drop"
];
assert config.systemd.sockets.vpn-portal.socketConfig.BindToDevice == "tailscale0";
pkgs.runCommand "policy" { } "touch $out"
