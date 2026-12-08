> **Hinweis:** Dieses Modul ist in den Host `oracle` integriert (kein eigener Host `lifesteal`, keine Neuinstallation mit nixos-anywhere). Deployt wird per Autoupgrade aus GitHub (Push auf `main`). Die Teile zu nixos-anywhere, Host `lifesteal` und `nixos-rebuild --flake .#lifesteal` unten gelten daher nicht. Für Befehle: `nixos-rebuild switch --flake github:LFB3/nixos#oracle` auf der VM. Dateien liegen in `modules/nixos/server/minecraft/`.

# Lifesteal-Server: Einrichtung & Bedienung

Paper 26.3 mit LifeStealZ, Geyser und Floodgate (Java + Bedrock) auf NixOS, auf der Oracle-Cloud-VM (A1, 4 OCPU, 24 GB).
Die Regeln stehen in [`GLOSSARY.md`](GLOSSARY.md), die Entscheidung für NixOS in [`docs/adr/`](docs/adr/).

| Datei | Inhalt |
|---|---|
| `flake.nix` | Einstiegspunkt, Versionen (`flake.lock`) |
| `hosts/lifesteal/` | Grundsystem: Boot, SSH, Partitionierung (disko) |
| `modules/minecraft.nix` | Server, Plugins, `server.properties`, Ports, Worldborder |
| `modules/backup.nix` | Backups alle 6 h mit restic |
| `minecraft/plugins/LifeStealZ/` | Lifesteal-Regeln (`config.yml`) und Rezepte (`items.yml`) |

Im Folgenden steht `<IP>` für die öffentliche IP der VM.

---

## Teil 1: Einmalige Einrichtung

### 1. Oracle Cloud vorbereiten (Web-Konsole)

1. **Boot-Volume-Backup anlegen** (Sicherheitsnetz): *Compute → Instances → deine VM → Boot volume → Boot volume backups → Create*. Die Installation löscht die Platte komplett.
2. **Ports öffnen**: *Networking → Virtual Cloud Networks → dein VCN → Security Lists → Default Security List → Add Ingress Rules*, jeweils Source CIDR `0.0.0.0/0`:
   | Protokoll | Port | Wofür |
   |---|---|---|
   | TCP | 25565 | Java Edition |
   | TCP | 19132 | Bedrock (Signaling) |
   | UDP | 19132 | Bedrock (Spieldaten) |

   Port 22 (SSH) ist normalerweise schon offen.
3. Optional, aber empfohlen: Die öffentliche IP als **Reserved Public IP** festlegen, damit sie sich nie ändert (*Instance → Attached VNICs → IPv4 Addresses*).

### 2. Deinen SSH-Key eintragen

Nach der Installation gibt es den User `opc` nicht mehr. Du loggst dich dann als `root` mit deinem Key ein:

```sh
ssh-keygen -y -f ~/.ssh/id_rsa >> hosts/lifesteal/authorized_keys   # fragt nach deiner Key-Passphrase
git add hosts/lifesteal/authorized_keys
```

Solange keine Key-Zeile in der Datei steht, bricht der Build absichtlich ab, damit du dich nicht aussperrst.

### 3. VM prüfen

```sh
ssh opc@<IP> 'lsblk; which tar cpio setsid'
```

- Die Boot-Platte muss `sda` heißen. Wenn nicht, `device` in `hosts/lifesteal/disko.nix` anpassen.
- Fehlt `tar` oder `cpio`: `ssh opc@<IP> sudo dnf install -y tar cpio`

### 4. NixOS installieren (nixos-anywhere)

Auf deinem Laptop, in diesem Ordner:

```sh
nix run github:nix-community/nixos-anywhere -- \
  --flake .#lifesteal \
  --build-on remote \
  --target-host opc@<IP>
```

Was passiert: Die VM bootet per kexec einen NixOS-Installer in den RAM, partitioniert die Platte neu, baut das System **auf der VM** (dein Laptop ist x86, die VM ARM) und startet neu. Das dauert etwa 10–20 Minuten.

Danach ändert sich der SSH-Host-Key, deshalb:

```sh
ssh-keygen -R <IP>
ssh root@<IP>
```

In `~/.ssh/config` steht für die VM noch `User opc`. Ändere das auf `User root`, sonst musst du immer `root@` angeben.

**Falls etwas schiefgeht:** Über die Oracle-Konsole (*Instance → Console connection*) kommst du an die serielle Konsole. Im Notfall stellst du das Boot-Volume-Backup aus Schritt 1 wieder her. Die Shape (4 OCPU/24 GB) bleibt dabei erhalten.

### 5. Domain verbinden

Bei deinem DNS-Anbieter einen **A-Record** anlegen, z. B. `mc.deinedomain.de → <IP>`.

- **Java:** Server-Adresse `mc.deinedomain.de` (Port 25565 ist Standard und muss nicht angegeben werden)
- **Bedrock:** Adresse `mc.deinedomain.de`, Port `19132`. Beim allerersten Verbinden kann Bedrock einmal fragen, ob man dem Server vertraut („trust on first use“). Das bestätigen.

### 6. Erster Start prüfen

```sh
ssh root@<IP>
systemctl status minecraft-server-lifesteal
mc-console        # Live-Konsole. Verlassen: Strg+b, dann d.  NICHT Strg+c!
```

In der Konsole sollten LifeStealZ, Geyser und floodgate ohne Fehler laden. Sieh vor allem nach, ob LifeStealZ Fehler zu den Rezepten meldet.

---

## Teil 2: Bedienung

Alle Befehle laufen als `root` auf der VM. Es gibt keine Operator im Spiel, Verwaltung geht nur über die Konsole.
`mc-cmd <befehl>` schickt einen Befehl an den Server (ohne `/`). Die Antwort siehst du in `mc-console`.

### Whitelist

```sh
mc-cmd whitelist add Steve          # Java-Spieler
mc-cmd fwhitelist add GamerTag      # Bedrock-Spieler (Gamertag ohne Punkt)
mc-cmd whitelist remove Steve
mc-cmd whitelist list
```

Bedrock-Spieler erscheinen im Spiel mit einem Punkt vor dem Namen, z. B. `.GamerTag`. Für Befehle wie `revive` oder `lsz hearts` brauchst du deshalb den Namen **mit Punkt**.

### Lifesteal-Befehle (LifeStealZ)

```sh
mc-cmd revive Steve                    # eliminierten Spieler per Befehl wiederbeleben (4 Herzen)
mc-cmd lsz hearts get Steve
mc-cmd lsz hearts set Steve 10
mc-cmd lsz hearts add Steve 1
mc-cmd lsz giveItem Steve revive 1     # Beacon of Life geben (Item-ID "revive")
mc-cmd lsz giveItem Steve defaultheart 1
```

Spieler selbst: `/withdrawheart <anzahl>` hebt Herzen als Herz-Items ab (mindestens 1 Herz bleibt immer). `/hearts` zeigt Herzen an.

**Hinweis zur Schonzeit:** Die 30 Minuten laufen ab dem ersten Join in echter Zeit, nicht in Spielzeit. Wer nach 5 Minuten offline geht, hat die Schonzeit trotzdem nach 30 Minuten verbraucht.

### Server steuern

```sh
systemctl restart minecraft-server-lifesteal
systemctl stop minecraft-server-lifesteal
systemctl start minecraft-server-lifesteal
journalctl -u minecraft-server-lifesteal -e     # Start-/Stopp-Meldungen
less /srv/minecraft/lifesteal/logs/latest.log   # Server-Log
```

Der Server startet nach einem Absturz oder Reboot automatisch. Wer im Spiel `stop` eingibt, löst ebenfalls einen Neustart aus.

### Regeln oder Rezepte ändern

Nie auf der VM in `plugins/LifeStealZ/` ändern, das wird bei jedem Start überschrieben. Stattdessen:

1. `minecraft/plugins/LifeStealZ/config.yml` oder `items.yml` hier im Repo ändern
2. Deployen (siehe unten). Der Server startet dabei neu.

### Änderungen deployen

```sh
git add -A
nixos-rebuild switch --flake .#lifesteal --target-host root@<IP> --build-host root@<IP>
```

`--build-host` baut auf der VM, weil die VM ARM ist.

---

## Backups

- **Automatisch** alle 6 Stunden (00, 06, 12, 18 Uhr) mit restic nach `/var/backup/minecraft`, 7 Tage aufbewahrt.
- Ablauf: `save-off` → `save-all flush` → Backup → `save-on`. Spieler merken davon nichts.
- Das restic-Passwort wird beim ersten Backup erzeugt und liegt nur auf der VM: `/var/lib/minecraft-backup/restic-password`.
- Die Backups liegen auf derselben Platte wie der Server. Gegen Plattenverlust hilft zusätzlich ein gelegentliches Oracle-Boot-Volume-Backup oder eine Kopie auf deinen Laptop (`rsync -a root@<IP>:/var/backup/minecraft ./backup/`).

```sh
systemctl start restic-backups-minecraft     # Backup sofort machen
systemctl list-timers restic-backups-minecraft
journalctl -u restic-backups-minecraft -e    # Ergebnis des letzten Backups

# Snapshots anzeigen
export RESTIC_REPOSITORY=/var/backup/minecraft
export RESTIC_PASSWORD_FILE=/var/lib/minecraft-backup/restic-password
restic snapshots
```

### Backup wiederherstellen

```sh
export RESTIC_REPOSITORY=/var/backup/minecraft
export RESTIC_PASSWORD_FILE=/var/lib/minecraft-backup/restic-password
restic snapshots                                     # gewünschte ID raussuchen

systemctl stop minecraft-server-lifesteal
mv /srv/minecraft/lifesteal /srv/minecraft/lifesteal.kaputt
restic restore <ID> --target /                       # stellt /srv/minecraft/lifesteal wieder her
chown -R minecraft:minecraft /srv/minecraft/lifesteal
systemctl start minecraft-server-lifesteal
# Wenn alles läuft: rm -rf /srv/minecraft/lifesteal.kaputt
```

---

## Updates

Es gibt keine Auto-Updates, weil ein Plugin-Update die Lifesteal-Regeln unbemerkt ändern könnte.

**NixOS, Paper (neuester Build von 26.3) und nix-minecraft:**

```sh
nix flake update
git add -A
nixos-rebuild switch --flake .#lifesteal --target-host root@<IP> --build-host root@<IP>
```

**Neue Minecraft-Version** (z. B. 26.4): In `modules/minecraft.nix` `paperServers.paper-26_3` auf `paper-26_4` ändern. Vorher prüfen, ob LifeStealZ, Geyser und Floodgate die Version schon unterstützen.

**Plugins:** In `modules/minecraft.nix` URL und Hash ersetzen. Den Hash bekommst du so:

```sh
nix store prefetch-file --hash-type sha512 <URL>
```

Bei Geyser lohnt sich ein Update öfter, weil Bedrock-Clients sich automatisch aktualisieren. Wenn Bedrock-Spieler plötzlich nicht mehr reinkommen, ist meistens Geyser zu alt.
