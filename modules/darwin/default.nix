# The shared Mac system. hosts/macos-personal and hosts/macos-work import this module.
{
  lib,
  pkgs,
  user,
  ...
}:

{
  imports = [
    ./macos-defaults.nix
    ./packages.nix
  ];

  # Determinate Nix controls the daemon and /etc/nix/nix.conf.
  # Disable Nix management in nix-darwin.
  # Do not set nix.gc, nix.optimise, nix.settings, nix.extraOptions or nix.envVars here.
  # Put daemon settings in /etc/nix/nix.custom.conf.
  nix.enable = false;

  # Apple LibreSSL tools such as /usr/bin/curl read /etc/ssl/cert.pem. The Apple copy trusts roots that Mozilla distrusts.
  # LibreSSL ignores reject rules, so use plain PEM. environment.etc refuses to replace a file that macOS or the MDM rewrites.
  system.activationScripts.postActivation.text = lib.mkAfter ''
    ln -sfn ${pkgs.cacert}/etc/ssl/certs/ca-no-trust-rules-bundle.crt /etc/ssl/cert.pem
    /nix/var/nix/profiles/default/bin/nix-env --profile /nix/var/nix/profiles/system --delete-generations +5
  '';

  # Manual generation removes the nixpkgs source context.
  # This causes an options.json error and a Nix warning.
  documentation.enable = false;

  environment.shells = [
    pkgs.zsh
  ];

  users.users.${user.username} = {
    home = "/Users/${user.username}";
    uid = 501;
  };
  users.knownUsers = [
    user.username
  ];

  system.primaryUser = user.username;

  home-manager.users.${user.username}.imports = [
    ../home/dev.nix
    ../home/darwin.nix
  ];

  system.stateVersion = 7;
}
