# Start here. This file defines the two Macs, the server, the package overlay, the packages and the checks.
{
  description = "Workstation and server configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    wg-ez = {
      url = "github:wg-ez/wg-ez";
      flake = false;
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    determinate.url = "github:DeterminateSystems/determinate";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    try = {
      url = "github:tobi/try";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      agenix,
      determinate,
      disko,
      nix-homebrew,
      rust-overlay,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      user = import ./lib/user.nix;
      forAllSystems = lib.genAttrs [
        "aarch64-darwin"
        "x86_64-linux"
      ];

      # Share one nixpkgs evaluation across both Mac hosts.
      darwinPkgs = import nixpkgs {
        system = "aarch64-darwin";
        config.allowUnfreePredicate =
          pkg:
          builtins.elem (lib.getName pkg) [
            "1password-cli"
            "claude-code"
          ];
        overlays = [
          rust-overlay.overlays.default
          self.overlays.default
        ];
      };

      mkDarwinConfiguration =
        role:
        nix-darwin.lib.darwinSystem {
          specialArgs = {
            inherit inputs;
            user = user // {
              inherit role;
            };
          };
          modules = [
            ./hosts/macos-${role}
            ./lib/hm.nix
            { nixpkgs.pkgs = darwinPkgs; }
            home-manager.darwinModules.home-manager
            nix-homebrew.darwinModules.nix-homebrew
          ];
        };
    in
    {
      overlays.default = import ./packages/overlay.nix { inherit inputs; };

      # reload! selects macos-<role>. Build each name from its role so that the two cannot differ.
      darwinConfigurations = lib.genAttrs' [ "personal" "work" ] (
        role: lib.nameValuePair "macos-${role}" (mkDarwinConfiguration role)
      );

      nixosConfigurations.server = lib.nixosSystem {
        specialArgs = {
          inherit inputs user;
        };
        modules = [
          ./hosts/server
          ./lib/hm.nix
          { nixpkgs.overlays = [ self.overlays.default ]; }
          agenix.nixosModules.default
          determinate.nixosModules.default
          disko.nixosModules.disko
          home-manager.nixosModules.home-manager
        ];
      };

      packages = forAllSystems (
        system:
        let
          prev = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          final = prev.extend self.overlays.default;
        in
        lib.filterAttrs (_: lib.meta.availableOn final.stdenv.hostPlatform) (
          self.overlays.default final prev
        )
        // {
          agenix = agenix.packages.${system}.default;
        }
      );

      formatter = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        pkgs.treefmt.withConfig {
          runtimeInputs = with pkgs; [
            nixfmt
            ruff
            shfmt
          ];
          settings = {
            tree-root-file = "flake.nix";
            on-unmatched = "info";
            formatter = {
              nixfmt = {
                command = "nixfmt";
                includes = [ "*.nix" ];
              };
              ruff = {
                command = "ruff";
                options = [
                  "format"
                  "--no-cache"
                ];
                includes = [ "*.py" ];
              };
              shfmt = {
                command = "shfmt";
                options = [
                  "-w"
                  "-i"
                  "2"
                ];
                includes = [ "*.sh" ];
              };
            };
          };
        }
      );

      checks = forAllSystems (
        system:
        import ./checks {
          inherit self;
          pkgs = nixpkgs.legacyPackages.${system};
        }
      );
    };
}
