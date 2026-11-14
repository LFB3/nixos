{ config, pkgs, ... }:
{
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  # NixOS-Modul: installiert hyprlock UND richtet PAM ein,
  # damit hyprlock den Benutzer entsperren kann.
  programs.hyprlock.enable = true;

  # TTY-Autologin für Luca. Hyprland startet dann aus .zprofile.
  services.getty.autologinUser = "luca";

  # Audio
  services.pipewire = {
    enable = true;
    audio.enable = true;
    pulse.enable = true;
    alsa.enable = true;
  };

  environment.systemPackages = with pkgs; [
    hyprpaper
    hypridle
    waybar
    vicinae
    kitty              # Terminal (kannst du gegen foot/alacritty tauschen)
    wl-clipboard
    grim               # Screenshots
    slurp              # Bereich für Screenshots auswählen
  ];

  # Wayland-Portale
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-hyprland ];
  };

  # Schriften (für Waybar-Icons etc.)
  fonts.packages = with pkgs; [
    (nerdfonts.override { fonts = [ "JetBrainsMono" ]; })
    noto-fonts
  ];

  security.polkit.enable = true;
  services.udisks2.enable = true;
}