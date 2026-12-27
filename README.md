# dotfiles

Declarative macOS and NixOS configurations.

## Apply the configuration

Install Nix, then select `personal` or `work` for the first Mac setup:

```sh
./setup.sh personal
```

After setup, use `reload!`. CI deploys `main` to the server through Cachix Deploy.

## Map of the repository

```
flake.nix                    Start here. It defines the three machines.
│
├─ macos-personal ─────────► hosts/macos-personal/default.nix
├─ macos-work ─────────────► hosts/macos-work/default.nix, home.nix
└─ server ─────────────────► hosts/server/*.nix
                                   │
                 Each host imports shared modules:
                                   ▼
modules/
├─ darwin/                   The Mac system: apps, Homebrew and macOS preferences
├─ home/                     Your user on every machine: shell, Git, CLI tools and toolchains
└─ nixos/                    The Linux server
   ├─ server.nix, server-automation.nix    the host
   └─ vpn/                   the WireGuard container: host.nix and guest.nix

packages/                    Apps that nixpkgs does not have, or has at an older version
├─ overlay.nix               Adds each app to pkgs, so that modules can use pkgs.<name>
└─ <app>/default.nix         The build of one app. release.json or flake.lock pins its version.

lib/                         Shared settings: user identity, Home Manager module and cache URLs
checks/                      Tests that CI runs: format, lint, policy, CA trust, recipients and host builds
secrets/                     Encrypted keys and the rules for who can decrypt them
.github/                     The CI workflow and Renovate, which updates the versions
```

Each file starts with one comment line. That line says what the file does and which file imports it.

## Where to make a change

| Change | File |
|---|---|
| A CLI tool on every machine | `modules/home/packages.nix` |
| A language toolchain | `modules/home/dev.nix` |
| A Mac app on both Macs | `modules/darwin/packages.nix` |
| A Mac app on one Mac | `hosts/macos-personal/default.nix` or `hosts/macos-work/default.nix` |
| Shell, Git, SSH or Ghostty settings | `modules/home/shell.nix`, `git.nix` or `darwin.nix` |
| macOS preferences | `modules/darwin/macos-defaults.nix` |
| The WireGuard container | `modules/nixos/vpn/host.nix` or `guest.nix` |
| A newer version of a pinned app | Renovate edits `packages/<app>/release.json` or `flake.lock`. |

An unfree Mac app also needs its name in `allowUnfreePredicate` in `flake.nix`.

## Test a change

1. Run `nix flake check --all-systems --no-build --abort-on-warn --option allow-import-from-derivation false`. This evaluates every machine without a build.
2. On a Mac, run `reload!` to build and apply the change.
3. Push a branch. CI builds both Mac hosts, the server and all checks.

## Operations in Notion

- [Mac setup](https://app.notion.com/p/3f42dfc5083e81578892e808c2bfdc28)
- [Server operations](https://app.notion.com/p/3f92dfc5083e81ac943bf47ef6e53fcd)
- [Guest access](https://app.notion.com/p/3f92dfc5083e815a8f98f88829b13848)

The Nix modules define behavior. Keep operational instructions and private inventory in Notion.
