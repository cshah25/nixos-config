{
  config,
  lib,
  pkgs,
  osConfig,
  flakeDir,
  ...
}:

let
  autostartScript = pkgs.writeShellScript "mango-autostart" ''

    ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP DISPLAY
    ${pkgs.systemd}/bin/systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP DISPLAY

    ${pkgs.systemd}/bin/systemctl --user reset-failed
    ${pkgs.systemd}/bin/systemctl --user start mango-session.target

    ${pkgs.systemd}/bin/systemctl --user restart xdg-desktop-portal-wlr xdg-desktop-portal-gtk xdg-desktop-portal

    noctalia &

    wayland-pipewire-idle-inhibit &

    (QT_QPA_PLATFORMTHEME="" nextcloud) &

  '';

  # symlinked to the repo so edits apply without a rebuild
  # (adding/removing files still needs one)
  repoLink =
    path: config.lib.file.mkOutOfStoreSymlink "${flakeDir}/users/rayu/dotfiles/mango/${path}";
  cfgFiles = lib.mapAttrs' (
    name: _: lib.nameValuePair "mango/cfg/${name}" { source = repoLink "cfg/${name}"; }
  ) (builtins.readDir ./dotfiles/mango/cfg);

    # generated from sys.monitors
  monitorRule =
    m:
    "monitor_rule="
    + lib.concatStringsSep "," (
      lib.optional (m.output != null) "name:${m.output}"
      ++ lib.optional (m.make != null) "make:${m.make}"
      ++ lib.optional (m.model != null) "model:${m.model}"
      ++ lib.optional (m.serial != null) "serial:${m.serial}"
      ++ [
        "width:${toString m.width}"
        "height:${toString m.height}"
        "refresh:${builtins.toJSON m.refresh}"
        "scale:${builtins.toJSON m.scale}"
        "x:${toString m.x}"
        "y:${toString m.y}"
      ]
      ++ lib.optional m.hdr "hdr:1"
      ++ lib.optional (m.hdr && m.hdrMaxLum != null) "hdr_max_lum:${builtins.toJSON m.hdrMaxLum}"
      ++ lib.optional (m.hdr && m.hdrMaxAvgLum != null) "hdr_max_avg_lum:${builtins.toJSON m.hdrMaxAvgLum}"
    );
in
{
  xdg.configFile = cfgFiles // {
    "mango/config.conf".source = repoLink "config.conf";
    "mango/cfg/autostart.conf".text = ''
      # Startup apps
      exec_once=${autostartScript}
    '';

    "mango/cfg/display.conf".text = ''
      xwayland_ignore_scale=1
      ${lib.optionalString (lib.any (m: m.hdr) osConfig.sys.monitors) "env=WLR_RENDERER,vulkan"}
      ${lib.concatMapStringsSep "\n" monitorRule osConfig.sys.monitors}
    '';
  };
}
