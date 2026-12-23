# Cloudflare Tunnel (remote-managed): macht Dienste der VM per HTTPS erreichbar, ohne offenen Port.
# Ingress (Hostname -> http://localhost:<Port>) wird im Cloudflare-Dashboard unter
# Zero Trust -> Networks -> Tunnels -> <Tunnel> -> Public Hostname konfiguriert.
# Token-Secret: secrets/cloudflared-token.age mit dem Inhalt  TUNNEL_TOKEN=eyJ...
{ config, pkgs, inputs, ... }:
{
  imports = [ inputs.agenix.nixosModules.default ];

  # Entschlüsselung mit dem SSH-Host-Key der VM (Standard-Identity von agenix).
  age.secrets.cloudflared-token.file = ../../../secrets/cloudflared-token.age;

  systemd.services.cloudflared-tunnel = {
    description = "Cloudflare Tunnel";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --no-autoupdate run";
      EnvironmentFile = config.age.secrets.cloudflared-token.path;
      Restart = "on-failure";
      RestartSec = 5;
      DynamicUser = true;
    };
  };
}
