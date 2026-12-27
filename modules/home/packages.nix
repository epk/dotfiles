# Command-line tools for every machine. modules/home/default.nix imports it.
{ pkgs, ... }:

{
  home.packages = with pkgs; [
    curlFull
    diff-so-fancy
    dnsutils
    grpcurl
    hurl
    iperf3
    jq
    kubectl
    mtr
    nano
    nixfmt
    nmap
    ripgrep
    socat
    stern
    tcpdump
    tenv
    watch
    websocat
    wget
    whois
    xh
  ];
}
