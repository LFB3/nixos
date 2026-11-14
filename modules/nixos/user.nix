{ config, pkgs, ... }:
{
  users.users.luca = {
    isNormalUser = true;
    description = "Luca";
    extraGroups = [ "wheel" "networkmanager" "audio" "video" "input" ];
    shell = pkgs.zsh;

    hashedPasswordFile = config.age.secrets.user-password.path;
  };

  security.sudo.enable = true;
}