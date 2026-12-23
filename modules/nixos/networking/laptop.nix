{ config, pkgs, ... }:
{
  networking.networkmanager.enable = true;
  networking.wireless.iwd.enable = true;
  networking.networkmanager.wifi.backend = "iwd";

  # WireGuard zur FRITZ!Box. Kein Autostart, weil der Tunnel nur unterwegs sinnvoll ist:
  #   sudo systemctl start wg-quick-fritzbox   (bzw. stop)
  age.secrets.wireguard-laptop.file = ../../../secrets/wireguard-laptop.age;
  networking.wg-quick.interfaces.fritzbox = {
    configFile = config.age.secrets.wireguard-laptop.path;
    autostart = false;
  };
  # Sonst verwirft der rpfilter der Firewall Antworten aus dem Volltunnel
  networking.firewall.checkReversePath = "loose";

  # WLAN-Tray-Applet
  environment.systemPackages = [ pkgs.networkmanagerapplet ];
}