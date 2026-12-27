# The server: its services, network and boot loader. flake.nix builds it as server.
{
  imports = [
    ../../modules/nixos/server.nix
    ./hardware-configuration.nix
    ./disko.nix
    ./secrets.nix
    ../../modules/nixos/vpn/host.nix
    ../../modules/nixos/server-automation.nix
  ];

  services.vpn.enable = true;
  networking.hostName = "servnerr";
  # Use the wired interface for host access.
  networking.useDHCP = false;
  networking.interfaces.eno1.useDHCP = true;
  # Keep the existing resolver. Networkd configures only the VPN interface.
  services.resolved.enable = false;
  networking.nameservers = [
    "1.1.1.1"
    "2606:4700:4700::1111"
  ];
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 5;
  };
  boot.loader.efi.canTouchEfiVariables = true;
}
