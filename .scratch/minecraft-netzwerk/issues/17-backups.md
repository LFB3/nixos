# 17: Backups

**What to build:** Welten und Datenbanken werden lokal auf der VM gesichert (restic): alle 6 Stunden und vor dem Nachtneustart, Aufbewahrung 7 täglich und 4 wöchentlich, plus MariaDB-Dump. Eine Wiederherstellung ist einmal erprobt.

**Blocked by:** 06 Lifesteal mit Whitelist, 07 Bedwars mit NewBedwars

**Status:** ready-for-agent

- [ ] Timer und manuelle Auslösung (für den Nachtneustart) funktionieren
- [ ] Aufbewahrung wirkt wie festgelegt
- [ ] Eine Wiederherstellung von Welt und Datenbank ist erfolgreich getestet
