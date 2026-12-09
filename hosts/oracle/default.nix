{ pkgs, modulesPath, inputs, ... }:
{
  imports = [
    inputs.disko.nixosModules.disko
    (modulesPath + "/profiles/qemu-guest.nix")
    ./disk.nix
    ../../modules/nixos/server/default.nix
    inputs.nix-minecraft.nixosModules.minecraft-servers
    ../../modules/nixos/server/minecraft/minecraft.nix
    ../../modules/nixos/server/minecraft/backup.nix
    ../../modules/nixos/server/navidrome.nix
    ../../modules/nixos/server/music-sync
    ../../modules/nixos/server/cloudflared.nix
    ../../modules/nixos/server/deploy-webhook.nix
  ];

  networking.hostName = "oracle";

  nixpkgs.overlays = [ inputs.nix-minecraft.overlay ];

  # UEFI-Boot (ARM-Shapes von Oracle booten immer per UEFI)
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false;

  # Oracle-VMs: Paravirtualisierte Platte (virtio_scsi) bzw. NVMe
  boot.initrd.availableKernelModules = [ "virtio_pci" "virtio_scsi" "virtio_blk" "nvme" "xhci_pci" "usbhid" ];

  # Serielle Konsole -> "Console connection" im Oracle-Dashboard funktioniert
  boot.kernelParams = [ "console=ttyAMA0,115200" "console=tty1" ];

  # Config aus GitHub holen und anwenden; ausgelöst per Push-Webhook (modules/nixos/server/deploy-webhook.nix), Timer nur Backup (täglich).
  # Die lokale Kopie in /etc/nixos wird dafür nicht gebraucht.
  system.autoUpgrade = {
    enable = true;
    flake = "github:LFB3/nixos#oracle";
    randomizedDelaySec = "30s";
    allowReboot = false;
    # --refresh: GitHub nicht aus dem Nix-Cache (1 h) lesen, sondern immer neu abfragen.
    # Kein --update-input: es gilt exakt die flake.lock aus dem Repo.
    flags = [ "--refresh" ];
  };

  # Version der Erstinstallation (danach nicht mehr ändern)
  system.stateVersion = "26.05";
}
