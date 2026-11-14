{ config, pkgs, ... }:
{
  # PC hängt am Ethernet -> klassisches DHCP
  networking.useDHCP = true;
  systemd.network.enable = true;
}