# Gemeinsame MariaDB des Netzwerks: nur localhost (127.0.0.1:3306), kein offener Port.
# Jeder Dienst bekommt eine eigene Datenbank und einen eigenen Benutzer mit Minimalrechten.
# Passwörter liegen als agenix-Secrets vor und werden nach dem Start per SQL gesetzt (nicht im Nix-Store).
# Weitere Datenbanken (newbedwars, Website lesend) kommen mit den Tickets 07 und 09 über `mc.databaseUsers`.
{ config, lib, pkgs, ... }:
let
  cfg = config.mc.databaseUsers;
  users = lib.attrValues cfg;

  setPasswords = pkgs.writeShellScript "mariadb-set-passwords" ''
    set -eu
    mysql=${config.services.mysql.package}/bin/mysql
    ${lib.concatMapStringsSep "\n" (u: ''
      pw=$(< ${u.passwordFile})
      # Das Passwort ist nur alphanumerisch, sonst bräche das SQL.
      [[ $pw =~ ^[A-Za-z0-9]+$ ]] || { echo "Passwort von ${u.name} muss alphanumerisch sein" >&2; exit 1; }
      # SQL per stdin, damit das Passwort nicht in der Prozessliste steht; nie im Nix-Store.
      $mysql --batch <<SQL
      CREATE USER IF NOT EXISTS '${u.name}'@'127.0.0.1' IDENTIFIED BY '$pw';
      ALTER USER '${u.name}'@'127.0.0.1' IDENTIFIED BY '$pw';
      GRANT ${u.privileges} ON \`${u.database}\`.* TO '${u.name}'@'127.0.0.1';
      FLUSH PRIVILEGES;
      SQL
    '') users}
  '';
in
{
  options.mc.databaseUsers = lib.mkOption {
    description = "Datenbank-Benutzer des Netzwerks (Name -> Datenbank, Rechte, Passwort-Datei).";
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }:
        {
          options = {
            name = lib.mkOption {
              type = lib.types.str;
              default = name;
            };
            database = lib.mkOption { type = lib.types.str; };
            privileges = lib.mkOption {
              type = lib.types.str;
              default = "ALL PRIVILEGES";
              description = "SQL-Rechte auf der Datenbank, z. B. `SELECT` für nur lesend.";
            };
            passwordFile = lib.mkOption {
              type = lib.types.path;
              description = "Datei mit dem Passwort (agenix-Secret).";
            };
          };
        }
      )
    );
  };

  config = {
    services.mysql = {
      enable = true;
      package = pkgs.mariadb;
      ensureDatabases = lib.unique (map (u: u.database) users);
      settings.mysqld = {
        bind-address = "127.0.0.1";
        innodb_buffer_pool_size = "256M";
      };
    };

    systemd.services = {
      mariadb-passwords = {
        description = "Datenbank-Benutzer des Minecraft-Netzwerks mit Passwörtern aus agenix anlegen";
        wantedBy = [ "multi-user.target" ];
        requires = [ "mysql.service" ];
        after = [ "mysql.service" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = "root";
          ExecStart = setPasswords;
        };
      };
    }
    # Alle Minecraft-Dienste warten auf MariaDB samt Benutzern.
    // lib.mapAttrs' (
      name: _:
      lib.nameValuePair "minecraft-server-${name}" {
        requires = [ "mariadb-passwords.service" ];
        after = [ "mariadb-passwords.service" ];
      }
    ) config.services.minecraft-servers.servers;
  };
}
