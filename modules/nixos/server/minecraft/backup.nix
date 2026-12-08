# Welt-Backups: alle 6 Stunden mit restic in ein lokales Repository, 7 Tage Aufbewahrung.
# Ablauf: save-off -> save-all flush (warten bis gespeichert) -> restic backup -> save-on.
# save-on läuft auch, wenn das Backup fehlschlägt (postStop).
{ pkgs, ... }:
let
  mc = pkgs.callPackage ./mc-scripts.nix { };
  serverDir = "/srv/minecraft/${mc.serverName}";
  passwordFile = "/var/lib/minecraft-backup/restic-password";
in
{
  services.restic.backups.minecraft = {
    repository = "/var/backup/minecraft";
    inherit passwordFile;
    initialize = true;

    paths = [ serverDir ];
    exclude = [
      "${serverDir}/cache"
      "${serverDir}/libraries"
      "${serverDir}/versions"
      "${serverDir}/logs"
      "${serverDir}/plugins/.paper-remapped"
    ];

    timerConfig = {
      OnCalendar = "00/6:00"; # 00:00, 06:00, 12:00, 18:00
      Persistent = true;
    };

    pruneOpts = [ "--keep-within 7d" ];

    backupPrepareCommand = ''
      #!${pkgs.runtimeShell}
      set -eu
      # Passwort für das restic-Repository beim allerersten Lauf erzeugen (bleibt nur auf der VM).
      if [ ! -s ${passwordFile} ]; then
        mkdir -p "$(dirname ${passwordFile})"
        (umask 077; ${pkgs.openssl}/bin/openssl rand -base64 32 > ${passwordFile})
      fi

      if ${pkgs.tmux}/bin/tmux -S ${mc.socket} has-session 2>/dev/null; then
        ${mc.mc-cmd}/bin/mc-cmd save-off
        ${mc.mc-cmd-wait}/bin/mc-cmd-wait "Saved the game" 300 save-all flush
      else
        echo "Server läuft nicht, sichere ohne save-off."
      fi
    '';

    backupCleanupCommand = ''
      #!${pkgs.runtimeShell}
      if ${pkgs.tmux}/bin/tmux -S ${mc.socket} has-session 2>/dev/null; then
        ${mc.mc-cmd}/bin/mc-cmd save-on
      fi
    '';
  };
}
