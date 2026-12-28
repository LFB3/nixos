# Nextcloud All-in-One (Docker). Der Mastercontainer startet und verwaltet die übrigen Container selbst.
# Erreichbar über den Cloudflare Tunnel (cloudflared.nix), kein offener Port.
# Cloudflare-Dashboard: Public Hostname nextcloud.lucafb.net -> HTTP -> localhost:11000
# AIO-Oberfläche nur per SSH-Tunnel: ssh -L 8080:localhost:8080 oracle -> https://localhost:8080
# Borg-Backups: /var/backup/nextcloud/borg (in der AIO-Oberfläche als /var/backup/nextcloud angeben)
{ ... }:
{
  virtualisation.docker.enable = true;

  virtualisation.oci-containers = {
    backend = "docker";
    containers.nextcloud-aio-mastercontainer = { # Name ist von AIO fest vorgegeben
      image = "ghcr.io/nextcloud-releases/all-in-one:latest";
      ports = [ "127.0.0.1:8080:8080" ];
      volumes = [
        "nextcloud_aio_mastercontainer:/mnt/docker-aio-config"
        "/var/run/docker.sock:/var/run/docker.sock:ro"
      ];
      environment = {
        APACHE_PORT = "11000";
        APACHE_IP_BINDING = "127.0.0.1";
        SKIP_DOMAIN_VALIDATION = "true"; # hinter Cloudflare Tunnel schlägt die Prüfung fehl
      };
      extraOptions = [ "--init" ];
    };
  };
}
