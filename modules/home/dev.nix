# Language toolchains for the Macs. modules/darwin/default.nix imports it.
{ config, pkgs, ... }:

let
  home = config.home.homeDirectory;
  gcloud = pkgs.google-cloud-sdk.withExtraComponents (
    with pkgs.google-cloud-sdk.components;
    [
      alpha
      beta
      gke-gcloud-auth-plugin
    ]
  );
in
{
  home.sessionPath = [
    # uv tool install and uv python install put command wrappers here.
    "${home}/.local/bin"
    # GOPATH is $HOME. go install puts programs here.
    "${home}/bin"
    # cargo install puts programs here. rust-bin does not add this path.
    "${home}/.cargo/bin"
  ];

  home.packages = with pkgs; [
    devenv
    gcloud
    nodejs_latest
    python315
    ruby_4_0
    rust-bin.stable.latest.default
  ];

  programs.uv.enable = true;

  programs.pnpm = {
    enable = true;
    # Keep the existing pnpm store and global programs in this directory.
    pnpmHome = "${home}/.local/share/pnpm";
  };

  programs.go = {
    enable = true;
    package = pkgs.go_latest;
    env.GOPATH = home;
  };
}
