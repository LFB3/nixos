# 02: Proxy und Lobby, Java-Join

**What to build:** Ein Java-Spieler verbindet sich mit `mc.lucafb.net` und landet in der Lobby. Velocity (JDK 25) als einziger öffentlicher Zugang, Paper-Lobby (JDK 25, Paper 26.3) nur lokal erreichbar, modernes Forwarding mit agenix-Secret. Obergrenzen (Netzwerk 50, Lobby 40), Verbindungsdrosselung pro IP, Bauschutz in der Lobby, Befehl zurück zur Lobby. Dienste starten bei Deploy nicht neu (`restartIfChanged` aus). Die `oracle`-Konfiguration baut.

**Blocked by:** 01 Phase-0-Klärungen

**Status:** ready-for-agent

- [ ] `nix build` der `oracle`-Konfiguration ist grün
- [ ] Java-Join über `mc.lucafb.net` landet in der Lobby
- [ ] Backends sind von außen nicht erreichbar, Identität über Forwarding-Secret
- [ ] In der Lobby ist Bauen und Abbauen verhindert
- [ ] Ein Deploy startet die Minecraft-Dienste nicht neu
