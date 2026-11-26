{ lib, config, ... }: {
  imports = [ ];

  boot.initrd.availableKernelModules = [ "ehci_pci" "ahci" "xhci_pci" "nvme" "usbhid" "sr_mod" ];
  boot.initrd.kernelModules = [ ];

  boot.kernelModules = [ "8821cu" ];
  boot.extraModulePackages = [
    # nixpkgs now signs external modules and aggregateModules expects a
    # <module>.ko.cer next to each one. rtl8821cu's own Makefile install just
    # copies the .ko, so install through kbuild's modules_install instead
    # (same approach as nixpkgs' broadcom-sta), which signs and writes the cert.
    (config.boot.kernelPackages.rtl8821cu.overrideAttrs (old: {
      makeFlags = (old.makeFlags or [ ]) ++ [
        "INSTALL_MOD_PATH=${placeholder "out"}"
        "INSTALL_MOD_DIR=kernel/net/wireless"
        "DEPMOD=true"
      ];
      installFlags = [
        "-C"
        "${config.boot.kernelPackages.kernel.dev}/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/build"
        "M=$(PWD)"
      ];
      installTargets = [ "modules_install" ];
    }))
  ];

  hardware.enableRedistributableFirmware = true;

  hardware.bluetooth = {
    enable = true;
    settings.General = {
      Experimental = true;
      Privacy = "device";
    };
    powerOnBoot = true;
  };


  fileSystems."/" =
    {
      device = "/dev/disk/by-uuid/a1bb82e7-9fe4-4402-b81b-9f215f105762";
      fsType = "ext4";
    };

  fileSystems."/boot" =
    {
      device = "/dev/disk/by-uuid/39A7-FC95";
      fsType = "vfat";
      options = [ "fmask=0077" "dmask=0077" ];
    };

  swapDevices = [ ];

  # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
  # (the default) this is the recommended approach. When using systemd-networkd it's
  # still possible to use this option, but it's recommended to use it in conjunction
  # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.ens160.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";
}
