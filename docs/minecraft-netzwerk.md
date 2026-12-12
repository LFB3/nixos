# Minecraft-Netzwerk auf der Oracle-VM (Plan)

> **Status: nur Planung.** Nichts davon ist implementiert. Stand: 2026-12-10.
> Gehört zusammen mit [`minecraft-dashboard.md`](minecraft-dashboard.md).

## 1. Ziel

Ein Minecraft-Netzwerk komplett auf dem Host `oracle` (ARM, 4 OCPU, 24 GB RAM, Always-Free-Limit):

| Server | Software | Aufgabe |
|---|---|---|
| `proxy` | Velocity + Geyser + Floodgate + LuckPerms + NewBedwars-Proxy | einziger öffentlicher Einstiegspunkt (Java und Bedrock), verteilt Spieler |
| `lobby` | Paper + Floodgate + LuckPerms + NewBedwars (Modus `LOBBY`) + NewBedwars-Panel (`GATEWAY`) | Hub, Arenenwähler (`/bw join`), Web-Panel für alle Runden |
| `lifesteal` | Paper + Floodgate + LuckPerms + LifeStealZ | Lifesteal-SMP |
| `bedwars` | Paper + Floodgate + LuckPerms + NewBedwars (Modus `GAME`) + NewBedwars-Panel (`NODE`) + Bedwars-Map | Arenen |
| `mariadb` | MariaDB (`services.mysql`, nur localhost) | gemeinsame Datenbank für LuckPerms und NewBedwars |

Alle Spieler verwenden dieselbe Adresse **`mc.lucafb.net`**: Java auf 25565/TCP, Bedrock auf 19132/UDP (Standardport, muss nicht eingegeben werden, nur beim Hinzufügen eines Servers in Bedrock ist `19132` das Vorgabefeld). Beide Protokolle landen im Velocity-Prozess. Die Backends lauschen auf `127.0.0.1` und sind von außen nicht erreichbar.

## 2. Vorgeschichte im Repo

Ein Lifesteal-Server (Paper 26.3, LifeStealZ, Geyser/Floodgate, restic-Backup, `mc-console`-Skripte) existierte schon auf `oracle`. Er wurde in Commit `4139682` wieder entfernt. Wiederverwendbar über `git show 7c0d2b9`:

- `modules/nixos/server/minecraft/minecraft.nix`: Paper-Setup, Aikar-Flags, gepinnte Plugins per `fetchurl`
- `plugins/LifeStealZ/config.yml` und `items.yml`: fertige Lifesteal-Regeln
- `backup.nix`: restic alle 6 h
- `GLOSSARY.md`: Begriffe der Lifesteal-Regeln

Als Basis dient wie damals [`nix-minecraft`](https://github.com/Infinidoge/nix-minecraft) (Flake-Input, Overlay, `services.minecraft-servers`). Es bietet auch `velocityServers.velocity`. Ein Beispiel für `velocity.toml` damit habe ich nicht gefunden, es muss selbst per `files`/`symlinks` erzeugt werden.

## 3. Architektur

```
Internet ──TCP 25565──► Velocity (proxy)  :25565
                           │  Modern Forwarding (Secret)
        ┌──────────────────┼──────────────────┐
        ▼                  ▼                  ▼
   lobby :25566     lifesteal :25567    bedwars :25568     (127.0.0.1)
   Paper+NewBW      Paper+LifeStealZ    Paper+NewBW
   Modus LOBBY                          Modus GAME

Bedrock ──TCP 19132 (TLS, Signaling)──► Caddy ──► Geyser :19133 (im Velocity-Prozess)
Bedrock ──UDP 19132 (WebRTC, Spieldaten)──► Geyser ──► gleiche Backends

Browser ──HTTPS 443──► Caddy ──► Website :8080 / Admin-Panel :8081 (127.0.0.1)  → siehe minecraft-dashboard.md

MariaDB (127.0.0.1:3306) ◄── LuckPerms (alle 4 Server), NewBedwars (lobby, bedwars, proxy), Website (nur lesend)
```

### Verbindungsplugins („Connector“)

Das, was du als „Connector“ in Erinnerung hast, besteht aus drei Teilen:

1. **Velocity Modern Forwarding**: `player-info-forwarding-mode = "MODERN"` in `velocity.toml` plus `proxies.velocity` (`enabled`, `online-mode: true`, `secret`) in `config/paper-global.yml` jedes Backends. Das Secret kommt aus agenix. Backends laufen mit `online-mode=false`. Ohne korrektes Secret lässt Paper niemanden herein.
2. **NewBedwars-Proxy**: das Velocity-Plugin `NewBedwars-Proxy-<version>.jar`. Es routet Spieler und Partys von der Lobby zur besten freien Arena und blockiert gefälschte Netzwerknachrichten.
3. **Server-Wechsel für den Rest** (Lobby ↔ Lifesteal): Velocity hat `/server <name>` eingebaut. Für Komfort kommt ein kleiner Hub-Befehl dazu (`/lobby`, `/hub`) und im Lobby-Spawn ein NPC/Schilder/Menü, das `/server lifesteal` ausführt. Das Plugin dafür ist noch **offen** (siehe Abschnitt 9).

### Bedrock: Geyser und Floodgate

- **Velocity:** `Geyser-Velocity` und `Floodgate-Velocity`. Geyser lauscht auf UDP 19132 und übersetzt Bedrock → Java. In der Geyser-Config `auth-type: floodgate`.
- **Alle Backends** (lobby, lifesteal, bedwars): zusätzlich `floodgate-spigot` (läuft auf Paper), damit andere Plugins (LifeStealZ, NewBedwars, …) die Floodgate-API nutzen können. Geyser selbst läuft **nur** auf dem Proxy.
- **Gemeinsamer Schlüssel:** Proxy und alle Backends brauchen dieselbe `key.pem`, sonst erkennen die Backends die Bedrock-Daten nicht. Die Datei kommt als agenix-Secret (`floodgate-key`) und wird nach `plugins/floodgate/key.pem` jedes Servers gelegt. Auf dem Proxy `send-floodgate-data: true`.
- **Namen:** Bedrock-Spieler erscheinen mit Präfix (Standard `.`). Das ist bei Whitelist, Ops und Statistik zu beachten. Whitelist-UUIDs für Bedrock stammen von Floodgate (XUID-basiert), nicht von Mojang.
- Die NewBedwars-Menüs (Inventare) müssen mit einem echten Bedrock-Client getestet werden (Phase 3).

### Zertifikate und NetherNet (Bedrock über TLS)

Quellen: [Geyser-Wiki „HTTPS for NetherNet“](https://geysermc.org/wiki/geyser/nethernet-https/), [Geyser-Blog „Preparing for NetherNet“](https://geysermc.org/blog/preparing-for-nethernet).

**Hintergrund:** Bedrock wechselt von RakNet auf NetherNet (Signaling über TCP/HTTP(S), Spieldaten über WebRTC auf UDP). Laut Wiki ist TLS dafür **empfohlen, nicht zwingend**: Ohne HTTPS fragt der Client jeden Spieler beim ersten Join, ob er dem Server vertraut. Mit gültigem Zertifikat entfällt die Abfrage. Weil du genau das willst, wird das Zertifikat besorgt. Zwei Einschränkungen: Spieler müssen sich mit dem **Namen** verbinden (`mc.lucafb.net`), nicht per IP. Und: Das Wiki nennt keine Pflicht für bestimmte Clients (z. B. iOS), nur die Prompt-Vermeidung.

**Version:** Geyser ab Build 1237 unterstützt NetherNet, nicht standardmäßig aktiv, daher in der Config einschalten. Aktuellster Build empfohlen (ab Build 1272 auch HAProxy-Header für NetherNet-Gameplay). Der Blog kündigte an, dass Bedrock 26.60 (geplant 27.10.2026) nur noch NetherNet nutzt. Ob das inzwischen ausgerollt ist, steht nicht in den Seiten, im Test mit aktuellem Bedrock-Client prüfen. Die Erweiterung `GeyserNetherNet` auf GitHub ist **archiviert und experimentell**, sie wird **nicht** benutzt, nur das eingebaute Signaling.

**Zertifikate holen (NixOS-seitig, ohne Caddy-Plugin):**
- `security.acme` mit Let's Encrypt, `dnsProvider = "cloudflare"` (lego), **DNS-01-Challenge**. Das funktioniert, obwohl `mc.lucafb.net` „DNS only“ ist, und braucht keinen offenen Port 80.
- Cloudflare-API-Token mit Berechtigung **Zone → DNS → Bearbeiten**, beschränkt auf die Zone `lucafb.net` (nicht der Tunnel-Token, nicht der Global-Key). Als agenix-Secret `cloudflare-dns-token` mit Inhalt `CF_DNS_API_TOKEN=…`, in `security.acme.certs.<name>.environmentFile`.
- Ein Zertifikat für `mc.lucafb.net` plus Wildcard `*.mc.lucafb.net` (nötig nur für den Subdomain-Fallback des NewBedwars-Panels, sonst weglassen). Erneuerung automatisch (systemd-Timer), `reloadServices = [ "caddy" ]`.
- `security.acme.acceptTerms = true`, Kontakt-Adresse in `security.acme.defaults.email = "lets-encrypt@lucafb.net"` (entschieden, Aliasadresse). Soweit ich weiß, verschickt Let's Encrypt keine Ablaufwarnungen mehr. In Phase 0 prüfen, ob das NixOS-Modul die Adresse zwingend verlangt.

**Geyser über Caddy (Reverse-Proxy-Variante aus dem Wiki):**
- Caddy lauscht auf **TCP 19132 mit TLS** (dasselbe Zertifikat wie für 443) und leitet an Geyser weiter, das auf **19133** gelegt wird (`bedrock.port: 19133`, `signaling-trusted-proxies: [127.0.0.1]` unter `advanced.bedrock`). Port 19133 bleibt zu (weder Oracle noch NixOS-Firewall).
- Spieldaten bleiben **UDP 19132** direkt zu Geyser (`webrtc-port: 19132`, `address: 0.0.0.0`).
- Vorteil gegenüber Geysers eingebautem HTTPS: Die Zertifikatserneuerung muss Geyser nicht neu laden (Wiki: Geyser liest das Zertifikat nur beim Start, `geyser reload` oder Neustart nötig). Das hilft, weil sonst ein Velocity-Neustart bei jeder Erneuerung Spieler kicken würde.
- Alternative (verworfen): Geysers eingebautes HTTPS (`bedrock.signaling.builtin.https.certificate/private-key/password`, PEM oder PKCS12) mit `reload`-Hook nach jeder Erneuerung.

**Offene Punkte (Phase 0/1, im Test klären):**
- Velocity wird im Wiki nicht erwähnt. Geyser-Velocity nutzt dieselbe Geyser-Config, das ist plausibel, aber nicht belegt.
- Der exakte Config-Schlüssel für die Transportwahl (RakNet/NetherNet/`both`) ist in den Seiten nicht genannt. Im Blog heißt es zudem, bei `both` brauchen RakNet und NetherNet **jeweils einen eigenen UDP-Port**. Das passt nicht zur Wiki-Variante (NetherNet auf UDP 19132). Entscheidung: nur NetherNet auf UDP 19132, falls 26.60 schon verbreitet ist, sonst `both` mit zusätzlichem UDP-Port (z. B. 19134) für RakNet.
- Floodgate-Kompatibilität mit NetherNet: keine Angabe, im Test prüfen.

### LuckPerms mit gemeinsamer MariaDB

- **Plugins:** `LuckPerms-Velocity` auf dem Proxy, `LuckPerms-Bukkit` auf lobby, lifesteal und bedwars.
- **Speicher:** auf allen vier `storage-method: MariaDB`, dieselbe Datenbank (`luckperms`), eigener DB-Benutzer. Dadurch gelten Gruppen und Rechte netzwerkweit.
- **Synchronisation:** `messaging-service: sql` (Polling über die DB), kein Redis nötig. Änderungen kommen dadurch nach wenigen Sekunden auf allen Servern an. `/lp networksync` erzwingt es.
- **Server-Kontexte:** `server:` in der LuckPerms-Config je Server eindeutig setzen (`proxy`, `lobby`, `lifesteal`, `bedwars`), damit Rechte pro Server vergeben werden können.
- **Proxy vs. Backend:** LuckPerms auf Velocity regelt nur Proxy-Befehle (z. B. `/server`). Spielrechte werden auf den Backends ausgewertet, dafür sind die Bukkit-Installationen nötig.
- **Bedrock:** Floodgate-Spieler haben Präfix im Namen. Rechte hängen an der UUID, Gruppen werden daher über UUID bzw. `/lp user .Name` vergeben. In der LuckPerms-Config `use-server-uuid-cache` und UUID-Behandlung prüfen (Phase 1, Test mit Bedrock-Konto).
- **Reihenfolge beim Start:** MariaDB muss vor allen Servern laufen (`after`/`requires=mysql.service` an den Minecraft-Units).
- **Zugangsdaten:** Passwort je Datenbank-Benutzer als agenix-Secret. Die Plugin-Konfigs enthalten das Passwort, daher dürfen sie nicht im Nix-Store als Klartext landen. Dateien werden beim Start aus einer Vorlage mit dem Secret erzeugt (Platzhalter `@LUCKPERMS_DB_PASSWORD@`, ersetzt per `ExecStartPre`).

### NewBedwars-Speicherung

- Auf lobby, bedwars und dem Proxy `Storage.Type: MYSQL` (Doku: im Velocity-Netzwerk muss auf jedem Server `MYSQL` stehen). Der Proxy hat eine eigene `mysql:`-Sektion in `plugins/newbedwars-proxy/config.yml`.
- Datenbank `newbedwars`, eigener Benutzer. Tabellen: `nbw_player_data` (`uuid`, `name`, `language`, `fast_buy`, `updated`), `nbw_player_stats` (`uuid`, `name`, `wins`, `losses`, `kills`, `deaths`, `final_kills`, `beds_broken`, `games_played`) und `nbw_servers` (Serverstatus des Netzwerks).
- Es wird nur addiert (`wins = wins + 1`), gleichzeitig endende Spiele überschreiben sich nicht.
- Die Website liest `nbw_player_stats` mit einem eigenen **nur-lesenden** Datenbank-Benutzer. Die Doku empfiehlt dieses direkte Auslesen ausdrücklich.
- **Grenzen:** Gespeichert sind nur Summen pro Spieler. Es gibt **keine Rundenhistorie und keine Spielzeit**. Das Datenmodell lässt sich nur mit zusätzlicher Erfassung erweitern (siehe Dashboard-Dokument).
- Nicht aus der Doku zu klären (im Test prüfen, Quellcode im Repo): ob `losses`/`games_played` pro Runde gezählt werden und wie die JSON-Variante aufgebaut ist (nicht relevant, wir nutzen MariaDB).

### NewBedwars-Panel

Das mitgelieferte Web-Panel (`NewBedwars-Panel-<version>.jar`) läuft im Paper-Prozess auf `lobby` (Gateway) und `bedwars` (Node), nur auf `127.0.0.1`. Zugriff über `https://bd.mc.lucafb.net` mit vorgeschalteter Passkey-Prüfung (Unterpfad geht nicht, siehe `docs/phase-0-klaerungen.md`). Einzelheiten, Netzwerkmodus und Risiken: Dashboard-Dokument, Abschnitt 5.6.

### MariaDB-Betrieb

- `services.mysql` mit `package = pkgs.mariadb`, `bind-address = 127.0.0.1`, kein offener Port.
- Datenbanken `luckperms` und `newbedwars`, Benutzer je Dienst mit Minimalrechten (Website: `SELECT` auf `newbedwars.nbw_player_stats`). `ensureDatabases`/`ensureUsers` in Nix, Passwörter aus agenix per Initialisierungsskript setzen.
- Speicher klein halten: `innodb_buffer_pool_size = 256M`.
- Backup: `mariadb-dump` vor dem restic-Lauf (`services.mysqlBackup` oder eigener Timer).

### Whitelist im Netzwerk

**Entschieden:** Nur **Lifesteal** hat eine **Whitelist** (`white-list=true`, `enforce-whitelist=true`). **Lobby** und **Bedwars** sind für alle offen. Das Admin-Panel pflegt die Liste für Lifesteal (Namen und UUIDs, Bedrock über Floodgate-UUID) und schreibt sie in `whitelist.json` plus RCON `whitelist reload`. Wer nicht auf der Liste steht, kann `/server lifesteal` nicht betreten und bekommt eine Meldung, bleibt aber in der **Lobby**. Details im Dashboard-Dokument.

### Offene Backends: Obergrenzen und Schutz

Weil Lobby und Bedwars jeder betreten darf (Startwerte, später im Admin-Panel änderbar):

- **Spielerobergrenzen:** Netzwerk 50, Lobby 40, Bedwars 24, Lifesteal 30.
- **Verbindungsdrosselung pro IP** am Proxy (Velocity-Einstellung für Login-Rate und Verbindungen pro IP).
- **Lobby ohne Bau-/Abbaurechte** für normale Spieler (LuckPerms-Standardgruppe ohne Block-Rechte, Spawnschutz, Welt auf Adventure bzw. Schutz-Plugin). Konkretes Plugin ist in Phase 1 zu wählen.
- **Online-Modus** bleibt auf dem Proxy an (nur echte Konten), Backends nur über den Proxy erreichbar.
- Kein vorgeschalteter DDoS-Schutz, siehe [ADR 0001](adr/0001-direkter-betrieb-ohne-schutzdienst.md). Der Proxy unterstützt das Proxy-Protokoll per Schalter, damit sich TCPShield später nur für Java nachrüsten lässt.

## 4. Versionen und Anforderungen

Laut NewBedwars-Doku ([Netzwerkmodus](https://l299l.github.io/NewBedwars-Free/network/), [GitHub-Release v2.9-beta](https://github.com/l299l/NewBedwars-Free/releases/latest)):

| Komponente | Anforderung |
|---|---|
| NewBedwars Backend | v2.9-beta (08.12.2026), Paper 1.21.4 oder neuer, Java 21+, **kein Spigot** |
| Netzwerkmodus | ab 2.6-beta; auf **allen** Servern dieselbe NewBedwars-Version |
| Velocity | 4.x, laut Doku **Java 25**. `pkgs.jdk25` (openjdk 25.0.5) ist im gepinnten nixpkgs für aarch64 vorhanden, geprüft |
| Geyser/Floodgate | aktuelle Velocity- bzw. Spigot-Builds, Version beim Pinnen prüfen |
| BungeeCord | nicht unterstützt (egal, wir nutzen Velocity) |
| Datenbank | nicht nötig, MySQL/MariaDB optional (gemeinsame Stats/Leaderboards) |

Die `NewBedwars-Proxy`-jar gibt es nur auf GitHub (Release-Assets von `l299l/NewBedwars-Free`). Sie wird per `fetchurl` mit Hash gepinnt, exakt in der Version der Backends.

LifeStealZ lief bisher auf Paper 26.3. Wenn Lifesteal, Lobby und Bedwars auf derselben Paper-Version laufen sollen, passt 26.x zu NewBedwars (Ziel 1.21.4–26.x). Das ist zu bestätigen. Geyser läuft jetzt auf Velocity statt auf Paper, Floodgate auf Velocity und allen Backends.

## 5. RAM- und CPU-Budget (24 GB, 4 Kerne)

| Dienst | Heap | Gesamt ca. (Heap + Off-Heap) | Immer an? |
|---|---|---|---|
| Velocity | 512 MB | 0,8 GB | ja |
| lobby | 2 GB | 3 GB | ja |
| lifesteal | 6 GB | 7,5 GB | per Dashboard |
| bedwars | 3 GB | 4,5 GB | per Dashboard |
| MariaDB | 256 MB Pool | 0,5 GB | ja |
| Website + Admin + Caddy + Navidrome + cloudflared | – | 0,7 GB | ja |
| NixOS, Page Cache, Puffer | – | ~4 GB | |
| **Summe** | | **~21,3 GB** | Reserve ~2,7 GB |

Hinweise:

- Bei optionalen Servern **kein** `-XX:+AlwaysPreTouch` und `Xms` deutlich unter `Xmx`, sonst wird der RAM auch beim Stoppen kaum freigegeben und das Start/Stopp-Dashboard spart nichts.
- Auf 4 ARM-Kernen konkurrieren die Server um CPU. `view-distance` (z. B. 8) und `simulation-distance` (z. B. 6) senken. Lobby und Bedwars brauchen wenig.
- Bei spürbarem Druck: `MemoryMax=` pro systemd-Unit als harte Grenze setzen, damit ein Server den OOM-Killer nicht auf andere Dienste lenkt. `zramSwap` ist schon aktiv.
- Das genaue Verhältnis ist ein Startwert und wird in Phase 5 an Messwerten kalibriert.

## 6. Ports und Firewall

| Port | Wo | Offen im Internet? |
|---|---|---|
| 25565/TCP | Velocity | **ja** (Oracle Security List UND `networking.firewall.allowedTCPPorts`) |
| 19132/UDP | Geyser auf Velocity (NetherNet-Spieldaten, WebRTC) | **ja**. In der Oracle Security List **noch freizugeben** (bisher nur 25565/TCP) und in `networking.firewall.allowedUDPPorts` |
| 19132/TCP | Caddy (NetherNet-Signaling mit TLS, leitet an Geyser) | **ja**, ebenfalls in Oracle und `allowedTCPPorts` |
| 19133/TCP | Geyser-Signaling hinter Caddy | **nein**, nicht öffnen |
| 25566–25568 | Backends | nein, nur `127.0.0.1` (`server-ip=127.0.0.1`) |
| 25575+ | RCON je Server | nein, nur localhost, Passwort aus agenix |
| 443/TCP | Caddy (Website, Admin-Panel) | **ja**, in der Oracle Security List **noch freizugeben** und in `networking.firewall.allowedTCPPorts` |
| 80/TCP | Caddy (nur Umleitung auf HTTPS) | optional. Für die Zertifikate nicht nötig (DNS-01) |
| 8080, 8081 | Website, Admin-Panel | nein, nur `127.0.0.1` hinter Caddy |
| 8150 | NewBedwars-Panel (Gateway auf `lobby`), Node-Panel auf `bedwars` z. B. 8151 | nein, nur `127.0.0.1`, erreichbar nur über Caddy unter `bd.mc.lucafb.net` |
| 3306 | MariaDB | nein, nur `127.0.0.1` |

Die VM hat eine öffentliche IP. Empfohlen: als Reserved Public IP festschreiben.

**DNS und Hostname `mc.lucafb.net` (wichtig):** Java und Bedrock sollen sich mit `mc.lucafb.net` verbinden, dasselbe soll die Website sein. Cloudflare transportiert im normalen (proxied) Modus kein Minecraft-TCP/UDP. Der Name muss deshalb ein **A-Record (und AAAA, falls IPv6) auf die VM-IP mit „DNS only“** (graue Wolke) sein. Ein Cloudflare-Tunnel-Hostname ist dagegen eine proxied CNAME, die auf demselben Namen **nicht** neben einem A-Record existieren kann. Folge: Die Website unter `mc.lucafb.net` kann nicht durch den Tunnel laufen, sondern wird direkt von der VM über **Caddy** (Port 443, Zertifikat per `security.acme` mit DNS-01 über die Cloudflare-API, siehe „Zertifikate und NetherNet“) ausgeliefert. Der Tunnel bleibt für `vm.lucafb.net` (Webhook) und Navidrome unverändert.

Was das für die Sicherheit bedeutet: Die IP der VM ist durch den Spielserver ohnehin öffentlich, Cloudflare als Schutzschild vor der Website hätte also wenig gebracht. Dafür fallen Cloudflares WAF/DDoS-Filter für die Website weg. Das Admin-Panel schützen Passkeys, Rate-Limit und Rechtetrennung (siehe Dashboard-Dokument). Alternativen: Website auf eine Subdomain mit Tunnel (z. B. `www.mc.lucafb.net`), und `mc.lucafb.net` bleibt nur der Spielzugang. Entscheidung siehe Abschnitt „Offene Entscheidungen“ im Dashboard-Dokument. Der DNS-Eintrag für `mc.` muss deshalb „DNS only“ (graue Wolke) sein.

## 7. NixOS-Struktur (geplant)

```
modules/nixos/server/minecraft/
  default.nix        # Importliste, Firewall, gemeinsame JVM-Flags, Nutzer/Gruppe
  velocity.nix       # velocity.toml, Forwarding-Secret, NewBedwars-Proxy-jar
  lobby.nix          # Paper + NewBedwars (LOBBY), Lobby-Welt
  lifesteal.nix      # Paper + LifeStealZ (aus 7c0d2b9 wiederbeleben)
  bedwars.nix        # Paper + NewBedwars (GAME), Map
  plugins.nix        # gepinnte Plugin-Jars (fetchurl mit Hash)
  mariadb.nix        # services.mysql, Datenbanken, Benutzer, Dump
  acme.nix           # security.acme, DNS-01 über Cloudflare-API
  caddy.nix          # Reverse Proxy: Website/Admin (443), Geyser-Signaling (19132/TCP), Panel-Pfad
  backup.nix         # restic
  plugins/<Name>/…   # Konfigs im Repo
```

Eintrag in `hosts/oracle/default.nix` (Imports) und `flake.nix` (Input `nix-minecraft` mit `follows = nixpkgs`, Overlay) wie in `7c0d2b9`. Neue Dateien vorher mit `git add`.

**Java:** Die angepasste `java-v3` (x86-64-v3) steht in `modules/nixos/gaming.nix`. Nur der PC lädt sie, über `modules/nixos/default.nix`. `oracle` importiert dieses Modul nicht, es gibt also keinen Konflikt. Auf `oracle` kommen unveränderte Standardpakete zum Einsatz: `pkgs.jdk21` für Paper und `pkgs.jdk25` für Velocity, je Server per `jvmPackage` gesetzt (Optionsname beim Umsetzen gegen nix-minecraft prüfen). Wichtig: kein Overlay und kein `overrideAttrs` auf JDKs in gemeinsamen Modulen, die `oracle` importiert.

**Was Nix besitzt und was zur Laufzeit veränderlich ist:**

| Nix (unveränderlich, Repo) | Laufzeit (Dashboard bzw. Server) |
|---|---|
| Server-Jars/Versionen, Plugin-Jars, Ports, JVM-Flags | Whitelist, Ops |
| `velocity.toml`, Forwarding-Secret (agenix) | MOTD, Max-Spieler, Schwierigkeit, Gamerules |
| Plugin-Basis-Konfig | Welten, Spielerdaten, Bedwars-Arenen (im Spiel mit `/bw`) |

Die Bedwars-Map und die Arenen-Konfiguration werden **nicht** deklarativ erzeugt: Die Arena wird einmalig im Spiel mit `/bw arena create …` bzw. `/bw startAutomaticSetup` aufgesetzt. Die Welt liegt dann unter `/srv/minecraft/bedwars` und wird gesichert. `nix-minecraft` verlinkt deklarative Dateien read-only. Dateien, die zur Laufzeit geschrieben werden, dürfen deshalb nicht in `files`/`symlinks` stehen.

Deploy wie gehabt: Push auf `main` → Webhook → `nixos-upgrade`. Entschieden: Die Minecraft-Units haben `restartIfChanged = false`. Ein Deploy kickt also niemanden. Neue Versionen gelten beim nächsten **Nachtneustart** oder nach einem bewussten Neustart über das **Admin-Panel**.

## 8. Betrieb

- **Dienste:** je Server eine systemd-Unit (`minecraft-server-<name>.service` von nix-minecraft). Das Dashboard steuert sie (siehe Dashboard-Dokument). Reihenfolge: `proxy` ist unabhängig, Backends müssen vor dem ersten Join laufen. `lobby` und `proxy` laufen dauerhaft.
- **Gestoppte Backends:** In `velocity.toml` bleiben alle Server eingetragen. Ist `lifesteal` aus, bekommt der Spieler beim Wechsel eine Fehlermeldung. `try = ["lobby"]` sorgt dafür, dass Spieler immer in der Lobby landen. Kein Auto-Start auf Anforderung in v1 (mögliche Erweiterung).
- **Backups:** restic (wie vorher) für `/srv/minecraft/*`, MariaDB-Dump und die Panel-Datenbank, alle 6 h und vor jedem Nachtneustart. Vor dem Backup `save-off`/`save-all`/`save-on` per RCON. **Entschieden: vorerst nur auf der VM** (anderes Verzeichnis als die Daten). Ein Backup auf dem späteren Heimserver ist noch nicht geplant (Risiko siehe Abschnitt 10). Aufbewahrung als Startwert: 7 täglich, 4 wöchentlich.
- **Nachtneustart (täglich 04:00):**
  1. 03:55 Ankündigung im Spiel (RCON `say`).
  2. 04:00 sauberes Herunterfahren aller Backends und des Proxys (`save-all`, `stop`).
  3. Lokale Sicherung (Welten, MariaDB-Dump).
  4. `nixos-upgrade` aus GitHub anwenden (Zustand des Repos, inklusive angehobener Plugin-/Server-Versionen).
  5. Neustart der VM. Danach starten die Dienste automatisch: Proxy und Lobby immer, die anderen Backends **im Zustand von vorher** (ein per **Admin-Panel** gestopptes Backend bleibt gestoppt; das Panel merkt sich den Sollzustand).
  6. 04:15 Gesundheitsprüfung: Läuft Proxy oder Lobby nicht, **automatischer Rückfall** auf die vorherige Systemgeneration mit erneutem Neustart. Welten und Datenbanken werden dabei nicht zurückgespielt (dafür gibt es die Sicherung aus Schritt 3).
  7. Meldung aufs Handy bei Rückfall, Backup-Fehler, voller Platte und fehlgeschlagener Zertifikatserneuerung. **Weg noch nicht entschieden** (Vorschlag: ntfy.sh mit geheimem Kanal, siehe Abschnitt 11).
- **Update-Politik (halbautomatisch):** Ein täglicher Updater (Job im Repo, läuft vor 04:00) hebt Paper-/Velocity-Builds derselben Minecraft-Version, LuckPerms, Geyser und Floodgate selbst an (Version und Hash) und pusht. **NewBedwars** (Beta) und **LifeStealZ** sowie Sprünge der Minecraft-Version hebst du selbst an. Schlägt der Start danach fehl, greift der Rückfall (Schritt 6).
- **Logs:** `journalctl -u minecraft-server-<name>` und `/srv/minecraft/<name>/logs/latest.log`.
- **Updates von Hand:** NewBedwars, LifeStealZ und Minecraft-Versionssprünge im Repo hochsetzen (Version + Hash), pushen, beim Nachtneustart oder per Panel wirksam. NewBedwars muss auf Lobby, Bedwars **und** Proxy gleichzeitig dieselbe Version haben.
- **Secrets (agenix):** `velocity-forwarding-secret`, `rcon-password`, Dashboard-Session-Key. Vorlage: `secrets/agenix-rules.nix` (nicht gitignoriert), `.age` hinzufügen.

## 9. Phasen

0. **Klärungen (Spike, ~1 h):** Release-Asset-URL der `NewBedwars-Proxy`-jar auf GitHub notieren. Prüfen, ob LifeStealZ auf der gewählten Paper-Version läuft. Hub/Server-Wechsel-Plugin auswählen. Im NewBedwars-Quellcode prüfen, wie `losses` und `games_played` gezählt werden. UDP **und** TCP 19132 sowie TCP 443 in der Oracle Security List freigeben. DNS: A-Record `mc.lucafb.net` (DNS only). Cloudflare-API-Token (Zone DNS Edit) anlegen. Geyser: Transport-Schlüssel und Velocity-Verhalten für NetherNet testen (siehe „Offene Punkte“). NewBedwars-Panel: Version, Unterpfad `/admin/bedwars/` und Gateway/Node-Netz an einer Test-Instanz probieren.
1. **Basis:** `nix-minecraft` wieder einbinden, Velocity plus Lobby (Paper) lauffähig, Forwarding mit Secret, Firewall, DNS. Geyser/Floodgate auf Velocity, Floodgate auf der Lobby mit gemeinsamer `key.pem`. Test: Join über Proxy (Java und Bedrock) geht, direkter Backend-Zugriff geht nicht.
2. **Lifesteal:** aus `7c0d2b9` zurückholen (nur Konfiguration, keine Welt: es gibt keine alte Welt, Lifesteal startet frisch), hinter Velocity hängen, Whitelist testen.
3. **Bedwars:** NewBedwars auf Lobby (LOBBY) und `bedwars` (GAME) plus Proxy-jar, Map importieren, Arena einrichten, Test mit 2+ Spielern.
4. **Backup und Betrieb:** restic (lokal), RCON, `restartIfChanged = false`, Nachtneustart mit Rückfall, Updater, Logrotation.
5. **Dashboard** (eigenes Dokument), danach Lastmessung und RAM-Feintuning.

## 10. Risiken

- **RAM-Knappheit** bei allen vier Servern gleichzeitig: durch Dashboard-Start/Stopp und `MemoryMax` abgefedert.
- **Java 25** für Velocity 4.x und Java 21+ für Paper: zwei JDKs, je Unit separat setzen (`jvmPackage`).
- **NewBedwars ist Beta** (2.9-beta, stabil erst 3.0.0). Netzwerkmodus erst ab 2.6-beta. Rechne mit Bugs und Breaking Changes. Version gepinnt halten.
- **NewBedwars speichert nur Summen** (keine Rundenhistorie, keine Spielzeit). Die öffentliche Statistik ist darauf begrenzt.
- **MariaDB ist zentraler Ausfallpunkt:** fällt sie aus, stehen LuckPerms-Rechte und Statistik. Die Plugins puffern teils, ein Ausfall wird mit Monitoring im Admin-Panel sichtbar gemacht.
- **Datenbank-Passwörter in Plugin-Konfigs:** per Vorlage plus Secret beim Start einsetzen, nie im Nix-Store ablegen.
- **NetherNet ist neu und teils undokumentiert** (Velocity, Transportwahl, Floodgate). Rechne mit Tests und Anpassungen. Geyser-Erneuerung über Caddy statt Geyser-eigenem HTTPS vermeidet Neustarts.
- **Cloudflare-API-Token** liegt auf der VM (agenix). Minimal berechtigen (nur Zone DNS Edit für `lucafb.net`).
- **Floodgate-Schlüssel** muss auf allen Servern identisch sein. Rotation heißt: alle neu starten.
- **Whitelist nur für Lifesteal:** Lobby und Bedwars sind offen, daher Obergrenzen und Drosselung (Abschnitt 3).
- **Kein vorgeschalteter DDoS-Schutz** ([ADR 0001](adr/0001-direkter-betrieb-ohne-schutzdienst.md)).
- **Backups nur auf der VM:** Fällt die VM aus oder wird sie von Oracle eingezogen, sind Welten und Datenbanken mit weg. Bewusst akzeptiert, bis ein Heimserver-Backup existiert.
- **Rückfall schützt nur das System**, nicht die Daten (Welten/DB kommen aus der Sicherung vor dem Upgrade).
- **Automatische Plugin-Updates** können Brüche bringen. Deshalb nur für Paper/Velocity-Builds, LuckPerms, Geyser, Floodgate.
- **Deploy-Neustarts** werfen Spieler raus (siehe Abschnitt 7).
- Oracle kann Always-Free-Instanzen bei Inaktivität einkassieren: Backups außerhalb der VM (Laptop/PC) einplanen.

## 11. Offene Entscheidung

- **Benachrichtigung aufs Handy:** Weg noch nicht gewählt. Kandidaten: ntfy.sh mit geheimem Kanal (kostenlos, ohne Konto), Telegram-Bot. Ein externer Monitor für den Totalausfall der VM kommt später dazu.

## 12. Quellen

- [NewBedwars (Modrinth)](https://modrinth.com/plugin/new-bedwars)
- [NewBedwars Netzwerkmodus (Doku)](https://l299l.github.io/NewBedwars-Free/network/)
- [NewBedwars-Releases (GitHub)](https://github.com/l299l/NewBedwars-Free/releases/latest)
- [nix-minecraft](https://github.com/Infinidoge/nix-minecraft)
- [Velocity mit Paper einrichten](https://nodecraft.com/support/games/minecraft/how-to-install-and-configure-velocity-with-paper)
