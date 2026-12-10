# Der Lifesteal-Server: Paper 26.3 + LifeStealZ + Geyser/Floodgate (Bedrock-Crossplay).
{ pkgs, ... }:
let
  mc = pkgs.callPackage ./mc-scripts.nix { };

  # Plugins, fest gepinnt (Version + Hash). Update-Anleitung: modules/nixos/server/minecraft/ANLEITUNG.md, Abschnitt "Updates".
  plugins = {
    # https://modrinth.com/plugin/lifestealz
    "LifeStealZ.jar" = pkgs.fetchurl {
      url = "https://cdn.modrinth.com/data/l8Uv7FzS/versions/DqixaESV/lifestealz-2.21.1.jar";
      sha512 = "89c5986faf16b1fe4a5fb85c20c5af4533d86974fed6762a369502627c0070129735e1a286e11ec59bd73b6651bae9a4fc6ba1cb559fe6c63c7ce6af219d41c8";
    };
    # https://modrinth.com/plugin/geyser (2.12.1-b1321)
    "Geyser-Spigot.jar" = pkgs.fetchurl {
      url = "https://cdn.modrinth.com/data/wKkoqHrH/versions/hYOFVbVB/Geyser-Spigot.jar";
      sha512 = "6498abbd27e99c588eaf57f8efc4f2a4dd120ee30262b2dba5221de7f0686e6cfb2c93bda4c1837929ece42f3a0a0051ef521a76f1bbb7ebdeaa08935749c104";
    };
    # https://geysermc.org/download?project=floodgate (2.2.5, Build 141)
    "floodgate-spigot.jar" = pkgs.fetchurl {
      url = "https://download.geysermc.org/v2/projects/floodgate/versions/2.2.5/builds/141/downloads/spigot";
      sha256 = "21570aff9ce17d6983928e8552777760e1ede5050026b04c686b0ae112e6fd7e";
    };
  };
in
{
  services.minecraft-servers = {
    enable = true;
    eula = true;
    # Firewall-Ports stehen in modules/nixos/server/default.nix.
    openFirewall = false;

    servers.${mc.serverName} = {
      enable = true;
      package = pkgs.paperServers.paper-26_3;

      # VM hat 24 GB RAM. 10 GB Heap reichen für ~20 Spieler locker. Flags nach Aikar (G1GC).
      jvmOpts = [
        "-Xms10G"
        "-Xmx10G"
        "-XX:+UseG1GC"
        "-XX:+ParallelRefProcEnabled"
        "-XX:MaxGCPauseMillis=200"
        "-XX:+UnlockExperimentalVMOptions"
        "-XX:+DisableExplicitGC"
        "-XX:+AlwaysPreTouch"
        "-XX:G1NewSizePercent=30"
        "-XX:G1MaxNewSizePercent=40"
        "-XX:G1HeapRegionSize=8M"
        "-XX:G1ReservePercent=20"
        "-XX:G1HeapWastePercent=5"
        "-XX:G1MixedGCCountTarget=4"
        "-XX:InitiatingHeapOccupancyPercent=15"
        "-XX:G1MixedGCLiveThresholdPercent=90"
        "-XX:G1RSetUpdatingPauseTimePercent=5"
        "-XX:SurvivorRatio=32"
        "-XX:+PerfDisableSharedMem"
        "-XX:MaxTenuringThreshold=1"
        "-Dusing.aikars.flags=https://mcflags.emc.gs"
        "-Daikars.new.flags=true"
      ];

      serverProperties = {
        server-port = 25565;
        motd = "Lifesteal SMP";
        difficulty = "hard";
        gamemode = "survival";
        hardcore = false;
        pvp = true;
        online-mode = true;
        max-players = 30;

        # Whitelist an, Inhalt steht unten in `whitelist` (deklarativ).
        white-list = true;
        enforce-whitelist = true;

        # Harte Grenze: Radius 10.000 Blöcke. Die sichtbare Worldborder setzt der Dienst unten.
        max-world-size = 10000;

        # Kein RCON: Befehle gehen über die tmux-Konsole (mc-cmd).
        enable-rcon = false;
      };

      # Java-Spieler: Name = UUID (https://api.mojang.com/users/profiles/minecraft/<Name>).
      # Achtung: Die Datei wird bei jedem Start neu geschrieben, per mc-cmd hinzugefügte Spieler gehen verloren.
      whitelist = {
        Lukas_11M = "b01c6e3c-c9e3-4d3f-8fd1-febe257f0ccb";
      };

      operators = {
        Lukas_11M = {
          uuid = "b01c6e3c-c9e3-4d3f-8fd1-febe257f0ccb";
          level = 4;
          bypassesPlayerLimit = true;
        };
      };

      # Plugin-JARs als Symlinks aus dem Nix-Store.
      symlinks = builtins.listToAttrs (
        map (name: {
          name = "plugins/${name}";
          value = plugins.${name};
        }) (builtins.attrNames plugins)
      );

      # Plugin-Configs werden bei jedem Start frisch aus dem Repo kopiert (beschreibbar).
      # Änderungen im Spiel an diesen Dateien gehen beim Neustart verloren: Immer hier im Repo ändern!
      files = {
        "plugins/LifeStealZ/config.yml" = ./plugins/LifeStealZ/config.yml;
        "plugins/LifeStealZ/items.yml" = ./plugins/LifeStealZ/items.yml;
      };
    };
  };

  # Ports (25565/tcp, 19132/tcp+udp für Geyser/Bedrock): modules/nixos/server/default.nix

  # Sichtbare Worldborder: Durchmesser 20.000 um 0/0, also Radius 10.000.
  # Läuft nach jedem Serverstart. Der Befehl ist idempotent.
  systemd.services.minecraft-worldborder = {
    description = "Worldborder des Lifesteal-Servers setzen";
    after = [ "minecraft-server-${mc.serverName}.service" ];
    bindsTo = [ "minecraft-server-${mc.serverName}.service" ];
    wantedBy = [ "minecraft-server-${mc.serverName}.service" ];
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = "11min";
    };
    script = ''
      ${mc.mc-wait-ready}/bin/mc-wait-ready
      ${mc.mc-cmd}/bin/mc-cmd worldborder center 0 0
      ${mc.mc-cmd}/bin/mc-cmd worldborder set 8000
    '';
  };

  environment.systemPackages = [ mc.all ];
}
