# All CI checks. flake.nix exposes them as checks.<system>, and CI builds the checks that are not in the cache.
{ self, pkgs }:
let
  inherit (pkgs) lib;
in
{
  ca-trust = import ./ca-trust.nix {
    inherit pkgs;
    bundles =
      if pkgs.stdenv.hostPlatform.isLinux then
        let
          server = self.nixosConfigurations.server.config;
        in
        map (c: c.environment.etc."ssl/certs/ca-certificates.crt".source) [
          server
          server.containers.vpn.config
        ]
      else
        lib.concatMap (c: [
          c.config.environment.etc."ssl/certs/ca-certificates.crt".source
          "${c.pkgs.cacert}/etc/ssl/certs/ca-no-trust-rules-bundle.crt"
        ]) (lib.attrValues self.darwinConfigurations);
  };
}
// lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
  format = self.formatter.${pkgs.stdenv.hostPlatform.system}.check "${self}";

  lint =
    pkgs.runCommand "lint"
      {
        nativeBuildInputs = with pkgs; [
          actionlint
          deadnix
          ruff
          shellcheck
        ];
      }
      ''
        cd ${self}
        # actionlint also runs shellcheck on each workflow script.
        # actionlint 1.7.12 does not know the ubuntu-26.04 label. GitHub supports it since September 2026.
        actionlint -ignore 'label "ubuntu-26\.04" is unknown' .github/workflows/*.yml
        shellcheck setup.sh .github/scripts/*.sh
        ruff check --no-cache --select E,F,W,I,B .
        deadnix --fail .
        if grep -rIlE 'BEGIN [A-Z ]*PRIVATE KEY|AGE-SECRET-KEY-1[0-9A-Z]{50}|tskey-(auth|client)-[0-9A-Za-z]' .; then
          echo 'These files contain a private key or an enrollment key.' >&2
          exit 1
        fi
        touch $out
      '';

  policy = import ./policy.nix { inherit self pkgs; };

  recipients = pkgs.runCommand "recipients" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    python3 ${./recipients.py} ${self}/secrets ${lib.escapeShellArg (builtins.toJSON (import ../secrets/agenix-rules.nix))}
    touch $out
  '';

  server = self.nixosConfigurations.server.config.system.build.toplevel;
}
// lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin (
  lib.mapAttrs (_: c: c.system) self.darwinConfigurations
)
