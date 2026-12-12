# Phase-0-Klärungen

Stand: 2026-12-12. Antworten auf die offenen Fragen aus `docs/minecraft-spec.md` (Abschnitt „Noch offen“), ohne die Handy-Benachrichtigung. Belegt aus Primärquellen; was sie nicht eindeutig beantworten, ist als **ungeprüft** markiert und gehört in die Abnahme (Ticket 22) oder das genannte Ticket.

## Kurzfassung

| Frage | Antwort | Folge fürs Spec |
|---|---|---|
| Geyser-Transport | `bedrock.transport: nethernet` (Standard); RakNet-only gibt es nicht mehr | RakNet nicht parallel nötig; Signaling hinter Caddy mit `bedrock.port: 19133`, `webrtc-port: 19132` |
| Floodgate mit NetherNet | keine transportabhängige Einstellung gefunden | **ungeprüft**, in Ticket 05 testen |
| Bedwars-Panel im Unterpfad | **funktioniert nicht** ohne Umschreiben der Antworten | **Rückfall auf Unterdomain** |
| Paper-Version | **26.3** für alle Backends (NewBedwars und LifeStealZ laufen dort) | **Paper 26.x braucht JDK 25**, nicht JDK 21 |
| Zertifikatsmodul und Kontaktadresse | Adresse nicht zwingend, `acceptTerms` schon | Adresse bleibt trotzdem gesetzt |
| `losses` / `games_played` | Zählung am Rundenende, Details unten | Statistik-Seiten können sich darauf verlassen |

## 1. Geyser: Transport und Verhalten unter Velocity

**Antwort.**
- Der Schlüssel heißt `bedrock.transport` mit den Werten `nethernet`, `both`, `raknet`. Der Standard im aktuellen Quellcode ist `nethernet`. Eine Konfiguration mit `transport: raknet` wird beim Start auf `nethernet` umgestellt, und Geyser meldet im Log, dass „Raknet-only“ entfernt wurde.
- **RakNet parallel ist nicht nötig.** `both` existiert, verlangt aber zwei getrennte UDP-Ports (`bedrock.port` und `bedrock.webrtc-port`). Der Geyser-Blog nennt die Umstellung: Bedrock-Clients hören ab Bedrock 26.40 auf, RakNet zu sprechen.
- NetherNet braucht zusätzlich zum UDP-Port einen **TCP-Port für das Signaling**. Standardmäßig ist es derselbe Port wie `bedrock.port` (19132). `bedrock.webrtc-port: 0` bedeutet: UDP auf `bedrock.port`.
- Das eingebaute Signaling (`bedrock.signaling.mode: builtin`) kann selbst HTTPS sprechen (`signaling.builtin.https.certificate`). Der Blog nennt als Alternative ausdrücklich einen **Reverse-Proxy vor dem Signaling-Port**. Das passt zum Plan mit Caddy auf TCP 19132.
- **Hinter Caddy** (laut Geyser-Wiki „HTTPS for NetherNet“, Reiter Reverse proxy): `bedrock.port: 19133` (Signaling-TCP, nur lokal) und `bedrock.webrtc-port: 19132` (UDP fürs Spielen). Caddy lauscht auf TCP 19132 und leitet an `127.0.0.1:19133` weiter. `bedrock.address` bleibt `0.0.0.0` (NetherNet funktioniert nicht, wenn Geyser nur auf 127.0.0.1 lauscht). Port 19133 wird nicht geöffnet.
- Caddy muss für diesen Server **HTTP/3 abschalten** (`protocols h1 h2`), sonst belegt es UDP 19132, das Geyser zum Spielen braucht. Die Seiten auf 443 sind davon nicht betroffen, wenn die Einstellung nur den Server auf 19132 trifft (in Ticket 03 prüfen).
- Geyser muss Caddy vertrauen, um die echte Spieleradresse zu sehen: `advanced.bedrock.signaling-trusted-proxies: [127.0.0.1]`.
- `bedrock.signaling.advertise-addresses` bestimmt, welche Adressen Spielern für die WebRTC-Verbindung genannt werden. Für den Plan: `mc.lucafb.net`. Ohne Port gilt der UDP-Port von NetherNet.
- `clone-remote-port` funktioniert nur mit externem Signaling. Auf dem Proxy bleibt es aus.
- Die Spieleradresse ist für die Drosselung pro IP wichtig (Ticket 03/05).

**Quellen.**
- Geyser-Quellcode `GeyserConfig.java`, `ConfigMigrations.java`, Testdateien `core/src/test/resources/configuration/tests/v11-raknet-only-removal.yml` und `v10-signaling.yml` (GitHub `GeyserMC/Geyser`, Zweig `master`, abgerufen 2026-12-12).
- Geyser-Blog „Preparing for NetherNet“: https://geysermc.org/blog/preparing-for-nethernet
- Geyser-Wiki „HTTPS for NetherNet“ (Caddy, Ports, vertrauenswürdige Proxys): https://github.com/GeyserMC/GeyserWebsite/blob/master/wiki/geyser/nethernet-https.mdx
- Geyser-Version auf Modrinth für Velocity: `2.12.2-b1333`, Minecraft-Version 26.3 (API `modrinth.com/v2/project/geyser/version`).

**Betreiber-Hinweis (2026-12-12).** Geyser und Floodgate führen auf ihren Webseiten beide 26.3 als neueste Version. Geyser hinter Velocity und Caddy ist durch die Wiki-Seite oben abgedeckt und gilt als machbar. Die endgültige Bestätigung bringt der Join-Test auf der VM (Ticket 05).

**Folge fürs Spec.** In „Zertifikate und Adresse“ die Zeile „Geyser-Signaling läuft intern auf 19133“ um `bedrock.port: 19133`, `webrtc-port: 19132`, `signaling-trusted-proxies` und „HTTP/3 für den Caddy-Server auf 19132 aus“ ergänzen. „RakNet parallel“ entfällt.

## 2. Floodgate mit NetherNet

**Antwort.** In den gelesenen Quellen steht keine Einstellung, die Floodgate vom Transport abhängig macht. Floodgate (Velocity) ist laut Betreiber-Hinweis auf der Floodgate-Webseite bis 26.3 verfügbar (die Modrinth-Liste nannte nur 26.1.2, die Webseite gilt). Ein ausdrücklicher Beleg für „funktioniert mit NetherNet“ fehlt.

**Quellen.** Geyser-Blog (siehe oben), Modrinth-API für `floodgate`. Ein offenes Problem im Floodgate-Tracker (#691) betrifft Skins auf Velocity, nicht den Transport.

**Ungeprüft.** Bedrock-Beitritt mit Präfix auf Proxy und Backends. Ticket 05 testet das echt.

## 3. Bedwars-Panel im Unterpfad `/admin/bedwars/`

**Antwort: Der Unterpfad funktioniert nicht ohne Umbau. Rückfall auf die Unterdomain.**

Belege aus dem Quellcode des Panels (`newbedwars-panel`, Version 2.9-beta):
- `index.html` bindet Ressourcen mit **absoluten Pfaden** ein: `/favicon.svg`, `/style.css`, `/app.js`. Auch `app.js` ruft `/api/...` und `/i18n/<sprache>.json` absolut auf. Das Panel kennt keine Pfadvorgabe (kein `BasePath`, kein `<base>`).
- Die Doku zeigt als Reverse-Proxy-Beispiel nur eine **eigene Domain** (`panel.example.com` → `127.0.0.1:8150`), nie einen Unterpfad.
- Mit `/admin/bedwars/` als Präfix würde Caddy die Seite zwar ausliefern (mit `uri strip_prefix`), aber der Browser holt `/app.js` und `/api/...` von der Wurzel von `mc.lucafb.net`, wo die öffentliche Website liegt. Das ließe sich nur mit Umschreiben der HTML- und JS-Antworten beheben (ein nicht mitgeliefertes Caddy-Modul) oder durch Reservieren der Wurzelpfade `/api/`, `/app.js` usw. für das Panel. Beides ist fragil.
- Das Sitzungs-Cookie heißt `__Host-nbw` mit `Path=/` (setzt `X-Forwarded-Proto: https` voraus). Auf einer eigenen Unterdomain passt das ohne Änderung.

**Live-Übertragung.** Es gibt **kein WebSocket und kein Server-Sent-Events**. Das Panel fragt in kurzen Abständen per HTTP ab (`GET /api/dashboard?rev=<Zahl>`, Wiederholung per Timer). Ein normaler Reverse-Proxy genügt, keine besonderen Streaming-Einstellungen. Der `proxy_read_timeout 600s` in der Doku betrifft nur große Upload- und Export-Vorgänge.

**Panel-Version.** `NewBedwars-Panel` ab 2.7-beta, aktuell **2.9-beta** (veröffentlicht 2026-12-08), muss dieselbe Version wie NewBedwars haben. Paper 1.21.4 bis 26.x.

**Peer-Verbindung Gateway/Node.**
- Gateway auf der Lobby (`Network.Role: GATEWAY`), Node auf Bedwars (`Network.Role: NODE`), gleiches `Network.Secret` (mindestens 32 Zeichen, `/nbwpanel network secret` erzeugt eines).
- Die Panels sprechen **direkt per HTTPS miteinander, nicht über den Velocity-Proxy**. Jedes Panel braucht einen eigenen Port (z.B. Lobby 8150, Bedwars 8151). Das Gateway muss den Port des Nodes erreichen, der Node-Port bleibt für alle anderen gesperrt.
- `Network.Peers` auf dem Gateway: `<server-id>: {Url, Fingerprint}`. Die Schlüssel sind die Servernamen aus dem Proxy. Zertifikat: Standard ist ein selbstsigniertes Zertifikat mit „Trust on first use“, alternativ `Fingerprint` oder `Fingerprint: system`. Auf demselben Rechner sind `http://`-URLs erlaubt (mit Warnung).
- Die Uhren der beiden Server dürfen höchstens eine Minute auseinanderliegen (hier unkritisch, eine VM).
- Der Passwort-Login des Panels bleibt bestehen (zweite Schicht, wie im Spec). Konten werden in der Konsole angelegt: `nbwpanel user create <name> admin`.

**Quellen.** `docs/panel.md`, `CHANGELOG.md` und `newbedwars-panel/src/main/resources/web/{index.html,app.js,live.js}`, `web/PanelServer.java`, `web/SessionCookie.java` im Repository `l299l/NewBedwars-Free` (Zweig `master`, 2026-12-12).

**Folge fürs Spec / Tickets.** In „Weboberflächen“ steht dann nicht mehr „ungetestet“, sondern: Unterdomain, z. B. `bedwars.mc.lucafb.net` (der Platz dafür ist durch das Wildcard-Zertifikat schon vorgesehen), Caddy leitet vollständig auf `127.0.0.1:<Port>` weiter, vorgeschaltet die Passkey-Prüfung. Die Panel-Konfiguration: `Bind: 127.0.0.1`, `Https.Enabled: false`, `TrustProxyHeaders: true`. Ticket 16 (Pfad `/admin/bedwars/`) braucht eine entsprechende Änderung, und das Glossar-Wort „unter dem Admin-Panel“ passt nur noch inhaltlich (Link aus dem Admin-Panel), nicht mehr als Adresse.

## 4. Paper-Version

**Antwort: 26.3 für alle Backends.**

| Komponente | Unterstützt | Quelle |
|---|---|---|
| NewBedwars 2.9-beta (inkl. Panel) | Paper 1.21.4 bis 26.x (README), 26.3 genannt | README und CHANGELOG, `l299l/NewBedwars-Free` |
| LifeStealZ 2.21.1 | Paper/Purpur 1.21.4 bis **26.3** (neueste Version, bis 26.3 gelistet) | Modrinth-API `lifestealz` |
| Paper 26.3 | Status SUPPORTED, neueste Build-Nummer 273 | PaperMC-Fill-API |
| Paper 26.4 | SUPPORTED, aber erst Build 64 | PaperMC-Fill-API |
| Geyser (Velocity) | bis 26.3 (Webseite und Modrinth) | Geyser-Webseite, Modrinth-API |
| Floodgate (Velocity) | bis 26.3 (Webseite, Betreiber-Hinweis; Modrinth-Liste nannte nur 26.1.2) | Floodgate-Webseite |

Entscheidung des Betreibers: Lifesteal und Bedwars laufen jeweils auf der **neuesten Version, die ihr Plugin erlaubt**. Im Moment ist das für beide 26.3 (NewBedwars erlaubt 26.4, LifeStealZ nur bis 26.3; 26.4 ist neu). Beide Server laufen auf getrennten Paper-Prozessen und dürfen später auseinanderlaufen. Die Lobby folgt dem Bedwars-Server, weil NewBedwars „in gleicher Version auf jedem Server“ verlangt (gemeint ist die Plugin-Version, siehe README).

**Wichtige Abweichung vom Spec.** Paper 26.3 und 26.4 verlangen laut API **Java 25 als Minimum**. Das Spec sieht „JDK 21 für Paper, JDK 25 für Velocity“ vor. Das muss auf JDK 25 für alle Prozesse geändert werden. Das passt zu Velocity 4.x („Java 25“) und zu NewBedwars (Bytecode für Java 21, läuft auf 25). nixpkgs bietet `jdk25` (25.0.5) im aktuellen Stand des Flakes. Zusätzlich stimmt die Spec-Zeile „Eine Minecraft-/Paper-Version für alle“ nicht mehr: Version pro Backend, derzeit überall 26.3.

**Offen.** Dass Geyser und Floodgate unter Velocity mit 26.3-Clients zusammenspielen, zeigt erst der Join-Test (Ticket 05).

## 5. NixOS-Zertifikatsmodul und Kontaktadresse

**Antwort: Die Kontaktadresse ist nicht zwingend.** Im nixpkgs-Stand dieses Flakes (`d4f25a3e…`) ist `security.acme.defaults.email` standardmäßig `null`. Ist keine Adresse gesetzt, benutzt das Modul für `lego` den Platzhalter `noemail@example.com`. **Zwingend ist `security.acme.acceptTerms = true`**: eine Assertion bricht den Bau sonst ab.

**Quelle.** `nixos/modules/security/acme/default.nix` im Flake-Eingang `nixpkgs` (Zeilen mit `placeholderEmail`, `email`-Option und `acceptTerms`-Assertion; lokal gelesen).

**Folge.** `lets-encrypt@lucafb.net` bleibt im Spec stehen, weil sie Ablaufwarnungen von der CA ermöglicht. Fällt die Adresse später weg, bricht nichts.

## 6. NewBedwars: Zählung von `losses` und `games_played`

**Antwort.** Die Tabelle `nbw_player_stats` hat die Spalten `uuid`, `name`, `wins`, `losses`, `kills`, `deaths`, `final_kills`, `beds_broken`, `games_played`. Das Plugin **addiert** nur (`wins = wins + 1`) und schreibt nie zurück, mehrere Server können also gleichzeitig in dieselbe Datenbank schreiben. Gezählt wird **am Rundenende**, laut Changelog gilt:
- Sieg und Niederlage werden am Rundenende vergeben. Final-getötete Mitglieder des Gewinner-Teams bekommen den Sieg (seit 2.8-beta), ein zurückgekehrter Gewinner keine Niederlage.
- Wer ausgeschieden ist oder dessen Wiederbeitrittszeit abgelaufen ist, bekommt Kills, Tode, **Niederlage und Spiel** am Rundenende gutgeschrieben (seit 2.6-beta). Wer das Spiel verlässt, bekommt ebenfalls eine Niederlage. Wie genau „alle anderen“ Teilnehmer gezählt werden, steht nicht ausdrücklich in der Doku.
- Unentschieden (Spiel endet ohne Gewinner, z. B. alle verlassen oder `GAME_END:MOST_KILLS` mit Gleichstand) werden als „draw“ beendet. Die Doku nennt keine ausdrückliche Regel, ob dabei `losses` oder nur `games_played` steigt.

**Quellen.** `docs/storage.md` und `CHANGELOG.md` (Einträge 2.6-beta, 2.8-beta) im Repository `l299l/NewBedwars-Free`.

**Ungeprüft.** Der Quellcode der Zählung selbst war nicht abrufbar (die GitHub-Codesuche braucht eine Anmeldung). Der Fall „Unentschieden“ und „Spieler tritt vor Rundenende bei und geht wieder“ sollte in der Abnahme (Ticket 22) mit einer echten Runde geprüft werden.

**Folge.** Winquote = `wins / games_played`, nicht `wins / (wins + losses)`, solange der Unentschieden-Fall offen ist. Die öffentliche Statistik-Seite (Ticket 09) liest `nbw_player_stats` mit dem nur lesenden Benutzer, wie im Spec vorgesehen.

## Gesamtfolgen für das Spec (noch nicht eingearbeitet)

1. JDK 25 für alle Java-Prozesse statt JDK 21 für Paper (Abschnitt „Betrieb“).
2. Eine Paper-Version pro Backend, derzeit 26.3 überall (Abschnitt „Aufbau des Netzwerks“).
3. Bedwars-Panel auf Unterdomain statt `/admin/bedwars/` (Abschnitt „Weboberflächen“, Ticket 16, Abnahme-Checkliste in Ticket 22).
4. Geyser-Signaling hinter Caddy über `bedrock.port: 19133` und `webrtc-port: 19132`, HTTP/3 für den Caddy-Server auf 19132 aus, kein RakNet (Abschnitt „Zertifikate und Adresse“, Tickets 03 und 05).
5. „Noch offen“ im Spec verweist auf diese Notiz (bis auf den Weg der Handy-Benachrichtigung).
