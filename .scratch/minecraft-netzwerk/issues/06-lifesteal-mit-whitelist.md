# 06: Lifesteal mit Whitelist

**What to build:** Ein Spieler wechselt aus der Lobby zu Lifesteal. Nur Whitelist-Spieler kommen hinein, alle anderen bekommen eine verständliche Meldung und bleiben in der Lobby. Backend mit LifeStealZ, frischer Welt, 6 GB RAM, Obergrenze 30, Konfiguration aus der früheren Umsetzung wiederverwendet. Die Whitelist gilt auch für Bedrock-Spieler.

**Blocked by:** 04 Gemeinsame MariaDB und LuckPerms

**Status:** in-progress (Nix-Seite geschrieben, Abnahme auf der VM steht aus)

- [ ] Whitelist-Spieler (Java und Bedrock) betreten Lifesteal
- [ ] Nicht gelistete Spieler sehen eine verständliche Meldung und bleiben in der Lobby
- [ ] Rechte aus LuckPerms gelten auf Lifesteal
- [ ] Die Lobby kann zu Lifesteal wechseln, der Lobby-Befehl führt zurück

## Umsetzungsstand

Geschrieben und per `nix eval` der `oracle`-Konfiguration geprüft (Systemderivation instanziiert, LifeStealZ-Jar gebaut). Kein ARM-Build hier, Abnahme auf der VM.

- `modules/nixos/server/minecraft/lifesteal.nix`: Paper 26.3, `127.0.0.1:25567`, 6 GB Heap, `max-players = 30`, `white-list` und `enforce-whitelist` an, Forwarding mit Secret, LifeStealZ 2.21.1 (gepinnt). Konfiguration aus `7c0d2b9` unter `plugins/LifeStealZ/`.
- Whitelist-Meldung über `spigot.yml` (`messages.whitelist`). Die Whitelist startet leer; Pflege per Konsole (`whitelist add <Name>`), später Admin-Panel (Ticket 14).
- Worldborder: Durchmesser 8000 um 0/0, gesetzt von `minecraft-lifesteal-worldborder.service` über die tmux-Konsole (ohne RCON). `max-world-size = 10000` bleibt als harte Grenze.
- `proxy.nix`: Server `lifesteal`, Wechsel mit `/server lifesteal`; `/lobby` kommt vom Hub-Plugin. `luckperms.nix`: `lifesteal.jar = "bukkit"`.
- **Bedrock** braucht Floodgate auf Lifesteal und kommt mit Ticket 05. Das Bedrock-Kriterium wird erst danach abgehakt.

Offen für die VM-Abnahme:
- [ ] Lifesteal startet, Log zeigt LifeStealZ und `Done`; Worldborder-Dienst grün, `/worldborder get` zeigt 8000
- [ ] Whitelist-Spieler (Java): `whitelist add <Name>`, dann `/server lifesteal` aus der Lobby
- [ ] Nicht gelisteter Spieler: sieht die Meldung aus `spigot.yml` (sonst nur eine allgemeine Velocity-Fehlermeldung, dann Meldung über Velocity anpassen) und bleibt in der Lobby
- [ ] `/lobby` führt zurück
- [ ] `/lp info` auf Lifesteal zeigt `server=lifesteal`, eine Rechteänderung vom Proxy gilt dort
- [ ] Port 25567 ist von außen zu
- [ ] Bedrock-Join und Bedrock-Whitelist nach Ticket 05
