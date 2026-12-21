{ config, pkgs, ... }:
{
  imports = [
    ./zsh.nix
    ./hyprland.nix
    ./waybar.nix
    ./firefox.nix
    ./vicinae.nix
    ./viewer.nix
    ./gaming.nix
    ./vesktop.nix
    ./stylix.nix
    ./xdg.nix
    ./git.nix
    ./ssh.nix
    ./kitty.nix
    ./mako.nix
    ./mopidy.nix
    ./yazi.nix
  ];

  home.username = "luca";
  home.homeDirectory = "/home/luca";
  home.stateVersion = "26.05";
}
