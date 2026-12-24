{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.common-cpu-intel
    inputs.nixos-hardware.nixosModules.common-gpu-amd
    inputs.nixos-hardware.nixosModules.common-pc-ssd
  ];

  # zstd compression, merged with the subvol options from hardware-configuration.nix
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
        make = "Samsung Electric Company";
        model = "S27R35x";
        serial = "H4UR301432";
        width = 1920;
        height = 1080;
        refresh = 75;
        scale = 1;
        x = 0;
        y = 0;
      }
      {
        make = "Microstep";
        model = "MAG 275UD E14";
        serial = "CE8M435A00519";
        width = 3840;
        height = 2160;
        refresh = 144;
        scale = 2;
        x = 1920;
        y = 0;
      }
    ];
    boot.theme.resolution = "1920x1080";
    boot.windows = {
      enable = true;
      espUuid = "1ade5a11-cdb3-4cd1-bc09-63845d550b78";
    };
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
    hardware.ddc.enable = true;
  };

  system.stateVersion = "25.11";

  # BORE for gaming. 12700K has AVX-512 fused off so v3 is the max
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-bore-lto-x86_64-v3;

  # gfx1101 isn't officially supported by ROCm
  services.ollama.rocmOverrideGfx = "11.0.1";

  # WoL is handled by the NIC, no firewall port needed
  networking.interfaces.enp7s0.wakeOnLan.enable = true;

  fileSystems."/mnt/storage" = {
    device = "/dev/disk/by-label/STORAGE";
    fsType = "btrfs";
    options = [ "subvol=games" "compress=zstd" "noatime" "nofail" ];
  };

  fileSystems."/mnt/storage/SteamLibrary" = {
    device = "/dev/disk/by-label/STORAGE";
    fsType = "btrfs";
    options = [ "subvol=steam" "compress=zstd" "noatime" "nofail" ];
  };

  fileSystems."/mnt/storage2" = {
    device = "/dev/disk/by-label/STORAGE2";
    fsType = "btrfs";
    options = [
      "subvol=data"
      "compress=zstd"
      "noatime"
      "nofail"
      "x-systemd.device-timeout=5s"
      "x-systemd.mount-timeout=5s"
    ];
  };

  # nextcloud sync folder
  fileSystems."/mnt/storage2/Nextcloud" = {
    device = "/dev/disk/by-label/STORAGE2";
    fsType = "btrfs";
    options = [
      "subvol=nextcloud"
      "compress=zstd"
      "noatime"
      "nofail"
      "x-systemd.device-timeout=5s"
      "x-systemd.mount-timeout=5s"
    ];
  };

  boot.initrd.kernelModules = [ "amdgpu" ];

  # AMD GPU stuff
  hardware.graphics.enable = true;
  hardware.amdgpu.overdrive.enable = true;
  services.lact = {
    enable = true;
    settings =
      let
        gpu = "1002:747E-1002:0E37-0000:03:00.0"; # RX 7800 XT
      in
      {
        version = 7;
        daemon = {
          log_level = "info";
          admin_group = "wheel";
          disable_clocks_cleanup = false;
        };
        apply_settings_timer = 5;
        gpus.${gpu} = {
          performance_level = "auto";
          voltage_offset = -50;
          pmfw_options.zero_rpm = false;
          fan_control_enabled = true;
          fan_control_settings = {
            mode = "curve";
            temperature_key = "junction";
            interval_ms = 500;
            curve = {
              "40" = 0.25;
              "60" = 0.35;
              "75" = 0.5;
              "85" = 0.7;
              "95" = 0.9;
            };
          };
        };
      };
  };

  # LACT wants integer temp keys but the YAML generator quotes them
  environment.etc."lact/config.yaml".source = lib.mkForce (
    pkgs.runCommand "lact-config.yaml" { } ''
      sed -E "s/^( +)'([0-9]+)':/\\1\\2:/" ${
        (pkgs.formats.yaml { }).generate "lact-config.yaml" config.services.lact.settings
      } > $out
    ''
  );
  environment.sessionVariables.WLR_RENDERER = "vulkan";
}
