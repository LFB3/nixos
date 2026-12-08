# Navidrome (Subsonic-kompatibler Musikserver). Mopidy auf dem PC greift per Subsonic-API darauf zu.
# Firewall-Port 4533 steht in modules/nixos/server/default.nix (zusätzlich im Oracle-Dashboard freigeben).
{ ... }:
{
  services.navidrome = {
    enable = true;
    openFirewall = false;
    settings = {
      Address = "0.0.0.0";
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
