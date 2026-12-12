# Spec: Minecraft-Netzwerk mit öffentlichen Seiten und Admin-Panel

> Begriffe wie in [`GLOSSARY.md`](../GLOSSARY.md). Entscheidungsgrund für den direkten Betrieb: [ADR 0001](adr/0001-direkter-betrieb-ohne-schutzdienst.md). Details und Planungsstand: [`minecraft-netzwerk.md`](minecraft-netzwerk.md) und [`minecraft-dashboard.md`](minecraft-dashboard.md).

## Problem Statement

Ich betreibe auf meiner kostenlosen Oracle-ARM-VM (4 Kerne, 24 GB RAM) bisher keinen Minecraft-Server mehr. Ich möchte dort ein **Netzwerk** mit **Lobby**, **Lifesteal** und **Bedwars** betreiben, in dem Java- und Bedrock-Spieler unter einer Adresse zusammen spielen. Ich brauche dafür eine Übersicht und Steuerung (Auslastung, Konsole, Spieler, **Whitelist**, Start/Stopp), eine öffentliche Seite, auf der jeder sieht, was läuft und wer spielt, mitsamt der **Statistik** aller Spieler, und Zugriff auf das Verwaltungspanel des Bedwars-Plugins. Das alles soll ohne Passwörter, ohne Tracking von Besuchern und ohne nächtliche Handarbeit laufen.

## Solution

Ein **Netzwerk** unter `mc.lucafb.net`: ein **Proxy** nimmt Java- und Bedrock-Spieler an, alle **Backends** hängen dahinter. **Lobby** und **Bedwars** sind offen, **Lifesteal** hat eine **Whitelist**. Auf derselben Adresse laufen drei Weboberflächen: die **Öffentlichen Seiten** für alle, das **Admin-Panel** für mich (nur Passkeys) und darunter das **Bedwars-Panel**. Rechte und Statistik liegen in einer gemeinsamen Datenbank. Jede Nacht um 4 Uhr startet die VM neu und aktualisiert dabei das Netzwerk, bei Fehlstart fällt sie selbst auf den vorherigen Stand zurück.

## User Stories

**Spieler**
1. Als Java-Spieler möchte ich mich mit `mc.lucafb.net` verbinden, damit ich keinen Port oder keine IP kennen muss.
2. Als Bedrock-Spieler möchte ich mich mit derselben Adresse verbinden, damit ich nicht zwei Adressen lernen muss.
3. Als Bedrock-Spieler möchte ich beim ersten Beitritt keine Vertrauensabfrage bekommen, damit der Beitritt reibungslos wirkt.
4. Als Spieler möchte ich zuerst in der **Lobby** landen, damit ich von dort ein Spiel wählen kann.
5. Als Spieler möchte ich aus der **Lobby** zu **Bedwars** und **Lifesteal** wechseln können, damit ich nicht neu verbinden muss.
6. Als Spieler möchte ich jederzeit mit einem Befehl zur **Lobby** zurück, damit ich nie festhänge.
7. Als Spieler möchte ich aus der **Lobby** eine **Runde** betreten oder per Auswahl die beste freie **Arena** bekommen, damit ich schnell spielen kann.
8. Als Spieler möchte ich mit Freunden als Gruppe in dieselbe **Runde** kommen, damit wir im selben Team spielen.
9. Als Bedrock-Spieler möchte ich alle Bedwars-Menüs bedienen können, damit ich nicht benachteiligt bin.
10. Als Spieler, der nicht auf der **Whitelist** steht, möchte ich eine verständliche Meldung bekommen, wenn ich **Lifesteal** betrete, und in der **Lobby** bleiben, damit ich nicht rausfliege.
11. Als Spieler möchte ich, dass meine Rechte und Ränge auf allen **Backends** gleich gelten, damit ich nicht überall neu eingerichtet werden muss.
12. Als Spieler möchte ich vor dem Nachtneustart gewarnt werden, damit ich nicht mitten in einer **Runde** überrascht werde.
13. Als Spieler möchte ich in der **Lobby** nichts abbauen können, damit der Treffpunkt nicht zerstört wird.

**Besucher der öffentlichen Seiten**
14. Als Besucher möchte ich sehen, welche **Backends** gerade laufen, damit ich weiß, wo gespielt werden kann.
15. Als Besucher möchte ich sehen, wer gerade im **Netzwerk** ist und auf welchem **Backend**, damit ich weiß, ob sich ein Beitritt lohnt.
16. Als Besucher möchte ich die **Statistik** jedes Spielers sehen, damit ich Leistungen vergleichen kann.
17. Als Besucher möchte ich Spieler suchen und Bestenlisten nach Siegen, Kills, Final Kills, Betten und Spielen sortieren, damit ich die Besten finde.
18. Als Besucher möchte ich Kennzahlen wie K/D und Siegquote sehen, damit die Zahlen aussagekräftig sind.
19. Als Besucher möchte ich Java- und Bedrock-Spieler unterscheiden und filtern können.
20. Als Besucher möchte ich die Beitrittsdaten für Java und Bedrock auf der Startseite sehen, damit ich direkt loslegen kann.
21. Als Besucher möchte ich, dass die Seite keine Cookies setzt, mich nicht verfolgt und nichts von Dritten lädt, damit meine Privatsphäre gewahrt bleibt.
22. Als Besucher möchte ich, dass die Seite auch bei Ausfall der Datenbank verständlich reagiert („nicht verfügbar“ statt Fehler).

**Betreiber (ich)**
23. Als Betreiber möchte ich mich ohne Passwort mit einem Passkey am **Admin-Panel** anmelden, damit die Anmeldung sicher und bequem ist.
24. Als Betreiber möchte ich mehrere Passkeys registrieren und verwalten, damit ich bei Geräteverlust nicht ausgesperrt bin.
25. Als Betreiber möchte ich Wiederherstellungscodes und einen Reset per SSH haben, damit ich nie dauerhaft ausgesperrt bin.
26. Als Betreiber möchte ich, dass gefährliche Aktionen eine frische Passkey-Bestätigung verlangen, damit eine gestohlene Sitzung wenig anrichten kann.
27. Als Betreiber möchte ich Fehlanmeldungen und alle Admin-Aktionen in einem Protokoll sehen, damit ich Missbrauch erkenne.
28. Als Betreiber möchte ich jedes **Backend** starten, stoppen und neu starten, damit ich RAM spare und Probleme beheben kann.
29. Als Betreiber möchte ich vor dem Stoppen gewarnt werden, wenn Spieler online sind, damit ich keine **Runde** versehentlich beende.
30. Als Betreiber möchte ich, dass **Proxy** und **Lobby** immer laufen und nur nach Bestätigung stoppbar sind.
31. Als Betreiber möchte ich die genaue Auslastung je **Backend** (CPU, RAM, TPS) und der VM mit Verlauf sehen, damit ich Engpässe erkenne.
32. Als Betreiber möchte ich Plattenbelegung und Zustand von MariaDB sehen.
33. Als Betreiber möchte ich auf die Konsole jedes **Backends** zugreifen (Befehle senden, Log live), damit ich Probleme direkt lösen kann.
34. Als Betreiber möchte ich Spieler sehen, kicken, bannen und zum Operator machen.
35. Als Betreiber möchte ich die **Whitelist** von **Lifesteal** pflegen (auch für Bedrock-Spieler), damit nur Eingeladene dort spielen.
36. Als Betreiber möchte ich MOTD, Obergrenzen, Schwierigkeit und Gamerules ändern können, wobei klar angezeigt wird, was einen Neustart braucht.
37. Als Betreiber möchte ich unter einer eigenen Unterdomain (`bd.mc.lucafb.net`) das **Bedwars-Panel** öffnen, damit ich **Runden** und **Arenen** verwalten kann, ohne eine weitere Anmeldung per Passkey zu brauchen.
38. Als Betreiber möchte ich im **Bedwars-Panel** alle laufenden **Runden** sehen und steuern (starten, überspringen, beenden, Broadcast), damit ich Probleme lösen kann.
39. Als Betreiber möchte ich **Arenen** sichern, wiederherstellen, kopieren, importieren und exportieren.
40. Als Betreiber möchte ich, dass das **Bedwars-Panel** nur über die Passkey-Anmeldung erreichbar ist, damit sein Passwortlogin nicht öffentlich ist.

**Betrieb**
41. Als Betreiber möchte ich, dass die VM jede Nacht um 4 Uhr neu startet und dabei das **Netzwerk** aktualisiert, damit es ohne meine Hilfe aktuell bleibt.
42. Als Betreiber möchte ich vor dem Neustart eine Sicherung von Welten und Datenbanken, damit ich Datenverlust begrenze.
43. Als Betreiber möchte ich, dass bei Fehlstart von **Proxy** oder **Lobby** das System selbst auf den vorherigen Stand zurückfällt.
44. Als Betreiber möchte ich nach dem Neustart den Zustand von vorher (welche **Backends** liefen) wiederhergestellt haben.
45. Als Betreiber möchte ich, dass Paper-/Velocity-Builds derselben Version, LuckPerms, Geyser und Floodgate automatisch aktuell bleiben, während NewBedwars, LifeStealZ und Versionssprünge nur von mir angehoben werden.
46. Als Betreiber möchte ich, dass ein normaler Deploy keine Spieler rauswirft.
47. Als Betreiber möchte ich, dass die Zertifikate (Website und Bedrock) sich selbst erneuern, ohne Spieler zu kicken.
48. Als Betreiber möchte ich eine Meldung aufs Handy bei Rückfall, Backup-Fehler, voller Platte oder Zertifikatsproblem (Weg noch offen).
49. Als Betreiber möchte ich, dass TCPShield später nur für Java nachrüstbar ist, ohne alles umzubauen.

## Implementation Decisions

**Aufbau des Netzwerks**
- Ein Proxy (Velocity) als einziger öffentlicher Zugang für Java (TCP 25565) und Bedrock (über Geyser, Signaling TCP 19132, Spieldaten UDP 19132). Backends nur lokal erreichbar, Spieleridentität per modernem Forwarding mit Secret.
- Drei Backends auf Paper: **Lobby**, **Lifesteal**, **Bedwars**. Jedes Backend läuft auf der neuesten Paper-Version, die sein Plugin erlaubt, und die Versionen dürfen auseinanderlaufen. Zum Start laufen alle auf **26.3** (NewBedwars 2.9-beta erlaubt 26.4, LifeStealZ 2.21.1 nur bis 26.3, 26.4 ist noch sehr neu). Belege in `docs/phase-0-klaerungen.md`.
- Floodgate auf Proxy und allen Backends mit gemeinsamem Schlüssel (Secret). Geyser nur auf dem Proxy.
- LuckPerms auf Proxy und allen Backends mit gemeinsamer MariaDB, Abgleich über die Datenbank, eindeutige Servernamen als Kontexte.
- NewBedwars: Lobby im Modus Lobby, Bedwars im Modus Game, Proxy-Plugin auf dem Proxy, alle in gleicher Version, Speicherung in der gemeinsamen MariaDB (Tabellen für Spielerdaten und Spielerstatistik).
- Nur Lifesteal hat eine Whitelist. Obergrenzen als Startwerte: Netzwerk 50, Lobby 40, Bedwars 24, Lifesteal 30. Verbindungsdrosselung pro IP am Proxy. Lobby schützt vor Bauen und Abbauen.
- Lifesteal startet mit frischer Welt, Konfiguration aus der früheren Umsetzung wiederverwenden.

**Zertifikate und Adresse**
- `mc.lucafb.net` ist ein A-Record ohne Cloudflare-Proxy. Zertifikate per ACME mit DNS-01 über die Cloudflare-API (Token nur für DNS-Bearbeitung der Zone). Ein Zertifikat für den Namen, als Wildcard, weil das Bedwars-Panel auf einer Unterdomain läuft.
- Caddy liefert Website und Admin-Bereich auf 443 sowie das Bedrock-Signaling auf TCP 19132 aus. Geyser-Signaling läuft intern auf 19133 (`bedrock.port: 19133`, `webrtc-port: 19132` für UDP, `signaling-trusted-proxies: [127.0.0.1]`); RakNet entfällt, `transport: nethernet`. Für den Caddy-Server auf 19132 ist HTTP/3 aus, damit UDP 19132 für Geyser frei bleibt. So braucht eine Zertifikatserneuerung keinen Neustart von Geyser.
- Kontaktadresse für die Zertifikate: `lets-encrypt@lucafb.net`.

**Weboberflächen**
- Eine Anwendung (Go, serverseitig gerendert) als zwei getrennte Prozesse: ein unprivilegierter für die **Öffentlichen Seiten**, ein privilegierter für das **Admin-Panel**. Der privilegierte schreibt einen bereinigten Status-Schnappschuss, den der öffentliche liest.
- **Öffentliche Seiten:** Startseite (laufende Backends, wer ist wo), Spielerliste mit Suche, Spielerprofil, Bedwars-Bestenlisten. Daten aus der Spielerstatistik der gemeinsamen Datenbank (nur lesender Benutzer). Keine Cookies, kein Tracking, nichts von Dritten, kein Zugriffsprotokoll, Rate-Limit nur im Speicher, Spielerköpfe serverseitig zwischengespeichert.
- **Statistik** umfasst nur Summen pro Spieler (Siege, Niederlagen, Kills, Tode, Final Kills, Betten, Spiele). Abgeleitet: K/D, Siegquote, FKDR. Keine Rundenhistorie und keine Spielzeit.
- **Admin-Panel:** Anmeldung nur mit Passkey (Relying-Party `mc.lucafb.net`), mehrere Passkeys, Einmal-Link für das erste Konto, Wiederherstellungscodes, Sitzungen mit Idle- und Maximalzeit, CSRF-Schutz, Rate-Limit, Audit-Log, frische Bestätigung für gefährliche Aktionen. Funktionen: Start/Stopp mit Sollzustand, Auslastung mit Verlauf, Konsole, Spieler, Whitelist (Lifesteal), Einstellungen.
- Steuerung der Backends über das Init-System mit eng begrenzten Rechten, Befehle und Spielerlisten über RCON auf localhost.
- **Bedwars-Panel** (Plugin-Panel) läuft im Paper-Prozess nur lokal, über die Unterdomain `bd.mc.lucafb.net` erreichbar (Pfad `/admin/bedwars/` geht nicht: das Panel lädt seine Dateien mit absoluten Pfaden), vor jeder Anfrage prüft der Proxy-Server (Caddy) die Passkey-Sitzung. Das Panel behält sein eigenes Passwort-Login als zweite Schicht. Gateway auf der Lobby, Node auf Bedwars mit gemeinsamem Secret. Panel-Einstellungen: `Bind: 127.0.0.1`, `Https.Enabled: false`, `TrustProxyHeaders: true`.
- Kein Cloudflare Access, kein Tunnel für diese Adresse.

**Betrieb**
- Minecraft-Dienste starten bei einem Deploy nicht neu (`restartIfChanged` aus). Änderungen gelten beim Nachtneustart oder nach manuellem Neustart.
- Nachtneustart täglich 04:00: Ankündigung 03:55, sauberes Herunterfahren, lokale Sicherung, Upgrade, Neustart, Wiederherstellung des Sollzustands, Gesundheitsprüfung 04:15 mit automatischem Rückfall auf die vorherige Systemgeneration. Daten werden beim Rückfall nicht zurückgespielt.
- Täglicher Updater für Paper-/Velocity-Builds, LuckPerms, Geyser, Floodgate. NewBedwars, LifeStealZ und Minecraft-Versionssprünge werden von Hand angehoben.
- Backups (restic) lokal auf der VM: alle 6 Stunden und vor dem Nachtneustart, Aufbewahrung 7 täglich und 4 wöchentlich, plus MariaDB-Dump.
- Secrets per agenix (Forwarding-Secret, RCON-Passwort, Sitzungsschlüssel, Floodgate-Schlüssel, Datenbankpasswörter, Cloudflare-DNS-Token, Panel-Schlüssel, Netzwerk-Secret).
- Java: unveränderte Standard-JDKs auf `oracle` (JDK 25 für alle Prozesse: Paper 26.x und Velocity 4.x verlangen Java 25). Die angepasste x86-JDK des PCs wird dort nicht geladen.
- RAM-Startwerte: Lifesteal 6 GB, Bedwars 3 GB, Lobby 2 GB, Proxy 0,5 GB Heap, MariaDB 256 MB Pool; optionale Backends ohne Vorbelegung des Speichers.
- Der Proxy unterstützt das Proxy-Protokoll per Schalter, damit sich TCPShield später für Java nachrüsten lässt.

**Noch offen**
- Weg der Handy-Benachrichtigung (Vorschlag ntfy.sh mit geheimem Kanal).
- Die übrigen früheren Punkte sind in `docs/phase-0-klaerungen.md` beantwortet; die Folgen fürs Spec stehen dort am Ende.

## Testing Decisions

- **Eine Teststelle:** die HTTP-Schnittstelle der Weboberfläche (öffentlich und Admin). Getestet wird nur äußeres Verhalten (Antworten, Zugriffsrechte, Zustände), nicht Implementierungsdetails.
- Systemd, RCON und Datenbank werden an dieser Stelle durch austauschbare Ersatzteile ersetzt, sodass die echte Anwendung ohne Minecraft-Server getestet werden kann.
- Abgedeckt: Passkey-Anmeldung und Sessions (inklusive Ablauf, Sperre, frische Bestätigung), Rechtetrennung öffentlich/Admin (öffentlich erreicht nie Start/Stopp), Statuskarten und Spielerlisten, Whitelist-Änderungen, Start/Stopp und Sollzustand, Bestenlisten und Spielerprofile aus Testdaten, fehlende Datenbank (Anzeige „nicht verfügbar“), keine Cookies und keine Dritt-Anfragen auf öffentlichen Seiten.
- Die Nix-Seite (Dienste, Plugins, Ports, Caddy, Nachtneustart) wird durch den Bau der `oracle`-Konfiguration und eine feste Abnahme-Checkliste auf der echten VM geprüft: Java- und Bedrock-Join über `mc.lucafb.net`, Wechsel zwischen Backends, Bedwars-Runde mit Mehrspielern, Panel unter `bd.mc.lucafb.net`, Zertifikatserneuerung, Nachtneustart mit künstlichem Fehlstart und Rückfall.
- Vorlage in diesem Repo: keine bestehenden Tests, nur `nix flake check` und Bau der Systemkonfigurationen.

## Out of Scope

- Rundenverlauf und Spielzeit in der Statistik (bräuchte ein eigenes Plugin).
- Verknüpfung von Java- und Bedrock-Konto einer Person.
- Mehrere Admins und Rollen im Admin-Panel.
- Automatisches Starten eines gestoppten Backends, wenn ein Spieler es wählt.
- Backup außerhalb der VM, externer Monitor für den Totalausfall, vorgeschalteter DDoS-Schutz (später nachrüstbar).
- Lifesteal-Rangliste auf der Website.
- Rechtliche Fragen (Impressum, Datenschutz).

## Further Notes

- Planungsdokumente liegen in `docs/`, Begriffe in `GLOSSARY.md`, Entscheidung zum direkten Betrieb in `docs/adr/0001-direkter-betrieb-ohne-schutzdienst.md`.
- Die Planung ist nur Papier. Die Phase-0-Klärungen sind beantwortet: `docs/phase-0-klaerungen.md`.
- Dieses Spec lebt bewusst als Datei im Repo. Es gibt keinen Issue-Tracker, in den es veröffentlicht würde.
