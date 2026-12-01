# The Ghostty terminal and its settings. modules/home/darwin.nix imports it.
{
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
}
