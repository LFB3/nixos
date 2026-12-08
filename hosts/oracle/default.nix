{ pkgs, modulesPath, inputs, ... }:
{
  imports = [
    inputs.disko.nixosModules.disko
    (modulesPath + "/profiles/qemu-guest.nix")
    ./disk.nix
    ../../modules/nixos/server/default.nix
  ];

  networking.hostName = "oracle";

  # UEFI-Boot (ARM-Shapes von Oracle booten immer per UEFI)
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false;

  # Oracle-VMs: Paravirtualisierte Platte (virtio_scsi) bzw. NVMe
  boot.initrd.availableKernelModules = [ "virtio_pci" "virtio_scsi" "virtio_blk" "nvme" "xhci_pci" "usbhid" ];

  # Serielle Konsole -> "Console connection" im Oracle-Dashboard funktioniert
  boot.kernelParams = [ "console=ttyAMA0,115200" "console=tty1" ];

  # Version der Erstinstallation (danach nicht mehr ändern)
  system.stateVersion = "26.05";
}
