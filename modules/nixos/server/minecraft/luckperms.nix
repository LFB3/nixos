# LuckPerms auf Proxy und Backends mit gemeinsamer MariaDB: Rechte und Ränge gelten überall gleich.
# Abgleich über die Datenbank (messaging-service `sql`, kein Redis). `server` ist je Server eindeutig
# und dient als Kontext (`/lp group x permission set foo true server=lobby`).
# Für ein weiteres Backend reicht: `mc.luckperms.<name> = { }` und `jar = bukkit`.
{ config, lib, pkgs, ... }:
let
  yaml = pkgs.formats.yaml { };
  version = "5.5.96";
  build = "1683";
  secretFile = config.age.secrets.luckperms-db-password.path;

  jars = {
    # https://luckperms.net/download (Build `build`). Der tägliche Updater (Ticket 19) hebt Version und Hash an.
    velocity = pkgs.fetchurl {
      url = "https://download.luckperms.net/${build}/velocity/LuckPerms-Velocity-${version}.jar";
      sha512 = "0r7mm9r1kmay3bg063w4ym2vf942w53632mqslav7gqh85i85prfxx0y12vh87winp7rjk7qjq94r5zj067jqnpyl8wj0fdbr0whyk1";
    };
    bukkit = pkgs.fetchurl {
      url = "https://download.luckperms.net/${build}/bukkit/loader/LuckPerms-Bukkit-${version}.jar";
      sha512 = "162jcfgpfc2mhcpsp92v29rlxddcwqqvgkiw20z6vw6s8wxia1bg3fb1xdwm9s6wsxhn6j8dam85rnyizgqn39p7z8pjis532bvv1zf";
    };
  };

  # Datenordner je Plattform: Velocity schreibt klein (`luckperms`), Bukkit groß (`LuckPerms`).
  # Der Velocity-Pfad ist nicht belegt, auf der VM mit `/lp info` bzw. der Log-Zeile zum Speichertyp prüfen.
  configPath = {
    velocity = "plugins/luckperms/config.yml";
    bukkit = "plugins/LuckPerms/config.yml";
  };

  # Platzhalter für das Passwort, ersetzt beim Start aus agenix.
  luckpermsConfig =
    serverName:
    yaml.generate "luckperms-config.yml" {
      server = serverName;
      storage-method = "mariadb";
      data = {
        address = "127.0.0.1:3306";
        database = "luckperms";
        username = "luckperms";
        password = "@LUCKPERMS_DB_PASSWORD@";
        table-prefix = "luckperms_";
      };
      messaging-service = "sql";
      sync-minutes = 3;
    };
in
{
  options.mc.luckperms = lib.mkOption {
    description = "Server, die LuckPerms mit der gemeinsamen Datenbank bekommen (Name = eindeutiger Server-Kontext).";
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule {
        options.jar = lib.mkOption {
          type = lib.types.enum [
            "velocity"
            "bukkit"
          ];
        };
      }
    );
  };

  config = {
    mc.luckperms = {
      proxy.jar = "velocity";
      lobby.jar = "bukkit";
      lifesteal.jar = "bukkit";
    };

    age.secrets.luckperms-db-password = {
      file = ../../../../secrets/luckperms-db-password.age;
      owner = "minecraft";
      group = "minecraft";
      mode = "0400";
    };

    mc.databaseUsers.luckperms = {
      database = "luckperms";
      passwordFile = secretFile;
    };

    services.minecraft-servers.servers = lib.mapAttrs (name: s: {
      symlinks."plugins/LuckPerms.jar" = jars.${s.jar};
      files.${configPath.${s.jar}} = luckpermsConfig name;
      extraStartPre = ''
        pw=$(< ${secretFile})
        # Das Passwort ist nur alphanumerisch, sonst bräche sed bzw. das YAML.
        [[ $pw =~ ^[A-Za-z0-9]+$ ]] || { echo "luckperms-db-password muss alphanumerisch sein" >&2; exit 1; }
        sed -i "s|@LUCKPERMS_DB_PASSWORD@|$pw|" ${configPath.${s.jar}}
      '';
    }) config.mc.luckperms;
  };
}
