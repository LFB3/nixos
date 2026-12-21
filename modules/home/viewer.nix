{ pkgs, ... }:
let
  # `view` und `play` im Terminal; beide lösen sich vom Terminal (Hintergrund).
  # Liegen im User-Profil und überdecken damit vims `view`.
  view = pkgs.writeShellScriptBin "view" ''
    setsid -f ${pkgs.nomacs}/bin/nomacs "$@" >/dev/null 2>&1
  '';
  play = pkgs.writeShellScriptBin "play" ''
    if [ $# -eq 0 ]; then
      set -- --player-operation-mode=pseudo-gui
    fi
    setsid -f ${pkgs.mpv}/bin/mpv "$@" >/dev/null 2>&1
  '';
in
{
  home.packages = [
    view
    play
    # Desktop-Einträge, damit sie in Vicinae auftauchen
    (pkgs.makeDesktopItem {
      name = "view";
      desktopName = "View";
      comment = "Bildbetrachter (nomacs)";
      exec = "${view}/bin/view";
      icon = "nomacs";
      categories = [ "Graphics" "Viewer" ];
    })
    (pkgs.makeDesktopItem {
      name = "play";
      desktopName = "Play";
      comment = "Videoplayer (mpv)";
      exec = "${play}/bin/play";
      icon = "mpv";
      categories = [ "AudioVideo" "Player" ];
    })
  ];
}
