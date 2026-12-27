{ inputs, localOverlays, stateVersion }:
let lib = inputs.nixpkgs.lib; in rec {
  libx = lib // {
    mkTieredEnableOption = parent: desc: (lib.mkEnableOption desc) // {
      apply = x: parent.enable && x;
    };

    mkSecret = name: { ... }@args: ({
      file = "${inputs.self}/secrets/${name}.age";
    } // args);
  };

  mkHost =
    { hostname
    , configname ? hostname
    , system ? "x86_64-linux"
    }: {
      "${hostname}" = lib.nixosSystem {
        inherit system;

        specialArgs = { inherit hostname configname inputs stateVersion libx; };

        modules = [
          inputs.agenix.nixosModules.default
          ({ ... }: {
            nixpkgs.overlays = [
              localOverlays.default
              inputs.agenix.overlays.default
              inputs.crew.overlays.default
            ];
          })
          ../host
        ];
      };
    };

  mkHosts = hosts: lib.mergeAttrsList (map mkHost hosts);


  # The whole home config, minus `username`/`stateVersion` (passed via extraSpecialArgs).
  # Exported as homeModules.default so other flakes can layer machine-specific modules on top.
  homeModule = {
    imports = [
      inputs.catppuccin.homeModules.catppuccin
      ../home
      (import ../home/programs/claude-code.nix inputs)
    ];
    nixpkgs.overlays = [
      localOverlays.default
      inputs.agenix.overlays.default
      (_final: prev: {
        inherit (inputs.llm-agents.packages.${prev.stdenv.hostPlatform.system}) claude-code herdr-core rtk;
      })
    ];
  };

  # home/hosts/<hostname>.nix, if there is one, layers on top of the shared home config.
  mkHostHome = { username, host }:
    let hostModule = ../home/hosts + "/${host.config.networking.hostName}.nix"; in {
      "${username}@${host.config.networking.hostName}" = inputs.home-manager.lib.homeManagerConfiguration {
        inherit (host) pkgs;
        extraSpecialArgs = {
          inherit username inputs stateVersion;
        };

        modules = [ homeModule ] ++ lib.optional (lib.pathExists hostModule) hostModule;
      };
    };


  mkHome = { username, hosts }: lib.mergeAttrsList (map (host: mkHostHome { inherit username host; }) hosts);

  mkHomes = homes: lib.mergeAttrsList (map mkHome homes);
}
