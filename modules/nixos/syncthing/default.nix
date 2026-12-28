# Syncthing zwischen pc, laptop, oracle und Handy; synchronisiert ~/Musik.
# Privat: keine globale Geräteerkennung, keine Relays, kein NAT-Traversal, kein öffentlicher Port.
# Verbindungen laufen nur über das Heimnetz bzw. den FRITZ!Box-WireGuard. Unterwegs also:
#   sudo systemctl start wg-quick-fritzbox
{ config, lib, ... }:
let
  host = config.networking.hostName;
  isServer = host == "oracle";

  # Handy: Geräte-ID aus der App eintragen (Menü -> "Geräte-ID anzeigen"). Leer = kein Handy.
  handyId = "I7GKJ6M-C64ZCW7-AD2SCUK-57YMDAJ-E22T7GJ-HDIGDPW-BRGXL4B-5U43EQH";

  # Schlüssel: secrets/syncthing-<host>.age, Zertifikate (öffentlich): ./<host>.cert
  devices = {
    pc = {
      id = "ATOZCEE-34GD6BK-5PDATIC-BE5Y5IB-IQKK4US-NQ3GGZW-WB3PXXK-3W57SAT";
      addresses = [ "tcp://pc.fritz.box:22000" "dynamic" ];
    };
    laptop = {
      id = "5QISUJC-WGJ7B3M-3OCT2XS-5V2EBA2-HIALIB4-HOGEBLU-7GT6WOI-NL65CQY";
      addresses = [ "tcp://laptop.fritz.box:22000" "dynamic" ];
    };
    oracle = {
      id = "DLVCAMF-6KWX3EL-HB4GNET-SA75VTI-NDSXBVB-OAUIQX2-GO6FABC-TN4QZQS";
      addresses = [ "tcp://192.168.178.204:22000" ]; # feste Adresse der VM im WireGuard
    };
  } // lib.optionalAttrs (handyId != "") {
    handy = { id = handyId; addresses = [ "dynamic" ]; };
  };
in
{
  age.secrets.syncthing-key = {
    file = ../../../secrets + "/syncthing-${host}.age";
    owner = "luca";
  };

  services.syncthing = {
    enable = true;
    user = "luca";
    group = "users";
    dataDir = "/home/luca";
    configDir = "/home/luca/.config/syncthing";
    cert = "${./. + "/${host}.cert"}";
    key = config.age.secrets.syncthing-key.path;

    # Auf dem Server teilen sich viele Dienste localhost -> GUI nur als Unix-Socket für luca:
    #   ssh -L 8384:/home/luca/.config/syncthing/gui.sock oracle   -> http://localhost:8384
    guiAddress = lib.mkIf isServer "/home/luca/.config/syncthing/gui.sock";

    # Zuhause: Sync und lokale Erkennung. Auf dem Server nur über den Tunnel (siehe unten).
    openDefaultPorts = !isServer;

    overrideDevices = true;
    overrideFolders = true;

    settings = {
      inherit devices;
      folders.Musik = {
        path = "/home/luca/Musik";
        devices = lib.attrNames devices;
        # Gelöschte/überschriebene Dateien 30 Tage auf dem Server aufheben
        versioning = lib.mkIf isServer {
          type = "trashcan";
          params.cleanoutDays = "30";
        };
      };
      options = {
        globalAnnounceEnabled = false;
        relaysEnabled = false;
        natEnabled = false;
        localAnnounceEnabled = !isServer;
        urAccepted = -1; # keine Nutzungsstatistik
        crashReportingEnabled = false;
      };
    };
  };

  networking.firewall.interfaces.fritzbox = lib.mkIf isServer {
    allowedTCPPorts = [ 22000 ];
    allowedUDPPorts = [ 22000 ];
  };
}
