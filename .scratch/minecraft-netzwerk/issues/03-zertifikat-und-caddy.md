# 03: Zertifikat und Caddy

**What to build:** `mc.lucafb.net` (A-Record ohne Cloudflare-Proxy) liefert über Caddy auf 443 eine Seite mit gültigem Zertifikat. ACME per DNS-01 über die Cloudflare-API (Token nur für DNS-Bearbeitung der Zone, per agenix), Kontakt `lets-encrypt@lucafb.net` (nicht zwingend, aber gesetzt). Wildcard-Zertifikat für `*.mc.lucafb.net`, weil das Bedwars-Panel auf einer Unterdomain läuft. Caddy lauscht zusätzlich auf TCP 19132 (Signaling für Bedrock) mit HTTP/3 aus für diesen Server. Die Erneuerung läuft selbst und kickt keine Spieler.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] `https://mc.lucafb.net` antwortet mit gültigem Zertifikat
- [ ] Das Cloudflare-Token ist als agenix-Secret hinterlegt und auf die DNS-Bearbeitung beschränkt
- [ ] Eine Erneuerung ist getestet und startet keinen Minecraft-Dienst neu
- [ ] Caddy lauscht auf TCP 19132, HTTP/3 ist dort aus, UDP 19132 bleibt frei
