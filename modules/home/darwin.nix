# Home Manager settings for the Macs only: Git signing, Ghostty, SSH and reload!. modules/darwin/default.nix imports it.
{
  config,
  lib,
  pkgs,
  user,
  ...
}:

{
  imports = [
    ./ghostty.nix
    ./ssh.nix
  ];

  # macOS uses ~/Library for application data.
  # XDG variables cause the devx codex wrapper to use incorrect paths.
  # Leave XDG variables unset. Use the standard dotfile paths in $HOME.
  xdg.enable = false;

  programs.git = {
    signing = {
      key = lib.mkDefault user.sshPublicKey;
      format = lib.mkDefault "ssh";
      signer = lib.mkDefault "/Applications/1Password.app/Contents/MacOS/op-ssh-sign";
      signByDefault = lib.mkDefault true;
    };

    settings.user.name = user.name;
  };

  programs.nh.flake = "${config.home.homeDirectory}/src/github.com/epk/dotfiles";

  programs.zsh.initContent = ''
    reload!() {
      # The new shell loads the session variables again only without these guards.
      nh darwin switch --hostname macos-${user.role} "$@" &&
        unset __HM_SESS_VARS_SOURCED __HM_ZSH_SESS_VARS_SOURCED &&
        exec ${pkgs.zsh}/bin/zsh
    }
  '';
}
