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
  ];

  programs.librewolf = {
    enable = true;
    # librewolf disables firefox accounts, turn it back on for self-hosted sync
    policies.DisableFirefoxAccounts = false;
    # goes into librewolf.overrides.cfg
    settings."identity.sync.tokenserver.uri" = "https://ffsync.vtechno.ca/1.0/sync/1.5";
  };
}
