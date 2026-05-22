# Lokales PocketBase für Smoke-Tests

Smoke-Tests (`smoke_network_auth.gd`, `smoke_network_upload.gd`,
`smoke_network_fetch.gd`, `smoke_pool_integration.gd`) gehen IMMER gegen
`http://localhost:8090`. Damit landet kein einziges Test-Datum mehr in der
Production-DB auf `auto-chess.de`.

Diese Anleitung holt PocketBase einmalig lokal hoch — gleiche Version,
gleiche Migrations, gleiche Hooks wie Production. Saubere Trennung.

---

## Einmaliges Setup

### 1. PocketBase-Binary herunterladen

Geh auf [github.com/pocketbase/pocketbase/releases](https://github.com/pocketbase/pocketbase/releases)
und lade die **gleiche Version** wie Production (`PB_VERSION` in
`../setup.sh`, aktuell `0.38.0`) als `pocketbase_X.Y.Z_windows_amd64.zip`.

Entpacke das ZIP — du brauchst nur die `pocketbase.exe`.

Lege sie hier ab: `server/pocketbase/local/pocketbase.exe`

(Die `.exe` ist in `.gitignore` ausgeschlossen — committen wäre unnötig.)

### 2. Erstmaliges Starten

PowerShell im `server/pocketbase/local/`-Verzeichnis:

```powershell
.\run-local.ps1
```

Das Skript:
- Kopiert `pb_migrations/` + `pb_hooks/` aus dem Parent-Verzeichnis nach `pb_data_local/`
- Startet PocketBase auf Port 8090
- Migrations laufen automatisch beim ersten Start

PocketBase läuft im Terminal — solange das Fenster offen ist, ist der Server an.
Mit `Ctrl+C` stoppen.

### 3. Admin-User anlegen (einmalig)

Mit dem laufenden Server, in einem zweiten PowerShell:

```powershell
.\pocketbase.exe superuser create admin@local.test 'localpw123'
```

(Lokaler Admin, kein Online-Zugriff — schwaches Passwort OK.)

### 4. Admin-UI

Im Browser:
```
http://localhost:8090/_/
```

Login mit `admin@local.test` / `localpw123`. Du solltest die zwei Collections
`users` + `snapshots` sehen — identisch zu Production.

---

## Smoke-Tests laufen lassen

Bei laufendem lokalem PocketBase:

```powershell
cd C:\Users\tobia\Documents\auto-chess
& "C:\Users\tobia\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64.exe" `
    --headless --script res://scripts/tests/smoke_network_auth.gd
```

Alle vier Smoke-Skripte:
- `smoke_network_auth.gd`
- `smoke_network_upload.gd`
- `smoke_network_fetch.gd`
- `smoke_pool_integration.gd`

erwarten den Server auf `localhost:8090`. Wenn er nicht läuft, scheitern sie
mit Connection-Errors — sicheres Failsafe gegen Production-Verschmutzung.

---

## Reset des lokalen Pools

Wenn du den lokalen Test-Pool wipen willst (z.B. nach intensiver Smoke-Test-
Session):

```powershell
.\reset-local.ps1
```

Stoppt PocketBase nicht — nur die DB-Files. Server neu starten danach.

Alternativ: einfach `pb_data_local/` löschen und neu starten — Migrations
bauen alles wieder auf.

---

## Wenn die lokale Version aus dem Tritt mit Production gerät

Wenn Production auf eine neue v0.22.x-Version aktualisiert wird (siehe
`../setup.sh`), ziehe auch lokal die neue `pocketbase.exe`. Die Migrations
liegen versioniert im Repo, da gibt's keine Drift.
