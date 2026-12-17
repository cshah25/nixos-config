{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.sys.services = {
    remote.enable = lib.mkEnableOption "Remote Services";
    tailscale.enable = lib.mkEnableOption "Tailscale";
    fwupd.enable = lib.mkEnableOption "fwupd";
    displaylink.enable = lib.mkEnableOption "DisplayLink";
    rgb.enable = lib.mkEnableOption "openrgb";
    ollama.enable = lib.mkEnableOption "Ollama LLMs";
    onedrive.enable = lib.mkEnableOption "OneDrive Mount via rclone";
    nextcloud-mount.enable = lib.mkEnableOption "Nextcloud Mount via rclone";
    printing.enable = lib.mkEnableOption "Printing Services";
  };

  config = lib.mkMerge [
    {
      security.pam.services.sddm.enableKwallet = true;
      security.pam.services.sddm.enableGnomeKeyring = true;
      services.gnome.gnome-keyring.enable = true;
      services.resolved.enable = true;
    }

    (lib.mkIf config.sys.services.onedrive.enable {
      programs.fuse.userAllowOther = true;
    })

    (lib.mkIf config.sys.services.remote.enable {
      services.openssh.enable = true;
      services.gvfs.enable = true;
    })
    (lib.mkIf config.sys.services.tailscale.enable {
      services.tailscale.enable = true;
      networking.firewall.trustedInterfaces = [ "tailscale0" ];
      networking.firewall.allowedUDPPorts = [ config.services.tailscale.port ];
    })
    (lib.mkIf config.sys.services.fwupd.enable {
      services.fwupd.enable = true;
    })
    (lib.mkIf config.sys.services.displaylink.enable {
      environment.systemPackages = [
        pkgs.displaylink
      ];
      boot = {
        extraModulePackages = [ config.boot.kernelPackages.evdi ];
        initrd.kernelModules = [ "evdi" ];
      };
      services.xserver.videoDrivers = [
        "displaylink"
        "modesetting"
      ];
      systemd.services.dlm.wantedBy = [ "multi-user.target" ];
    })
    (lib.mkIf config.sys.services.rgb.enable {
      services.hardware.openrgb = {
        enable = true;
        package = pkgs.openrgb-with-all-plugins;
      };
    })
    (lib.mkIf config.sys.services.ollama.enable {
      services.ollama = {
        enable = true;
        package = pkgs.ollama-rocm;
        # unload models quickly, otherwise they eat VRAM while gaming
        environmentVariables.OLLAMA_KEEP_ALIVE = "1m";
      };
      services.open-webui = {
        enable = true;
        port = 8081;
        environment = {
          OLLAMA_API_BASE_URL = "http://127.0.0.1:11434";
        };
      };
    })
    (lib.mkIf config.sys.services.printing.enable {
      services.avahi = {
        enable = true;
        nssmdns4 = true;
        openFirewall = true;
      };

      services.printing.enable = true;

      hardware.sane = {
        enable = true;
        extraBackends = [ pkgs.sane-airscan ];

        brscan5.enable = true;
      };
      
      users.users.rayu.extraGroups = [ "scanner" "lp"];
      environment.systemPackages = [
        pkgs.simple-scan
      ];
    })
    {
      services.flatpak.enable = true;
      # flatpak turns on fontDir which rebuilds xwayland, keep the cached one
      programs.xwayland.defaultFontPath = "";
      networking.firewall.enable = true;
    }
  ];
}
