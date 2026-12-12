# 04: Gemeinsame MariaDB und LuckPerms

**What to build:** Rechte und Ränge gelten auf allen Servern gleich. MariaDB (256 MB Pool) mit eigenen Benutzern, LuckPerms auf Proxy und Lobby mit gemeinsamer Datenbank, Abgleich über die Datenbank, eindeutige Servernamen als Kontexte. Das Muster ist für weitere Backends wiederverwendbar.

**Blocked by:** 02 Proxy und Lobby, Java-Join

**Status:** ready-for-agent

- [ ] Eine Rechteänderung auf dem Proxy gilt auf der Lobby ohne Neustart
- [ ] Datenbankpasswörter liegen als agenix-Secrets vor
- [ ] Servernamen sind als Kontexte eindeutig und nutzbar
