# Die Lobby (Paper 26.3): Treffpunkt, nur lokal erreichbar (127.0.0.1:25566), Identität kommt vom Proxy.
# Bauschutz ohne Zusatz-Plugin: Adventure-Modus (erzwungen), keine Mobs, Spawn-Schutz 0.
# Die Welt wird komplett leer erzeugt. Eine gebaute Karte kommt später.
{ pkgs, ... }:
let
  yaml = pkgs.formats.yaml { };
  secretFile = "/run/agenix/mc-forwarding-secret";
in
{
  services.minecraft-servers.servers.lobby = {
    enable = true;
    # Paper 26.3 bringt JDK 25 mit.
    package = pkgs.paperServers.paper-26_3;

    jvmOpts = import ./jvm-flags.nix "2G";

    serverProperties = {
      server-ip = "127.0.0.1";
      server-port = 25566;
      # Die Anmeldung prüft der Proxy; Paper vertraut nur dem Forwarding mit Secret.
      online-mode = false;
      max-players = 40;
      motd = "Lobby";

      # Bauschutz.
      gamemode = "adventure";
      force-gamemode = true;
      spawn-protection = 0;
      pvp = false;
      difficulty = "peaceful";

      # Keine Mobs.
      spawn-monsters = false;
      spawn-animals = false;
      spawn-npcs = false;

      # Komplett leere Welt: Flat-Generator mit einer Luftschicht im Void-Biom.
      level-type = "minecraft:flat";
      generate-structures = false;
      generator-settings = ''{"layers":[{"block":"minecraft:air","height":1}],"biome":"minecraft:the_void","structure_overrides":[]}'';
      allow-nether = false;

      # RCON und Whitelist kommen mit den Admin-Tickets bzw. gar nicht (nur Lifesteal hat eine Whitelist).
      enable-rcon = false;
      white-list = false;
    };

    files = {
      "config/paper-global.yml" = yaml.generate "paper-global.yml" {
        proxies.velocity = {
          enabled = true;
          online-mode = true;
          # Platzhalter, wird beim Start aus agenix eingesetzt (extraStartPre).
          secret = "@FORWARDING_SECRET@";
        };
      };
      # Mob-Obergrenzen zusätzlich auf 0 (neben spawn-monsters/-animals/-npcs).
      "bukkit.yml" = yaml.generate "bukkit.yml" {
        spawn-limits = {
          monsters = 0;
          animals = 0;
          water-animals = 0;
          water-ambient = 0;
          water-underground-creature = 0;
          axolotls = 0;
          ambient = 0;
        };
      };
    };

    extraStartPre = ''
      secret=$(< ${secretFile})
      sed -i "s|@FORWARDING_SECRET@|$secret|" config/paper-global.yml
    '';
  };
}
