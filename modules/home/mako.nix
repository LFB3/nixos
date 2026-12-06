{ pkgs, osConfig, ... }:
let
  isPc = osConfig.networking.hostName == "pc";
  sounds = "${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo";
  play = "${pkgs.pipewire}/bin/pw-play";
in
{
  services.mako = {
    enable = true;
    # Farben/Schrift kommen von stylix
    settings = {
      # PC: zweiter Bildschirm (Samsung) oben links
      # Laptop: kein "output" -> fokussierter (einziger) Bildschirm, oben rechts
      anchor = if isPc then "top-left" else "top-right";
      margin = "10";
      padding = "10";
      border-radius = 8;
      default-timeout = 6000;   # ms, 0 = bleibt bis zum Wegklicken
      max-visible = 5;
      layer = "overlay";        # auch über Vollbild-Fenstern sichtbar

      # Ton bei jeder neuen Benachrichtigung (pw-play = PipeWire)
      on-notify = "exec ${play} ${sounds}/message-new-instant.oga";
      "urgency=critical".on-notify = "exec ${play} ${sounds}/dialog-warning.oga";
    } // (if isPc then { output = "DP-2"; } else { });
  };

  # stellt `notify-send` bereit (zum Testen und für Skripte)
  home.packages = [ pkgs.libnotify ];
}
