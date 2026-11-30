{
  pkgs,
  osConfig,
  lib,
  ...
}:

lib.mkIf osConfig.sys.office.enable {
  home.packages = [
    pkgs.stable.zoom-us
    pkgs.euro-office-desktopeditors
  ];

  programs.thunderbird = {
    enable = true;
    profiles.default.isDefault = true;
  };
}
