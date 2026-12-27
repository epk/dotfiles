# The server host: Tailscale, SSH, the administrator account, Nix and disk settings. hosts/server/default.nix imports it.
{
  inputs,
  pkgs,
  user,
  ...
}:
let
  caches = import ../../lib/cachix.nix;
in
{
  # Determinate Nix supplies the nix path, so channels are unused.
  nix.channel.enable = false;
  nix.registry.nixpkgs.flake = inputs.nixpkgs;
  nix.settings = {
    substituters = caches.urls caches.server;
    trusted-public-keys = caches.keys caches.server;
    max-jobs = 1;
    cores = 2;
  };
  # Determinate Nixd collects unreferenced paths. It does not delete old generations.
  # Old generations are the rollback window.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
  security.sudo.wheelNeedsPassword = false;
  time.timeZone = "UTC";
  documentation.nixos.enable = false;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  services.tailscale = {
    enable = true;
    openFirewall = true;
    useRoutingFeatures = "server";
  };

  users.users.${user.username} = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [ user.sshPublicKey ];
  };

  environment.systemPackages = with pkgs; [
    # SSH sessions from Ghostty need its terminal description.
    ghostty.terminfo
    gitMinimal
    netcat-openbsd
    tmux
  ];

  services.fstrim.enable = true;
  services.journald.settings.Journal.SystemMaxUse = "256M";

  # Enable BBR congestion control and larger socket buffers for gigabit links.
  boot.kernelModules = [
    "tcp_bbr"
    "sch_fq"
  ];
  boot.kernel.sysctl = {
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.core.rmem_max" = 16777216;
    "net.core.wmem_max" = 16777216;
    "net.core.rmem_default" = 262144;
    "net.core.wmem_default" = 262144;
    "net.ipv4.tcp_rmem" = "4096 131072 16777216";
    "net.ipv4.tcp_wmem" = "4096 131072 16777216";
    "net.core.netdev_max_backlog" = 16384;
    "net.ipv4.tcp_mtu_probing" = 1;
    "net.ipv4.tcp_fastopen" = 3;
    "net.ipv4.tcp_slow_start_after_idle" = 0;
    "vm.swappiness" = 10;
  };
  # Spread single-queue NIC receive processing across all six CPU cores.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="net", KERNEL=="eno1", ATTR{queues/rx-0/rps_cpus}="3f"
  '';

  system.stateVersion = "26.11";
}
