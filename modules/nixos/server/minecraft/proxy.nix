# Der Proxy (Velocity): einziger öffentlicher Zugang des Netzwerks (Java auf 25565/TCP).
# Backends hängen nur lokal dahinter. Spieleridentität per modernem Forwarding mit Secret.
{ pkgs, ... }:
let
  toml = pkgs.formats.toml { };

  # Velocity 4.x verlangt Java 25. Das Standard-JRE im Paket ist 21, deshalb überschrieben.
  velocity = pkgs.velocityServers.velocity.override { jre_headless = pkgs.jdk25_headless; };

  # /hub und /lobby. https://modrinth.com/plugin/velocity-hub-command (1.12-SNAPSHOT, MIT)
  hubPlugin = pkgs.fetchurl {
    url = "https://cdn.modrinth.com/data/X4gKexGh/versions/vPTTWQ2P/velocity-hub-1.12-SNAPSHOT.jar";
    sha512 = "badaeda56376addc9e5207f8365557bea02e65486d8873771cf5d007560b5486904326cb7166ffb933491eff715c6ec9490227188b7d8579bd0958f844220b0c";
  };

  velocityToml = toml.generate "velocity.toml" {
    config-version = "2.7";
    bind = "0.0.0.0:25565";
    motd = "<#09add3>Minecraft-Netzwerk von Luca";
    # Nur Anzeige: Velocity erzwingt keine Obergrenze. Erzwungen wird je Backend (Lobby 40).
    show-max-players = 50;
    online-mode = true;
    force-key-authentication = true;
    prevent-client-proxy-connections = false;
    player-info-forwarding-mode = "modern";
    forwarding-secret-file = "forwarding.secret";
    announce-forge = false;
    kick-existing-players = false;
    ping-passthrough = "DISABLED";

    # Backends. Bedwars trägt Ticket 07 selbst ein. Wechsel aus der Lobby: `/server lifesteal`.
    servers = {
      lobby = "127.0.0.1:25566";
      lifesteal = "127.0.0.1:25567";
      try = [ "lobby" ];
    };
    forced-hosts = { };

    advanced = {
      compression-threshold = 256;
      compression-level = -1;
      # Verbindungsdrosselung: pro IP höchstens ein Login alle 3 Sekunden.
      login-ratelimit = 3000;
      connection-timeout = 5000;
      read-timeout = 30000;
      # Ticket 21 macht daraus einen Schalter für TCPShield.
      haproxy-protocol = false;
      tcp-fast-open = false;
      bungee-plugin-message-channel = true;
      show-ping-requests = false;
      failover-on-unexpected-server-disconnect = true;
      announce-proxy-commands = true;
      log-command-executions = false;
      log-player-connections = true;
    };

    query = {
      enabled = false;
      port = 25565;
      map = "Velocity";
      show-plugins = false;
    };
  };

  hubConfig = pkgs.writeText "config.json" (builtins.toJSON {
    hubServerName = "lobby";
    useLobbyAlias = true;
    transferMessage = "Du wirst zur Lobby geschickt.";
    alreadyConnectedMessage = "Du bist bereits in der Lobby.";
    serverNotAvailableMessage = "Die Lobby ist gerade nicht erreichbar.";
    playerOnlyMessage = "Dieser Befehl geht nur für Spieler.";
  });
in
{
  services.minecraft-servers.servers.proxy = {
    enable = true;
    package = velocity;
    # Velocity beendet man mit `shutdown`, nicht mit `stop`.
    stopCommand = "shutdown";

    jvmOpts = [
      "-Xms512M"
      "-Xmx512M"
      "-XX:+UseG1GC"
      "-XX:G1HeapRegionSize=4M"
      "-XX:+UnlockExperimentalVMOptions"
      "-XX:+ParallelRefProcEnabled"
      "-XX:+AlwaysPreTouch"
      "-XX:MaxInlineLevel=15"
    ];

    symlinks = {
      "plugins/velocity-hub.jar" = hubPlugin;
      # Secret aus agenix; nicht im Nix-Store.
      "forwarding.secret" = "/run/agenix/mc-forwarding-secret";
    };

    files = {
      "velocity.toml" = velocityToml;
      "plugins/velocity-hub/config.json" = hubConfig;
    };
  };

  # Nur der Proxy ist öffentlich (in der Oracle Security List ist 25565/TCP bereits offen).
  networking.firewall.allowedTCPPorts = [ 25565 ];
}
