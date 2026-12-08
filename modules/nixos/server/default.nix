# Gemeinsame Basis für headless Server (kein Desktop, kein Gaming, kein Stylix).
{ pkgs, ... }:
let
  sshKeys = import ./ssh-keys.nix;
in
{
  imports = [
    ../locale.nix
    ../zsh.nix
    ../nix.nix
    ../unfree.nix
  ];

  # Login nur per SSH-Key, kein Passwort (der agenix-Key liegt nicht auf dem Server)
  users.users.luca = {
    isNormalUser = true;
    description = "Luca";
    extraGroups = [ "wheel" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = sshKeys;
  };
  security.sudo.wheelNeedsPassword = false;

  # Root-Login per Key (nötig für nixos-anywhere / Notfälle)
  users.users.root.openssh.authorizedKeys.keys = sshKeys;

  assertions = [{
    assertion = sshKeys != [ ];
    message = "modules/nixos/server/ssh-keys.nix: mindestens einen SSH-Public-Key eintragen, sonst sperrst du dich aus!";
  }];

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  networking.useDHCP = true;
  # Firewall: SSH, Minecraft, Navidrome (weitere Ports im Oracle-Dashboard UND hier freigeben)
  networking.firewall.allowedTCPPorts = [ 22 25565 19132 4533 ];
  networking.firewall.allowedUDPPorts = [ 19132 ];

  zramSwap.enable = true;

  # kitty.terminfo: sonst zeichnet zsh bei SSH aus kitty heraus falsch (doppelte Eingabe)
  environment.systemPackages = with pkgs; [ git vim htop curl kitty.terminfo ];

  nix.settings.trusted-users = [ "root" "@wheel" ];
  nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 14d"; };
}
