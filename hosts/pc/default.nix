{ config, pkgs, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/networking/pc.nix
    ../../modules/nixos/nvidia.nix
    ../../modules/nixos/secureboot.nix
    ../../modules/nixos/gaming/star-citizen.nix   # NEU
  ];

  networking.hostName = "pc";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  system.stateVersion = "26.05";
}