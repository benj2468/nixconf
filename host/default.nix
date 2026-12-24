{ lib, inputs, config, hostname, configname, stateVersion, ... }:
{
  imports = [
    (./. + "/${configname}")
    (./. + "/${configname}/hardware.nix")
    ./modules
  ];

  networking.hostName = hostname;

  nixpkgs.config.allowUnfree = true;

  nix = {
    optimise.automatic = true;
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    settings = {
      auto-allocate-uids = true;
      auto-optimise-store = true;
      # Collect garbage during a build whenever free space drops below
      # min-free, until max-free is free again, rather than waiting for the
      # weekly gc timer (which a sleeping VM can miss).
      min-free = 10 * 1024 * 1024 * 1024;
      max-free = 20 * 1024 * 1024 * 1024;
      experimental-features = [
        "nix-command"
        "flakes"
        "auto-allocate-uids"
        "cgroups"
      ];
      system-features = [ "uid-range" ];
      trusted-users = [
        "root"
        "@wheel"
      ];
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://crane.cachix.org"
        "https://cache.numtide.com"
      ];
      extra-sandbox-paths = [ "/dev/net/tun" ];

      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "crane.cachix.org-1:8Scfpmn9w+hGdXH/Q9tTLiYAE/2dnJYRJP7kl80GuRk="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];

      netrc-file = "/etc/nix/.netrc";
    };

    registry = lib.mkForce (lib.mapAttrs (_: value: { flake = value; }) inputs);

    nixPath = lib.mkForce (
      lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry
    );
  };

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = [ ];

  # Cap the system journal; uncapped it reached 3.8 GB on gantz.
  services.journald.settings.Journal.SystemMaxUse = "500M";

  system = { inherit stateVersion; };
}
