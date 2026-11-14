{ config, pkgs, inputs, ... }:
{
  programs.firefox = {
    enable = true;

    # TOP-LEVEL, NICHT im Profil: gilt für alle Profile
    policies = {
      DisableTelemetry = true;        # keine Telemetrie
      DisableFirefoxStudies = true;   # keine Shield-Studien
      DisablePocket = true;           # Pocket entfernen
      OfferToSaveLogins = false;      # NICHT nach Passwort-Speichern fragen
    };

    profiles.luca = {
      isDefault = true;

      extensions = {
        packages = with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}; [
          ublock-origin
          bitwarden
          darkreader
        ];
      };

      search = {
        force = true;
        default = "Brave";
        privateDefault = "Brave";
        order = [ "Brave" "DuckDuckGo" "Google" ];

        engines = {
          "Brave" = {
            urls = [{ template = "https://search.brave.com/search?q={searchTerms}"; }];
            iconUpdateURL = "https://search.brave.com/favicon.ico";
            updateInterval = 24 * 60 * 60 * 1000;
            definedAliases = [ "@brave" ];
          };

          "DuckDuckGo" = {
            urls = [{ template = "https://duckduckgo.com/?q={searchTerms}"; }];
            iconUpdateURL = "https://duckduckgo.com/favicon.ico";
            updateInterval = 24 * 60 * 60 * 1000;
            definedAliases = [ "@ddg" ];
          };

          "Google" = {
            urls = [{ template = "https://www.google.com/search?q={searchTerms}"; }];
            iconUpdateURL = "https://www.google.com/favicon.ico";
            updateInterval = 24 * 60 * 60 * 1000;
            definedAliases = [ "@g" ];
          };
        };
      };

      settings = {
        "browser.search.region" = "DE";
        "browser.search.suggest.enabled" = true;
        "browser.urlbar.suggest.searches" = true;
        "extensions.autoDisableScopes" = 0;
      };
    };
  };
}