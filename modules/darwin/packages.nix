# Mac apps, fonts and Homebrew for both Macs. modules/darwin/default.nix imports it.
{
  lib,
  pkgs,
  user,
  ...
}:

let
  brew = import ../../packages/homebrew { inherit lib; };
in
{
  fonts.packages = [
    pkgs.nerd-fonts.jetbrains-mono
  ];

  environment.systemPackages = [
    pkgs.claude-code
    pkgs.codex
  ];

  # The system layer under ~/.codex/config.toml. Nix updates codex.
  environment.etc."codex/config.toml".text = ''
    check_for_update_on_startup = false
  '';

  # The desktop integration requires the CLI at /usr/local/bin/op.
  programs._1password.enable = true;

  nix-homebrew = {
    enable = true;
    user = user.username;
    package = brew;
    # Homebrew 7.0.17 rejects the "nix" update revisions that nix-homebrew sets. Report the pinned commit instead.
    extraEnv = lib.genAttrs [ "HOMEBREW_UPDATE_BEFORE" "HOMEBREW_UPDATE_AFTER" ] (_: brew.rev);
  };

  homebrew = {
    enable = true;

    casks = [
      "1password"
      "appcleaner"
      "ghostty"
      "rectangle"
      "visual-studio-code"
    ];

    onActivation = {
      # Homebrew auto-update causes mas 7 to report installed applications as absent.
      # This error stops activation. Continue formula and cask upgrades.
      # Manual brew commands can update Homebrew.
      autoUpdate = false;
      upgrade = true;
    };
  };
}
