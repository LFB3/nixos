{ config, pkgs, lib, ... }:

{
  stylix = {
    enable = true;

    base16Scheme = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
    polarity = "dark";
    image = null;

    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.jetbrains-mono;
        name = "JetBrainsMono Nerd Font";
      };
      sansSerif = config.stylix.fonts.monospace;
      serif = config.stylix.fonts.monospace;
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
      sizes = {
        applications = 11;
        desktop = 10;
        popups = 10;
        terminal = 12;
      };
    };

    opacity = {
      terminal = 0.95;
      applications = 1.0;
      desktop = 1.0;
      popups = 1.0;
    };

    # targets.* NICHT hier – hyprlock/waybar/vesktop sind Home-Manager-Targets!
  };

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
}