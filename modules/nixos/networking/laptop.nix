{ config, pkgs, ... }:
{
  imports = [ ./wireguard-client.nix ./wireguard-server-route.nix ];

  networking.networkmanager.enable = true;
  networking.wireless.iwd.enable = true;
  networking.networkmanager.wifi.backend = "iwd";

  # WLAN-Tray-Applet
  environment.systemPackages = [ pkgs.networkmanagerapplet ];
}