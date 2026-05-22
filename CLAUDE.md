# Auto-Chess

Godot 4.6.2 Auto-Battler. Headless-first — die Kampfsimulation läuft vollständig ohne UI.

## Tech-Stack
- Godot 4.6.2, GDScript
- Plattform: Windows Desktop
- Datenhaltung: `.tres` Resource-Dateien für Units, Snapshots
- Godot Binary: `C:\Users\tobia\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64.exe`
- Backend (M36 Async-Multiplayer): PocketBase v0.38.0 selbst gehostet auf
  Hetzner CX23 (auto-chess.de), Caddy als TLS-Reverse-Proxy. Lokales
  Test-Setup in `server/pocketbase/local/`.

## Externe Doku
- **PocketBase**: [pocketbase.io/docs](https://pocketbase.io/docs/) für allgemeine
  Konzepte (Collections, Rules, REST-API). JSVM-API (Migrations, Hooks)
  unter [pocketbase.io/jsvm](https://pocketbase.io/jsvm/) — typisierte
  Field-Konstruktoren (`TextField`, `NumberField`, `RelationField`,
  `JSONField`, etc.) sind dort dokumentiert. Bei API-Fragen zuerst dort
  nachschauen statt zu raten — die v0.23+ API unterscheidet sich substantiell
  von älteren Versionen.
- **Godot 4**: [docs.godotengine.org/en/stable](https://docs.godotengine.org/en/stable/)

## Design-System
**Alle Feature-Designs liegen in `design/`.**  
→ Einstiegspunkt: [`design/index.md`](design/index.md)

Vor jeder Implementierung: zugehörige Design-Datei lesen. Bei Widerspruch zwischen Code und Design-Datei: **Design-Datei hat Vorrang**. Abweichungen nur nach expliziter Rückfrage beim Nutzer.

## Projektstruktur
```
auto-chess/
├── autoloads/          # Singletons (Schicht 2)
├── data/
│   ├── units/          # UnitData .tres (92 Units)
│   ├── monsters/       # Monster .tres (PvE)
│   └── pve/            # PvE-Boards + Rewards .tres
├── design/             # Feature-Design-Dokumente
├── scenes/             # .tscn Szenen
├── scripts/
│   ├── battle/         # Schicht 1 — headless (RefCounted)
│   ├── data/           # Enums, Resources (Schicht 1)
│   ├── board/          # Grid-Controller + Tiles (Schicht 3)
│   ├── shop/           # ShopController, ShopSlot (Schicht 3)
│   ├── pve/            # PveController (Schicht 3)
│   ├── run/            # RunController (Schicht 3)
│   ├── ui/             # BattleVisualizer, etc. (Schicht 3)
│   └── tests/          # Headless-Testskripte
└── CLAUDE.md
```

## Architektur — 4 Schichten (STRIKT einhalten)

| Schicht | Basis | Darf referenzieren |
|---|---|---|
| 1 — Pure Logic | `RefCounted` | nur Schicht 1 |
| 2 — Game State | `Node` (Autoload) | Schicht 1 |
| 3 — UI-Controller | `Node` | Schicht 1 + 2 |
| 4 — Scene | `main.gd` | alles |

**Schicht 1 darf niemals `Node`, Autoloads oder Szenen referenzieren.**

## Controller-Pattern (alle UI-Controller)
```gdscript
# Node-Refs als @onready — niemals get_node() mit String-Pfad
@onready var _my_node: NodeType = $Pfad/ZumNode

# Signals statt direkter Rückrufe
signal something_happened(data)

# Cross-Controller-Verdrahtung immer in post_init(), nie in _ready()
func post_init() -> void:
    _my_node.pressed.connect(...)
```

## GDScript-Konventionen
- Type Hints überall: `func foo(x: int) -> bool:`
- `snake_case` für Variablen/Funktionen, `PascalCase` für Klassen
- `@onready` für Node-Refs, niemals `get_node()` mit String-Pfad
- Neue Scripts: zuerst Schicht festlegen, dann schreiben
- Keine Kommentare die erklären WAS der Code tut — nur WARUM wenn nicht offensichtlich
- Neue Klassen: immer `const X := preload("res://...")` zusätzlich zu `class_name`

## Szenen & Nodes (PFLICHT)
- **Immer echte `.tscn`-Dateien** — Layout niemals rein per Script aufbauen
- Szenen werden über **Godot MCP Tools** (`create_scene`, `add_node`, `save_scene`) erstellt — niemals `.tscn` als Text von Hand schreiben
- Scripts dürfen Prefabs instanziieren, aber nicht das Layout selbst definieren
- **UI-Elemente immer responsive** — Größen über Anchors, Container und `size_flags`, keine hardcodierten Pixel-Werte

## Entwicklungsregeln

### Immer nur 1 Feature zur Zeit
Ein Meilenstein wird vollständig abgeschlossen (inkl. Tests) bevor der nächste beginnt. Kein paralleles Entwickeln mehrerer Features.

### Godot Tools zuerst
Vor jeder Implementierung fragen: **Kann das mit Godot MCP Tools besser gelöst werden?** (`create_scene`, `add_node`, `export_mesh_library`, etc.). Wenn ja: Tools verwenden.

### Design-System strikt befolgen
Jede Implementierung folgt exakt der zugehörigen Design-Datei in `design/`. Wenn etwas unklar ist oder anders implementiert werden müsste: **erst fragen, dann coden**.

### Tests vor Code (Test-first)
Für jedes Feature werden zuerst Tests geschrieben, dann der Code. Tests müssen von Claude selbst ausführbar und validierbar sein (headless).

## Testing

**Ausführen (headless — von Claude validierbar):**
```
godot --headless --script res://scripts/tests/test_NAME.gd
```

**Regeln:**
- Testdateien: `extends SceneTree`, Einstiegspunkt `_init()`
- Jeder Test gibt `""` bei Erfolg zurück, sonst Fehlermeldung
- `quit(1)` bei Fehlern — Exit-Code prüfbar
- Nur Schicht-1-Klassen testen — keine Nodes, keine Szenen, kein Autoload
- Jedes Feature bekommt eine eigene Testdatei in `scripts/tests/`
- Tests müssen **ausschließlich in Godot** laufen — kein externes Test-Framework

## Meilensteine
→ Vollständige Implementierungsreihenfolge: [`design/index.md`](design/index.md)

### Phase 1 — Foundation (✅ abgeschlossen)

| M | Feature | Design |
|---|---|---|
| M1 | Kampfsimulation | [combat.md](design/combat.md) |
| M2 | Keywords | [keywords.md](design/keywords.md) |
| M3 | Abilities | [abilities.md](design/abilities.md) |
| M4 | Units & Roster (initial 40) | [units.md](design/units.md) |
| M5 | Shop | [shop.md](design/shop.md) |
| M6 | Run Loop | [run_loop.md](design/run_loop.md) |
| M7 | Ghost Pool | [ghost_pool.md](design/ghost_pool.md) |
| M8 | PvE System | [pve.md](design/pve.md) |
| M9 | Economy | [economy.md](design/economy.md) |
| M10 | Unit Level-Up | [unit_levels.md](design/unit_levels.md) |
| M11 | Monster Roster | [monsters.md](design/monsters.md) |
| M12 | UI / Battle Visualizer (+ Cards, Grid, Tooltips) | [ui_visualizer.md](design/ui_visualizer.md) · [unit_card.md](design/unit_card.md) · [grid.md](design/grid.md) · [level_tooltip.md](design/level_tooltip.md) |
| M13 | CombatLog (+ UI) | [combat_log.md](design/combat_log.md) · [combat_log_ui.md](design/combat_log_ui.md) |
| M14 | CombatStats | [combat_stats.md](design/combat_stats.md) |

### Phase 2 — Engine Extensions für Roster-Overhaul (✅ abgeschlossen)

Inline-Design in [units.md](design/units.md) §Implementation-Notes — kein eigener Design-Doc pro Feature.

| M | Feature |
|---|---|
| M15 | Crit-System (deterministisches Crit-RNG, `ON_CRIT` / `ON_ALLY_CRIT`) |
| M16 | Multi-Target-Actions (`action_targets`) |
| M17 | Erweiterte Target-Modes + Ally-Target-Modes |
| M18 | Per-Fight Tracker auf SimChampion |
| M19 | Run-scope Permanent-Buffs (`RunModifierManager`) |
| M20 | Caster-Stat-skalierte Action-Damage |
| M21 | Neue Ability-Trigger (`ON_DAMAGE`, `ON_SHIELD_BREAK`, …) |
| M22 | Conditional Effects (Threshold-Passives) |
| M23 | Stack-Manipulation-Effekte |
| M24 | Target-Mode-Change + Range-Reward |
| M25 | CDR (getrennt von Haste) |
| M26 | Action-Multiplier (next-N, kill_multiplier) |

### Phase 3 — Roster Overhaul (✅ abgeschlossen)

| M | Feature | Design |
|---|---|---|
| M27–M35 | 92 Units in 9 thematischen Gruppen (Damage, Damage-Support, Heal, Haste, Shield, Burn, Poison, Slow, Stun) | [units.md](design/units.md) |

### Phase 4 — Multiplayer (🔄 in Arbeit, Großteil umgesetzt)

| M | Feature | Design |
|---|---|---|
| M36 | Asynchroner Multiplayer (Nakama-basiert) | [multiplayer.md](design/multiplayer.md) |

### Phase 5 — Theme-Roster (🔄 in Arbeit, parallel zu Phase 4)

Themes + Units werden konkurrierend ausgebaut. Volle M-Tabelle (M41–M60) in [`design/index.md`](design/index.md).

### Phase 6 — Bazaar-Rework (📐 in Design)

Run-Loop + Shop + PvE bekommen einen Bazaar-Style Rework: pro Pre-Runde 2 sequenzielle Event-Slots × 2–3 Optionen. Theme-agnostisches Event-System.

| M | Feature | Design |
|---|---|---|
| M61 | Event-System (Bazaar-Style 2-Slot-Pre-Round) | [events.md](design/events.md) |
| M62 | Shop-Rework (Event-driven, Theme/Keyword/Rarity-Filter, 2 Reroll-Cap) | [shop.md](design/shop.md) |
| M63 | Run-Loop-Rework (EVENT_SELECTION-Phase) | [run_loop.md](design/run_loop.md) |
| M64 | PvE-Reward-Rework (Kurve 2/4/6/8/10, +Legendary-Tier, Level-Gating) | [pve.md](design/pve.md) |
| M65 | Monster-Roster-Rework (75 Monster, 5 Tiers, 9 Themes, theme-driven, iterativ) | [monsters.md](design/monsters.md) |
| M66 | Extra-PvE-Boards | [pve.md](design/pve.md) · [events.md](design/events.md) |
| M67 | UI: Event-Selection-Modal | [events.md](design/events.md) |
| M68 | Save-Integration: Bazaar-State | [events.md](design/events.md) · [run_save.md](design/run_save.md) |
