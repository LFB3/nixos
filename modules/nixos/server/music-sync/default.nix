# music-sync: lädt die Diskografie der Künstler aus /srv/music-sync/artists.txt von YouTube Music
# (yt-dlp, beste Qualität, mit Retries), schreibt Tags und sortiert per beets nach /srv/music.
# Manuell starten: `music-sync` oder `systemctl start music-sync`. Läuft zusätzlich täglich per Timer.
{ pkgs, ... }:
let
  musicDir = "/srv/music";
  syncDir = "/srv/music-sync";

  python = pkgs.python3.withPackages (ps: [ ps.ytmusicapi ps.mutagen ]);

  # Zielstruktur: Albumartist/Album/01 - Titel.ext
  beetsConfig = (pkgs.formats.yaml { }).generate "beets-config.yaml" {
    directory = musicDir;
    library = "${syncDir}/beets/library.db";
    plugins = [ "fetchart" "embedart" ];
    import = {
      move = true;
      quiet = true;
      quiet_fallback = "asis"; # kein sicherer MusicBrainz-Treffer -> Tags von YouTube behalten
      duplicate_action = "skip";
      log = "${syncDir}/beets/import.log";
    };
    paths = {
      default = "$albumartist/$album%aunique{}/$track - $title";
      comp = "Various Artists/$album%aunique{}/$track - $title";
      singleton = "$artist/Singles/$title";
    };
    fetchart.auto = true;
    embedart.auto = true;
  };

  music-sync = pkgs.writeShellApplication {
    name = "music-sync";
    runtimeInputs = [ pkgs.yt-dlp pkgs.ffmpeg pkgs.deno pkgs.beets ]; # deno: JS-Runtime, die yt-dlp für YouTube braucht
    text = ''
      export MUSIC_SYNC_DIR=${syncDir}
      export BEETSDIR=${syncDir}/beets
      export BEETS_CONFIG=${beetsConfig}
      exec ${python}/bin/python ${./music-sync.py} "$@"
    '';
  };
in
{
  environment.systemPackages = [ music-sync ];

  systemd.tmpfiles.rules = [
    "d ${musicDir} 0755 luca users -"
    "d ${syncDir} 0755 luca users -"
  ];

  systemd.services.music-sync = {
    description = "Musik von YouTube Music laden und einsortieren";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      User = "luca";
      ExecStart = "${music-sync}/bin/music-sync";
      Nice = 10;
      TimeoutStartSec = "12h";
    };
  };

  systemd.timers.music-sync = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };
}
