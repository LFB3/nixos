# Lifesteal (Paper 26.3 + LifeStealZ): Herzen-Überlebensspiel, nur für Spieler auf der Whitelist.
# Nur lokal erreichbar (127.0.0.1:25567), Identität kommt vom Proxy. Frische Welt, 6 GB Heap, Obergrenze 30.
# Die Plugin-Konfiguration stammt aus der früheren Umsetzung (Commit 7c0d2b9).
# Die Whitelist selbst pflegt das Admin-Panel (Ticket 14); bis dahin per Konsole: `whitelist add <Name>`.
# Bedrock-Spieler brauchen Floodgate auf diesem Backend, das kommt mit Ticket 05.
{ config, pkgs, ... }:
let
  yaml = pkgs.formats.yaml { };
  secretFile = "/run/agenix/mc-forwarding-secret";
  name = "lifesteal";
  sock = config.services.minecraft-servers.managementSystem.tmux.socketPath name;
  dataDir = "${config.services.minecraft-servers.dataDir}/${name}";

  # Durchmesser der sichtbaren Worldborder um 0/0 (früher zuletzt 8000).
  borderSize = 8000;

  # https://modrinth.com/plugin/lifestealz (2.21.1, Paper bis 26.3). Von Hand anheben (Ticket 19).
  lifestealz = pkgs.fetchurl {
    url = "https://cdn.modrinth.com/data/l8Uv7FzS/versions/DqixaESV/lifestealz-2.21.1.jar";
    sha512 = "89c5986faf16b1fe4a5fb85c20c5af4533d86974fed6762a369502627c0070129735e1a286e11ec59bd73b6651bae9a4fc6ba1cb559fe6c63c7ce6af219d41c8";
  };
in
{
  services.minecraft-servers.servers.${name} = {
    enable = true;
    # Paper 26.3 bringt JDK 25 mit. LifeStealZ 2.21.1 läuft nur bis 26.3.
    package = pkgs.paperServers.paper-26_3;

    jvmOpts = import ./jvm-flags.nix "6G";

    serverProperties = {
      server-ip = "127.0.0.1";
      server-port = 25567;
      # Die Anmeldung prüft der Proxy; Paper vertraut nur dem Forwarding mit Secret.
      online-mode = false;
      max-players = 30;
      motd = "Lifesteal";

      gamemode = "survival";
      difficulty = "hard";
      hardcore = false;
      pvp = true;

      # Nur Whitelist-Spieler. enforce-whitelist wirft auch schon verbundene Spieler hinaus,
      # wenn sie von der Liste fallen.
      white-list = true;
      enforce-whitelist = true;

      # Harte Grenze: Radius 10.000 Blöcke. Die sichtbare Worldborder setzt der Dienst unten.
      max-world-size = 10000;

      # RCON kommt mit den Admin-Tickets.
      enable-rcon = false;
    };

    symlinks."plugins/LifeStealZ.jar" = lifestealz;

    files = {
      "config/paper-global.yml" = yaml.generate "paper-global.yml" {
        proxies.velocity = {
          enabled = true;
          online-mode = true;
          # Platzhalter, wird beim Start aus agenix eingesetzt (extraStartPre).
          secret = "@FORWARDING_SECRET@";
        };
      };
      # Meldung für Spieler, die nicht auf der Whitelist stehen. Der Proxy zeigt sie ihnen
      # und lässt sie in der Lobby.
      "spigot.yml" = yaml.generate "spigot.yml" {
        messages.whitelist = "Du stehst nicht auf der Whitelist von Lifesteal. Du bleibst in der Lobby. Bitte den Betreiber, dich einzutragen.";
      };
      # Plugin-Konfiguration wird bei jedem Start frisch aus dem Repo kopiert (beschreibbar).
      # Änderungen im Spiel gehen beim Neustart verloren: immer hier im Repo ändern.
      "plugins/LifeStealZ/config.yml" = ./plugins/LifeStealZ/config.yml;
      "plugins/LifeStealZ/items.yml" = ./plugins/LifeStealZ/items.yml;
    };

    extraStartPre = ''
      secret=$(< ${secretFile})
      sed -i "s|@FORWARDING_SECRET@|$secret|" config/paper-global.yml
    '';
  };

  # Sichtbare Worldborder: läuft nach jedem Serverstart, der Befehl ist idempotent.
  # Ohne RCON schickt der Dienst die Befehle in die tmux-Konsole des Servers.
  systemd.services.minecraft-lifesteal-worldborder = {
    description = "Worldborder von Lifesteal setzen";
    after = [ "minecraft-server-${name}.service" ];
    bindsTo = [ "minecraft-server-${name}.service" ];
    wantedBy = [ "minecraft-server-${name}.service" ];
    path = [
      pkgs.tmux
      pkgs.gnugrep
    ];
    serviceConfig = {
      Type = "oneshot";
      User = "minecraft";
      Group = "minecraft";
      TimeoutStartSec = "11min";
    };
    script = ''
      # Das alte latest.log wird beim Start ersetzt; kurz warten, damit wir nicht dessen "Done" lesen.
      sleep 10
      until grep -q 'Done (' ${dataDir}/logs/latest.log 2>/dev/null; do sleep 2; done
      tmux -S ${sock} send-keys 'worldborder center 0 0' Enter
      tmux -S ${sock} send-keys 'worldborder set ${toString borderSize}' Enter
    '';
  };
}
