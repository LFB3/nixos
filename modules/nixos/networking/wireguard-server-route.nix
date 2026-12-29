# Schmaler WireGuard-Tunnel, der immer läuft und nur den Server (oracle) erreicht, z.B. für Syncthing.
# Nötig, weil hier ebenfalls 192.168.178.0/24 verwendet wird wie hinter der VPN-FRITZ!Box.
# Die Config wird aus demselben Secret wie der Volltunnel erzeugt, deshalb läuft immer nur einer:
# Startet wg-quick-fritzbox, stoppt dieser hier (und umgekehrt).
{ config, pkgs, ... }:
let
  server = "192.168.178.204";
  conf = "/run/wg-server/wgserver.conf";
in
{
  networking.wg-quick.interfaces.wgserver.configFile = conf;

  systemd.services.wg-quick-wgserver = {
    conflicts = [ "wg-quick-fritzbox.service" ];
    # /32 statt /24 und nur der Server, damit das lokale Netz unberührt bleibt; kein DNS
    preStart = ''
      umask 077
      mkdir -p /run/wg-server
      ${pkgs.gawk}/bin/awk '
        /^[[:space:]]*(DNS|PersistentKeepalive)[[:space:]]*=/ { next }
        /^[[:space:]]*Address[[:space:]]*=/ {
          match($0, /([0-9]+\.){3}[0-9]+/); print "Address = " substr($0, RSTART, RLENGTH) "/32"; next
        }
        /^[[:space:]]*AllowedIPs[[:space:]]*=/ { print "AllowedIPs = ${server}/32"; print "PersistentKeepalive = 25"; next }
        { print }
      ' ${config.age.secrets.wireguard.path} > ${conf}
    '';
    serviceConfig = {
      Restart = "on-failure"; # beim Boot ist DNS für den Endpoint evtl. noch nicht bereit
      RestartSec = 30;
    };
  };

  # Volltunnel: Server-Route vor das gleichnamige LAN setzen, danach wieder den schmalen Tunnel starten
  systemd.services.wg-quick-fritzbox.serviceConfig = {
    ExecStartPost = "${pkgs.iproute2}/bin/ip route replace ${server}/32 dev fritzbox";
    ExecStopPost = "${pkgs.systemd}/bin/systemctl start --no-block wg-quick-wgserver.service";
  };

  # Die VPN-FRITZ!Box bekommt wechselnde IPs, WireGuard löst den Endpoint aber nur beim Start auf
  systemd.services.wgserver-reresolve = {
    description = "WireGuard-Endpoint neu auflösen";
    path = [ pkgs.wireguard-tools pkgs.gawk ];
    serviceConfig.Type = "oneshot";
    script = ''
      [ -e /sys/class/net/wgserver ] || exit 0
      peer=$(awk '$1 == "PublicKey" { print $3 }' ${conf})
      endpoint=$(awk '$1 == "Endpoint" { print $3 }' ${conf})
      wg set wgserver peer "$peer" endpoint "$endpoint"
    '';
  };
  systemd.timers.wgserver-reresolve = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitActiveSec = "5min";
    };
  };
}
