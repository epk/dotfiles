# The packages that nixpkgs lags or omits. Renovate updates the pins next to each file.
{ inputs }:
final: prev: {
  claude-code = final.callPackage ./claude-code { inherit (prev) claude-code; };
  codex = final.callPackage ./codex { };
  tailscale = final.callPackage ./tailscale { inherit (prev) tailscale; };
  wg-ez = final.callPackage ./wg-ez { src = inputs.wg-ez; };
}
