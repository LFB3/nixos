# WireGuard zur FRITZ!Box (Laptop und PC), gesamter Traffic läuft durch den Tunnel.
# Kein Autostart, weil der Tunnel nur außerhalb des Heimnetzes sinnvoll ist:
#   sudo systemctl start wg-quick-fritzbox   (bzw. stop)
{ config, ... }:
{
  age.secrets.wireguard.file = ../../../secrets + "/wireguard-${config.networking.hostName}.age";

  networking.wg-quick.interfaces.fritzbox = {
    configFile = config.age.secrets.wireguard.path;
    autostart = false;
  };

  # Sonst verwirft der rpfilter der Firewall Antworten aus dem Volltunnel
  networking.firewall.checkReversePath = "loose";
}
