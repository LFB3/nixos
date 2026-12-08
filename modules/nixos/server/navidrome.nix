# Navidrome (Subsonic-kompatibler Musikserver). Mopidy auf dem PC greift per Subsonic-API darauf zu.
# Erreichbar über cloudflared.nix (Tunnel -> localhost:4533), kein offener Port.
{ ... }:
{
  services.navidrome = {
    enable = true;
    openFirewall = false;
    settings = {
      Address = "127.0.0.1"; # nur über den Cloudflare Tunnel erreichbar
      Port = 4533;
      MusicFolder = "/srv/music";
      LogLevel = "info";
      ScanSchedule = "1h";
      SessionTimeout = "24h";
      PlaylistsPath = ".";
    };
  };

  # /srv/music gehört luca, damit man per scp/rsync Musik hochladen kann; navidrome liest nur.
  systemd.tmpfiles.rules = [ "d /srv/music 0755 luca users -" ];
}
