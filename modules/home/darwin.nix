# Home Manager settings for the Macs only: Git signing, Ghostty, SSH and reload!. modules/darwin/default.nix imports it.
{
  config,
  lib,
  pkgs,
  user,
  ...
}:

{
  # macOS uses ~/Library for application data.
  # XDG variables cause the devx codex wrapper to use incorrect paths.
  # Leave XDG variables unset. Use the standard dotfile paths in $HOME.
  xdg.enable = false;

  programs.ghostty = {
    enable = true;
    # The ghostty cask in modules/darwin/packages.nix installs the app.
    package = null;
    settings = {
      auto-update = "download";
      cursor-style = "block";
      cursor-style-blink = true;
      bold-color = "bright";
      copy-on-select = "clipboard";
      link-osc8 = false;
      window-padding-balance = "equal";
      font-family = "JetBrainsMono Nerd Font";
      macos-titlebar-style = "tabs";
      macos-option-as-alt = true;
      working-directory = "home";
      window-inherit-working-directory = false;
      tab-inherit-working-directory = false;
    };
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      # Keep the inner quotes. ssh_config requires quotes around paths with spaces.
      IdentityAgent = ''"~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"'';
    };
  };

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
