# Vaultwarden (Bitwarden-kompatibler Passwortserver). Daten in /var/lib/vaultwarden.
# Erreichbar über den Cloudflare Tunnel (cloudflared.nix), kein offener Port.
# Cloudflare-Dashboard: Public Hostname vw.lucafb.de -> HTTP -> localhost:8222
# Backup: täglich 04:00 nach /var/lib/vaultwarden-backup (liegt auf derselben VM!)
{ ... }:
{
  services.vaultwarden = {
    enable = true;
    backupDir = "/var/lib/vaultwarden-backup";
    config = {
      DOMAIN = "https://vw.lucafb.de";
      ROCKET_ADDRESS = "127.0.0.1"; # nur über den Cloudflare Tunnel erreichbar
      ROCKET_PORT = 8222;
      IP_HEADER = "CF-Connecting-IP"; # echte Client-IP für das Login-Rate-Limit
      SIGNUPS_ALLOWED = false; # nur die vorhandenen Konten
      INVITATIONS_ALLOWED = false;
    };
  };

  systemd.timers.backup-vaultwarden.timerConfig.OnCalendar = "04:00";
}
