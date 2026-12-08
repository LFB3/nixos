{ config, lib, pkgs, ... }:
let
  mopidyEnv = pkgs.buildEnv {
    name = "mopidy-with-extensions-${pkgs.mopidy.version}";
    ignoreCollisions = true;
    paths = lib.closePropagation [
      pkgs.mopidyPackages.mopidy-mpd
      pkgs.mopidyPackages.mopidy-subidy
    ];
    pathsToLink = [ "/${pkgs.mopidyPackages.python.sitePackages}" ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      makeWrapper ${lib.getExe pkgs.mopidy} $out/bin/mopidy \
        --prefix PYTHONPATH : $out/${pkgs.mopidyPackages.python.sitePackages}
    '';
  };

  # Subidy-Zugangsdaten kommen aus dem agenix-Secret secrets/mopidy-subidy.age
  # (System-Modul modules/nixos/agenix.nix, entschlüsselt nach /run/agenix/mopidy-subidy).
  # Klartext-Inhalt:
  #   [subidy]
  #   enabled = true
  #   url = https://<navidrome-hostname>
  #   username = <navidrome-user>
  #   password = <navidrome-passwort>
  secretsFile = "/run/agenix/mopidy-subidy";

  mopidyConf = (pkgs.formats.ini { }).generate "mopidy.conf" {
    mpd = {
      enabled = true;
      hostname = "127.0.0.1";
      port = 6600;
    };
    audio.output = "pulsesink"; # läuft über pipewire-pulse
    file.enabled = false;
  };
in
{
  home.packages = [
    mopidyEnv
    pkgs.mpc
    pkgs.rmpc
    pkgs.ncmpcpp
  ];

  systemd.user.services.mopidy = {
    Unit = {
      Description = "Mopidy music server (MPD frontend, Subsonic/Navidrome backend)";
      After = [ "network-online.target" "pipewire.service" ];
      ConditionPathExists = secretsFile;
    };
    Service = {
      ExecStart = "${mopidyEnv}/bin/mopidy --config ${mopidyConf}:${secretsFile}";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
