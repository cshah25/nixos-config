{
  lib,
  pkgs,
  inputs,
  osConfig,
  ...
}:
let
  extension =
    slug: extra:
    {
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
      installation_mode = "force_installed";
      private_browsing = true;
    }
    // extra;

  # Space IDs (changing an ID re-creates the space and loses its tabs)
  personalSpace = "d7e69647-9aae-4e3e-9dc8-b8537ae9568f";
in

{
  imports = [
    inputs.zen-browser.homeModules.beta
  ];

  home.packages = lib.mkIf osConfig.sys.apps.enable [ pkgs.firefoxpwa ];

  programs.zen-browser = lib.mkIf osConfig.sys.apps.enable {
    enable = true;
    nativeMessagingHosts = [ pkgs.firefoxpwa ];

    # Reference: https://mozilla.github.io/policy-templates/
    policies = {
      DisableAppUpdate = true; # updates come from Nix
      DontCheckDefaultBrowser = true; # handled in mime.nix
     
      PasswordManagerEnabled = false;
      OfferToSaveLogins = false;
      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;

      ExtensionSettings = {
        "uBlock0@raymondhill.net" = extension "ublock-origin" { default_area = "navbar"; };
        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = extension "bitwarden-password-manager" {
          default_area = "navbar";
        };
        "addon@darkreader.org" = extension "darkreader" { };
        "{34daeb50-c2d2-4f14-886a-7160b24d66a4}" = extension "youtube-shorts-block" { };
        "{88ebde3a-4581-4c6b-8019-2a05a9e3e938}" = extension "hide-youtube-shorts" { };
      };

      "3rdparty".Extensions."uBlock0@raymondhill.net".toOverwrite.filterLists = [
        "user-filters"
        "ublock-filters"
        "ublock-badware"
        "ublock-privacy"
        "ublock-quick-fixes"
        "ublock-unbreak"
        "easylist"
        "easyprivacy"
        "urlhaus-1"
        "plowe-0"
        "adguard-spyware-url"
      ];
    };

    profiles.default = {
      # Betterfox
      presets.betterfox.enable = true;

      settings = {
        "network.trr.mode" = 5;
        "doh-rollout.disable-heuristics" = true;

        # Self-hosted Firefox Sync (syncstorage-rs)
        "identity.sync.tokenserver.uri" = "https://ffsync.vtechno.ca/1.0/sync/1.5";

        "zen.window-sync.enabled" = true;
        "zen.workspaces.continue-where-left-off" = true;
      };

      search = {
        force = true;
        default = "ddg";
        privateDefault = "ddg";
        engines = {
          google.metaData.hidden = true;
          bing.metaData.hidden = true;
        };
      };

      pinsForce = true;
      pins = {
        "WhatsApp" = {
          id = "7b94c2ba-71b0-4458-b5ab-e69c8d1e9a7c";
          url = "https://web.whatsapp.com";
          isEssential = true;
          position = 101;
        };
        "GitHub" = {
          id = "4533f482-33bb-49e7-ba84-39b9666669d6";
          url = "https://github.com";
          isEssential = true;
          position = 102;
        };
        "VTechno Git" = {
          id = "abb36f64-492c-48c0-a575-00ee71f04d30";
          url = "https://git.vtechno.ca";
          isEssential = true;
          position = 103;
        };
        "VTechno Cloud" = {
          id = "03b7541d-c819-412e-a01e-e38253970fdb";
          url = "https://cloud.vtechno.ca";
          isEssential = true;
          position = 104;
        };
      };

      spacesForce = true;
      spaces = {
        "Personal" = {
          id = personalSpace;
          position = 1000;
          icon = "🏠";
          theme = {
            opacity = 0.8;
            colors = [
              {
                red = 4;
                green = 18;
                blue = 47;
                algorithm = "analogous";
                lightness = 10;
                type = "explicit-lightness";
                position = {
                  x = 156;
                  y = 159;
                };
              }
              {
                red = 25;
                green = 4;
                blue = 47;
                algorithm = "analogous";
                lightness = 10;
                type = "explicit-lightness";
                position = {
                  x = 180;
                  y = 149;
                };
                primary = false;
              }
              {
                red = 4;
                green = 47;
                blue = 42;
                algorithm = "analogous";
                lightness = 10;
                type = "explicit-lightness";
                position = {
                  x = 149;
                  y = 184;
                };
                primary = false;
              }
            ];
          };
        };
      };
    };
  };
}
