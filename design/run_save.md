# Run-Save / Continue-Run

**Abhängigkeiten:** [multiplayer.md](multiplayer.md) · [run_loop.md](run_loop.md) · [run_history.md](run_history.md)
**Referenziert von:** —

---

## Was es ist

Der Spieler kann das Spiel mitten in einem Run schließen und beim nächsten Start exakt da weitermachen wo er aufgehört hat. Save erfolgt automatisch bei jedem PRE_ROUND-Phase-Start (vor jedem Kampf), Resume via "Run fortsetzen"-Button im Hauptmenü.

**Single-Save pro Spieler:** Nur ein Run gleichzeitig speicherbar. Jeder neue Save überschreibt den alten. Bei Run-Ende (Victory/Defeat) wird der Save gelöscht.

---

## Save-Format

### Schicht-1-Datenklasse — `SavedRunState`

```gdscript
class_name SavedRunState
extends Resource

const SCHEMA_VERSION: int = 1
const GAME_VERSION: String = "0.1.0"

# ── Manager-State ─────────────────────────────────────────
@export var run_id: int = 0
@export var current_round: int = 1
@export var current_phase: int = 0       # RoundPhase enum value
@export var wins: int = 0
@export var gold: int = 0
@export var player_level: int = 1
@export var player_xp: int = 0
@export var prestige: int = 0
@export var current_streak: int = 0

# ── Per-Unit-State ─────────────────────────────────────────
# Jeder Eintrag: {iid, unit_id, xp, level}
@export var units: Array = []
@export var next_instance_id: int = 0

# iid (String/int) → {stat: int} (aggregiert, gleicher Aufbau wie GhostUnit)
@export var modifiers: Dictionary = {}

# ── Placement-State ─────────────────────────────────────────
# Bench: Array von {iid, slot_index}
@export var bench: Array = []
# Grid: Array von {iid, col, row}
@export var board: Array = []

# ── Shop-State ─────────────────────────────────────────
# Array von unit_id (Slot-Position implizit per Index). Leerer Slot = "".
@export var shop_slots: Array = []
@export var shop_first_active: bool = false

# ── Server-Metadaten (read-only) ─────────────────────────────────────────
@export var pb_id: String = ""
```

`to_dict()` / `from_dict(d)` mit JSON-sicherer Serialisierung (int-keys werden zu strings via JSON).

### Schema-Versionierung

Identisches Pattern wie GhostSnapshot / RunRecord:
- `SCHEMA_VERSION = 1` initial
- Inkompatible Schemas werden bei Resume verworfen (`is_compatible(d)`), Server-Save bleibt aber gespeichert — Cleanup-Cron räumt nach `game_version`-Bump.

---

## PocketBase-Schema

**Collection `saved_runs`:**

| Feld | Typ | Notizen |
|---|---|---|
| `player_id` | `relation(users)`, cascadeDelete, **unique** | Pro Spieler maximal 1 Record |
| `state` | `json`, required | Voller `SavedRunState.to_dict()`-Output |
| `game_version` | `text`, required | Für Cleanup |
| `schema_version` | `number`, required, min:1 | |
| `created` | `autodate` | |
| `updated` | `autodate(onCreate+onUpdate)` | |

**Indizes:**
- `(player_id)` — UNIQUE-Constraint
- `(game_version)` — Cleanup-Filter

**Rules:**
- `listRule: id = @request.auth.id || @request.body.player_id = @request.auth.id` — own only (defensive — alternativ player_id-Filter)
- Eigentlich nur eigene Records lesbar:
  ```
  listRule: @request.auth.id = player_id
  viewRule: @request.auth.id = player_id
  ```
- `createRule: auth.id = body.player_id && body.game_version = "0.1.0"`
- `updateRule: auth.id = player_id` (own only)
- `deleteRule: auth.id = player_id`

**Cleanup-Hook:**
```javascript
cronAdd("cleanup_saved_runs_game_version", "0 4 * * *", () => {
    $app.db().newQuery(`
        DELETE FROM saved_runs WHERE game_version != '${CURRENT_GAME_VERSION}'
    `).execute();
});
```

Keine Anzahl-/Zeit-Caps — pro Spieler exakt 1 Record.

---

## API-Endpoints (via PbRequestBuilder + NetworkClient)

### Upload (create or replace)

Zwei Wege:
- Erst-Save: `POST /api/collections/saved_runs/records`
- Update: `PATCH /api/collections/saved_runs/records/<id>`

NetworkClient hält die `pb_id` nach erstem erfolgreichen Upload im Memory. Wenn Reset, neuer POST. Sonst PATCH.

Alternativ: immer DELETE+POST. Einfacher aber unnötiger I/O. Wir gehen mit POST/PATCH.

### Fetch

`GET /api/collections/saved_runs/records?filter=player_id="X"&perPage=1`

Erwartet 0 oder 1 Result. Mehr wäre Bug (unique-Constraint).

### Delete

`DELETE /api/collections/saved_runs/records/<id>` bei Run-Ende.

---

## Save-Trigger

`main_screen_v2.gd` hört auf `_gm.phase_started`:

```gdscript
func _on_phase_started(phase: int) -> void:
    ...
    if phase == RoundPhase.PRE_ROUND or phase == RoundPhase.PRE_ROUND_SPECIAL:
        _save_current_run()
```

`_save_current_run()` baut den `SavedRunState` aus den Autoloads + UI-State und triggert `NetworkClient.upload_saved_run(state)`.

**Warum PRE_ROUND und nicht später:**
- Saubere Phasen-Grenze (kein Kampf läuft, kein UI-Übergang)
- Spieler hat noch keine neuen Buy/Sell-Aktionen gemacht in der Phase → Save reflektiert pre-shop State
- Falls Crash im Shop: Spieler verliert Shop-Aktionen aber nicht Battle-Outcome

**Save bei Shop-Aktionen?**
Nein für v1. Wenn der Spieler im Shop crasht, verliert er die unbuyed Gold-Reserve aber nichts Schlimmes.

---

## Run-Ende → Delete

`main_screen_v2._upload_run_record(won)` (existing) wird parallel erweitert:

```gdscript
_run_controller.run_won.connect(func(): _delete_saved_run())
_run_controller.run_lost.connect(func(): _delete_saved_run())
```

`_delete_saved_run()` löscht den Server-Record + cleart die `pb_id` im NetworkClient.

---

## Resume-Flow

### MainMenu

`main_menu_v2._ready()`:
1. Nach Auth: `NetworkClient.fetch_saved_run()`
2. Auf `saved_run_fetched(state, error)`-Signal warten
3. Bei Erfolg + nicht-null + kompatibel → "Run fortsetzen"-Button aktivieren
4. Bei null/Fehler → Button bleibt disabled

Continue-Klick:
1. Saved state ist schon gefetcht und im `NetworkClient.pending_saved_state` gehalten
2. `change_scene_to_file("res://scenes/main_v2.tscn")`
3. MainScreen liest beim `_ready` den pending state

### MainScreen

`main_screen_v2._ready()`:
1. Prüfe ob `NetworkClient.pending_saved_state` gesetzt ist
2. Wenn ja: `_resume_run(state)` statt `_run_controller.start_run()`
3. Wenn nein: normales `start_run()`

`_resume_run(state)`:
1. **Manager restoren** (alle reset_for_new_run skippen, stattdessen direkt setzen):
   - `_gm.current_round = state.current_round` etc.
   - `_gold.gold = state.gold`
   - `_level.current_level = state.player_level`, `_level.current_xp = state.player_xp`
   - `_prestige.prestige = state.prestige`
   - `_streak.current_streak = state.current_streak`
2. **UnitXpManager rebuild**:
   - `_xp.reset_for_new_run()`
   - Für jede Unit in state.units: `_xp.register_unit(unit_id)`, dann `add_xp` so dass das gespeicherte Level erreicht wird
   - `_xp.next_instance_id` wiederherstellen
3. **RunModifierManager rebuild**:
   - `_run_mods.reset_for_new_run()`
   - Für jeden modifiers-Eintrag: einzelne `add_modifier`-Calls (oder direkte Dict-Injektion — wir wählen direkte Injektion damit `add_modifier` nicht via signal_changed feuert)
4. **Bench restoren**:
   - Für jeden bench-Eintrag: `_bench.add_unit(visual, unit_data, iid)` an `slot_index`
5. **Grid restoren**:
   - Für jeden board-Eintrag: `_player_grid.place_unit(col, row, visual, unit_data, iid)`
6. **Shop restoren**:
   - `_shop_modal._slot_data` mit gespeicherten unit_ids befüllen
   - `_shop_modal._first_shop_active = state.shop_first_active`
7. **Phase setzen**:
   - `_gm.enter_phase(state.current_phase, true)` — force-emit
8. `NetworkClient.pending_saved_state = null` (consumed)

**Visuelle Rekonstruktion:** Da Modifiers im Save aggregiert sind und die Manager direkt gefüllt werden, sieht alles aus wie vor dem Save.

---

## Edge-Cases

1. **Save-Upload fehlgeschlagen** (offline, 4xx): Push-Warning loggen, weiterspielen. Nächste Phase wird re-tried. Kein User-facing Error.

2. **Fetch beim Login schlägt fehl**: Continue-Button bleibt disabled. Spieler kann immer noch normalen Run starten.

3. **Saved-State inkompatibel** (game_version-Bump): Fetch returnt state-aber-Schema, Client verwirft via `is_compatible()`. Continue-Button bleibt disabled. Server-Cleanup-Cron räumt das auf.

4. **Spieler clickt während Save in-flight Continue**: Continue-Button ist nur enabled wenn Fetch fertig+Erfolg. Race verhindert.

5. **Crash zwischen Save und Run-Ende**: Beim nächsten Login sieht der Spieler eine "Continue" Option für den abgebrochenen Run — aus seiner Sicht okay.

6. **2 Devices gleichzeitig**: Beide schreiben in den gleichen Record (PATCH ist last-write-wins). Wir akzeptieren das — Single-Player-Spiel, gleichzeitiges Spiel auf 2 Geräten ist Spielerproblem.

---

## Nicht in Scope

- Multiple saved runs pro Spieler (1 reicht)
- Save mid-battle (Snapshot ist Pre-Battle)
- Conflict-Resolution bei concurrent edits
- Lokales Fallback wenn Server down (späterer Mini-MS)
- Manual "Save jetzt"-Button (auto-save reicht)

---

## Implementierungs-Phasen

### Phase 1 — Schicht 1 + Tests

1. `SavedRunState` Klasse
2. `PbRequestBuilder` upload/fetch/delete saved_run
3. Tests für beide

### Phase 2 — Server

4. PB-Migration `1700000006_create_saved_runs.js`
5. Cleanup-Hook erweitern

### Phase 3 — NetworkClient

6. 3 neue Ops + Signals + `pending_saved_state` Feld

### Phase 4 — Save-Trigger

7. MainScreen hört auf PRE_ROUND → save
8. MainScreen löscht bei run_won/run_lost

### Phase 5 — Resume-Flow

9. MainMenu fetch + Continue-Button enable
10. MainScreen `_resume_run()` + Manager-Restore-Logik

### Phase 6 — Verifikation

11. Tests grün
12. Manueller Smoke-Test: Run starten, Game schließen, wieder öffnen, Continue, prüfen ob alles passt
13. Production-Deployment (separate Step)

---

## Implementierungsanweisungen

**Schicht 1 (neu):**
- `scripts/data/saved_run_state.gd`
- `scripts/network/pb_request_builder.gd` — 3 Methoden erweitern

**Schicht 2 (Erweiterung):**
- `autoloads/network_client.gd` — 3 Ops + 3 Signals + `pending_saved_state` + `pending_save_pb_id`

**Schicht 3 (Erweiterung):**
- `scripts/ui/main_screen_v2.gd` — save-on-phase, delete-on-run-end, resume_run
- `scripts/ui/main_menu_v2.gd` — fetch on _ready, Continue enable, scene-change

**Server:**
- `server/pocketbase/pb_migrations/1700000006_create_saved_runs.js`
- `server/pocketbase/pb_hooks/cleanup.pb.js` — neuer Cron

**Tests:**
- `scripts/tests/test_saved_run_state_serialization.gd`
- `scripts/tests/test_pb_request_builder.gd` — erweitern um saved_run-Tests
