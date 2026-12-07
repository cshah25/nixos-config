{
  config,
  lib,
  pkgs,
  inputs,
  username,
  ...
}:

let
  cfg = config.sys.desktop;
  # standalone wayland compositors, used with noctalia
  tiling = cfg.niri.enable || cfg.mango.enable || cfg.umbriel.enable;
in
{
  imports = [
    inputs.mangowm.nixosModules.mango
    inputs.umbriel.nixosModules.default
  ];

  options.sys.desktop = {
    plasma.enable = lib.mkEnableOption "KDE Plasma";
    gnome.enable = lib.mkEnableOption "GNOME";
    niri.enable = lib.mkEnableOption "Niri";
    mango.enable = lib.mkEnableOption "Mango WM";
    umbriel.enable = lib.mkEnableOption "Umbriel";
    cursorSize = lib.mkOption {
      type = lib.types.int;
      default = 24;
      description = "Cursor size for the greeter and Niri.";
    };
  };

  config = lib.mkIf (cfg.plasma.enable || cfg.gnome.enable || tiling) {
    # X only for plasma/gnome, the wayland compositors run xwayland themselves
    services.xserver.enable = cfg.plasma.enable || cfg.gnome.enable;

    # these default to xserver.enable, wayland sessions need them too
    services.libinput.enable = true;
    gtk.iconCache.enable = true;

    services.displayManager.sddm.enable = lib.mkDefault cfg.plasma.enable;
    services.desktopManager.plasma6.enable = cfg.plasma.enable;

    services.displayManager.gdm.enable = lib.mkDefault (cfg.gnome.enable && !cfg.plasma.enable);
    services.desktopManager.gnome.enable = cfg.gnome.enable;

    # plasma and gnome both set an askpass, use gnome's since the keyring is always on
    programs.ssh.askPassword = lib.mkIf (cfg.plasma.enable && cfg.gnome.enable) (
      lib.mkForce "${pkgs.seahorse}/libexec/seahorse/ssh-askpass"
    );

    # noctalia greeter for niri/mango/umbriel when there's no full DE
    services.displayManager.noctalia-greeter = {
      enable = lib.mkDefault (tiling && !cfg.plasma.enable && !cfg.gnome.enable);
      passwordlessSyncUsers = [ username ];
      settings = {
        cursor.size = cfg.cursorSize;
        keyboard.layout = "us";
      };
      cursorTheme = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Ice";
      };
    };

    programs.niri.enable = cfg.niri.enable;
    services.upower.enable = lib.mkDefault tiling;

    programs.mango.enable = cfg.mango.enable;
    # also sets up the umbriel portal and greeter session
    programs.umbriel.enable = cfg.umbriel.enable;

    # portal for mango screen sharing
    xdg.portal = lib.mkIf cfg.mango.enable {
      enable = true;
      wlr = {
        enable = true;
        settings = {
          screencast = {
            chooser_type = "simple";
            chooser_cmd = "${pkgs.slurp}/bin/slurp -f %o -or";
          };
        };
      };
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
      ];
      config = {
        mango = {
          default = [ "gtk" ];
          "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
          "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
        };
      };
    };

    systemd.user.targets.mango-session = lib.mkIf cfg.mango.enable {
      description = "Mango WM Session";
      bindsTo = [ "graphical-session.target" ];
      wants = [ "graphical-session-pre.target" ];
      after = [ "graphical-session-pre.target" ];
    };

    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };
  };
}
