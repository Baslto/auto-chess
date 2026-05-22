# Run-History

**Abhängigkeiten:** [multiplayer.md](multiplayer.md) · [run_loop.md](run_loop.md)
**Referenziert von:** —

---

## Was es ist

Jeder abgeschlossene Run wird als unveränderlicher Record im Backend gespeichert. Ein Run gilt als abgeschlossen, wenn er gewonnen (Win-Cap erreicht) oder verloren (Prestige auf 0) wurde. Aktuell gibt es keinen Surrender-Button — Run-Abbruch ist nur via Game-Close möglich (kein Upload) und liefert daher unvollständige Daten, die wir bewusst ignorieren.

Pro Run wird der End-Zustand persistiert: End-Board (Units inklusive Buffs), End-Level, End-Gold, End-Prestige, End-Wins, Resultat. Das reicht für eine History-Ansicht und einfache Player-Stats (Total Runs / Total Wins / Best Prestige), aggregiert direkt aus den Run-Records.

**Erweiterbarkeit:** Per-Round-Tracking innerhalb eines Runs (welche Units gekauft, welche Kämpfe gewonnen) ist später nachrüstbar als zusätzliches Feld `round_log: Array` ohne Schema-Bruch.

---

## Sichtbarkeit

Aktuell hat nur der Erzeuger Sinn als Leser (eigene History). Wir setzen die Collection-Rules aber gleich so, dass **alle eingeloggten Spieler** lesen können — damit ein späteres Leaderboard ohne Schema-Migration möglich ist. Schreiben bleibt strikt auf den Erzeuger beschränkt.

---

## Architektur

```
┌─────────────────────────────┐
│ Schicht 1                   │
│ RunRecord (Resource)         │
│  - to_dict / from_dict      │
│  - SCHEMA_VERSION = 1       │
│  - is_compatible(d)          │
└─────────────────────────────┘
              ▲
              │ baut record bei run_won / run_lost
              │
┌─────────────────────────────┐
│ Schicht 3                   │
│ MainScreen                   │
│  → erbaut RunRecord aus      │
│    Manager-State + Board     │
│  → NetworkClient.upload_run  │
└──────────────┬──────────────┘
               │
┌──────────────▼──────────────┐
│ Schicht 2                   │
│ NetworkClient (autoload)     │
│  - upload_run(record)        │
│  - signal run_uploaded       │
└──────────────┬──────────────┘
               │ HTTPS / REST
┌──────────────▼──────────────┐
│ PocketBase                   │
│  - runs-Collection           │
└─────────────────────────────┘
```

**Schicht-Disziplin:**
- `RunRecord` darf nur `GhostUnit` referenzieren (selbst Schicht 1).
- HTTP-Logik bleibt in `NetworkClient`, Request-Bau in `PbRequestBuilder` (beides bestehend).
- `MainScreen` ist der einzige Trigger — `RunController` re-emittiert nur die bestehenden Signale, keine neue Kopplung.

---

## Datenformat — RunRecord

```gdscript
class_name RunRecord
extends Resource

const SCHEMA_VERSION: int = 1
const GAME_VERSION: String = "0.1.0"   # synchron mit GhostSnapshot

@export var player_id: String = ""
@export var run_id: int = 0
@export var final_round: int = 0
@export var result: String = ""          # "victory" | "defeat"
@export var wins: int = 0
@export var player_level: int = 1
@export var gold_remaining: int = 0
@export var prestige: int = 0
@export var final_board: Array[Resource] = []  # Array[GhostUnit]
```

`to_dict()` erzeugt:

```json
{
  "schema_version": 1,
  "game_version":   "0.1.0",
  "player_id":      "...",
  "run_id":         42,
  "final_round":    30,
  "result":         "victory",
  "wins":           8,
  "player_level":   7,
  "gold_remaining": 16,
  "prestige":       11,
  "final_board": [
    { "unit_id": "vitalfist", "instance_id": 5, "unit_level": 3,
      "col": 3, "row": 2, "modifiers": { "hp": 1230, "damage": 240 } },
    ...
  ]
}
```

Das `final_board` nutzt das v4-Modifier-Format aus [multiplayer.md](multiplayer.md) — gleiche `GhostUnit.to_dict()`-Serialisierung wie Snapshots.

---

## PocketBase-Schema

**Collection `runs`:**

| Feld | Typ | Notizen |
|---|---|---|
| `player_id` | `relation(users)`, cascadeDelete, required | indexed |
| `run_id` | `number`, onlyInt, required | clientseitig vergeben |
| `final_round` | `number`, 1..30, onlyInt, required | |
| `result` | `text`, required | `"victory"` oder `"defeat"` |
| `wins` | `number`, 0..30, onlyInt, required | |
| `player_level` | `number`, 1..10, onlyInt, required | |
| `gold_remaining` | `number`, 0+, onlyInt, required | |
| `prestige` | `number`, 0..15, onlyInt, required | |
| `final_board` | `json`, required | Array von GhostUnit-Dicts |
| `game_version` | `text`, required | für Cleanup-Filter |
| `schema_version` | `number`, onlyInt, required | für Layout-Migration |
| `created` | `autodate(onCreate)` | indexed |
| `updated` | `autodate(onCreate+onUpdate)` | |

**Indizes:**
- `(player_id, created DESC)` — für History-Liste pro Spieler
- `(game_version)` — für Cleanup-Filter
- `(prestige DESC, created DESC)` — vorbereitend für Best-Prestige-Leaderboard (kein Aufwand jetzt, sehr günstig später)

**Rules:**

```
listRule:   @request.auth.id != ""
viewRule:   @request.auth.id != ""
createRule: @request.auth.id != "" &&
            @request.body.player_id = @request.auth.id &&
            @request.body.schema_version >= 1 &&
            @request.body.game_version = "0.1.0" &&
            @request.body.final_round >= 1 &&
            @request.body.final_round <= 30 &&
            (@request.body.result = "victory" || @request.body.result = "defeat")
updateRule: null
deleteRule: null
```

`schema_version` als `>=` (statt `=`) damit clientseitige Bumps nicht durch Server-Pin brechen — Validation findet ohnehin clientseitig via `is_compatible()` statt.

**Cleanup (pb_hooks/cleanup.pb.js):** Filter `game_version != "0.1.0"` löscht Records nach Balance-Patches. Kein Zeit-Cap und kein Anzahl-Cap (User-Anforderung: unbegrenzte History pro Spieler).

---

## NetworkClient — Erweiterung

`autoloads/network_client.gd` bekommt eine neue Op:

```gdscript
signal run_uploaded(success: bool, error_msg: String)

enum {
    ...,
    OP_UPLOAD_RUN,
}

func upload_run(record: RunRecord) -> void
```

Implementation parallel zu `upload_snapshot` — gleicher Pattern (fresh HTTPRequest, queue_free nach Response). Server-Pfad: `POST /api/collections/runs/records`.

`PbRequestBuilder.upload_run(base_url, auth_token, player_record_id, record)` baut Body:

```json
{
  "player_id":      "<record_id>",
  "run_id":         42,
  "final_round":    30,
  "result":         "victory",
  "wins":           8,
  "player_level":   7,
  "gold_remaining": 16,
  "prestige":       11,
  "final_board":    [...],
  "game_version":   "0.1.0",
  "schema_version": 1
}
```

`final_board` als JSON-Array, **nicht** als Wrapper-Object — entspricht dem PocketBase-`json`-Feld direkt.

---

## Trigger — MainScreen

`scripts/ui/main_screen_v2.gd` hat bereits Connect-Stellen für `run_won` / `run_lost` (öffnen das RunOver-Modal). Wir erweitern sie:

```gdscript
_run_controller.run_won.connect(_on_run_finished.bind(true))
_run_controller.run_lost.connect(_on_run_finished.bind(false))
```

`_on_run_finished(won: bool)` baut den Record:

1. `final_board` aus aktueller Bench/Board-Platzierung (gleicher Reader wie `_build_player_snapshot`)
2. `result = won ? "victory" : "defeat"`
3. Restliche Felder aus Managern (`_gm.wins`, `_gm.current_round`, `_level.current_level`, `_gold.gold`, `_prestige.prestige`)
4. `player_id` aus `NetworkClient.get_record_id()` — falls leer (offline / nicht authed) → skip Upload, kein Fehler
5. Aufruf `NetworkClient.upload_run(record)`

Bei `not is_authenticated()` wird **nicht queued** wie bei Snapshots — Run-Records sind unkritisch für Spielfluss und die Implementierung von Offline-Queue lohnt sich erst wenn UI dranhängt. Sammelt sich also Datenverlust falls offline. Akzeptierter Trade-off für M38.

---

## Player-Stats — bewusst NICHT in eigene Collection

Wins / Total Runs / Best Prestige werden bei Bedarf aus `runs` aggregiert (PocketBase-API: `?filter=player_id="X"&fields=result,prestige&perPage=500`). Bei <100k Runs/Spieler ist das günstiger und konsistenter als eine `player_stats`-Cache-Collection.

Wenn später ein globales Leaderboard kommt: dann ist eine `player_stats`-Materialisierung sinnvoll (via Cron). Für jetzt: nein.

---

## Nicht in Scope (M38)

- UI für History-Anzeige (kommt als eigener Mini-Meilenstein nach M38)
- Offline-Queue für Run-Uploads (nicht kritisch genug)
- Surrender-Button (geplant aber separates Feature)
- Per-Round-Log im Record (Schema-Erweiterung später, ohne Bruch)
- Leaderboards (eigener Meilenstein)
- `player_stats` Materialisierungs-Collection

---

## Implementierungs-Phasen

### Phase 1 — Daten + Backend

1. `scripts/data/run_record.gd` (Schicht 1) — Resource mit `to_dict` / `from_dict` / `is_compatible`
2. `PbRequestBuilder.upload_run` (statische Methode)
3. `server/pocketbase/pb_migrations/1700000004_create_runs.js`
4. Cleanup-Hook erweitern um `runs` mit `game_version`-Filter

### Phase 2 — Client-Integration

5. `NetworkClient.upload_run` + `OP_UPLOAD_RUN` + `signal run_uploaded`
6. `main_screen_v2.gd`: Listener auf `run_won` / `run_lost` baut Record + ruft Upload

### Phase 3 — Tests

7. `test_run_record_serialization.gd` — Schicht-1-Round-Trip, Versionen, JSON-Safety
8. `test_pb_request_builder.gd` erweitern um `upload_run`-Builder-Tests

### Phase 4 — Production-Deploy (manuell, nicht Teil dieses MS)

9. Migration auf VPS ziehen (PocketBase erkennt neue Files in `pb_migrations/` automatisch beim Restart)
10. Sanity-Check via Admin-UI
