{ config, pkgs, ... }:
{
  home.file.".config/hypr/hyprland.lua".source = ./hypr/hyprland.lua;
  home.file.".config/hypr/hyprpaper.conf".source = ./hypr/hyprpaper.conf;
  home.file.".config/hypr/hypridle.conf".source = ./hypr/hypridle.conf;
  home.file.".config/hypr/hyprlock.conf".source = ./hypr/hyprlock.conf;

  # Verhindert, dass hypridle sperrt/den Bildschirm ausschaltet, solange
  # Audio abgespielt wird (z.B. ein Video im Browser, egal ob Vollbild oder nicht).
  # Nutzt das Wayland idle-inhibit-Protokoll, das hypridle respektiert.
  systemd.user.services.sway-audio-idle-inhibit = {
    Unit = {
      Description = "Inhibit idle while audio is playing";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.sway-audio-idle-inhibit}/bin/sway-audio-idle-inhibit";
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
