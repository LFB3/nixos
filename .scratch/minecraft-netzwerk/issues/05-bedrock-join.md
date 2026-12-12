# 05: Bedrock-Join

**What to build:** Ein Bedrock-Spieler verbindet sich mit derselben Adresse `mc.lucafb.net` und landet in der Lobby, ohne Vertrauensabfrage beim ersten Beitritt. Geyser nur auf dem Proxy, Floodgate auf Proxy und Backends mit gemeinsamem Schlüssel. Caddy liefert das Signaling auf TCP 19132 (Geyser intern: `bedrock.port: 19133`, `webrtc-port: 19132`, `signaling-trusted-proxies: [127.0.0.1]`, `transport: nethernet`, kein RakNet), Spieldaten laufen über UDP 19132, sodass eine Zertifikatserneuerung Geyser nicht neu starten muss.

**Blocked by:** 01 Phase-0-Klärungen, 02 Proxy und Lobby, 03 Zertifikat und Caddy

**Status:** ready-for-agent

- [ ] Bedrock-Join über `mc.lucafb.net` ohne Vertrauensabfrage
- [ ] Bedrock-Spieler erscheinen mit Floodgate-Identität auf den Backends
- [ ] Firewall-Ports TCP und UDP 19132 sind korrekt geöffnet
- [ ] Zertifikatserneuerung braucht keinen Geyser-Neustart
- [ ] Die Spieleradresse kommt am Proxy an (Drosselung pro IP wirkt)
