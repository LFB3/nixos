{ config, pkgs, inputs, ... }:
let
  proton-ge = inputs.nix-gaming.packages.${pkgs.system}.proton-ge;
in {
  # MangoHud ist ein Home-Manager-Modul
  programs.mangohud.enable = true;

  # Optional: Overlay in ALLEN Anwendungen aktivieren (sonst per
  # `mangohud %command%` pro Spiel). Kommentiere aus, wenn du es willst:
  # programs.mangohud.enableSessionWide = true;

  # Optional: eigene MangoHud-Einstellungen (Standardwerte überschreiben)
  # programs.mangohud.settings = {
  #   fps_limit = 144;
  #   show_fps = 1;
  # };

  # Proton-GE in Steam als Kompatibilitäts-Tool sichtbar machen
  home.file.".steam/root/compatibilitytools.d/GE-Proton".source = proton-ge;
}