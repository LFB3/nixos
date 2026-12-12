# 07: Bedwars mit NewBedwars

**What to build:** Spieler betreten aus der Lobby eine Bedwars-Runde oder bekommen per Auswahl die beste freie Arena, auch als Gruppe im selben Team. Alle Menüs sind auch für Bedrock bedienbar. Lobby im Modus Lobby, Backend im Modus Game (3 GB RAM, Obergrenze 24), Proxy-Plugin auf dem Proxy, alle in gleicher Version. Spielerdaten und Statistik liegen in der gemeinsamen MariaDB.

**Blocked by:** 04 Gemeinsame MariaDB und LuckPerms

**Status:** ready-for-agent

- [ ] Runde betreten und Auto-Arena funktionieren aus der Lobby
- [ ] Gruppen kommen ins selbe Team derselben Runde
- [ ] Bedrock-Spieler bedienen alle Menüs
- [ ] Eine beendete Runde schreibt Statistik in die MariaDB
- [ ] Es steht fest, wie `losses` und `games_played` gezählt werden, und das ist dokumentiert
