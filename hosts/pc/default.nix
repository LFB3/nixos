{ config, pkgs, inputs, ... }:
let
  tobii-linux = pkgs.callPackage ../../pkgs/tobii-linux.nix { };
in
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/networking/pc.nix
    ../../modules/nixos/nvidia.nix
    ../../modules/nixos/secureboot.nix
    ./windows-mount.nix
    ../../modules/nixos/gaming/star-citizen.nix   # NEU
  ];

  # Tobii Eye Tracker 5 (https://github.com/Tropaion/Tobii_Linux)
  environment.systemPackages = [
    pkgs.unityhub
    tobii-linux
  ];
  services.udev.packages = [ tobii-linux ];
  hardware.uinput.enable = true;  # virtueller Joystick fuer Head-Tracking

  networking.hostName = "pc";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  system.stateVersion = "26.05";
}