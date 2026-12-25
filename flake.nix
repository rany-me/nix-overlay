{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-patch-stack = {
      url = "github:rany-me/nix-patch-stack";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      nix-patch-stack,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      linuxSystems = builtins.filter (lib.hasSuffix "-linux") systems;
      pkgsFor = lib.genAttrs systems (
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
          # The Hikvision SDK is the only unfree part.
          config.allowUnfreePredicate = pkg: lib.getName pkg == "hikvision-doorbell";
        }
      );
      forSystems = systems: f: lib.genAttrs systems (system: f pkgsFor.${system});
      treefmtFor = forSystems systems (
        pkgs:
        treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";
          programs.actionlint.enable = true;
          programs.deadnix.enable = true;
          programs.deadnix.priority = 1;
          programs.statix.enable = true;
          programs.statix.priority = 2;
          programs.nixfmt.enable = true;
          programs.nixfmt.priority = 3;
        }
      );
    in
    {
      overlays.default = import ./pkgs;

      # Everything the overlay defines, so that a new package is cached as well.
      packages = forSystems linuxSystems (
        pkgs:
        builtins.intersectAttrs (self.overlays.default pkgs pkgs) pkgs
        // {
          # Not in Vaultwarden's closure, so it needs its own output to be cached.
          vaultwarden-webvault = pkgs.vaultwarden.webvault;
        }
      );

      devShells = forSystems systems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.nil
            nix-patch-stack.packages.${pkgs.stdenv.hostPlatform.system}.default
            treefmtFor.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper
          ];
        };
      });

      formatter = forSystems systems (
        pkgs: treefmtFor.${pkgs.stdenv.hostPlatform.system}.config.build.wrapper
      );
      checks = forSystems systems (pkgs: {
        formatting = treefmtFor.${pkgs.stdenv.hostPlatform.system}.config.build.check self;
      });
    };
}
