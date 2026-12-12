# Minecraft-Website und Admin-Panel (Plan)

> **Status: nur Planung.** Nichts davon ist implementiert. Stand: 2026-12-10.
> Gehört zum [Netzwerk-Plan](minecraft-netzwerk.md).

## 1. Ziel

Eine Webanwendung auf der Oracle-VM unter **`https://mc.lucafb.net`**, also derselben Adresse, mit der Java- und Bedrock-Spieler joinen. Sie wird direkt über Caddy ausgeliefert, nicht über den Cloudflare Tunnel (Begründung in Abschnitt 6). Sie hat drei Bereiche:

**1. Öffentliche Seiten (`/`, für alle, ohne Anmeldung, nur lesend):**
- Startseite mit Server-Adresse (Java und Bedrock) und **welche Server gerade laufen** (nur Zustand: läuft/aus, Spielerzahl)
- **Wer ist gerade im Netzwerk** (Spielername, auf welchem Server)
- **Statistiken von jedem Spieler** (Bedwars-Bestenlisten, Suche, Spielerprofile)

**2. Eigenes Admin-Panel (`/admin/`, Passkey-geschützt):**
1. Server starten/stoppen/neu starten (`proxy`, `lobby`, `lifesteal`, `bedwars`)
2. Genaue Auslastung (CPU, RAM, Heap, TPS/MSPT je Server, VM gesamt, Platte, MariaDB, Verlauf)
3. Konsole (Befehl senden, Log live) je Server
4. Spieler verwalten (online, Kick/Ban/Op, Whitelist, LuckPerms-Gruppen anzeigen)
5. Konfiguration: Whitelist, Ops, MOTD, Max-Spieler, Schwierigkeit u. a.
6. Kontoeinstellungen: Passkeys, Sitzungen, Recovery, Audit-Log

**3. Unter-Panel des NewBedwars-Plugins (`/admin/bedwars/`, hinter derselben Passkey-Anmeldung):** das mitgelieferte Web-Panel von NewBedwars für laufende Runden und Arenen (Abschnitt 5.6).

Nutzer der Panels: nur du, evtl. wenige Admins.

## 2. Architektur

```
Besucher ─HTTPS 443─► Caddy (mc.lucafb.net, Zertifikat via ACME DNS-01)
                         ├── /admin/bedwars/*  ─forward_auth (Passkey-Session prüfen)─►
                         │                       NewBedwars-Panel 127.0.0.1:8150 (Paper "lobby")
                         ├── /admin*, /api/admin* → mc-admin 127.0.0.1:8081   Passkey-Login nötig
                         ├── /api/public, /  → mc-web   127.0.0.1:8080  öffentlich, nur lesend, gecacht
                         │
        mc-admin schreibt alle paar Sekunden einen bereinigten Status-Schnappschuss
        (Server an/aus, Spieler + Server) → mc-web liest ihn, ohne selbst Rechte zu haben
                                              │
                      ┌───────────────────────┼───────────────────┐
                      ▼                       ▼                   ▼
               systemd (D-Bus)         RCON je Server       /proc, cgroups
               start/stop/status       list, whitelist,     CPU/RAM
                                       tps, Befehle
              SQLite: Admin-Konto, Passkeys, Sessions, Audit, Messwerte
              MariaDB (nbw_player_stats, nur lesender Benutzer) für die Statistik
```

**Stack-Empfehlung:** Go (ein statisches Binary, sparsam, aarch64 unkritisch, in Nix `buildGoModule`) mit serverseitig gerendertem HTML, htmx für Admin-Aktualisierungen und Server-Sent Events für Live-Daten. Passkeys per [`go-webauthn`](https://github.com/go-webauthn/webauthn). Die öffentliche Seite braucht kein JavaScript-Framework (schnell, SEO-tauglich). Alternative: Python/FastAPI, hätte mehr RAM und Nix-Packaging-Aufwand.

Code im Repo unter `pkgs/mc-dashboard/` (per `callPackage`, wie `pkgs/tobii-linux.nix`) plus `modules/nixos/server/minecraft/dashboard.nix` (Dienst, Secrets, Rechte).

**Trennung öffentlich/Admin:** Die öffentlichen Routen haben **keinen** Zugriff auf systemd oder RCON. Dafür sorgen zwei systemd-Units aus demselben Binary: `mc-web` ohne Rechte und `mc-admin` mit polkit-/RCON-Zugriff. Caddy routet die Pfade `/admin*` und `/api/admin*` auf den Admin-Port 8081, `/admin/bedwars/*` auf das Plugin-Panel, alles andere auf 8080. So führt ein Fehler im öffentlichen Teil nicht zu Serversteuerung.

**Datenfluss für die öffentlichen Live-Daten:** `mc-web` darf weder systemd noch RCON ansprechen. Stattdessen sammelt `mc-admin` (mit den Rechten) im Takt von ca. 5 s Serverzustand (systemd) und Spielerliste (RCON/Proxy) und schreibt einen **bereinigten Schnappschuss** (nur Servername, läuft/aus, Spielernamen mit Server, Anzahl) nach `/run/mc-dashboard/public-status.json` (nur lesbar für `mc-web`). Keine IPs, keine Ressourcenwerte, keine Ports.

## 3. Schutz des Admin-Panels

### Entscheidung: nur Passkeys in der App, kein Cloudflare Access

Entschieden: Das Admin-Panel wird allein durch eigene WebAuthn-Anmeldung geschützt, **ohne Passwort** und **ohne Cloudflare Access**. Da die Website ohnehin direkt von der VM ausgeliefert wird (kein Tunnel), wäre Access auch nicht ohne Umbau davor zu schalten. Die Sicherheit hängt deshalb an der sauberen Umsetzung der Tabelle unten. Wer dort etwas weglässt, schwächt den einzigen Schutz.

### Passkey-Anmeldung im Detail

| Baustein | Entscheidung |
|---|---|
| Anmeldung | WebAuthn/Passkey, `userVerification: required`, Passkey allein reicht (kein Passwort) |
| Erstes Konto | Einmal per CLI auf der VM: `mc-dashboard add-admin luca` erzeugt einen Einmal-Link (15 min gültig), über den der erste Passkey registriert wird. Keine offene Registrierung |
| Mehrere Passkeys | Mindestens zwei registrieren (z. B. Handy und PC/Passwortmanager). Verwalten und Entfernen im Panel |
| Wiederherstellung | Recovery-Codes (einmal angezeigt, nur Hash gespeichert) und CLI-Reset per SSH (`mc-dashboard add-admin` erzeugt einen neuen Einmal-Link) |
| Sessions | Zufallstoken im Cookie (`Secure`, `HttpOnly`, `SameSite=Strict`), serverseitig in SQLite, Idle 12 h, absolut 7 Tage, Abmelden widerruft |
| CSRF | Token für schreibende Anfragen plus `SameSite=Strict` |
| Rate-Limit | auf Login-Endpunkte |
| Re-Auth | Konsole, Passkey-Verwaltung und Ban/Stopp des Proxys verlangen frische Passkey-Bestätigung (< 5 min) |
| Audit-Log | Wer hat wann Start/Stopp/Whitelist/Befehl ausgeführt |
| Header | CSP, `X-Frame-Options: DENY`, `Referrer-Policy` |

**Domain-Bindung:** Die Relying-Party-ID ist `mc.lucafb.net` (festgelegt), erlaubter Origin `https://mc.lucafb.net`. Ändert sich die Domain später, sind die Passkeys ungültig.

**Zusätzliche Härtung, weil kein vorgeschalteter Schutz existiert:** Caddy setzt HSTS und die Sicherheits-Header. Login-Endpunkte haben Rate-Limit pro IP und global. Registrierung neuer Passkeys nur mit gültigem Einmal-Link oder bei bestehender, frisch bestätigter Sitzung. Fehlgeschlagene Logins erscheinen im Audit-Log. Optional später: Admin-Pfade zusätzlich per Caddy auf bestimmte IP-Bereiche begrenzen, falls du immer von festen Netzen zugreifst.

## 4. Öffentlicher Bereich

### Seiten
- `/`: Name, Verbindungsdaten (Java und Bedrock jeweils `mc.lucafb.net`, Standardports), **laufende Server** (Lobby, Lifesteal, Bedwars: an/aus und Spielerzahl), **Spieler online** mit aktuellem Server
- `/spieler`: Liste und Suche **aller Spieler** mit Bedwars-Kennzahlen (sortierbar)
- `/spieler/<name>`: Profil mit Statistiken, Skin-Kopf (Java über Mojang, Bedrock-Spieler über Geyser-Skin-API)
- `/bedwars`: Bestenlisten (Siege, Kills, Final Kills, Betten, Spiele, K/D, Siegquote), Filter Java/Bedrock
- (später) Lifesteal: Herzen-Rangliste aus LifeStealZ (Datenquelle noch zu klären)

### Datenquelle (geklärt)
Laut NewBedwars-Doku und Repo ([`l299l/NewBedwars-Free`](https://github.com/l299l/NewBedwars-Free)) liegt die Statistik bei `Storage.Type: MYSQL` in der gemeinsamen MariaDB:

- Tabelle `nbw_player_stats`: `uuid`, `name`, `wins`, `losses`, `kills`, `deaths`, `final_kills`, `beds_broken`, `games_played`.
- Tabelle `nbw_player_data`: `uuid`, `name`, `language`, `fast_buy`, `updated` (nicht öffentlich anzeigen).
- Die Doku empfiehlt ausdrücklich, `nbw_player_stats` direkt auszulesen. Die Website tut das mit einem eigenen Benutzer, der nur `SELECT` auf diese Tabelle hat.

**Was daraus folgt:**
- Verfügbar: Bestenlisten nach Siegen, Kills, Final Kills, Betten, Spielen, abgeleitet K/D, Siegquote (W/L), FKDR, Spielerprofile.
- **Nicht verfügbar:** Rundenverlauf (letzte Runden) und Spielzeit, denn gespeichert werden nur Summen pro Spieler. Die ursprünglich geplante Seite „letzte Runden“ entfällt in v1.
- Wenn du Rundenverlauf willst: ein kleines eigenes Plugin auf dem `bedwars`-Server, das das Bukkit-Event `GameEndEvent` (Gewinner) abfängt und Runden in eine eigene Tabelle schreibt. Das ist Zusatzaufwand und nicht Teil von v1.
- Die Doku nennt auch PlaceholderAPI-Platzhalter für Bestenlisten (`%newbedwars_top_wins_1_name%` usw.). Die Website braucht sie nicht, sie lesen direkt aus der DB.
- Noch im Test zu prüfen: wie `losses` und `games_played` gezählt werden (nicht explizit dokumentiert) und welcher Index für die Sortierung sinnvoll ist.

Bedrock-Spieler werden an Floodgate-Präfix/UUID erkannt und in der Anzeige gekennzeichnet.

### Betrieb
- **Keine Datenerhebung über Besucher (entschieden):** Die öffentlichen Seiten setzen keine Cookies, nutzen kein Tracking und laden nichts von Dritten (Schriften, Skripte lokal). Zugriffe auf die öffentlichen Seiten werden nicht protokolliert (Caddy-Zugriffslog für diese Routen aus). Das Rate-Limit arbeitet nur im Arbeitsspeicher und speichert keine IPs dauerhaft. Spielerköpfe lädt und cached der Server selbst, damit keine Besucher-IP an Mojang oder Geyser geht. Nur im Admin-Bereich gibt es Cookies und Anmeldeprotokolle mit IP, das ist für die Sicherheit nötig.
- Öffentliche Antworten werden 30–60 s gecacht (Last und Missbrauch).
- Gezeigt werden alle Spieler, die gerade im **Netzwerk** sind, und die **Statistik** aller Spieler (Name, Statistikwerte). Keine IPs, kein Verlauf der Anmeldezeiten.
- Ob ein Impressum nötig ist, ist eine rechtliche Frage und hier nicht beantwortet.
- Serverstatus öffentlich nur als Anzahl und Zustand, keine internen Details (Ports, RAM).

## 5. Admin-Funktionen im Detail

### 5.1 Start/Stopp
- systemd per D-Bus oder `systemctl`. Der Admin-Dienstnutzer bekommt per **polkit-Regel** ausschließlich `start/stop/restart/status` auf die Minecraft-Units, keine Root-Rechte.
- Sauberer Stopp: RCON `say`-Warnung, `save-all`, `stop`, Timeout, dann systemd-Stopp. Bestätigung, wenn Spieler online sind.
- `proxy` stoppen wirft alle raus: eigene Warnung. `lobby` und `proxy` sollen normalerweise laufen, `lifesteal` und `bedwars` sind die Kandidaten zum Sparen von RAM.
- Zustände: `inactive`, `starting`, `running` (RCON antwortet), `stopping`, `failed`.
- **Sollzustand:** Das Panel merkt sich je Backend, ob es laufen soll. Nach dem Nachtneustart (04:00) starten Proxy und Lobby immer, die übrigen Backends nur, wenn sie vorher liefen. Proxy und Lobby sind „immer an“ und lassen sich nur nach zusätzlicher Bestätigung stoppen.
- Zeigt außerdem den Zustand des Nachtneustarts (letzter Lauf, Rückfall ja/nein) und Plattenbelegung.
- Obergrenzen (Netzwerk 50, Lobby 40, Bedwars 24, Lifesteal 30) sind hier einstellbar, wirksam nach Neustart des jeweiligen Backends.

### 5.2 Auslastung
- CPU/RAM je Server aus systemd (`MemoryCurrent`, `CPUUsageNSec`), Abtastung 5 s, Verlauf 24 h in SQLite (1-Minuten-Aggregate).
- VM gesamt: `/proc/meminfo`, `/proc/stat`, Plattenbelegung.
- TPS/MSPT per RCON (`tps`/`mspt`).
- Kacheln mit Balken und kleinem Verlauf. Kein Prometheus/Grafana (zu schwer für die VM).

### 5.3 Spieler
- Online-Liste je Server über RCON `list`. Netzwerkweit über Velocity.
- Kick, Ban, Op, Nachricht (RCON, ins Audit-Log).
- Spielerzahl über Zeit (aus dem Messwertpuffer). Bedrock-Spieler markiert.

### 5.4 Konfiguration

| Einstellung | Wie | Wirkung |
|---|---|---|
| Whitelist (Add/Remove) | Gilt **nur für Lifesteal** (Lobby und Bedwars sind offen). Liste in SQLite, schreibt `whitelist.json` von Lifesteal, dann RCON `whitelist reload` | live, auch bei gestopptem Backend (Datei) |
| Bedrock in der Whitelist | Gamertag → XUID → Floodgate-UUID (Geyser-API), Eintrag mit Präfix | live |
| Ops | RCON `op`/`deop` bzw. `ops.json` | live |
| Schwierigkeit, Gamerules | RCON | live |
| Whitelist ein/aus | RCON `whitelist on/off` | live |
| MOTD, Max-Spieler | Laufzeit-Konfig, angewendet beim nächsten Start | Neustart nötig, UI weist darauf hin |

Das Panel ändert **nicht** Versionen, Plugins, Ports oder JVM-Flags. Das bleibt in Nix (Repo). Dateien, die das Panel schreibt (`whitelist.json`, `ops.json`), dürfen nicht von nix-minecraft als read-only-Symlink verwaltet werden.

### 5.5 Konsole
- Befehl senden (RCON) mit Antwort. Live-Log per SSE aus `latest.log` bzw. `journalctl -f`. Nur mit frischer Passkey-Bestätigung.

### 5.6 NewBedwars-Panel unter `/admin/bedwars/`

> **Stand 2026-12-12:** Der Unterpfad funktioniert nicht (absolute Pfade im Panel), es gilt die Unterdomain `bd.mc.lucafb.net`. Siehe `docs/phase-0-klaerungen.md`. Die Überlegungen zum Unterpfad unten sind überholt.

Quelle: [Panel-Doku](https://l299l.github.io/NewBedwars-Free/panel/) von NewBedwars.

**Was das Panel ist:** ein eigenes Addon-Jar `NewBedwars-Panel-<version>.jar` neben `NewBedwars-<version>.jar` in `plugins/` (gleiche Version). Es läuft **im Paper-Server** mit eingebautem Webserver (JDK-Modul `jdk.httpserver`), ohne Datenbank, Standardport 8150, ab NewBedwars 2.9-beta (die Doku nennt an einer Stelle auch 2.8-beta, widersprüchlich).

**Was es kann:** Dashboard aller Arenen mit Status, Spielern, Phase, Restzeit, Teams, Betten, TPS und Speicher. Spielsteuerung je Arena (Countdown starten, sofort starten, Phase überspringen, Unentschieden, stoppen, stoppen und zurücksetzen, Broadcast). Spielprotokoll je Arena (nur im RAM). Arenen verwalten (aktivieren, Backup, Wiederherstellen, Karte zurücksetzen, Kopieren, Export/Import als Zip, Löschen). Statistiken und Bestenlisten. Shop- und Spielmodus-Editor. Kick/Ban gibt es dort laut Doku nicht (das macht unser Panel).

**Netzwerk:** Ein Panel zeigt standardmäßig nur den eigenen Server. Für „alle laufenden Runden“ braucht es:
- auf `lobby`: `Network.Role: GATEWAY` und unter `Network.Peers` einen Eintrag je Game-Server (`Url`, `Fingerprint`)
- auf `bedwars` (und jedem weiteren Game-Server): ebenfalls das Panel-Jar mit `Network.Role: NODE`
- auf beiden dasselbe `Network.Secret` (mind. 32 Zeichen, agenix), Anfragen sind HMAC-SHA256-signiert
- Konten existieren nur auf dem Gateway (`lobby`). Das Panel erreichst du also nur über `lobby`.

**Einbindung unter Unterpfad (Risiko):** Die Doku zeigt Reverse-Proxy-Beispiele (nginx, Caddy) nur für den Wurzelpfad `/`. Eine Base-Path-Option gibt es nicht, zu absoluten Links und zum Live-Protokoll (WebSocket/SSE) steht nichts dort. Ob `/admin/bedwars/` funktioniert, ist **ungetestet**. Plan:
1. Caddy `handle_path /admin/bedwars/*` mit `reverse_proxy 127.0.0.1:8150` (entfernt den Präfix). Testen, ob Seiten, Assets und Live-Updates laden.
2. Falls absolute Links brechen: Fallback ist eine **Subdomain** `bd.mc.lucafb.net` (Wildcard-Zertifikat deckt sie ab, Caddy routet nach Host), ebenfalls hinter der Passkey-Prüfung. Das Panel läuft dann ohne Unterpfad. Der Link im Admin-Panel bleibt „Bedwars“.

**Absicherung (zwei Schichten):**
1. **Passkey vor dem Panel:** Caddy `forward_auth` fragt vor jeder Anfrage an `/admin/bedwars/*` bei `mc-admin` (`/api/admin/auth-check`) nach, ob eine gültige Passkey-Session besteht. Ohne Session erreicht niemand das Panel (Login-Weiterleitung). Das Panel selbst sieht nur authentifizierten Verkehr.
2. **Eigenes Panel-Login:** NewBedwars-Panel kennt nur **Benutzername und Passwort** (PBKDF2, Rollen `admin`/`staff`, Sperre nach 5 Fehlversuchen, Sitzung 30 min Idle/12 h, CSRF) und **keine Passkeys**. Das bleibt als zweite Schicht bestehen. Konto per Konsole anlegen: `nbwpanel user create <name> admin` (Einmalpasswort wird nur einmal angezeigt, beim ersten Login ändern). Ein Passwortmanager-Eintrag genügt, solange die erste Schicht (Passkey) vorgeschaltet ist.

**Konfiguration des Panels (`plugins/NewBedwars-Panel/config.yml`):** `Bind: 127.0.0.1`, `Port: 8150`, `Https.Enabled: false` (TLS macht Caddy), `TrustProxyHeaders: true` (nur hier zulässig, weil der Port nur von Caddy erreichbar ist; Caddy muss `X-Forwarded-*` selbst setzen und eingehende Werte überschreiben, sonst kann man die Login-Sperre per gefälschter IP umgehen). Schlüssel für die Kontendatei `NBW_PANEL_KEY` (32 Byte Base64) als agenix-Secret, per Umgebungsvariable an die Unit. `Upload.MaxMegabytes` (Standard 512) und Caddy-Limit abstimmen, große Zip-Uploads brauchen lange Timeouts. Die Panel-Peers `lobby` ↔ `bedwars` sprechen untereinander über localhost (Fingerprint-Pinning der Peer-Zertifikate, im Test prüfen, ob `NODE` dafür `Https.Enabled: true` behalten muss, während `GATEWAY` hinter Caddy auf `false` steht).

**Nicht dokumentiert, im Test klären:** Panel-Version (nur `<version>` genannt), Unterpfad, Live-Protokoll, ob RCON-Befehle `nbwpanel ...` als Konsole ausführbar sind (sonst über `mc-console` oder die Servers-eigene Konsole).

## 6. Nix-Integration (geplant)

- Zwei Units, `mc-web` (öffentlich, **keine** Zusatzrechte, nur lesend auf Statistikquelle) und `mc-admin` (festes Nutzerkonto in Gruppe `minecraft`, RCON-Zugriff, polkit für die Units). Härtung: `ProtectSystem=strict`, `NoNewPrivileges`, `PrivateTmp`, `ReadWritePaths` minimal.
- Beide lauschen nur auf `127.0.0.1` (`:8080` öffentlich, `:8081` admin). Davor steht **Caddy** (`services.caddy`) für `mc.lucafb.net`. Die Zertifikate holt nicht Caddy selbst, sondern NixOS `security.acme` per DNS-01 über die Cloudflare-API (siehe Netzwerk-Plan, Abschnitt „Zertifikate“). Caddy bindet sie per `tls <cert> <key>`. Routen in dieser Reihenfolge: `/admin/bedwars/*` (mit `forward_auth` → `mc-admin`) → `127.0.0.1:8150`, `/admin* /api/admin*` → `localhost:8081`, alles andere → `localhost:8080`. Dazu HSTS und Sicherheits-Header.
- **Warum nicht der Cloudflare Tunnel:** `mc.lucafb.net` muss für Java und Bedrock ein A-Record auf die VM-IP sein („DNS only“). Eine Tunnel-Route auf demselben Namen wäre eine proxied CNAME, die daneben nicht bestehen kann. Der vorhandene Tunnel bleibt für `vm.lucafb.net` und Navidrome. Ports 80 und 443 müssen in der Oracle Security List und in `networking.firewall.allowedTCPPorts` offen sein.
- Reale Client-IP: Caddy sieht sie direkt (kein Cloudflare davor), die App liest sie aus `X-Forwarded-For` von Caddy.
- RCON je Server: `enable-rcon=true`, eigener Port pro Server, Passwort aus agenix (`rcon-password`), nur localhost.
- agenix-Secrets: `rcon-password`, `dashboard-session-key`, `floodgate-key`, `luckperms-db-password`, `newbedwars-db-password`, `website-db-password` (nur lesend), `cloudflare-dns-token` (nur DNS-Bearbeitung der Zone `lucafb.net`), `nbw-panel-key`, `nbw-network-secret`.
- Eintrag in `hosts/oracle/default.nix`.

## 7. Phasen

1. **Gerüst:** Go-Projekt, SQLite, Nix-Paket, `mc-web` mit Statusseite (Mock-Daten), Caddy mit TLS für `mc.lucafb.net`.
2. **Admin-Login mit Passkeys:** WebAuthn-Registrierung per Einmal-Link, Login, Sessions, CSRF, Rate-Limit, Recovery, Audit-Log. Erst danach kommen gefährliche Funktionen.
3. **Start/Stopp** und Statusanzeige (polkit, getrennte Unit).
4. **Auslastung und Spieler** (RCON, cgroups, Verlauf).
5. **Whitelist und Konfiguration**, Konsole.
5b. **NewBedwars-Panel** einbinden: `forward_auth`, Unterpfad `/admin/bedwars/` testen (sonst Subdomain), Gateway/Node-Netzwerk, Panel-Konto.
6. **Öffentliche Bedwars-Statistik** aus `nbw_player_stats` (braucht MariaDB und NewBedwars mit `MYSQL` aus dem Netzwerk-Plan, Phase 3), Spielerprofile.
7. Härtung und Tests (Login-Flow, Rate-Limit, Rechtetrennung öffentlich/Admin, Passkey-Wiederherstellung).

## 8. Risiken

- **Öffentlich erreichbares Admin-Panel mit Start/Stopp und Konsole:** höchstes Risiko. Gegenmaßnahmen: Passkeys (einziger Schutz, kein Cloudflare davor), getrennte Unit mit Minimalrechten, polkit, kein Shell-Zugriff, Rate-Limit, Audit.
- **Kein Cloudflare-Schutz für die Website:** Die VM-IP ist durch den Spielserver ohnehin bekannt. Ein DDoS auf 80/443 trifft die VM direkt.
- **Passkey-Verlust:** mindestens zwei Passkeys, Recovery-Codes, SSH-Notweg.
- **Domain-Bindung der Passkeys** (siehe Abschnitt 3).
- **RCON ist unverschlüsselt:** nur localhost, starkes Passwort.
- **Statistik nur Summen:** keine Rundenhistorie, keine Spielzeit (NewBedwars speichert das nicht).
- **NewBedwars-Panel ist ein zweites Admin-System** mit eigenem Login (nur Passwort) und kann Arenen löschen und Dateien importieren. Deshalb nur hinter der Passkey-Schicht erreichbar (kein direkter Port, Bind `127.0.0.1`). `TrustProxyHeaders: true` ist nur sicher, wenn nichts außer Caddy den Port erreicht.
- **Unterpfad-Betrieb ungetestet** (siehe 5.6), Fallback Subdomain.
- **MariaDB-Ausfall:** Statistikseite zeigt dann „nicht verfügbar“ statt Fehler, das Admin-Panel meldet es.
- **Whitelist:** gilt nur für Lifesteal, SQLite ist die Quelle der Wahrheit, beim Serverstart und bei jeder Änderung wird `whitelist.json` neu geschrieben.
- **Offene Lobby und Bedwars:** jeder mit Java- oder Bedrock-Konto kann beitreten, daher Obergrenzen und Verbindungsdrosselung (Netzwerk-Plan, Abschnitt 3).
- **Öffentliche Seite als Angriffsfläche:** nur lesend, gecacht, Rate-Limit, keine Verbindung zu systemd/RCON.

## 9. Offene Entscheidungen

1. **Stack:** Go + htmx (Empfehlung) oder Python/FastAPI?
2. **Rundenverlauf** auf der Website (letzte Runden, Spielzeit): braucht ein eigenes kleines Plugin auf `bedwars`. In v1 nicht enthalten, später möglich?
3. **Mehrere Admins/Rollen** in v1 oder später (Empfehlung: später).
4. **Auto-Start auf Anforderung** (Spieler wählt gestoppten Server): nicht in v1.

5. **Unterpfad oder Subdomain** für das NewBedwars-Panel, falls der Unterpfad nicht sauber läuft (`/admin/bedwars/` bevorzugt).

8. **Benachrichtigung aufs Handy** (Rückfall, Backup-Fehler, volle Platte, Zertifikatsfehler): Weg noch offen (Vorschlag ntfy.sh).

**Entschieden:** Hostname `mc.lucafb.net` für Java, Bedrock und Website ([ADR 0001](adr/0001-direkter-betrieb-ohne-schutzdienst.md)). Nur Passkeys, kein Cloudflare Access. Statistik aus der gemeinsamen MariaDB. Website direkt über Caddy statt Tunnel.
