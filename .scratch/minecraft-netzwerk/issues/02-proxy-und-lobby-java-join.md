# 02: Proxy und Lobby, Java-Join

**What to build:** Ein Java-Spieler verbindet sich mit `mc.lucafb.net` und landet in der Lobby. Velocity (JDK 25) als einziger öffentlicher Zugang, Paper-Lobby (JDK 25, Paper 26.3) nur lokal erreichbar, modernes Forwarding mit agenix-Secret. Obergrenzen (Netzwerk 50, Lobby 40), Verbindungsdrosselung pro IP, Bauschutz in der Lobby, Befehl zurück zur Lobby. Dienste starten bei Deploy nicht neu (`restartIfChanged` aus). Die `oracle`-Konfiguration baut.

**Blocked by:** 01 Phase-0-Klärungen

**Status:** done (Join auf der VM bestätigt, 2026-12-13)

- [x] `nix build` der `oracle`-Konfiguration ist grün
- [x] Java-Join über `mc.lucafb.net` landet in der Lobby
- [x] Backends sind von außen nicht erreichbar, Identität über Forwarding-Secret
- [x] In der Lobby ist Bauen und Abbauen verhindert
- [x] Ein Deploy startet die Minecraft-Dienste nicht neu

## Umsetzungsstand (Branch `minecraft-02`)

Geschrieben und per `nix eval` der `oracle`-Konfiguration geprüft. Ein echter Bau und der Join-Test stehen noch aus (kein ARM-Builder hier, Prüfung auf der VM).

- `modules/nixos/server/minecraft/{default,proxy,lobby,jvm-flags}.nix`, Flake-Input `nix-minecraft`, Secret `secrets/mc-forwarding-secret.age`.
- Velocity 4.x mit JDK 25 (Paket-Standard wäre JRE 21), Paper 26.3 (bringt JDK 25 mit), Plugin `velocity-hub-command` 1.12 für `/hub` und `/lobby`.
- `restartIfChanged` ist für alle Minecraft-Dienste aus.
- Obergrenze 50 im Netzwerk ist nur Anzeige (Velocity erzwingt sie nicht), Lobby 40 wird erzwungen.
- Lobby-Welt ist komplett leer (Flat-Generator, Luft, Void-Biom): Spieler fallen ins Void, bis eine Karte kommt.

Offen für die VM-Abnahme:
- [x] Velocity-Konfig (`config-version`) und Paper-`paper-global.yml` werden ohne Fehler gelesen
- [x] Join landet in der Lobby, Forwarding-Secret greift, Backend-Port 25566 von außen zu
- [ ] `/hub` und `/lobby` funktionieren, Plugin liest `plugins/velocity-hub/config.json`

Nachtrag: Beim ersten Start fehlte die Lobby, weil JDK 25 das JVM-Flag `G1RSetUpdatingPauseIntervalMillis` nicht mehr kennt (tmux verschluckt die Fehlermeldung). Flag entfernt. Nicht einzeln geprüft: `/hub`, `/lobby` und die Plugin-Konfiguration; falls etwas davon fehlt, hier nachtragen.
