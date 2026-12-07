{
  inputs,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix

    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-e14-amd
  ];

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
        refresh = 60.003;
        x = 0;
        y = 1080;
      }
      {
        output = "HDMI-A-1";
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

  # Zen 4, EEVDF is the cachyos default anyway
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-zen4;

  systemd.services.NetworkManager-wait-online.enable = false;

  # Pin regdom to CA. Otherwise it drops to WORLD on every roam, which disables 6 GHz
  # and roaming to 6 GHz eduroam APs fails
  hardware.wirelessRegulatoryDatabase = true;
  boot.extraModprobeConfig = ''
    options cfg80211 ieee80211_regdom=CA
  '';

  # Install limine to the fallback EFI path so the drive boots in both the Dell and the ThinkPad
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.limine.efiInstallAsRemovable = true;

  # mic-mute LED stays on even when the mic isn't muted
  systemd.services.disable-mute = {
    description = "Disable Mute LED";
    wantedBy = [ "multi-user.target" ];
    after = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "disable-micmute-led" ''
        echo 0 > /sys/class/leds/platform::micmute/brightness
      '';
      RemainAfterExit = true;
    };
  };
  # Keyboard backlight off after 30s idle, back on with input.
  # swayidle respects idle inhibitors, so it stays on while audio is playing
  systemd.user.services.kbd-backlight-idle =
    let
      kbd = "${pkgs.brightnessctl}/bin/brightnessctl --quiet --device=tpacpi::kbd_backlight";
    in
    {
      description = "Dim keyboard backlight when idle";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.swayidle}/bin/swayidle -w timeout 30 '${kbd} --save set 0' resume '${kbd} --restore'";
        Restart = "on-failure";
      };
    };
  # zstd compression, merged with the subvol options from hardware-configuration.nix
  fileSystems."/".options = [ "compress=zstd" "noatime" ];
  fileSystems."/home".options = [ "compress=zstd" "noatime" ];
  fileSystems."/nix".options = [ "compress=zstd" "noatime" ];
  services.btrfs.autoScrub.enable = true;

  fileSystems."/mnt/storage" = {
    device = "/dev/disk/by-label/STORAGE";
    fsType = "btrfs";
    options = [ "subvol=storage" "compress=zstd" "noatime" "nofail" ];
  };

  fileSystems."/mnt/storage/Nextcloud" = {
    device = "/dev/disk/by-label/STORAGE";
    fsType = "btrfs";
    options = [ "subvol=nextcloud" "compress=zstd" "noatime" "nofail" ];
  };

  hardware.graphics.enable = true;
}
