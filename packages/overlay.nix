# The packages that nixpkgs lags or omits. Renovate updates the pins next to each file.
{ inputs }:
final: prev:
let
  cua = final.callPackage ./cua { };
in
{
  antigravity-cli = final.callPackage ./antigravity-cli { inherit (prev) antigravity-cli; };
  bb-app = final.callPackage ./bb-app { };
  chrome-devtools-mcp = final.callPackage ./chrome-devtools-mcp { };
  claude-code = final.callPackage ./claude-code { inherit (prev) claude-code; };
  codex = final.callPackage ./codex { };
  # The nixpkgs package supplies no system aws-lc, so it must build the bundled copy.
  firecracker = prev.firecracker.overrideAttrs { dontCargoUseSystemLibs = true; };
  cua-cli = cua.cli;
  cua-driver = cua.driver;
  cua-spacesd = cua.spacesd;
  pomerado = final.callPackage ./pomerado { };
  tailscale = final.callPackage ./tailscale { inherit (prev) tailscale; };
  wg-ez = final.callPackage ./wg-ez { src = inputs.wg-ez; };
}
