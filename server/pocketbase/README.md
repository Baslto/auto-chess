# PocketBase Backend — Auto-Chess Multiplayer

Setup-Anleitung für die Production-PocketBase-Instanz hinter dem asynchronen
Multiplayer (M36, siehe [design/multiplayer.md](../../design/multiplayer.md)).

---

## Was du vorab brauchst

- **Hetzner Cloud Account** mit hinterlegtem Zahlungsmittel
- **Domain** (z.B. `auto-chess.de`) bei einem Registrar deiner Wahl
- **SSH-Key** auf deinem Windows-Rechner (PowerShell: `ssh-keygen` falls noch
  keiner existiert — Standard-Pfad `~/.ssh/id_ed25519`)
- **PocketBase-Version geprüft:** Die Migrations + Hooks im Repo sind gegen
  die **v0.23+ JS-API** geschrieben (gepinnt auf `PB_VERSION=0.38.0` in
  `setup.sh`). Vor dem Setup auf
  [github.com/pocketbase/pocketbase/releases](https://github.com/pocketbase/pocketbase/releases)
  prüfen ob es neuere Patches gibt — Minor-Bumps (v0.38.x) sollten
  problemlos sein, Bei einem Major-Bump (v0.39 → v0.40) lohnt ein Blick in
  die Changelog-Datei auf Breaking Changes.

> **Domain-Platzhalter:** Alle Dateien in diesem Verzeichnis enthalten den
> Platzhalter `auto-chess.de`. Nach dem Klonen einmal global
> ersetzen, **bevor** du das Setup ausführst:
>
> ```powershell
> # PowerShell, im server/pocketbase/ Verzeichnis
> Get-ChildItem -Recurse -File | ForEach-Object {
>     (Get-Content $_.FullName -Raw) -replace 'your-domain\.example\.com', 'auto-chess.de' |
>         Set-Content $_.FullName -NoNewline
> }
> ```

---

## Schritt 1: Hetzner-VPS provisionieren

1. [console.hetzner.cloud](https://console.hetzner.cloud) → Neues Projekt
   anlegen (`auto-chess`)
2. **Server hinzufügen**:
   - Standort: **Nürnberg** oder **Falkenstein** (EU, DSGVO)
   - Image: **Ubuntu 24.04 LTS**
   - Typ: **CX22** (3 vCPU, 4 GB RAM, 40 GB SSD, ~€4/Monat)
   - SSH-Key hochladen (öffentlicher Teil aus `~/.ssh/id_ed25519.pub`)
   - Hostname: `auto-chess-prod`
3. **Firewall** anlegen (im Hetzner-Menu "Firewalls") mit folgenden Inbound-Rules:
   - TCP 22 (SSH) — nur von deiner IP, sonst von überall
   - TCP 80 (HTTP, für Let's-Encrypt-Challenges)
   - TCP 443 (HTTPS)
   - Alle anderen Ports blockiert
4. **VPS-IP notieren** (steht im Server-Dashboard).

---

## Schritt 2: Domain auf VPS zeigen

Beim Domain-Registrar einen **A-Record** anlegen:
```
auto-chess.de.       A    <VPS-IP>
```

Propagation prüfen:
```powershell
nslookup auto-chess.de
```

> **Wichtig:** DNS muss propagiert sein **bevor** du das Setup-Skript startest,
> sonst kann Caddy kein Let's-Encrypt-Zertifikat holen.

---

## Schritt 3: SSH-Verbindung testen

```powershell
ssh root@<VPS-IP>
```

Beim ersten Login: Fingerprint mit `yes` bestätigen.

---

## Schritt 4: Setup-Skript ausführen

Auf deinem Windows-Rechner, im `server/pocketbase/` Verzeichnis:

```powershell
# Dateien auf den VPS kopieren (scp ist Teil von OpenSSH unter Win11)
scp -r setup.sh Caddyfile systemd pb_migrations pb_hooks `
    root@<VPS-IP>:/root/pb-setup/
```

Dann auf dem VPS einloggen und Skript starten:
```bash
ssh root@<VPS-IP>
cd /root/pb-setup
chmod +x setup.sh
./setup.sh
```

Das Skript macht:
- Updates installieren, `ufw` aktivieren
- Nicht-root User `pocketbase` anlegen
- PocketBase-Binary (gepinnte Version) herunterladen nach `/opt/pocketbase/`
- Caddy installieren
- `Caddyfile` und systemd-Unit installieren
- `pb_migrations/` und `pb_hooks/` ins PocketBase-Datenverzeichnis legen
- Services starten

Erste Migrations laufen automatisch beim Service-Start.

---

## Schritt 5: Admin-Account anlegen

PocketBase braucht beim allerersten Start einen Admin-User. Auf dem VPS:
```bash
sudo -u pocketbase /opt/pocketbase/pocketbase superuser create \
    admin@auto-chess.de '<sicheres-Passwort>' \
    --dir=/var/lib/pocketbase/pb_data
```

> **Hinweis:** v0.23+ verwendet `superuser create`. Falls du auf eine alte
> v0.22.x downgrades, wäre der Command `admin create`.

Passwort sicher ablegen (z.B. in einem Password-Manager) — wird nicht im
Repo gespeichert.

---

## Schritt 6: Verifizieren

**Admin-UI** im Browser:
```
https://auto-chess.de/_/
```
→ Login mit den Admin-Credentials. Du solltest die Collections `users` und
`snapshots` sehen.

**REST-Endpoint** via curl:
```powershell
curl https://auto-chess.de/api/health
# Erwartet: {"code":200,"message":"API is healthy.","data":{}}
```

---

## Backups

Tägliches SQLite-Dump-Backup nach Backblaze B2 (Free-Tier: 10 GB):

1. B2-Bucket erstellen, `b2-cli` auf dem VPS installieren
2. In `/etc/cron.daily/pocketbase-backup` ein Skript anlegen:
   ```bash
   #!/bin/bash
   set -e
   BACKUP_DIR=/tmp/pb-backup-$(date +%Y%m%d)
   sudo -u pocketbase /opt/pocketbase/pocketbase backup --dir=/var/lib/pocketbase/pb_data "$BACKUP_DIR.zip"
   b2-cli upload-file auto-chess-backups "$BACKUP_DIR.zip" "pb-$(date +%Y%m%d).zip"
   rm "$BACKUP_DIR.zip"
   ```
3. Mit B2 Lifecycle-Rule alte Backups nach 30 Tagen löschen lassen.

Alternative ohne B2: per `rsync` zu dir nach Hause via Cron — funktioniert
genauso gut wenn dein Heim-Rechner regelmäßig läuft.

---

## Updates

Auf eine neuere v0.X.x-Patch-Version aktualisieren:
```bash
sudo systemctl stop pocketbase
cd /tmp
sudo wget https://github.com/pocketbase/pocketbase/releases/download/vX.Y.Z/pocketbase_X.Y.Z_linux_amd64.zip
sudo apt install -y unzip
sudo unzip -o pocketbase_X.Y.Z_linux_amd64.zip pocketbase -d /opt/pocketbase/
sudo chown pocketbase:pocketbase /opt/pocketbase/pocketbase
sudo chmod +x /opt/pocketbase/pocketbase
sudo systemctl start pocketbase
```

**Major-Bumps (z.B. v0.38 → v0.40):** Erst Changelog auf Breaking Changes
prüfen, lokal mit `local/run-local.ps1` gegen die neue Binary testen,
Migrations ggf. anpassen, dann erst Production.

---

## Troubleshooting

**Caddy bekommt kein Zertifikat:**
- DNS prüfen (`dig auto-chess.de`)
- Port 80 muss von außen erreichbar sein (Hetzner-Firewall checken)
- Caddy-Log: `journalctl -u caddy -n 100`

**PocketBase startet nicht:**
- `journalctl -u pocketbase -n 100`
- Migrations-Fehler? Prüfen ob alle JS-Dateien gültige Syntax haben.

**Admin-UI nicht erreichbar:**
- PocketBase läuft? `systemctl status pocketbase`
- Caddy proxied? `systemctl status caddy`
- Curl direkt zum localhost: `curl http://127.0.0.1:8090/api/health`

---

## Verzeichnis-Aufbau

```
server/pocketbase/
├── README.md            ← du bist hier
├── setup.sh             ← Bootstrap-Skript für den VPS
├── Caddyfile            ← Reverse-Proxy + TLS
├── systemd/
│   └── pocketbase.service
├── pb_migrations/       ← Collection-Schemas (laufen automatisch)
│   └── 1700000001_initial_schema.js
└── pb_hooks/            ← JS-Hooks (Cron, Validation, ...)
    └── cleanup.pb.js
```
