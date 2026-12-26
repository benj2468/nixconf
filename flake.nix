{
  description = "A simple NixOS flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # claude-code, herdr-core and rtk. Keeps its own nixpkgs so cache.numtide.com hits.
    llm-agents.url = "github:numtide/llm-agents.nix";

    # wayfinder's agent team orchestrator.
    crew = {
      url = "github:benj2468/crew";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Code plugins, for home/programs/claude-code.nix and the crew sessions (host/gantz).
    ponytail = {
      url = "github:DietrichGebert/ponytail/c01848810e995f356b91dfcf5d1d24fa8c5dda67";
      flake = false;
    };
    claude-plugins-official = {
      url = "github:anthropics/claude-plugins-official";
      flake = false;
    };
    chrome-devtools-mcp = {
      url = "github:ChromeDevTools/chrome-devtools-mcp/chrome-devtools-mcp-v1.11.0";
      flake = false;
    };
    context7 = {
      url = "github:upstash/context7";
      flake = false;
    };
    caveman = {
      url = "github:JuliusBrussee/caveman";
      flake = false;
    };
    andrej-karpathy-skills = {
      url = "github:forrestchang/andrej-karpathy-skills";
      flake = false;
    };

    # Dev things

    flake-parts.url = "github:hercules-ci/flake-parts";

    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    treefmt.url = "github:numtide/treefmt-nix";

    git-hooks.url = "github:cachix/git-hooks.nix";
  };


  outputs = inputs:
    let localOverlays = import ./overlays; in inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.home-manager.flakeModules.home-manager
        inputs.git-hooks.flakeModule
        inputs.treefmt.flakeModule
      ];
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      flake =
        let
          libx = import ./lib {
            inherit inputs localOverlays;
            stateVersion = "25.05";
          };
        in
        rec {
          nixosConfigurations = libx.mkHosts [
            {
              hostname = "generic";
              system = "x86_64-linux";
            }
            {
              hostname = "generic-aarch64-linux";
              configname = "generic";
              system = "aarch64-linux";
            }
            {
              hostname = "generic-aarch64-darwin";
              configname = "generic";
              system = "aarch64-darwin";
            }
            {
              hostname = "rabin";
              system = "x86_64-linux";
            }
            {
              hostname = "golda";
              system = "aarch64-linux";
            }
            {
              hostname = "gantz";
              system = "aarch64-linux";
            }
          ];
          homeConfigurations = libx.mkHomes [
            {
              username = "admin";
              hosts = [ nixosConfigurations.rabin ];
            }
            {
              username = "bcape";
              hosts = [ nixosConfigurations.generic nixosConfigurations.generic-aarch64-darwin nixosConfigurations.rabin nixosConfigurations.golda nixosConfigurations.gantz ];
            }
            {
              username = "benjcape";
              hosts = [ nixosConfigurations.generic nixosConfigurations.generic-aarch64-darwin nixosConfigurations.rabin ];
            }
          ];
          overlays = localOverlays;
          homeModules.default = libx.homeModule;
        };
      perSystem = { pkgs, system, config, ... }: {

        _module.args.pkgs = import inputs.nixpkgs {
          inherit system;
          overlays = [
            localOverlays.default
            inputs.agenix.overlays.default
          ];
        };

        legacyPackages = pkgs;

        pre-commit = {
          check.enable = true;
        };

        treefmt = {

          # Used to find the project root
          projectRootFile = "flake.nix";

          settings = {
            global = {
              excludes = [ "*.age" "*.cfg" "*.conf" ];
            };
          };

          programs = {
            jsonfmt.enable = true;
            nixpkgs-fmt.enable = true;
            shellcheck.enable = true;
            deadnix.enable = true;
          };

        };

        pre-commit.settings.hooks.treefmt.enable = true;

        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            agenix
          ];
          shellHook = ''
            ${config.pre-commit.installationScript}
          '';
        };
      };
    };
}
