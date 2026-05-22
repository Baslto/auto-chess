# Level-Tooltip (Hover-on-Hover)

**Abhängigkeiten:** [unit_card.md](unit_card.md) · [unit_levels.md](unit_levels.md)  
**Status:** Design fertig

---

## Was es ist

Ein zweiter Tooltip (Hover-on-Hover), der beim Hovern über das Level-Badge (`Lv. X`) in der LargeUnitCard erscheint. Zeigt XP-Fortschritt und alle Level-Rewards der Unit in einer einzigen Liste.

Ergänzt `unit_card.md` — das dortige Out-of-Scope-Flag für Hover-on-Hover wird durch dieses Dokument aufgehoben.

---

## Inhalt des Tooltips

Einzige Liste: vergangene und kommende Rewards gemischt, chronologisch nach Level.

```
┌─────────────────────────────┐
│ Lv. 7          80 / 100 XP  │
│ ████████░░░░░░░░░░░░░░░░░░  │  ← XP-Bar
│ → Lv. 8 in 20 XP           │
├─────────────────────────────┤
│ REWARD-PFAD                 │
│ Lv. 3  ✓  +30 HP            │  ← grau, bereits erhalten
│ Lv. 5  ✓  Passive Ability   │  ← grau, bereits erhalten
│ Lv. 7  →  BURN              │  ← heller, nächste Belohnung
│ Lv.10     Active Ability    │  ← gedimmt, zukünftig
│ Lv.12     +15% DMG          │  ← gedimmt, zukünftig
└─────────────────────────────┘
```

**Status-Icons:**
- `✓` (grün): reward_level ≤ current_level — bereits erhalten
- `→` (primär): erste Reward-Stufe > current_level — nächste Belohnung
- ` ` (leer): alle weiteren zukünftigen Levels

**Reward-Text pro Typ:**

| Typ | Anzeige |
|---|---|
| STAT_BONUS | `+{value} {stat}` (stat: HP / DMG / CD) |
| STAT_BONUS_PCT | `+{value}% {stat}` |
| KEYWORD_ADD | Keyword-Name (BURN, SHIELD, …) |
| KEYWORD_UPGRADE | `{Keyword} +{value}` |
| ABILITY_UNLOCK | `Passive Ability` oder `Active Ability` |
| ABILITY_UPGRADE | `Ability +{value}` |

**Kein Reward-Block wenn `level_rewards` leer** — nur XP-Sektion sichtbar.

---

## Architektur

| Komponente | Datei | Schicht |
|---|---|---|
| LevelTooltip | `scripts/ui/level_tooltip.gd`, `scenes/level_tooltip.tscn` | 3 |
| LevelTooltipLayer | Node in `scenes/main.tscn` (CanvasLayer layer=11) | 4 |

---

## Trigger & Hover-Mechanismus

**Trigger:** `mouse_entered` auf `_level_badge` (Label) in der LargeUnitCard.  
`_level_badge.mouse_filter = MOUSE_FILTER_STOP` wird in `_ready()` gesetzt.

**Signals (LargeUnitCard):**
```gdscript
signal level_badge_hovered(iid: int, unit_data: UnitData, level: int, xp_in: int, xp_next: int, global_pos: Vector2)
signal level_badge_unhovered
```

**Hover-Persistence (neu):** `hide_hover_card()` versteckt die LargeCard nicht mehr sofort.  
Stattdessen: Generation-Counter-Pattern — nach 150ms, falls kein `_cancel_hover_hide()` dazwischen.

```gdscript
var _hide_gen: int = 0

func hide_hover_card() -> void:
    _hide_gen += 1
    var gen := _hide_gen
    get_tree().create_timer(0.15).timeout.connect(func(): _do_hide_hover_card(gen))

func _cancel_hover_hide() -> void:
    _hide_gen += 1
```

`_hover_card.mouse_entered` → `_cancel_hover_hide()`  
`_hover_card.mouse_exited` → `hide_hover_card()`

---

## Daten-Durchreichung

`SmallUnitCard.hovered` Signal bekommt zusätzliche Parameter:
```gdscript
signal hovered(..., iid: int, level: int, xp_in: int, xp_next: int)
```

`SmallUnitCard.setup()` bekommt `iid: int = -1`.

`LargeUnitCard.setup()` bekommt `iid: int = -1, xp_in: int = -1, xp_next: int = -1`.  
Fix: `show_hover_card` übergibt `level` korrekt an `LargeUnitCard.setup()`.

**Enemies** (iid = -1): Level-Badge-Hover wird nicht emittiert.

---

## Positionierung

- Erscheint rechts der LargeCard (`lc_pos.x + 230 + 4px`)
- Wenn kein Platz: links der LargeCard
- Y: nahe am Level-Badge, geclampt an Viewport

---

## Scene-Struktur (level_tooltip.tscn)

```
LevelTooltip (PanelContainer, min_width=190)
└── Margin (MarginContainer, margin 8px all)
    └── VBox (VBoxContainer, separation=5)
        ├── LvLine (HBoxContainer)
        │   ├── LvLabel (Label, 11px, primary color)
        │   └── XpValue (Label, 9px, muted, right-aligned)
        ├── XpBar (Control, height=5, SIZE_EXPAND_FILL)
        │   ├── XpBg (ColorRect, volle Anchors, #2a2420)
        │   └── XpFill (ColorRect, anchor_right=ratio, #3a78c9)
        ├── NextLabel (Label, 9px, muted)
        ├── Sep (HSeparator)
        ├── RewardsHeader (Label, 7px, TEXT_LABEL)
        └── RewardList (VBoxContainer, separation=3)
```

Jede Reward-Row wird dynamisch in `_build_reward_list()` erzeugt:
```
HBoxContainer (separation=5)
├── LvCol (Label, min_width=34, 9px)
├── StatusCol (Label, min_width=14, 9px)
└── DescCol (Label, 9px, SIZE_EXPAND_FILL)
```

---

## Node-Hierarchie in main.tscn (Ergänzung)

```
MainScreen (Control)
├── HoverCardLayer (CanvasLayer, layer=10)    ← bereits vorhanden
│   └── LargeUnitCard
└── LevelTooltipLayer (CanvasLayer, layer=11) ← NEU
    └── LevelTooltip                          ← NEU (Instanz von level_tooltip.tscn)
```
