{ config, pkgs, ... }:
let
  # Socket des SSH-Agents der Bitwarden-Desktop-App
  # (SSH_AUTH_SOCK für ssh-add & Co. wird in hypr/hyprland.lua gesetzt)
  agentSocket = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
in
{
  home.packages = [ pkgs.bitwarden-desktop ];

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    matchBlocks = {
      # Oracle-Cloud-Instanz: `ssh oracle`
      oracle = {
        hostname = "92.5.56.79";
        user = "luca";
      };

      "*".identityAgent = agentSocket;
    };
  };
}
