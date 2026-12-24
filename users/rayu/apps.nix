{
  lib,
  pkgs,
  osConfig,
  ...
}:

lib.mkIf osConfig.sys.apps.enable {
  home.packages = [
    #pkgs.spotify
    pkgs.feishin
    pkgs.stable.obsidian
    pkgs.nextcloud-client
    pkgs.nextcloud-talk-desktop
    pkgs.equibop
    pkgs.vlc
    pkgs.unrar
    pkgs.kdePackages.dolphin
    pkgs.kdePackages.ark
  ];

  programs.librewolf = {
    enable = true;
    # librewolf disables firefox accounts, turn it back on for self-hosted sync
    policies.DisableFirefoxAccounts = false;
  };
}
