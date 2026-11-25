{ config, pkgs, inputs, lib, ... }:
let
  # Brave Search (official) ist nicht im firefox-addons/NUR-Set,
  # also packen wir das .xpi manuell. Home-Manager erwartet die Datei unter:
  #   $out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/<addonId>.xpi
  brave-search = pkgs.runCommand "brave-search-2.1.0"
    {
      xpi = pkgs.fetchurl {
        url = "https://addons.mozilla.org/firefox/downloads/file/4922476/bravesearch-2.1.0.xpi";
        sha256 = "810096f57f6de3f0997732b06116c8699d253c001ba3a9599d102a7899271dec";
      };
      meta = with lib; {
        homepage = "https://search.brave.com/";
        description = "Brave Search (official) – private search engine";
        license = licenses.mpl20;
        platforms = platforms.all;
      };
    }
    ''
      mkdir -p "$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}"
      cp "$xpi" "$out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/brave-search-extension@brave.com.xpi"
    '';
in {
  programs.firefox = {
    enable = true;

    policies = {
        DisableTelemetry = true;
        DisableFirefoxStudies = true;
        DisablePocket = true;
        OfferToSaveLogins = false;
    };
    
    profiles.luca = {
      isDefault = true;

      extensions = {
        packages = with inputs.firefox-addons.packages.${pkgs.stdenv.hostPlatform.system}; [
          ublock-origin
          bitwarden
          darkreader
        ] ++ [ brave-search ];
      };

      # WICHTIG: kein `search`-Block mit `force = true`!
      # Die Brave-Search-Extension setzt die Suchmaschine selbst als Standard.
      # `search.force = true` würde die von der Extension installierte
      # Suchmaschine sonst wieder entfernen.

      settings = {
        "browser.search.region" = "DE";
        "browser.search.suggest.enabled" = true;
        "browser.urlbar.suggest.searches" = true;
        "extensions.autoDisableScopes" = 0;   # Extensionen aktiviert lassen
      };

      
    };
  };
}