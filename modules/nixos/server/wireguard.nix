# WireGuard von der VM ins Heimnetz (FRITZ!Box). Läuft dauerhaft; nur 192.168.178.0/24 geht durch
# den Tunnel, alles andere (inkl. SSH über die öffentliche IP) bleibt unverändert.
{ config, pkgs, ... }:
let
  conf = config.age.secrets.wireguard.path;
in
{
  age.secrets.wireguard.file = ../../../secrets/wireguard-oracle.age;

  networking.wg-quick.interfaces.fritzbox.configFile = conf;

  # Beim Boot ist DNS für den Endpoint evtl. noch nicht bereit
  systemd.services.wg-quick-fritzbox.serviceConfig = {
    Restart = "on-failure";
    RestartSec = 30;
  };

  # WireGuard löst den Endpoint nur beim Start auf. Die FRITZ!Box bekommt aber wechselnde IPs.
  systemd.services.wireguard-reresolve = {
    description = "WireGuard-Endpoint neu auflösen";
    path = [ pkgs.wireguard-tools pkgs.gawk ];
    serviceConfig.Type = "oneshot";
    script = ''
      peer=$(awk '$1 == "PublicKey" { print $3 }' ${conf})
      endpoint=$(awk '$1 == "Endpoint" { print $3 }' ${conf})
      wg set fritzbox peer "$peer" endpoint "$endpoint"
    '';
  };
  systemd.timers.wireguard-reresolve = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitActiveSec = "5min";
    };
  };
}
