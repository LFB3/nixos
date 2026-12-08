# Kleine Helfer, um mit der laufenden Server-Konsole (tmux) zu sprechen.
# Wird von minecraft.nix (für die Shell) und backup.nix (für Backups) benutzt.
{
  writeShellApplication,
  tmux,
  coreutils,
  gnugrep,
  symlinkJoin,
}:
let
  serverName = "lifesteal";
  socket = "/run/minecraft/${serverName}.sock";
  log = "/srv/minecraft/${serverName}/logs/latest.log";

  # mc-cmd <befehl …>: schickt einen Konsolenbefehl an den Server.
  mc-cmd = writeShellApplication {
    name = "mc-cmd";
    runtimeInputs = [ tmux ];
    text = ''
      if [ $# -eq 0 ]; then
        echo "Benutzung: mc-cmd <Befehl>   z. B.: mc-cmd whitelist add Steve" >&2
        exit 2
      fi
      if ! tmux -S ${socket} has-session 2>/dev/null; then
        echo "Server läuft nicht (kein tmux-Socket unter ${socket})." >&2
        exit 1
      fi
      tmux -S ${socket} send-keys C-u "$*" Enter
    '';
  };

  # mc-console: öffnet die Live-Konsole. Verlassen mit Strg+b, danach d (NICHT Strg+c, das stoppt den Server).
  mc-console = writeShellApplication {
    name = "mc-console";
    runtimeInputs = [ tmux ];
    text = ''
      echo "Konsole verlassen: Strg+b, dann d. (Strg+c würde den Server stoppen!)"
      sleep 2
      exec tmux -S ${socket} attach
    '';
  };

  # mc-cmd-wait <muster> <timeout-sekunden> <befehl …>:
  # schickt einen Befehl und wartet, bis <muster> neu im Log auftaucht.
  mc-cmd-wait = writeShellApplication {
    name = "mc-cmd-wait";
    runtimeInputs = [
      coreutils
      gnugrep
      mc-cmd
    ];
    text = ''
      pattern="$1"; timeout="$2"; shift 2
      offset=$(stat -c %s ${log} 2>/dev/null || echo 0)
      mc-cmd "$@"
      for _ in $(seq 1 "$timeout"); do
        if tail -c +"$((offset + 1))" ${log} 2>/dev/null | grep -q -- "$pattern"; then
          exit 0
        fi
        sleep 1
      done
      echo "Timeout: '$pattern' nach $timeout s nicht im Log gefunden." >&2
      exit 1
    '';
  };

  # mc-wait-ready: wartet, bis der gerade gestartete Server "Done (" geloggt hat.
  mc-wait-ready = writeShellApplication {
    name = "mc-wait-ready";
    runtimeInputs = [
      coreutils
      gnugrep
    ];
    text = ''
      start=$(date +%s)
      for _ in $(seq 1 600); do
        if [ -f ${log} ] \
          && [ "$(stat -c %Y ${log})" -ge "$start" ] \
          && grep -q 'Done (' ${log}; then
          exit 0
        fi
        sleep 1
      done
      echo "Server ist nach 10 Minuten nicht fertig gestartet." >&2
      exit 1
    '';
  };
in
{
  inherit
    serverName
    socket
    mc-cmd
    mc-console
    mc-cmd-wait
    mc-wait-ready
    ;
  all = symlinkJoin {
    name = "mc-scripts";
    paths = [
      mc-cmd
      mc-console
      mc-cmd-wait
      mc-wait-ready
    ];
  };
}
