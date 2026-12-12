# 16: Bedwars-Panel auf Unterdomain

**What to build:** Ich öffne unter `bd.mc.lucafb.net` das Panel des Bedwars-Plugins, ohne weitere Passkey-Anmeldung, und verwalte Runden (starten, überspringen, beenden, Broadcast) und Arenen (sichern, wiederherstellen, kopieren, importieren, exportieren). Das Panel läuft im Paper-Prozess nur lokal, Gateway auf der Lobby, Node auf Bedwars mit gemeinsamem Secret. Caddy prüft vor jeder Anfrage die Passkey-Sitzung, das Panel behält sein eigenes Passwortlogin als zweite Schicht. Der Unterpfad `/admin/bedwars/` geht nicht (das Panel lädt Dateien mit absoluten Pfaden), deshalb Unterdomain mit Wildcard-Zertifikat und eigenem DNS-Eintrag. Panel-Einstellungen: `Bind: 127.0.0.1`, `Https.Enabled: false`, `TrustProxyHeaders: true`. Das Panel pollt per HTTP (kein WebSocket), Peers sprechen direkt per HTTPS bzw. lokal HTTP auf eigenen Ports (z. B. 8150 und 8151).

**Blocked by:** 01 Phase-0-Klärungen, 07 Bedwars mit NewBedwars, 10 Admin-Anmeldung per Passkey

**Status:** ready-for-agent

- [ ] Ohne gültige Passkey-Sitzung erreicht niemand das Panel, auch nicht dessen Login
- [ ] Mit Sitzung ist das Panel erreichbar, laufende Runden sind sichtbar und steuerbar
- [ ] Arena-Verwaltung funktioniert
- [ ] Das Panel ist von außen nur über Caddy erreichbar
