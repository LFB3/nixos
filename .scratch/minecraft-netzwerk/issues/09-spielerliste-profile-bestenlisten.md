# 09: Spielerliste, Profile und Bestenlisten

**What to build:** Besucher suchen Spieler, öffnen ein Profil mit Statistik und sehen Bestenlisten nach Siegen, Kills, Final Kills, Betten und Spielen. Abgeleitet: K/D, Siegquote, FKDR. Java- und Bedrock-Spieler sind unterscheid- und filterbar. Daten kommen über einen nur lesenden Datenbankbenutzer, Spielerköpfe werden serverseitig zwischengespeichert. Fällt die Datenbank aus, zeigt die Seite „nicht verfügbar“.

**Blocked by:** 07 Bedwars mit NewBedwars, 08 Web-App-Gerüst mit Startseite

**Status:** ready-for-agent

- [ ] Suche, Profil und alle Bestenlisten funktionieren mit Testdaten (HTTP-Tests)
- [ ] Kennzahlen werden korrekt berechnet, auch bei null Spielen oder null Toden
- [ ] Java/Bedrock-Filter funktioniert
- [ ] Bei fehlender Datenbank erscheint „nicht verfügbar“, kein Fehler
- [ ] Rate-Limit nur im Speicher
