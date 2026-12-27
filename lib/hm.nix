# Shared zsh and Home Manager configuration for all hosts. flake.nix imports it.
{
  inputs,
  pkgs,
  user,
  ...
}:

{
  programs.zsh = {
    enable = true;
    # Home Manager runs compinit from ~/.zshrc.
    enableGlobalCompInit = false;
  };

  users.users.${user.username}.shell = pkgs.zsh;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "before-nix";
    extraSpecialArgs = {
      inherit user;
    };
    sharedModules = [
      inputs.nix-index-database.homeModules.default
      inputs.try.homeModules.default
    ];
    users.${user.username}.imports = [ ../modules/home ];
  };
}
