{ lib, pkgs, inputs, ... }:
{
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  # Lanzaboote replaces the systemd-boot module and signs the boot files itself
  boot.loader.systemd-boot.enable = lib.mkForce false;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

  # sbctl: create/enroll keys and check the signature status
  environment.systemPackages = [ pkgs.sbctl ];
}
