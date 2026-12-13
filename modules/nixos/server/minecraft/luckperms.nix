# LuckPerms auf Proxy und Backends mit gemeinsamer MariaDB: Rechte und Ränge gelten überall gleich.
# Abgleich über die Datenbank (messaging-service `sql`, kein Redis). `server` ist je Server eindeutig
# und dient als Kontext (`/lp group x permission set foo true server=lobby`).
# Für ein weiteres Backend reicht: `mc.luckperms.<name> = { }` und `jar = bukkit`.
{ config, lib, pkgs, ... }:
let
  yaml = pkgs.formats.yaml { };
  version = "5.5.96";
  secretFile = config.age.secrets.luckperms-db-password.path;

  jars = {
    # https://luckperms.net/download (Build 1683). Der tägliche Updater (Ticket 19) hebt Version und Hash an.
    velocity = pkgs.fetchurl {
      url = "https://download.luckperms.net/1683/velocity/LuckPerms-Velocity-${version}.jar";
      sha512 = "0r7mm9r1kmay3bg063w4ym2vf942w53632mqslav7gqh85i85prfxx0y12vh87winp7rjk7qjq94r5zj067jqnpyl8wj0fdbr0whyk1";
    };
    bukkit = pkgs.fetchurl {
      url = "https://download.luckperms.net/1683/bukkit/loader/LuckPerms-Bukkit-${version}.jar";
      sha512 = "162jcfgpfc2mhcpsp92v29rlxddcwqqvgkiw20z6vw6s8wxia1bg3fb1xdwm9s6wsxhn6j8dam85rnyizgqn39p7z8pjis532bvv1zf";
    };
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
      watch-files = true;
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
      files."plugins/LuckPerms/config.yml" = luckpermsConfig name;
      extraStartPre = ''
        pw=$(< ${secretFile})
        sed -i "s|@LUCKPERMS_DB_PASSWORD@|$pw|" plugins/LuckPerms/config.yml
      '';
    }) config.mc.luckperms;
  };
}
