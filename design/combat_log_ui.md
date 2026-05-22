# CombatLog UI — Panel

**Abhängigkeiten:** [combat_log.md](combat_log.md) · [ui_visualizer.md](ui_visualizer.md)

---

## Was es ist

`CombatLogPanel` ist ein Schicht-3-Widget das im `ControlPanel` (rechte Spalte von `MainScreen`) sitzt. Es zeigt den CombatLog live während des Replays und bleibt nach dem Kampf sichtbar. Jede Event-Kategorie kann per Toggle ein-/ausgeblendet werden.

---

## Layout (innerhalb ControlPanel)

```
ControlPanel (VBoxContainer, min-width 220px)
├── FightButton
├── ResultLabel
├── SkipButton
└── CombatLogPanel (VBoxContainer, expand+fill)       ← NEU
    ├── LogTitle (Label, "Kampf-Log")
    ├── FilterGrid (GridContainer, 3 Spalten)
    │   ├── MoveToggle   (CheckButton "MOVE")
    │   ├── ActionToggle (CheckButton "ACT")
    │   ├── KeywordToggle(CheckButton "KW")
    │   ├── DeathToggle  (CheckButton "TOD")
    │   ├── AbilityToggle(CheckButton "ABL")
    │   └── EndToggle    (CheckButton "END")
    ├── CopyButton (Button "Log kopieren")
    └── LogScroll (ScrollContainer, expand+fill)
        └── LogContainer (VBoxContainer)
            └── [RichTextLabel per Event, BBCode, dynamisch]
```

---

## Verhalten

### Live-Anzeige während Replay

`BattleVisualizer` emittiert nach jedem `_dispatch(ev)` das Signal `event_dispatched(ev: BattleEvent)`. `MainScreen` verbindet dieses Signal mit `CombatLogPanel.add_event(ev)`.

Die Zeile wird sofort via `CombatLog.format_event_rich(ev, names, teams)` formatiert (BBCode) und als `RichTextLabel` (`bbcode_enabled = true`, `fit_content = true`) in `LogContainer` eingefügt. Anschließend scrollt `LogScroll` automatisch ans Ende. Farben siehe Palette in [combat_log.md](combat_log.md).

### Log kopieren

`CopyButton` schreibt alle aktuell sichtbaren Log-Zeilen (gefiltert über die Toggles) als Plain-Text (BBCode-Tags entfernt) per `DisplayServer.clipboard_set("\n".join(lines))` in die Zwischenablage.

### Nach Kampf

Der Log bleibt vollständig erhalten. Da alle Events (auch beim Skip-to-End) durch `_dispatch()` laufen, ist der Log beim `BATTLE_END`-Event immer komplett. `CombatLogPanel.clear()` wird vor dem nächsten Kampf aufgerufen.

### Filter-Toggles (alle defaultmäßig AN)

| Toggle | Zeigt |
|---|---|
| MOVE | `MOVE` |
| ACT | `ACTION` |
| KW | `KEYWORD_APPLY` + `KEYWORD_TICK` |
| TOD | `DEATH` |
| ABL | `ABILITY` |
| END | `BATTLE_END` |

Beim Umschalten wird `_rebuild_visibility()` aufgerufen — iteriert `_entries` und setzt `label.visible`.

---

## API (CombatLogPanel, Schicht 3)

```gdscript
func setup_names(names: Dictionary) -> void   # actor_id → display_name; vor Battle setzen
func setup_teams(teams: Dictionary) -> void   # actor_id → team (0/1); für Farb-Tinting
func clear() -> void                          # Log leeren; vor jedem Kampf
func add_event(ev: BattleEvent) -> void       # eine Zeile anfügen; live von BattleVisualizer
```

---

## Verdrahtung in MainScreen

```gdscript
# _ready():
_battle_visualizer.event_dispatched.connect(_combat_log_panel.add_event)

# _start_battle(), vor play():
_combat_log_panel.clear()
_combat_log_panel.setup_names(_build_names(player_lineup + enemy_lineup))
_combat_log_panel.setup_teams(_build_teams(player_lineup + enemy_lineup))
```

```gdscript
func _build_names(units: Array) -> Dictionary:
    var out: Dictionary = {}
    for sc in units:
        var ud: UnitData = BoardBuilder.load_unit_data(sc.unit_id)
        if ud != null:
            out[sc.id] = ud.display_name
    return out
```

---

## BattleVisualizer-Erweiterung

```gdscript
signal event_dispatched(ev: BattleEvent)

func _dispatch(ev: BattleEvent) -> void:
    # bestehende match-Anweisung ...
    event_dispatched.emit(ev)
```

---

## Implementierungsanweisungen

**Schicht:** 3 (Node)  
**Dateien:** `scenes/combat_log_panel.tscn`, `scripts/ui/combat_log_panel.gd`

- Szene via Godot MCP erstellen
- Responsive: `LogScroll` mit `size_flags_vertical = EXPAND | FILL`
- Font-Size 11 für Log-Labels (kompakt)
- `ControlPanel.custom_minimum_size` von 180 → 220 px (für mehr Log-Breite)
- Keine Tests nötig (Schicht-3-Komponente, manuelle Verifikation im laufenden Spiel)

---

## Nicht in Scope

- Suche / Volltextfilter
- Zeilenanzahl-Limit / Auto-Trim
