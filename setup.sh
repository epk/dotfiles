#!/bin/sh
# First setup of a Mac. After this, use reload!.
set -eu
cd "$(dirname "$0")"
case "${1:-}" in
personal | work) host="macos-$1" ;;
*)
  echo "Usage: ./setup.sh personal|work" >&2
  exit 1
  ;;
esac
nix_bin=/nix/var/nix/profiles/default/bin/nix
if [ ! -x "$nix_bin" ]; then
  nix_bin=$(command -v nix || true)
fi
if [ -z "$nix_bin" ]; then
  echo "Install Nix before you run setup.sh." >&2
  exit 1
fi
sudo -H "$nix_bin" run --inputs-from . nix-darwin#darwin-rebuild -- switch --flake ".#$host"
echo "Setup of $host is complete. Open a new shell. Then use reload!"
