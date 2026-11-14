{ config, pkgs, ... }:
let
  # Deine Vencord-Einstellungen inkl. aktivierter Plugins (aus settings.json)
  vencordSettings = builtins.fromJSON (builtins.readFile ./vesktop/settings.json);
in {
  programs.vesktop = {
    enable = true;

    vencord = {
      # Dein komplettes QuickCSS (aus quickCss.css)
      extraQuickCss = builtins.readFile ./vesktop/quickCss.css;

      # Deine Einstellungen + Plugins (aus settings.json)
      settings = vencordSettings;
    };
  };
}