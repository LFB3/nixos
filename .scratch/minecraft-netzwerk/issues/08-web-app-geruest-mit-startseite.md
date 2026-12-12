# 08: Web-App-Gerüst mit Startseite

**What to build:** Besucher sehen unter `https://mc.lucafb.net` die Startseite: laufende Backends, wer ist wo, Beitrittsdaten für Java und Bedrock. Go-App, serverseitig gerendert, als zwei Prozesse (unprivilegiert öffentlich, privilegiert Admin). Der privilegierte schreibt einen bereinigten Status-Schnappschuss, den der öffentliche liest. Keine Cookies, kein Tracking, nichts von Dritten, kein Zugriffsprotokoll. Das Test-Gerüst über die HTTP-Schnittstelle mit austauschbaren Ersatzteilen für systemd, RCON und Datenbank steht.

**Blocked by:** 02 Proxy und Lobby, 03 Zertifikat und Caddy

**Status:** ready-for-agent

- [ ] Startseite zeigt Backend-Status und Spielerliste aus dem Schnappschuss
- [ ] HTTP-Tests laufen ohne Minecraft-Server mit Ersatzteilen
- [ ] Öffentliche Antworten setzen keine Cookies und laden nichts von Dritten (getestet)
- [ ] Der öffentliche Prozess hat keine Rechte für Start/Stopp
