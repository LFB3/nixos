{ ... }:

{
  stylix.targets = {
    # eigene modules/home/waybar/style.css + config.jsonc
    waybar.enable = false;
    # eigene modules/home/hypr/hyprlock.conf
    hyprlock.enable = false;
    # eigene modules/home/vesktop/quickCss.css + settings.json
    vesktop.enable = false;
    firefox.profileNames = [ "luca" ];
    # falls du die Hyprland-Farben in hypr/hyprland.lua selbst pflegst:
    # hyprland.enable = false;
  };
}