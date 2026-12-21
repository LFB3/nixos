{ config, pkgs, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/networking/laptop.nix
    ../../modules/nixos/secureboot.nix
    ../../modules/nixos/fpga.nix
  ];

  networking.hostName = "laptop";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Verschlüsselte Swap-Partition in der initrd entsperren (sonst 90 s Timeout beim Boot)
  boot.initrd.luks.devices."luks-4cd019d2-c842-4f1a-afe7-84e84756828a".device =
    "/dev/disk/by-uuid/4cd019d2-c842-4f1a-afe7-84e84756828a";

  # Version der Erstinstallation (danach nicht mehr ändern)
  system.stateVersion = "26.05";
}