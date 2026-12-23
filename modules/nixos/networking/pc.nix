{ config, pkgs, ... }:
{
  imports = [ ./wireguard-client.nix ];

  # PC hängt am Ethernet -> klassisches DHCP
  networking.useDHCP = true;
}