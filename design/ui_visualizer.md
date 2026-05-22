# UI / Battle Visualizer

**Abhängigkeiten:** [combat.md](combat.md) · [shop.md](shop.md) · [run_loop.md](run_loop.md) · [pve.md](pve.md)
**Status:** Design fertig

---

## Was es ist

Schicht-3-UI für das Spiel: Run-HUD, Spieler-/Gegner-Grid, Bench mit Drag & Drop, Shop-Modal, PvE-Auswahl, Battle-Visualizer der Schicht-1-Events abspielt, End-Overlays.

Die UI **konsumiert ausschließlich** Sim-Output (`BattleResult`, `BattleEvent`-Liste) und Autoload-State — sie ändert keinen Sim-State direkt.

---

## Hauptlayout

```
┌─ MainScreen (Control, voll-Anchor) ─────────────────────────────┐
│ ┌─ HUDBar (HBoxContainer, oben) ────────────────────────────┐ │
│ │ Gold | Prestige | Wins x/10 | Round N (PvE/PvP) | Lvl + XP│ │
│ └────────────────────────────────────────────────────────────┘ │
│ ┌─ Body (HBoxContainer, expand) ────────────────────────────┐ │
│ │ ┌─ BenchColumn ┐ ┌─ BattleArea (VBox) ─┐ ┌─ ControlPanel ┐│ │
│ │ │ Bench-Label  │ │ EnemyGrid (7×3)     │ │ Fight-Button  ││ │
│ │ │ Bench-Slot 1 │ │ ───────────────     │ │ Result-Label  ││ │
│ │ │ … (6 Slots)  │ │ PlayerGrid (7×3)    │ │ Skip-Button   ││ │
│ │ │ SellZone     │ │                     │ │               ││ │
│ │ └──────────────┘ └─────────────────────┘ └───────────────┘│ │
│ └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│ ┌─ ModalLayer (CenterContainer, full-screen, hidden) ───────┐  │
│ │ ShopModal | PveSelection | BattleEndOverlay | RunOverOverlay │
│ └────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────┘
```

Alle Container nutzen `size_flags` + Anchors — keine Pixel-Werte. Tile-Größe wird dynamisch aus Container-Breite berechnet (vorhandene Logik in `board_ui.gd` als Vorlage), `clamp(60, 150)`.

---

## HUD (oben)

`HudController` (Schicht 3, `Node`) auf `HUDBar` HBoxContainer mit fünf Labels:

| Feld | Format | Quelle |
|---|---|---|
| Gold | `"Gold: %d"` | `GoldManager.gold_changed` |
| Prestige | `"Prestige: %d/15"` | `PrestigeManager.prestige_changed` |
| Wins | `"Wins: %d/10"` | `GameManager.wins_changed` (M6-Erweiterung, siehe unten) |
| Round | `"Runde %d  %s"` mit `PvE`/`PvP` | `GameManager.round_started` |
| Level | `"Lvl %d  XP %d/%d"` | `LevelManager.xp_changed`/`level_changed` |

Verdrahtung in `_ready()` via `get_node("/root/...")` (Identifier-Resolution-Workaround in `--script`-Mode war in M6 nötig — bleibt Pattern).

**Voraussetzung M6-Patch:** `GameManager` bekommt ein `wins_changed(new_wins: int)`-Signal, das in `record_win()` direkt nach dem `wins += 1` emittiert. Konsistent mit `gold_changed`/`prestige_changed`/`xp_changed`. Ohne dieses Signal müsste der HUD auf `round_started` pollen, was bei Run-Won (10. Win, kein advance_round mehr) zum Stillstand führt.

---

## Grid-Visualisierung

**Zwei `GridController`-Instanzen** (Schicht 3, `Node`): `EnemyGridController` und `PlayerGridController`. Beide nutzen 7 Spalten × 3 Reihen.

- **Enemy-Grid** zeigt Sim-Zeilen 0–2 (entspricht UI-Zeilen 0–2 von oben).
- **Player-Grid** zeigt Sim-Zeilen 3–5 (entspricht UI-Zeilen 0–2 — die `place_unit(col, row)`-API nimmt UI-Zeilen 0–2, und der Caller mappt zwischen Sim-Zeile und UI-Zeile).
- Trennlinie: `HSeparator` zwischen den Grids.

Tiles sind eigenes Widget (`tile_view.tscn` — neu schreiben):
- `Control` mit innerem `Panel` (für Hintergrund) und Slot für `UnitVisual`-Instanz
- Hover-Highlight (Theme-Override) und Drop-Highlight (grün bei valid drop)
- Receiver für `_can_drop_data`/`_drop_data` (Drag & Drop)
- Player-Tiles akzeptieren Drops, Enemy-Tiles **niemals**.
- Setter `set_drop_highlight(active: bool)` für visual feedback während Drag.

---

## Bench

`BenchController` (Schicht 3) auf einem VBoxContainer mit 6 `bench_slot.tscn`-Instanzen — vertikal als linke Spalte des Body-Layouts. SellZone hängt darunter in derselben Spalte.

**BenchController-API:**
```gdscript
const MAX_SLOTS: int = 6

signal bench_full_changed(is_full: bool)
signal placement_changed                       # bei jedem Move/Swap

func add_unit(unit_data: UnitData, instance_id: int) -> bool
func remove_unit(slot_index: int) -> void
func has_room() -> bool                        # bench_count < MAX_SLOTS
func is_full() -> bool                         # bench_count == MAX_SLOTS
func collect_iids() -> Array[int]              # alle aktuellen instance_ids
```

`add_unit` lehnt ab und gibt `false` zurück wenn die Bench voll ist. Beim Übergang von 5→6 Units wird `bench_full_changed(true)` emittiert; beim Übergang 6→5 (durch Drag-aufs-Board oder Verkauf) wird `bench_full_changed(false)` emittiert.

**Bench-Slot:**
- Wie ein Tile, aber zeigt eine Card-ähnliche Mini-Anzeige (Unit-Name, Cost, Keywords kompakt)
- Drag-Source: `_get_drag_data` liefert ein Dictionary `{unit_data, instance_id, source_kind: "bench"|"board", source_pos}`
- Drag-Target: akzeptiert nur Bench↔Bench-Move oder Board→Bench-Rückzug

**Shop-Disable bei voller Bench:** `MainScreen` verbindet `bench_full_changed` mit den Shop-Slots: bei `is_full = true` werden alle `ShopSlot`s via `set_purchasable(false)` deaktiviert (separat vom Gold-basierten Disable). Damit bleibt der `ShopController` agnostisch zur Bench, und ein versehentlicher Kauf bei voller Bench ist UI-seitig unmöglich. Bei Re-Open eines Shops oder beim Übergang `is_full = false` muss `MainScreen` die normale `_refresh_buttons()`-Logik des Shops wieder aktivieren (entweder durch Reroll-Trigger oder direkten Aufruf).

**Drag-Payload-Schema (universal für Tiles und Bench-Slots):**
```gdscript
{
    "unit_data":   UnitData,
    "instance_id": int,
    "source_kind": String,    # "bench" oder "board"
    "source_pos":  int|Vector2i,  # Bench-Index oder Board-Tile-Vector2i
}
```

**Drop-Validierung:**
- `_can_drop_data(pos, data)`: prüft `data.source_kind` und `data.unit_data` exist; akzeptiert immer wenn target-Slot leer ist; bei besetzten Targets: swap (beide Slots tauschen ihre Inhalte).
- `_drop_data(pos, data)`: führt Move oder Swap aus, emittiert `placement_changed`-Signal vom GridController/BenchController.

---

## UnitVisual (in-Battle und in-Placement)

`unit_visual.tscn` — ein wiederverwendbares Widget, das eine Unit darstellt. **Eine** Implementierung sowohl für Placement (auf Tiles vor Kampf) als auch In-Battle (mit HP/Mana/Status während Replay).

**Aufbau (VBoxContainer):**
```
UnitVisual (Control)
├── NameRow (HBoxContainer)
│   ├── NameLabel
│   └── ShieldBadge (Label, sichtbar wenn shield > 0, Text "🛡 N")
├── HpBar (ProgressBar)
├── ManaBar (ProgressBar, sichtbar wenn mana_cost > 0)
└── StatusRow (HBoxContainer)
    ├── BurnLabel (Label, "B%d", versteckt wenn 0)
    ├── PoisonLabel (Label, "P%d", versteckt wenn 0)
    ├── StunLabel (Label, "STUN %d", versteckt wenn 0)
    └── SlowLabel (Label, "SLOW", versteckt wenn slow_active=false)
```

**HP-Bar-Farbe:**
- HP > 50%: grün (`#44CC44`)
- 20–50%: gelb (`#DDDD44`)
- <20%: rot (`#CC4444`)

**Public API:**
```gdscript
func setup(unit_id: String, display_name: String, max_hp: int, mana_cost: int) -> void
func set_hp(current: int, max_hp: int) -> void
func set_shield(value: int) -> void
func set_mana(current: int, cost: int) -> void
func set_burn_stacks(n: int) -> void
func set_poison_stacks(n: int) -> void
func set_stun_remaining(ticks: int) -> void
func set_slow_active(active: bool) -> void
func play_action() -> void          # kurzer Pulse (Tween scale 1.0→1.15→1.0, 0.12s)
func play_ability() -> void         # stärkerer Pulse (Tween scale 1.0→1.30→1.0, 0.20s)
func play_death() -> Tween          # fade out (0.4s) — Caller awaitet
func float_text(text: String, color: Color) -> void  # Damage-/Heal-Float
func tween_to(target_pos: Vector2, duration: float) -> Tween  # für MOVE-Events
```

**Float-Text:** spawnt ein temporäres Label das nach oben tweent und ausfadet (~0.6s Lebensdauer), dann freed.

---

## BattleVisualizer

`battle_visualizer.gd` (Schicht 3, `Node`).

**Setup:**
```gdscript
func play(events: Array[BattleEvent],
          visuals: Dictionary,            # actor_id → UnitVisual
          unit_meta: Dictionary,          # actor_id → {unit_id, max_hp, mana_cost, team, col, row}
          enemy_grid: GridController,
          player_grid: GridController) -> void
```

**Visual-Lookup:** `MainScreen._spawn_battle_visuals(player_lineup, enemy_lineup)` baut beim Aufstellen eine `Dictionary[actor_id → UnitVisual]` auf — pro `SimChampion.id` (= `actor_id` in den Events) wird ein `UnitVisual` instanziiert, auf das richtige Tile gesetzt und in der Map abgelegt. Diese Map wird `play()` als zweiter Parameter übergeben. Der Visualizer nutzt sie für direkten O(1)-Lookup bei jedem Event statt die Grids zu durchsuchen. `unit_meta` bleibt parallel für Stats die nicht im UnitVisual leben (team, Start-col/row für MOVE-Berechnung).

**Speed:**
- Feste Replay-Geschwindigkeit: 50ms pro Sim-Tick (entspricht Sim-Echtzeit, 20Hz).
- `skip_to_end()` durchläuft alle restlichen Events instant ohne Animationen — der einzige Geschwindigkeits-Schalter im MVP.

**Event-Replay-Schleife:**
```gdscript
func _play_events() -> void:
    var idx := 0
    var current_tick := 0
    while idx < _events.size():
        # Process all events for current_tick simultaneously
        var batch: Array = []
        while idx < _events.size() and _events[idx].tick == current_tick:
            batch.append(_events[idx])
            idx += 1

        for ev in batch:
            _dispatch(ev)        # spawnt Tween, float-Text, etc.

        if not _skipping:
            await get_tree().create_timer(0.05).timeout

        current_tick += 1
        # Skip empty ticks: jump to next event's tick
        if idx < _events.size() and _events[idx].tick > current_tick:
            current_tick = _events[idx].tick
```

**Event-Dispatch-Mapping:**

| Event | Visualisierung |
|---|---|
| `MOVE` | UnitVisual des Akteurs `tween_to(new_tile_pos, tick_duration)`. Akteur wird in Ziel-Tile verschoben (Logik im GridController). |
| `ACTION` | `play_action()` (scale 1.0→1.15→1.0, 0.12s) + Tile-Flash weiß (alpha 0.25, 0.3s). |
| `KEYWORD_APPLY` | Float-Text auf `target_id` mit Farbe + Wert. HP/Shield-Update auf UnitVisual. Status-Stacks aktualisieren (BURN→`set_burn_stacks`, etc.). |
| `KEYWORD_TICK` | Kleinerer Float-Text auf `actor_id` (DoT trifft sich selbst). HP-Update. |
| `DEATH` | `play_death()` Tween, danach Tile leeren. |
| `BATTLE_END` | `BattleEndOverlay` zeigt nach kurzer Pause Sieg/Niederlage + „Weiter"-Button. Visualizer emittiert `battle_finished(winner_team)`. |
| `ABILITY` | `play_ability()` (scale 1.0→1.30→1.0, 0.20s) + Float-Text "✨ %ability_id%" + Tile-Flash gold (alpha 0.5, 0.3s). KEYWORD_APPLY-Effekte folgen separat. |

**Float-Farben:**
- Damage (positiv): `#FF4444`
- Heal (damage<0 in KEYWORD_APPLY mit HEALING-keyword): `#44FF44`
- Burn-Tick: `#FF8844`
- Poison-Tick: `#AA44FF`
- Stun applied: `#FFDD44`
- Shield applied: `#8888FF`
- Andere: weiß `#FFFFFF`

**Stack-Tracking:** Visualizer hält intern `Dictionary[actor_id → {burn:int, poison:int, stun:int, slow:bool}]`. Pro KEYWORD_APPLY/KEYWORD_TICK aktualisiert er die Werte und ruft die Setter auf UnitVisual.

**Signal:** `battle_finished(winner_team: int)` nach Klick auf „Weiter" im Overlay.

---

## BoardBuilder (Schicht 1, neu)

`scripts/battle/board_builder.gd` — übersetzt `GhostSnapshot`/`PveBoard.units` in `Array[SimChampion]`.

```gdscript
class_name BoardBuilder
extends RefCounted

# Lädt UnitData via ID — sucht zuerst data/units/, dann data/monsters/.
static func load_unit_data(unit_id: String) -> UnitData

# Wandelt eine Liste GhostUnit (units-Array eines Snapshots oder PveBoards)
# in eine Array[SimChampion] um. Setzt team und position. Wendet level_rewards
# bis unit_level via UnitLevelHandler.apply_reward an.
static func build(units: Array, team: int) -> Array[SimChampion]
```

Auch nützlich: ein **Spieler-Lineup-Builder** der den aktuellen Bench/Board-State + UnitXpManager-Levels in `Array[SimChampion]` umwandelt:

```gdscript
static func build_player_lineup(placements: Array, xp_mgr: Node) -> Array[SimChampion]
# placements: Array of {unit_data: UnitData, instance_id: int, col: int, row: int}
# Liest current_level vom xp_mgr und wendet level_rewards bis dorthin an.
```

**Tests** (`scripts/tests/test_board_builder.gd`):
- `load_unit_data` findet Unit aus units/
- `load_unit_data` findet Monster aus monsters/
- `load_unit_data` returns null bei unbekannter ID
- `build` setzt team/col/row korrekt
- `build` mit unit_level=3 wendet level_rewards 2 und 3 an
- `build_player_lineup` verwendet UnitXpManager-Level

---

## End-Overlays

### BattleEndOverlay (`scenes/battle_end_overlay.tscn`)
- ColorRect-Background (schwarz, 50% Alpha) + zentrale PanelContainer
- Label „Sieg!" (winner_team=0) / „Niederlage." (=1) / „Unentschieden." (=-1)
- Zweite Zeile: Reward-Info bei PvE-Win (`+N Gold, +M XP`)
- Button „Weiter" → emittiert `dismissed` → main_screen ruft `RunController.report_battle_result(...)`

### RunOverOverlay (`scenes/run_over_overlay.tscn`)
- Bei `RunController.run_won`: „Run gewonnen — 10 Wins!"
- Bei `RunController.run_lost`: „Run verloren — Prestige aufgebraucht."
- Button „Neuer Run" → `RunController.start_run()`

---

## Run-Loop-Integration

`MainScreen` (`scripts/ui/main_screen.gd`, ersetzt `board_ui.gd`) ist der **Wiring-Ort**:

**MainScreen-Member-Variablen** (über die Battle-Phase hinweg gehalten):
```gdscript
# Set by _start_battle, consumed + cleared by _on_battle_finished. Carries the
# instance_ids of all units the player deployed this combat (win-agnostic) so
# UnitXpManager can grant per-unit XP via report_battle_result.
var _last_deployed_iids: Array[int] = []

# Difficulty selected via PveSelection for the next PvE combat. Forwarded to
# RunController.set_pve_difficulty before _start_battle, then reset.
var _pending_pve_diff: int = 0
```

```
_ready():
    instanziiert RunController als Kind
    verbindet alle RunController-Signale:
      shop_should_open(first_shop) → _shop_modal.open(first_shop)
      shop_should_close    → _shop_modal.close()
      battle_should_start  → _on_battle_should_start(round_type)
      run_won              → _show_run_over(true)
      run_lost             → _show_run_over(false)
    verbindet PveController.difficulty_selected → _on_pve_difficulty_selected
    verbindet ShopController.unit_purchased → _on_unit_purchased (zur Bench)
    verbindet BattleVisualizer.battle_finished → _on_battle_finished
    verbindet Bench.bench_full_changed → _on_bench_full_changed (Shop-Slots disablen)

_on_unit_purchased(unit_data):
    if Bench.has_room():
        Bench.add_unit(unit_data, UnitXpManager.register_unit(unit_data.unit_id, unit_data))

# PvE-Flow: erst Difficulty wählen, dann Battle starten.
# PvP-Flow: direkt Battle starten.
_on_battle_should_start(round_type):
    if round_type == PVE:
        _pve_selection.open()      # user picks → _on_pve_difficulty_selected
    else:
        _start_battle(PVP)

_on_pve_difficulty_selected(difficulty):
    _pending_pve_diff = difficulty
    RunController.set_pve_difficulty(difficulty)
    _start_battle(PVE)

_start_battle(round_type):
    var enemy_lineup: Array[SimChampion]
    if round_type == PVE:
        var board := PveManager.get_board(round, _pending_pve_diff, run_id)
        enemy_lineup = BoardBuilder.build(board.units, 1)
    else:
        var ghost := GhostPoolManager.get_ghost_for_round(round, run_id)
        enemy_lineup = BoardBuilder.build(ghost.board, 1)

    var player_placements := PlayerGrid.collect_placements()
    var player_lineup := BoardBuilder.build_player_lineup(player_placements, UnitXpManager)
    _last_deployed_iids = player_placements.map(func(p): return p.instance_id)

    # Snapshot nur vor PvP-Kämpfen — PvE-Boards landen nicht im Ghost-Pool.
    if round_type == RoundType.PVP:
        var snapshot := _build_player_snapshot(player_placements)
        GhostPoolManager.save_snapshot(snapshot)

    # Sim laufen lassen
    var sim := BattleSimulation.new()
    sim.run(player_lineup, enemy_lineup)
    var events := sim.get_events()

    _enter_battle_mode()

    # Spawn UnitVisuals + bauen die actor_id → UnitVisual Map.
    var visuals: Dictionary = _spawn_battle_visuals(player_lineup, enemy_lineup)

    BattleVisualizer.play(events, visuals,
                          _build_unit_meta(player_lineup + enemy_lineup),
                          EnemyGrid, PlayerGrid)

# Player-Snapshot für den Ghost-Pool. Wird vor jedem Kampf gespeichert.
# Pro deployten Spieler-Unit eine GhostUnit mit aktueller instance_id und
# aktuellem unit_level (aus UnitXpManager) — das erlaubt Replays in späteren
# Runs, die richtige Level-Stufe via BoardBuilder zu rekonstruieren.
_build_player_snapshot(placements) -> GhostSnapshot:
    var snap := GhostSnapshot.new()
    snap.run_id        = GameManager.current_run_id
    snap.round         = GameManager.current_round
    snap.player_level  = LevelManager.current_level
    snap.gold_remaining = GoldManager.gold
    var board: Array = []
    for p in placements:
        var gu := GhostUnit.new()
        gu.unit_id     = p.unit_data.unit_id
        gu.instance_id = p.instance_id
        gu.unit_level  = UnitXpManager.get_level(p.instance_id)
        gu.col         = p.col
        gu.row         = p.row
        board.append(gu)
    snap.board.assign(board)
    return snap

# Visualizer ist fertig — werte die Sim-Ergebnisse aus und übergib sie an
# RunController. `_last_deployed_iids` wurde in _start_battle gefüllt.
_on_battle_finished(winner_team):
    var won: bool = winner_team == 0
    RunController.report_battle_result(won, _last_deployed_iids)
    _last_deployed_iids = []
    _pending_pve_diff = 0
    _exit_battle_mode()
```

---

## Skip-Button

ControlPanel rechts hat einen Skip-Button („Skip ►►") der `BattleVisualizer.skip_to_end()` aufruft. Nur während `BattleVisualizer.is_playing()` sichtbar; in Placement-Mode ausgeblendet.

---

## Tooltips

Godot unterstützt nativ `Control.tooltip_text` — Hover-Delay und Positionierung kommen vom Theme. Für kompakte Inhalte reicht das; für formatierte Tooltips mit mehreren Zeilen nutzen wir denselben Mechanismus mit BBCode-freiem Plain-Text (mehrzeilig per `\n`).

**Drei Ebenen von Tooltips:**

### 1. Unit-Tooltips (auf jedem `UnitVisual` und `BenchSlot`)

Hover über eine Unit zeigt:
```
Ironwall (Common) — Lvl 3
TANK · HP 240 · CD 20 · Range 1 · Threat 8
Keywords: DAMAGE(22)
Targeting: HIGHEST_THREAT
Passive: ON_HIT_RECEIVED → BURN(3) auf Angreifer
Active (70 Mana): STUN(12) auf 2 nächste Feinde
```

Wenn `current_level == 1` wird `— Lvl 1` weggelassen (default). Felder die nicht relevant sind (kein Passive/Active, kein Mana-Cost) werden weggelassen — keine leeren Zeilen.

`ShopSlot`-Tooltips zeigen denselben Unit-Block plus Kosten-Zeile.

### 2. Status-Tooltips (in-Battle auf Status-Labels)

Hover über `B5`, `P3`, `STUN 12`, `SLOW` zeigt eine kurze Erklärung des jeweiligen Keywords:
```
Burn — 5 Stacks
1 Stack = 1 Schaden pro 10 Ticks (gegen HP).
Verdoppelt gegen Shield. Decay -5%/Tick.
```

### 3. HUD-Tooltips (auf `Prestige`/`Wins`/`Round`-Labels)

Knappe Erklärungen:
- Gold: „Wird im Shop für Units, Reroll und XP ausgegeben."
- Prestige: „Verloren bei PvP-Niederlage (Rundennummer wird abgezogen). Bei 0 endet der Run."
- Wins: „Gesammelt durch PvP-Siege. 10 Wins gewinnen den Run."
- Round: „Aktuelle Runde. PvE-Runden bei 1, 2 und ab 6 jede 3."
- Lvl + XP: „Spieler-Level. Je höher, desto seltenere Units im Shop."

### TooltipBuilder (Schicht 1, neu)

`scripts/ui/tooltip_builder.gd` (RefCounted):

```gdscript
class_name TooltipBuilder
extends RefCounted

# Vollständiger Unit-Block für Tooltips. current_level=0 → Level wird ausgelassen.
static func unit_block(unit_data: UnitData, current_level: int = 0) -> String

# Eine Zeile Beschreibung eines Keywords mit aktuellem Stack-Wert.
static func status_block(keyword: int, stacks: int) -> String

# HUD-Erklärungen — statische Konstanten/Strings, kein Build nötig.
const HUD_GOLD := "..."
const HUD_PRESTIGE := "..."
# ...
```

`TooltipBuilder.unit_block` liest `keyword_values`, formatiert Keywords als `BURN(3) + DAMAGE(58)`, beschreibt Abilities anhand des Triggers + Effekten in lesbarer Sprache. Wirft keine Sprite/Icon-Lookups — reiner Text-Generator. Headless testbar.

**Hover-Mechanik:** Controller setzen vor jedem Show-Update `tooltip_text` neu, sodass Hover immer aktuelle Werte zeigt. Status-Labels updaten ihren Tooltip-Text bei jedem `set_burn_stacks`/etc.-Aufruf.

---

## Out-of-Scope (MVP)

Bewusst **nicht** in M12:
- Sound / Audio
- Sprites/Icons (nur Text-Labels für Status — `B5`, `P3`, `STUN 12`)
- Settings-Menü (Mute, Default-Speed, Theme)
- Pause/Resume während Replay (nur Skip-to-End)
- Variable Replay-Geschwindigkeit (1×/2×/4×) — feste Sim-Echtzeit
- Linien/Pfeile für Action-Targeting-Visualisierung
- Animations für Mana-Fill, Buff-Apply etc.
- Threat-Debug-Anzeige
- Roster-Panel (Liste aller verfügbaren Units zum Drag) — vollständig entfernt; nicht im MVP-Layout, kein Debug-Hook nötig (Tests decken Sim-Korrektheit ab, keine UI-Stichproben)

Diese Punkte landen in einem späteren „M13 Polish" oder werden bei Bedarf ergänzt.

---

## Architektur-Übersicht

| Komponente | Datei | Schicht | Status |
|---|---|---|---|
| Layout-Wiring | `scripts/ui/main_screen.gd`, `scenes/main.tscn` | 4 | ✅ |
| HUD | `scripts/ui/hud_controller.gd` | 3 | ✅ |
| Player Grid | `scripts/board/grid_controller.gd` | 3 | ✅ |
| Tile | `scripts/board/tile_view.gd`, `scenes/grid_tile.tscn` | 3 | ✅ |
| Bench | `scripts/board/bench_controller.gd` | 3 | ✅ |
| Bench Slot | `scripts/board/bench_slot.gd`, `scenes/bench_slot.tscn` | 3 | ✅ |
| Unit Visual | `scripts/ui/small_unit_card.gd`, `scenes/small_unit_card.tscn` | 3 | ✅ (→ M12a SmallUnitCard) |
| Battle Visualizer | `scripts/ui/battle_visualizer.gd`, `scenes/battle_visualizer.tscn` | 3 | ✅ |
| Battle End Overlay | `scripts/ui/battle_end_overlay.gd`, `scenes/battle_end_overlay.tscn` | 3 | ✅ |
| Run Over Overlay | `scripts/ui/run_over_overlay.gd`, `scenes/run_over_overlay.tscn` | 3 | ✅ |
| Shop Modal | `scenes/shop_modal.tscn` | 3 | ✅ |
| PvE Selection | `scenes/pve_selection.tscn` | 3 | ✅ |
| **BoardBuilder** | `scripts/battle/board_builder.gd` | 1 | ✅ |
| **TooltipBuilder** | `scripts/ui/tooltip_builder.gd` | 1 | ✅ |

---

## Implementierungsanweisungen

---

**Reihenfolge** (jeder Schritt einzeln testbar/sichtbar bevor der nächste startet):

1. **Cleanup** — alte Mock-UI-Files löschen
2. **BoardBuilder** + **TooltipBuilder** (Schicht 1) + Tests — 100% headless testbar
3. **UnitVisual** (Widget-Scene + Script, mit Tooltip-Wiring) — manuell in Editor verifizieren mit Mock-Setup
4. **GridController + TileView** (Drag&Drop, ohne Bench) — manuell verifizieren
5. **BenchController + BenchSlot** + Drag&Drop zwischen Bench↔Board — manuell verifizieren
6. **HudController** (mit HUD-Tooltips) — verbindet zu Autoloads, manuell verifizieren via Mock-Run
7. **BattleVisualizer** mit Event-Replay — Test mit synthetischen Events
8. **BattleEndOverlay + RunOverOverlay** — manuell verifizieren
9. **MainScreen** — Wiring von allem, full Run-Loop-Test
10. **End-to-End-Smoketest** — manueller Run von Pre-Round-Special bis Sieg/Niederlage

**Tests** in `scripts/tests/`:
- `test_board_builder.gd` (Schicht 1, headless)
- `test_tooltip_builder.gd` (Schicht 1, headless)
- Schicht-3-Komponenten **werden nicht headless getestet** — manuelle UI-Verifikation mit Hinweisen im Summary

**CLAUDE.md-Regeln** durchgängig:
- Szenen ausschließlich via Generator-Scripts in `scripts/tools/` (nicht hand-geschrieben)
- Responsive Layouts (Anchors, size_flags, keine Pixel)
- @onready für Node-Refs, Cross-Controller in `_ready()` mit `get_node("/root/...")`-Pattern (M6 Workaround)
- Keine Kommentare die WAS erklären — nur WARUM bei Nicht-Offensichtlichem
