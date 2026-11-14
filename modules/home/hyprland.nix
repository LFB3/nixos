{ config, pkgs, ... }:
{
  home.file.".config/hypr/hyprland.lua".source = ./hypr/hyprland.lua;
  home.file.".config/hypr/hyprpaper.conf".source = ./hypr/hyprpaper.conf;
  home.file.".config/hypr/hypridle.conf".source = ./hypr/hypridle.conf;
  home.file.".config/hypr/hyprlock.conf".source = ./hypr/hyprlock.conf;
}