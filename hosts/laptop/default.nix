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

  # Version der Erstinstallation (danach nicht mehr ändern)
  system.stateVersion = "26.05";
}