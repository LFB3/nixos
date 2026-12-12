# Minecraft-Netzwerk

Ein privates Minecraft-Netzwerk (Java und Bedrock) auf der Oracle-VM `oracle`, erreichbar unter `mc.lucafb.net`, mit öffentlichen Seiten und Admin-Bereich.

## Language

### Aufbau

**Netzwerk**:
Alle zusammengehörigen Minecraft-Server unter der Adresse `mc.lucafb.net`, aus Sicht der Spieler eine einzige Welt.
_Avoid_: Server (für das Ganze), Cluster

**Proxy**:
Der einzige Einstiegspunkt des **Netzwerks**; er nimmt **Java-Spieler** und **Bedrock-Spieler** an und schickt sie zu einem **Backend**.
_Avoid_: Velocity (als Rolle), Gateway, Hub

**Backend**:
Ein Minecraft-Server hinter dem **Proxy**, auf dem tatsächlich gespielt wird. Es gibt drei: **Lobby**, **Lifesteal** und **Bedwars**.
_Avoid_: Unterserver, Subserver, Server (unspezifisch)

**Lobby**:
Das **Backend**, auf dem jeder Spieler zuerst landet und von dem aus er zu den anderen **Backends** und in **Runden** gelangt.
_Avoid_: Hub, Spawn-Server

**Lifesteal**:
Das **Backend** mit dem Herzen-Überlebensspiel; als einziges durch eine **Whitelist** geschützt.
_Avoid_: SMP, Survival-Server

**Bedwars**:
Das **Backend**, auf dem die **Runden** stattfinden.
_Avoid_: Minigame-Server, Arena-Server

### Spiel

**Runde**:
Eine einzelne Bedwars-Partie auf einer **Arena**, von Start bis Sieg.
_Avoid_: Spiel, Match, Game

**Arena**:
Die Map samt Teams, Betten und Generatoren, auf der **Runden** stattfinden.
_Avoid_: Karte, Map (als Fachbegriff)

**Java-Spieler**:
Ein Spieler, der mit der Java Edition verbunden ist, identifiziert durch sein Mojang-Konto.
_Avoid_: PC-Spieler

**Bedrock-Spieler**:
Ein Spieler mit der Bedrock Edition; im **Netzwerk** erscheint sein Name mit Präfix und er gilt als eigener Spieler, auch wenn dieselbe Person als **Java-Spieler** spielt (keine Verknüpfung).
_Avoid_: Konsolenspieler, Mobile-Spieler

**Whitelist**:
Die Liste der Spieler, die **Lifesteal** betreten dürfen. **Lobby** und **Bedwars** sind für alle offen.
_Avoid_: Zugangsliste, Allowlist

**Statistik**:
Die pro Spieler summierten Bedwars-Ergebnisse (Siege, Niederlagen, Kills, Tode, Final Kills, Betten, gespielte **Runden**); einzelne **Runden** werden nicht festgehalten.
_Avoid_: Stats, Rangliste (für die Daten selbst)

### Weboberfläche

**Öffentliche Seiten**:
Der für alle ohne Anmeldung sichtbare Teil unter `mc.lucafb.net`: laufende **Backends**, wer im **Netzwerk** ist und die **Statistik** aller Spieler. Er erhebt keine Daten über Besucher.
_Avoid_: Website (unspezifisch), Frontend

**Admin-Panel**:
Das selbst gebaute, per Passkey geschützte Verwaltungspanel unter `/admin/`: Auslastung, Konsole, Spieler, **Whitelist**, Start und Stopp der **Backends**.
_Avoid_: Dashboard, Backend-Panel

**Bedwars-Panel**:
Das vom Bedwars-Plugin mitgelieferte Panel zur Verwaltung von **Runden** und **Arenen**, erreichbar über eine eigene Unterdomain, geschützt durch die Anmeldung des **Admin-Panels**.
_Avoid_: Plugin-Panel, Sub-Panel

**Nachtneustart**:
Der tägliche Neustart der ganzen VM um 4 Uhr, bei dem das **Netzwerk** aktualisiert wird.
_Avoid_: Wartungsfenster, Nightly
