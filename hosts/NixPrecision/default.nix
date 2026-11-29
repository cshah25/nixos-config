{
  inputs,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix

    inputs.nixos-hardware.nixosModules.dell-precision-5570
  ];

  # btrfs zstd compression (merged with subvol options from hardware-configuration.nix)
  fileSystems."/".options = [ "compress=zstd" "noatime" ];
  fileSystems."/home".options = [ "compress=zstd" "noatime" ];
  fileSystems."/nix".options = [ "compress=zstd" "noatime" ];
  services.btrfs.autoScrub.enable = true;

  sys = {
    desktop = {
      plasma.enable = false;
      gnome.enable = false;
      niri.enable = false;
      mango.enable = true;
      umbriel.enable = false;
    };
    monitors = [
      {
        output = "eDP-1";
        width = 1920;
        height = 1200;
        refresh = 59.88;
        x = 0;
        y = 1080;
      }
      {
        output = "DP-6";
        width = 1920;
        height = 1080;
        refresh = 60;
        x = 0;
        y = 0;
      }
    ];
    boot.theme.resolution = "1920x1200"; # eDP-1 panel
    gaming.enable = true;
    virtualisation.enable = true;
    apps.enable = true;
    office.enable = true;
    development.enable = true;
    services = {
      remote.enable = true;
      tailscale.enable = true;
      fwupd.enable = true;
      displaylink.enable = false;
      rgb.enable = false;
      ollama.enable = false;
      onedrive.enable = false;
      nextcloud-mount.enable = false;
      printing.enable = true;
    };
  };

  system.stateVersion = "25.11";

  # Ryzen 7 250 is Zen 4 (Hawk Point); EEVDF is CachyOS's general-purpose default
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-x86_64-v3;

  systemd.services.NetworkManager-wait-online.enable = false;

  # Install Limine at the UEFI fallback path (EFI/BOOT/BOOTX64.EFI) instead of relying on
  # a firmware boot entry, so this drive boots when moved between the Dell and the ThinkPad
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.limine.efiInstallAsRemovable = true;

  fileSystems."/mnt/storage" = {
    device = "/dev/disk/by-uuid/705be8ac-6fb3-4858-b83d-6a6e92b1c9d2";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
      "x-systemd.device-timeout=5s"
    ];
  };

  hardware.graphics.enable = true;
}
