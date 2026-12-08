# Lifesteal-Server

Ein privater Minecraft-Server (Java + Bedrock) für den Bekanntenkreis, auf dem Leben (**Herzen**) die zentrale Ressource sind: Wer stirbt, verliert ein **Herz**, wer einen anderen Spieler tötet, gewinnt eins.

## Sprache

### Herzen

**Herz**:
Eine Einheit maximaler Gesundheit (2 Lebenspunkte). Jeder Spieler startet mit 10 **Herzen** wie in Vanilla und kann höchstens 40 haben.
_Avoid_: Leben, HP, Lebenspunkt

**Herz-Item**:
Ein **Herz** in Item-Form, das beim Benutzen zu einem **Herz** des Spielers wird. Entsteht durch **Withdraw**, durch Crafting oder wenn bei einem **PvP-Kill** der Killer schon das Maximum hat.
_Avoid_: Heart, Nether Star

**Withdraw**:
Das freiwillige Umwandeln eigener **Herzen** in **Herz-Items**, z. B. zum Handeln.
_Avoid_: Auszahlen, Abheben

### Tode

**PvP-Kill**:
Ein Tod, den ein anderer Spieler verursacht hat. Das Opfer verliert ein **Herz**, der Killer gewinnt eins.
_Avoid_: Kill, Mord

**Umwelt-Tod**:
Jeder Tod, der kein **PvP-Kill** ist (Lava, Fallschaden, Mobs, …). Das Opfer verliert ein **Herz**, niemand gewinnt es.
_Avoid_: Natural Death, Environment Kill, Selbstmord

### Eliminierung

**Eliminierung**:
Der Zustand eines Spielers, der sein letztes **Herz** verloren hat. Er ist vom Server gebannt, bis er per **Beacon of Life** wiederbelebt wird.
_Avoid_: Tod, Ban, Permadeath

**Beacon of Life**:
Ein craftbarer Block, mit dem ein **eliminierter** Spieler wiederbelebt wird.
_Avoid_: Revive Beacon, Revive-Item, Wiederbelebungsblock

**Revive**:
Das Aufheben einer **Eliminierung** mit einem **Beacon of Life**. Der Spieler kommt mit 4 **Herzen** zurück.
_Avoid_: Respawn, Unban
