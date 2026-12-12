# 11: Admin: Start/Stopp mit Sollzustand

**What to build:** Ich starte, stoppe und starte jedes Backend im Admin-Panel neu. Steuerung über das Init-System mit eng begrenzten Rechten. Der Sollzustand wird gespeichert. Sind Spieler online, kommt vor dem Stoppen eine Warnung. Proxy und Lobby laufen immer und lassen sich nur nach Bestätigung stoppen.

**Blocked by:** 06 Lifesteal mit Whitelist, 07 Bedwars mit NewBedwars, 10 Admin-Anmeldung per Passkey

**Status:** ready-for-agent

- [ ] Start, Stopp und Neustart wirken auf die echten Dienste
- [ ] Warnung bei Spielern online, Proxy/Lobby mit Bestätigung
- [ ] Der Sollzustand bleibt gespeichert und abrufbar
- [ ] Aktionen erscheinen im Audit-Log, HTTP-Tests mit Ersatzteilen laufen
