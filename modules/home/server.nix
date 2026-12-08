# Minimale home-manager-Config für headless Server.
{ ... }:
{
  imports = [ ./git.nix ];

  programs.zsh.enable = true;

  home.username = "luca";
  home.homeDirectory = "/home/luca";
  home.stateVersion = "26.05";
}
