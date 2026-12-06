{ ... }:
{
  # systemd-oomd überwacht standardmäßig keine Slices und killt ganze cgroups -> durch earlyoom ersetzt
  systemd.oomd.enable = false;

  services.earlyoom = {
    enable = true;

    # Bei < 5 % verfügbarem RAM wird ein Prozess per SIGTERM beendet,
    # bei < 2 % per SIGKILL (Swap wird ignoriert, da keiner vorhanden ist).
    # Desktop-Benachrichtigung (über systembus-notify -> mako), wenn etwas beendet wird
    enableNotifications = true;

    freeMemThreshold = 5;
    freeMemKillThreshold = 2;

    extraArgs = [
      # Diese Prozesse (Regex auf Prozessnamen) werden bevorzugt beendet
      "--prefer" "^(cc1plus|cc1|cicc|ptxas|nvcc|ld|rustc|ninja)$"
      # Diese Prozesse werden nach Möglichkeit nie beendet
      "--avoid" "(Hyprland|hyprland|sshd|systemd|nix-daemon|kitty|pipewire|wireplumber)"
    ];
  };
}
