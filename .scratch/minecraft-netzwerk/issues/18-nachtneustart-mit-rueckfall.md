# 18: Nachtneustart mit Rückfall

**What to build:** Täglich 04:00 startet die VM neu und aktualisiert dabei das Netzwerk. Ankündigung an Spieler um 03:55, sauberes Herunterfahren, Sicherung, Upgrade, Neustart, Wiederherstellung des Sollzustands. Gesundheitsprüfung um 04:15 mit automatischem Rückfall auf die vorherige Systemgeneration bei Fehlstart von Proxy oder Lobby. Daten werden beim Rückfall nicht zurückgespielt.

**Blocked by:** 11 Admin: Start/Stopp mit Sollzustand, 17 Backups

**Status:** ready-for-agent

- [ ] Ankündigung, Backup, Neustart und Wiederherstellung des Sollzustands laufen automatisch
- [ ] Bei künstlichem Fehlstart fällt das System selbst zurück
- [ ] Zuvor gestoppte Backends bleiben gestoppt
