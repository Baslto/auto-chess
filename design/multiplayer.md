# Asynchroner Multiplayer

**Abhängigkeiten:** [ghost_pool.md](ghost_pool.md) · [run_loop.md](run_loop.md) · [units.md](units.md)
**Referenziert von:** —

---

## Was es ist

Echte Spieler-Ghosts werden über einen Cloud-Pool ausgetauscht statt nur lokal in `user://ghosts/` zu liegen. Nach jedem Kampf lädt der Client einen `GhostSnapshot` ins Backend hoch, vor jedem PvP-Kampf zieht er einen fremden Snapshot aus dem Pool der passenden Runde.

Der Modus bleibt **asynchron** — kein Live-PvP, keine Sockets, keine Matchmaking-Queue. Der Spieler kämpft jederzeit gegen das eingefrorene Board eines anderen Spielers. Wenn das Backend nicht erreichbar ist, läuft das Spiel offline weiter (lokaler Ghost-Pool → `GhostGenerator`).

Die Snapshot-Datenstruktur (→ [ghost_pool.md](ghost_pool.md)) bleibt unverändert; das Speicher-Backend ist austauschbar — und genau das ist Kern dieses Designs.

---

## Architektur (backend-agnostisch)

```
┌─────────────────────────────┐        ┌─────────────────────────────┐
│ Schicht 1                   │        │ Schicht 2                   │
│ GhostSnapshot, GhostUnit    │◀──────│ GhostPoolManager (Autoload)  │
│ + to_dict() / from_dict()   │        │ Fallback-Kette:              │
│ + schema_version            │        │  1. NetworkClient (Cloud)    │
└─────────────────────────────┘        │  2. lokaler Disk-Pool        │
                                       │  3. GhostGenerator           │
                                       └───────────┬─────────────────┘
                                                   │
                                       ┌───────────▼─────────────────┐
                                       │ Schicht 2 (NEU)              │
                                       │ NetworkClient (Autoload)     │
                                       │  - authenticate()            │
                                       │  - upload_snapshot()         │
                                       │  - fetch_opponent()          │
                                       │  - lokaler Cache + Queue     │
                                       └───────────┬─────────────────┘
                                                   │ HTTPS / REST
                                       ┌───────────▼─────────────────┐
                                       │ PocketBase (self-hosted)     │
                                       │  - Users-Collection (Auth)   │
                                       │  - Snapshots-Collection      │
                                       │  - REST + Admin-UI           │
                                       │  - Cron-Hooks (Cleanup)      │
                                       └─────────────────────────────┘
```

**Strikte Schicht-1-Garantie:** `GhostSnapshot` / `GhostUnit` / `GhostGenerator` referenzieren weiterhin nur Schicht-1-Klassen. Sämtliche Netzwerk-Logik liegt in Schicht 2. Der NetworkClient kapselt das Backend — der Rest des Spiels darf weder PocketBase noch HTTP kennen.

---

## Datenformat (backend-unabhängig)

### Serialisierungs-Vertrag — ✅ implementiert (Phase A)

`GhostSnapshot.to_dict()` / `static from_dict(d)` und das gleiche auf `GhostUnit`. Backend-egal, weil alle drei Optionen JSON sprechen.

```gdscript
# GhostSnapshot.to_dict() — Stand: implementiert (Schema v4)
{
  "schema_version": 4,
  "game_version":   "0.1.0",
  "run_id":         int,
  "round":          int,
  "player_level":   int,
  "gold_remaining": int,
  "player_id":      String,
  "display_name":   String,
  "prestige":       int,
  "board": [
    {
      "unit_id":     "ironhide",
      "instance_id": 0,
      "unit_level":  1,
      "col": 3, "row": 2,
      "modifiers":   { "hp": 240, "damage": 12 }   # aggregiert pro Stat
    },
    ...
  ]
}
```

### Modifier-Aggregation (Schema v4)

`GhostUnit.modifiers` ist ein `Dictionary{stat: int}` — pro Stat *eine* Summe, nicht eine Liste von Einzelposten. Hintergrund: `RunModifierManager.apply_one` ist rein additiv (`c.max_hp += delta`, Clamps am Ende der Addition), Reihenfolge und Granularität haben keine semantische Bedeutung. Per-Source-Tracking wird nirgendwo gelesen.

Wirkung: Snapshots schrumpfen um ~95% bei hochgelevelten Units (z.B. vitalfist Level 6 von ~130 Einträgen auf 3). Die In-Memory-Repräsentation in `RunModifierManager.instance_modifiers` folgt dem gleichen Format — kein doppelter Datenpfad.

### Versionierung — ✅ implementiert

| Feld | Wer ändert | Wirkung beim Mismatch |
|---|---|---|
| `SCHEMA_VERSION: int = 4` | Code-Änderung am Snapshot-Layout | `is_compatible(d)` gibt false zurück → Snapshot wird verworfen |
| `GAME_VERSION: String = "0.1.0"` | Balance-Patch, Roster-Änderung | dito |

**Schema-Historie:**
- v1: Initial (board, run/round/level/gold, player_id)
- v2: `GhostUnit.modifiers` als `Array[{stat, value}]` (run-permanente Buffs)
- v3: `display_name` + `prestige` für EnemyInfo-Anzeige
- v4: `GhostUnit.modifiers` als `Dictionary{stat: int}` (aggregiert) — Snapshot-Size-Reduktion

Beide Konstanten in [scripts/data/ghost_snapshot.gd](../scripts/data/ghost_snapshot.gd).

### Determinismus — ✅ auditiert (Phase A)

Replay-Battles müssen auf jedem Client bit-identisch laufen. Auditiert in [test_determinism.gd](../scripts/tests/test_determinism.gd) (7 Szenarien × 25 Wiederholungen) und [test_dot_split_tiebreaker.gd](../scripts/tests/test_dot_split_tiebreaker.gd) (5 Tiebreaker-Fälle). Cross-Prozess-Tests stehen noch aus, sind aber strukturell vorbereitet.

---

## Identity — ✅ implementiert (Phase A)

`autoloads/player_identity.gd` generiert beim ersten Start eine RFC-4122-v4-UUID und speichert sie in `user://profile.cfg`, default `display_name = "Player_XXXX"`.

### Anonymer Auth-Flow (Phase C)

PocketBase v0.22 hat keinen nativen Anonymous-Auth-Modus. Workaround:

- **Email** wird aus der UUID erzeugt: `<uuid-no-hyphens>@anon.local`
- **Passwort** = die UUID selbst (36 Zeichen, hoch-entropisch genug)
- **Username** = UUID mit `_` statt `-`
- NetworkClient versucht beim Start `auth-with-password`; bei 400 → User per `POST /collections/users/records` anlegen, dann nochmal auth
- PocketBase generiert intern eine 15-Char Record-ID — die wird als `player_id` in den Snapshots gespeichert (Relation auf die `users`-Collection)

### Upgrade-Pfad zu echten Accounts (zukünftig)

Der anonyme Account ist ein **echter** PocketBase-User mit allen Feldern — er hat nur noch keine sinnvolle Email/Passwort-Kombination. Daher ist der Upgrade-Pfad sauber:

1. Profil-UI im Client zeigt „Account aufwerten" wenn `email.endswith("@anon.local")`
2. Spieler gibt echte Email + neues Passwort ein
3. Client schickt `PATCH /collections/users/records/<record-id>` mit den neuen Werten + `verified: false`
4. Email-Verifikation läuft via PocketBase-Standard-Flow (Confirmation-Link in Mail)
5. **Record-ID bleibt erhalten** → alle bestehenden Snapshots gehören weiterhin dem Spieler

OAuth (Discord/Google/Apple) lässt sich später **zusätzlich** im Admin-UI aktivieren, ohne Schema-Bruch. Spieler kann dann zwischen Email-Login und OAuth wählen. Diese Erweiterungen sind eigene Mini-Meilensteine, nicht Teil von M36.

---

## Backend: PocketBase

**Was es ist:** Single-Binary in Go, SQLite-backed. Bringt Users-Auth, REST-API, Realtime, Admin-UI, Cron-Hooks und konfigurierbare Profil-Felder out-of-the-box mit.

**Kosten:** ~$4–5/Monat fix für einen kleinen VPS (Hetzner CX11 / OVH Eco). Backups via Cron-Job auf S3-kompatiblen Object Store (Backblaze B2 hat Free-Tier) oder per `rsync` lokal.

**Kapazität:** SQLite + ein CX11 verkraftet >10.000 aktive Spieler ohne Last-Probleme — Bottleneck wird eher Netzwerk-Egress als Storage oder CPU.

**Warum gewählt:**
- Fixkosten kalkulierbar (kein Free-Tier-Cliff)
- Kein Vendor-Lock-in — exportierbar als SQLite-File
- EU-Hosting trivial → DSGVO unkompliziert
- Auth + Profil-System fertig, aber optional (anonymes Setup zuerst, Email/OAuth später)
- Admin-UI für manuelle Inspektion und Pool-Management

**Trade-offs / Bewusste Akzeptanz:**
- Wir sind für Backups, Security-Updates und Uptime selbst verantwortlich
- Single-Point-of-Failure (kein automatischer Failover) — für Indie-Skala akzeptabel

→ Erwogene Alternativen siehe Anhang am Doc-Ende.

### Schema

Drei Collections:

**`users`** (PocketBase-Standard-Auth-Collection, erweitert):
- Standard-Felder: `id`, `email` (optional), `username`, `created`, `updated`
- Custom-Felder:
  - `display_name: text` (default aus UUID-Tail)
  - `country_code: text(2)` (optional, später)

**`snapshots`** (Base-Collection, der Hauptspeicher):
- `player_id: relation(users)` — wer hat den Snapshot erzeugt, indexed
- `round: number` — indexed
- `schema_version: number`
- `game_version: text` — indexed
- `data: json` — der komplette `GhostSnapshot.to_dict()`-Output
- `created` automatisch

Indices: composite `(round, game_version)` für den Fetch-Pfad.

**`run_stats`** (optional, später für Leaderboards):
- `player_id: relation(users)`
- `run_id: number`
- `final_round: number`
- `final_prestige: number`

### Validierung (Collection-Rules)

PocketBase hat keine SQL-Constraints, dafür Rule-Expressions pro Collection. Create-Rule für `snapshots`:

```
@request.auth.id != "" &&
@request.auth.id = @request.body.player_id &&
@request.body.schema_version = 1 &&
@request.body.game_version = "0.1.0" &&
@request.body.round >= 1 &&
@request.body.round <= 30
```

List-Rule (jeder kann lesen):
```
@request.auth.id != ""
```

Update / Delete für Spieler nicht erlaubt — nur Cron-Cleanup löscht.

### Cleanup-Hook

`pb_hooks/cleanup.js` läuft täglich um 03:00 UTC:
```javascript
cronAdd("cleanup_old_snapshots", "0 3 * * *", () => {
    $app.db().newQuery(`
        DELETE FROM snapshots
        WHERE game_version != '0.1.0'
           OR created < datetime('now', '-30 days')
    `).execute()
})
```

Pro `player_id` werden außerdem maximal 20 Snapshots pro Runde behalten (älteste verfallen) — als zweiter Cron-Hook.

---

## NetworkClient — Schicht 2 (neu, backend-unabhängig)

`autoloads/network_client.gd` — einzige Schnittstelle zum Backend. Schicht 1 darf das nicht referenzieren.

### Public API (für alle Varianten identisch)

```gdscript
signal connection_state_changed(connected: bool)
signal snapshot_uploaded(success: bool)

func authenticate() -> void                                            # fire-and-forget
func is_connected() -> bool
func upload_snapshot(snapshot: GhostSnapshot) -> void                  # fire-and-forget, queued bei Offline
func fetch_opponent(round_num: int) -> GhostSnapshot                   # async, gibt null bei Fehler/Offline
```

### Internes Verhalten (Backend-egal)

- **Upload-Queue:** Wenn offline, Snapshots in `user://upload_queue/` zwischenparken; bei Reconnect serialisiert hochladen
- **Fetch-Cache:** N=5 Snapshots pro Runde vorgehalten. `fetch_opponent` pullt aus Cache; im Hintergrund wird nachgeladen sobald Cache < N/2
- **Timeout:** 3 Sekunden für `fetch_opponent`, danach Fallback. Spieler soll nie länger als 3s auf Gegner warten
- **Retry:** Exponentielles Backoff bei Auth- und Upload-Fehlern (1s, 2s, 4s, ..., max 60s)

### Backend-Adapter

Eine einzige Datei `autoloads/network_client.gd` spricht PocketBase über reines `HTTPRequest` an — kein Community-SDK, um Addon-Pflege zu vermeiden. Endpoints:

| Operation | HTTP | Pfad |
|---|---|---|
| Auth (anonym, einmalig) | POST | `/api/collections/users/auth-with-password` oder `/records` für Create |
| Token-Refresh | POST | `/api/collections/users/auth-refresh` |
| Snapshot hochladen | POST | `/api/collections/snapshots/records` |
| Pool abfragen | GET  | `/api/collections/snapshots/records?filter=...&perPage=20` |

Filter-Beispiel für `fetch_opponent(round_num=5)`:
```
filter=(round=5 && game_version="0.1.0" && player_id!="{my_id}")
&sort=-created&perPage=20
```

Client zieht aus den 20 Ergebnissen zufällig einen — billiger als `RANDOM()` serverseitig und gibt natürliche Frische-Gewichtung über `sort=-created`.

### Konfiguration

`network.cfg` außerhalb des Repos (in `user://` oder via Build-Config):
```
[backend]
url = "https://auto-chess.example.com"     # PocketBase-Instanz
```

Kein API-Key nötig — Authentifizierung läuft über Auth-Token, der vom Login-Endpoint kommt und im `PlayerIdentity`-Profil zwischengespeichert wird.

Dev vs. Production: zwei separate PocketBase-Instanzen (lokal `http://localhost:8090` zum Entwickeln, Production auf VPS), Wahl per Build-Flag oder Env-Var.

---

## GhostPoolManager — Anpassung

`autoloads/ghost_pool_manager.gd` wird erweitert um die **Fallback-Kette** (identisch zur ursprünglichen Planung, backend-egal):

```gdscript
func get_ghost_for_round(round_num: int, current_run_id: int,
        force_generator: bool = false) -> GhostSnapshot:
    if force_generator:
        return _generate(round_num, current_run_id)

    if NetworkClient.is_connected():
        var remote: GhostSnapshot = NetworkClient.fetch_opponent(round_num)
        if remote != null:
            return remote

    var local: Array = _load_pool(round_num, current_run_id)
    if local.size() >= MIN_POOL_SIZE:
        return local[randi() % local.size()]

    return _generate(round_num, current_run_id)


func save_snapshot(snapshot: GhostSnapshot) -> void:
    if snapshot.board.is_empty():
        return
    _save_local(snapshot)
    NetworkClient.upload_snapshot(snapshot)
```

---

## Server-Logik

PocketBase liefert REST + Auth fertig — wir schreiben **keinen** eigenen Server-Code, nur Konfiguration:

1. **Collection-Schema** (via Admin-UI oder als migrierbares JSON in `pb_migrations/`)
2. **Collection-Rules** für List/Create (siehe oben unter „Validierung")
3. **`pb_hooks/cleanup.js`** für Cron-Cleanup
4. **Deployment-Skripte** für VPS (systemd-Unit, TLS via Caddy)

Das gesamte Server-Setup liegt versioniert in `server/pocketbase/` außerhalb des Godot-Projekts.

---

## UI (backend-unabhängig)

### Loading-State

Während `fetch_opponent` läuft, zeigt der PvP-Vorbereitungs-Screen einen Spinner mit Text „Suche Gegner…". Nach Timeout: nahtloser Fallback ohne sichtbaren Fehler — der Spieler bekommt einfach einen lokalen oder generierten Ghost.

### Gegner-Anzeige

```
vs. Player_3F9A     (Run #142, Runde 5)
```

Bei lokalem oder generiertem Ghost:
```
vs. Ghost           (offline / generiert)
```

### Connection-Indikator

Kleines Icon in der HUD-Ecke (`hud_controller.gd`):
- 🟢 verbunden
- 🟠 offline, Uploads queued
- ⚫ nicht authentifiziert

Klick auf das Icon öffnet einen Status-Dialog mit Queue-Größe und Retry-Button.

---

## Nicht in Scope

- Live-PvP (Echtzeit-Kampf gegen anderen Spieler)
- Matchmaking nach Skill / MMR
- Friends, Chat, Direkt-Challenges
- Leaderboards (kommt evtl. separat als eigener Meilenstein)
- Account-System mit Login/Passwort (anonymes `player_id` reicht)
- Cross-Save / Profil-Sync zwischen Geräten (Profil bleibt lokal)
- Replay-Sharing (nur Snapshots werden geteilt, kein Event-Log)

---

## Implementierungs-Phasen

### Phase A — Foundation ✅ abgeschlossen

Backend-agnostisch — alles unten zählt unabhängig von der Backend-Wahl.

1. ✅ `GhostSnapshot.to_dict()` / `from_dict()` ([ghost_snapshot.gd](../scripts/data/ghost_snapshot.gd))
2. ✅ `GhostUnit.to_dict()` / `from_dict()` ([ghost_unit.gd](../scripts/data/ghost_unit.gd))
3. ✅ `SCHEMA_VERSION` und `GAME_VERSION` Konstanten + `is_compatible(d)`
4. ✅ Player-Identity: [player_identity.gd](../autoloads/player_identity.gd) (UUID + `user://profile.cfg`)
5. ✅ Determinismus-Audit: [test_determinism.gd](../scripts/tests/test_determinism.gd), [test_dot_split_tiebreaker.gd](../scripts/tests/test_dot_split_tiebreaker.gd) — DoT-Split-Tiebreaker-Bug in [sim_champion.gd](../scripts/battle/sim_champion.gd) gefixt
6. ✅ Tests: [test_snapshot_serialization.gd](../scripts/tests/test_snapshot_serialization.gd) (22), [test_player_identity.gd](../scripts/tests/test_player_identity.gd) (10)

### Phase B — Backend-Setup

**Lokale Entwicklung zuerst, Production später.** Auf dem VPS wird erst alles ausgerollt wenn der Client lokal stabil läuft.

1. **Lokales PocketBase-Setup** in `server/pocketbase/`:
   - Binary herunterladen (Go-statisch, keine Dependencies)
   - `./pocketbase serve` → läuft auf `http://localhost:8090`
   - Admin-UI für Schema-Definition (`users` + `snapshots` Collections)
2. **Collections + Auth-Rules** im Admin-UI anlegen, dann via `pb_migrations/` als JSON exportieren → versioniert ins Repo
3. **`pb_hooks/cleanup.js`** für Cron-Hook
4. **README** mit Setup-Schritten zum Reproduzieren des lokalen Dev-Setups

Production-Hosting (VPS, TLS, Backup) folgt erst in Phase E — Phase B & C arbeiten gegen `localhost:8090`.

### Phase C — Integration (variant-agnostisch)

6. `GhostPoolManager` Fallback-Kette: Cloud → lokal → Generator
7. Upload-Queue für Offline-Modus
8. Fetch-Cache (5 Snapshots pro Runde)
9. Tests: `test_network_client.gd` mit Mock-HTTP

### Phase D — UI

10. Loading-State im PvP-Vorbereitungs-Screen
11. Gegner-Anzeige mit `player_id` / Run-Info
12. Connection-Indikator in [hud_controller.gd](../scripts/ui/hud_controller.gd)
13. End-to-End-Test mit Staging-Backend

### Phase E — Production-Rollout

14. VPS provisionieren (Hetzner CX11 EU, ~$4/Monat) + Caddy für TLS-Termination
15. PocketBase als systemd-Unit deployen, Migrations + Hooks von lokal kopieren
16. Backup-Cron: täglicher SQLite-Dump nach Backblaze B2 (Free-Tier) oder lokal-zu-Hause via `rsync`
17. Monitoring: Snapshot-Volume pro Runde, Fehlerquoten, Latenz (PocketBase-Logs oder externes Uptime-Tool)
18. Client-Build-Config umschalten von `localhost:8090` auf Production-URL

---

## Offene Fragen (vor Phase B klären)

- **VPS-Anbieter (für Phase E):** Hetzner CX11 (Deutschland, EU-DSGVO-freundlich) ist Default-Empfehlung. Alternativen: OVH, Netcup, oder selbst-gehostet auf eigenem Homeserver.
- **Display-Name (für Phase D):** Default `Player_XXXX` oder soll der Spieler eigenen Namen wählen können? Letzteres = neuer Mini-Meilenstein für Profil-UI + Moderation (verbotene Wörter, Eindeutigkeit).
- **OAuth jetzt oder später?** Anonymer Start reicht für PvP-Pool. Email/OAuth-Login lohnt sich wenn Cross-Device-Sync oder Friends/Leaderboards kommen — kann jederzeit nachgerüstet werden ohne Schema-Bruch.

---

## Implementierungsanweisungen

**Schicht 1 (Erweiterungen)** — ✅ erledigt in Phase A.

**Schicht 2 (neu)** — Phase B + C:
- `autoloads/network_client.gd` — Backend-spezifischer Adapter (eine der drei Varianten)

**Schicht 2 (Erweiterung)** — Phase C:
- `autoloads/ghost_pool_manager.gd` — Fallback-Kette

**Schicht 3 (Erweiterungen)** — Phase D:
- `scripts/ui/hud_controller.gd` — Connection-Indikator
- PvP-Vorbereitungs-UI — Loading-State + Gegner-Anzeige

**Außerhalb des Godot-Projekts** (Phase B/E):
- `server/pocketbase/pb_migrations/` — Collection-Schemas als JSON
- `server/pocketbase/pb_hooks/cleanup.js` — Cron-Hooks
- `server/pocketbase/README.md` — lokales Setup + Production-Deployment-Anleitung
- `server/pocketbase/systemd/auto-chess-pb.service` — Production-Unit
- `server/pocketbase/Caddyfile` — TLS-Reverse-Proxy (Phase E)

**Tests** — Phase C:
- `scripts/tests/test_network_client.gd` — Mock-HTTP, Queue-Verhalten, Cache, Timeouts

---

## Anhang: Erwogene Alternativen

Vor der Wahl auf PocketBase wurden zwei weitere Backends evaluiert:

**Supabase Free Tier** — Managed Postgres + Auth + PostgREST. Vorteile: null Eigenarbeit, Postgres-Lock-in gering. Nachteile: harter Sprung Free → $25/Monat-Plan wenn Limits überschritten werden, Datenhaltung beim US-Anbieter (DSGVO-Mehraufwand für EU-Spieler), Projekt pausiert nach 7 Tagen Inaktivität.

**Cloudflare Workers + D1** — Edge-Functions in TypeScript + SQLite-am-Edge. Vorteile: globale Latenz, sehr großzügige Free-Tier. Nachteile: ~150 Zeilen TypeScript selbst schreiben, kein fertiges User-System (HMAC selbst bauen), starker Vendor-Lock-in, D1 nicht hart auf EU-Region pinnbar.

**Heroic Cloud (Nakama)** — initiale Empfehlung. Verworfen wegen $50+/Monat-Minimum-Tarif.

PocketBase gewinnt durch: kalkulierbare Fixkosten ($4/Monat), null Vendor-Lock-in (exportierbar als SQLite-File), trivial EU-hostbar, fertiges Auth + Profil-System ohne Mehraufwand.
