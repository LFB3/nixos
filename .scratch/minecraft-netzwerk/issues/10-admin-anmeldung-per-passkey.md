# 10: Admin-Anmeldung per Passkey

**What to build:** Ich melde mich unter `/admin` ohne Passwort mit einem Passkey an (Relying-Party `mc.lucafb.net`). Erstes Konto über Einmal-Link, mehrere Passkeys verwaltbar, Wiederherstellungscodes, Reset per SSH. Sitzungen mit Idle- und Maximalzeit, CSRF-Schutz, Rate-Limit mit Sperre, Audit-Log für Fehlanmeldungen und Admin-Aktionen, frische Passkey-Bestätigung für gefährliche Aktionen.

**Blocked by:** 08 Web-App-Gerüst mit Startseite

**Status:** ready-for-agent

- [ ] Registrierung per Einmal-Link, Anmeldung und weitere Passkeys funktionieren
- [ ] Wiederherstellungscode und SSH-Reset funktionieren
- [ ] Sitzung läuft bei Idle und Maximalzeit ab, Fehlversuche sperren
- [ ] Gefährliche Aktionen verlangen frische Bestätigung
- [ ] Der Audit-Log zeigt Fehlanmeldungen und Admin-Aktionen
- [ ] Öffentliche Seiten erreichen keine Admin-Funktion (getestet)
