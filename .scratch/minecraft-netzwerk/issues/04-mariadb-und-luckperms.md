# 04: Gemeinsame MariaDB und LuckPerms

**What to build:** Rechte und Ränge gelten auf allen Servern gleich. MariaDB (256 MB Pool) mit eigenen Benutzern, LuckPerms auf Proxy und Lobby mit gemeinsamer Datenbank, Abgleich über die Datenbank, eindeutige Servernamen als Kontexte. Das Muster ist für weitere Backends wiederverwendbar.

**Blocked by:** 02 Proxy und Lobby, Java-Join

**Status:** in-progress (Nix-Seite geschrieben, Abnahme auf der VM steht aus)

- [ ] Eine Rechteänderung auf dem Proxy gilt auf der Lobby ohne Neustart
- [ ] Datenbankpasswörter liegen als agenix-Secrets vor
- [ ] Servernamen sind als Kontexte eindeutig und nutzbar

## Umsetzungsstand

Geschrieben und per `nix eval` der `oracle`-Konfiguration geprüft. Ein Bau und die Abnahme stehen noch aus (kein ARM-Builder hier, Prüfung auf der VM).

- `modules/nixos/server/minecraft/mariadb.nix`: `services.mysql` (MariaDB, nur `127.0.0.1`, Pool 256 MB). Wiederverwendbare Option `mc.databaseUsers.<name> = { database; privileges; passwordFile; }`. Der Dienst `mariadb-passwords` legt Benutzer und Passwörter aus agenix an. Alle Minecraft-Dienste warten darauf.
- `modules/nixos/server/minecraft/luckperms.nix`: LuckPerms 5.5.96 (Velocity auf `proxy`, Bukkit auf `lobby`), `storage-method: mariadb`, `messaging-service: sql`, `server` je Server eindeutig (`proxy`, `lobby`). Weitere Backends: `mc.luckperms.<name>.jar = "bukkit"`.
- Secret `secrets/luckperms-db-password.age` (Empfänger `luca` und `oracle`), Passwort wird beim Start per `sed` in die Konfiguration eingesetzt.

Offen für die VM-Abnahme:
- [ ] Velocity liest `plugins/luckperms/config.yml` (Pfad nicht belegt; Log-Zeile zum Speichertyp muss MariaDB nennen, sonst Pfad anpassen)
- [ ] Beide Server verbinden sich mit MariaDB (Log: `Successfully enabled`, Tabellen `luckperms_*` vorhanden)
- [ ] `/lp group default permission set test.foo true` auf dem Proxy ist auf der Lobby ohne Neustart sichtbar (`/lp networksync` erzwingt es)
- [ ] `/lp info` zeigt auf Proxy und Lobby verschiedene `server`-Kontexte
- [ ] `mariadb-passwords.service` ist grün; Port 3306 ist von außen zu
