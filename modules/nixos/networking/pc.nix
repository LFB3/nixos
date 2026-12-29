{ config, pkgs, ... }:
{
  imports = [ ./wireguard-client.nix ./wireguard-server-route.nix ];

  # PC hängt am Ethernet -> klassisches DHCP
  networking.useDHCP = true;
}