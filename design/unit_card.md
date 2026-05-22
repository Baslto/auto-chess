# Unit Card — Small Card, Large Detail Card & Hover

**Abhängigkeiten:** [ui_visualizer.md](ui_visualizer.md) · [keywords.md](keywords.md) · [units.md](units.md)  
**Referenz-Design:** `design_handoff_unit_cards/README.md` (HTML-Prototyp, High-Fidelity)  
**Status:** Design fertig

---

## Was es ist

Ersetzt den vereinfachten `UnitVisual`-Text-Widget aus `ui_visualizer.md` durch zwei vollwertige Karten-Szenen:

- **SmallUnitCard** (148×140px) — die on-Board-Darstellung jeder platzierten Unit. Entspricht 1:1 der Karte auf dem Battle-Board-Prototyp.
- **LargeUnitCard** (230px breit, variabler Höhe) — erscheint beim Hover über eine SmallUnitCard. Zeigt vollen Ability-Block mit Inline-Keywords.

Die öffentliche API von `UnitVisual` (aus `ui_visualizer.md`) bleibt erhalten — SmallUnitCard ist ein Drop-in-Replacement. LargeUnitCard ist neu.

---

## Scope-Abgrenzung

| Thema | In diesem Dokument | Bereits in ui_visualizer.md |
|---|---|---|
| SmallUnitCard Layout + Farben | ✅ | — |
| LargeUnitCard Layout + Abilities | ✅ | — |
| Hover-Mechanismus | ✅ | Tooltip-Grundlage |
| Keyword-Chip-Widget | ✅ | — |
| HP-Bar mit Shield-Overlay | ✅ | Grundaufbau |
| Cooldown-Bar-Animation | ✅ | — |
| Grid-Layout (Battle Board) | — | ✅ GridController |
| BattleVisualizer, Float-Text | — | ✅ |
| Drag & Drop auf Tiles | — | ✅ |

---

## Design-Tokens (Godot-Mapping)

### Farben (als GDScript-Konstanten in `UnitCardTokens`)

```gdscript
# Hintergründe
const BG_CARD       := Color("#1e1a17")
const BG_HEADER     := Color("#221e18")
const BG_ACTION     := Color("#1a1613")
const BG_ABILITY    := Color("#181410")
const BG_EFFECT     := Color("#141210")
const BORDER_DEFAULT := Color("#2a2420")

# Text
const TEXT_PRIMARY   := Color("#ede6dc")
const TEXT_SECONDARY := Color("#cccccc")
const TEXT_MUTED     := Color("#777777")
const TEXT_LABEL     := Color("#444444")

# HP-Balken
const HP_PLAYER := Color("#4a9e5c")
const HP_ENEMY  := Color("#c05050")
const MP_BAR    := Color("#3a78c9")
const CD_BAR_A  := Color("#c87020")   # Cooldown-Gradient Start
const CD_BAR_B  := Color("#f0a030")   # Cooldown-Gradient End

# Shield-Overlay
const SHIELD_FILL   := Color(100.0/255, 180.0/255, 255.0/255, 0.38)
const SHIELD_BORDER := Color(140.0/255, 210.0/255, 255.0/255, 0.8)
```

### Keyword-Farben (niemals ändern)

```gdscript
const KW_COLORS := {
    "DAMAGE":  Color("#e05c5c"),
    "HEAL":    Color("#5dba6e"),
    "HEALING": Color("#5dba6e"),
    "SHIELD":  Color("#6db8e8"),
    "POISON":  Color("#8bc34a"),
    "BURN":    Color("#ff7043"),
    "SLOW":    Color("#90caf9"),
    "STUN":    Color("#ffca28"),
    "HASTE":   Color("#f48fb1"),
}
```

### Seltenheits-Farben

```gdscript
const RARITY_COLORS := {
    "common":    {"text": Color("#9e9e9e"), "border": Color("#444444")},
    "uncommon":  {"text": Color("#4caf7d"), "border": Color("#2e6644")},
    "rare":      {"text": Color("#4a90d9"), "border": Color("#2d5a8e")},
    "ultra":     {"text": Color("#c678e0"), "border": Color("#7a3a9a")},
    "legendary": {"text": Color("#f0c040"), "border": Color("#9a6e10")},
}
```

### Fonts

Vorerst Godot-Default-Font überall. Größen werden per `theme_override_font_sizes` gesetzt.

| Verwendung | Size |
|---|---|
| Unit-Name (SmallCard) | 11 |
| Unit-Name (LargeCard) | 14 |
| Level-Badge | 11 |
| Rarity-Badge | 8 |
| Section-Label | 7 |
| Ability-Name | 11 |
| Ability-Text | 10 |
| Keyword-Chip | 9 |
| HP/MP-Wert | 9 |

---

## KeywordChip — Reusables Widget

`scenes/keyword_chip.tscn`, Script `scripts/ui/keyword_chip.gd` (Schicht 3)

Ein einzelner gefüllter Chip: `PanelContainer` (StyleBoxFlat, border-radius 3px, bg = keyword-Farbe) + `Label` (Space Mono 9px 700, Farbe `#111111`).

Für Effekt-Chips (dashed border, dunkler Hintergrund):
- bg: `Color("#111111")`
- border: keyword-Farbe mit Alpha 0.53 (`#88` suffix), dashed über `border_width = 1`

```gdscript
func setup(keyword: String, value: String, style: ChipStyle = ChipStyle.SOLID) -> void
enum ChipStyle { SOLID, DASHED }
```

---

## SmallUnitCard

`scenes/small_unit_card.tscn`, Script `scripts/ui/small_unit_card.gd` (Schicht 3)

**Feste Größe: 148×140px.** `custom_minimum_size = Vector2(148, 140)`, `size_flags_horizontal = SHRINK_CENTER`.

### Node-Hierarchie

```
SmallUnitCard (Control, 148×140)
├── Background (Panel)                     ← bg #1e1a17
├── Header (Panel, height 22px)            ← bg #221e18
│   ├── NameLabel (Label, truncate)
│   └── LevelBadge (Label, Space Mono 11px 700)
├── HpBar (Control, height 17px)
│   ├── HpFill (ColorRect)                 ← width = (hp_cur/hp_max) * 148
│   ├── ShieldOverlay (ColorRect)          ← von rechts, width = (shield/hp_max)*148
│   └── HpValue (Label, centered, Space Mono 9px)
├── MpBar (Control, height 17px, visible=false wenn max=0)
│   ├── MpFill (ColorRect)
│   └── MpValue (Label)
├── CooldownBar (Control, height 5px)
│   └── CooldownFill (ColorRect)           ← Gradient via custom draw oder Shader
├── ActionRow (HBoxContainer, padding 2px 7px)
│   └── [KeywordChip, ...]                 ← eine pro action-keyword
└── EffectRow (HBoxContainer, visible=false wenn leer)
    └── [KeywordChip (DASHED), ...]
```

**Header-Rarity-Borderlinie:** `Header`-Panel bekommt einen `border_bottom` via StyleBoxFlat in Rarity-Farbe mit Alpha 0.3.

**CooldownBar-Gradient:** Da Godot `ColorRect` kein Gradient kann, entweder:
- Option A: `TextureRect` mit programmatisch erzeugtem `GradientTexture1D`
- Option B: Zwei überlagerte `ColorRect`-Elemente mit Transparenz-Tween

→ **Option A verwenden.** `GradientTexture1D` einmalig bei `_ready()` erzeugen.

### Public API (Drop-in für UnitVisual)

```gdscript
func setup(unit_data: UnitData, is_enemy: bool) -> void
func set_hp(current: int, max_hp: int) -> void
func set_shield(value: int) -> void
func set_mana(current: int, max_val: int) -> void
func set_cooldown_progress(ratio: float) -> void   # 0.0–1.0
func set_active_effects(effects: Array) -> void    # Array[{keyword, stacks}]
func play_action() -> void                         # scale-Pulse (Tween 1.0→1.15→1.0, 0.15s)
func play_death() -> Tween                         # fade out 0.4s
func float_text(text: String, color: Color) -> void
func tween_to(target_pos: Vector2, duration: float) -> Tween
```

`set_active_effects` aktualisiert `EffectRow`: leert alle Kinder, erstellt neue `KeywordChip (DASHED)` pro Effekt. `EffectRow.visible = effects.size() > 0`. Für STUN/SLOW/HASTE: Wert in Sekunden (`"5s"`); für BURN/POISON: Stack-Anzahl (`"3"`).

---

## LargeUnitCard

`scenes/large_unit_card.tscn`, Script `scripts/ui/large_unit_card.gd` (Schicht 3)

**Feste Breite: 230px.** Höhe variiert je nach Ability-Content. `custom_minimum_size.x = 230`.

### Node-Hierarchie

```
LargeUnitCard (VBoxContainer, 230px breit)
├── Background (Panel)                     ← bg #1e1a17
├── Header (Panel, padding 7px 10px)       ← bg #221e18
│   ├── HeaderLeft (VBoxContainer)
│   │   ├── NameLabel (14px 700)
│   │   └── RarityBadge (Space Mono 8px 700 uppercase)
│   └── LevelBadge (Label, Space Mono 11px 700)
├── HpBar (Control, height 17px)           ← identisch SmallCard
├── MpBar (Control, height 17px)
├── CooldownBar (Control, height 5px)
├── ActionSection (VBoxContainer, bg #1a1613, padding 5px 10px)
│   ├── ActionHeader (HBoxContainer)
│   │   ├── SectionLabel (Label "ACTION", Space Mono 7px)
│   │   └── CooldownLabel (Label "⏱ 1.2s", Space Mono 7px)
│   └── ActionChips (HBoxContainer)        ← KeywordChip(SOLID), ...
└── AbilitySection (VBoxContainer, bg #181410, padding 5px 10px, visible=false wenn keine Abilities)
    ├── AbilityHeader (Label "ABILITIES", Space Mono 7px)
    ├── PassiveRow (HBoxContainer, visible=false wenn null)
    │   ├── PassivePill (Label "[PASSIVE]", Space Mono 7px, Farbe #777)
    │   ├── PassiveName (Label, Space Grotesk 11px 600)
    │   └── PassiveText (RichTextLabel, 10px, Inline-Keywords coloriert)
    └── ActiveRow (HBoxContainer, visible=false wenn null)
        ├── ActivePill (Label "[ACTIVE]", Space Mono 7px, Farbe #4a90d9)
        ├── ActiveName (Label)
        ├── ManaCost (Label, right-aligned)
        └── ActiveText (RichTextLabel, 10px)
```

### Meta-Chips (TagRow im Header)

Unter dem Namen erscheint eine `FlowContainer`-Reihe (`TagRow`) mit kompakten textuellen Meta-Chips. Jeder Chip ist ein `PanelContainer` mit dünnem Border in Chip-Farbe (Alpha 0.25) und Hintergrund-Tint (Alpha 0.08), Label 12px.

Reihenfolge und Inhalt der Chips:

1. **Rarity-Badge** (immer sichtbar, Farbe = Rarity-Text-Farbe)
2. **Role-Chip** — `+Tank` · `+Fighter` · `+Carry` · `+Support` · `+Assassin`
3. **Range-Chip** — `Range N` (nur wenn `attack_range > 1`)
4. **Target-Mode-Chip** — abgeleitet aus `unit_data.target_mode`:

| TargetMode      | Anzeige     |
|---|---|
| HIGHEST_THREAT  | `→ Threat`  |
| LOWEST_THREAT   | `→ Weak`    |
| LOWEST_HP       | `→ Low HP`  |
| NEAREST         | `→ Nearest` |

Nicht-Rarity-Chips werden bei jedem `setup()` neu aufgebaut (`queue_free` aller Kinder außer Rarity-Badge).

### Inline-Keyword-Rendering in RichTextLabel

Ability-Beschreibungstext enthält Patterns wie `BURN(3)`, `STUN(12)`, `HEALING(35)`.  
Parse mit Regex: `([A-Z]+)(?:\((\d+)\))?`

```gdscript
static func colorize_ability_text(raw: String) -> String:
    var regex := RegEx.new()
    regex.compile("(DAMAGE|HEAL|HEALING|SHIELD|POISON|BURN|SLOW|STUN|HASTE)(\\(\\d+\\))?")
    var result := raw
    for m in regex.search_all(raw):
        var kw := m.get_string(1)
        var val := m.get_string(2)   # "" wenn kein Wert
        var hex := KW_COLORS[kw].to_html(false)
        var colored := "[color=#%s][font_size=9]%s%s[/font_size][/color]" % [hex, kw, val]
        result = result.replace(m.get_string(), colored)
    return "[color=#777777]" + result + "[/color]"
```

Restlicher Text in `#777777`. RichTextLabel mit `bbcode_enabled = true`, `fit_content = true`.

### Public API

```gdscript
func setup(unit_data: UnitData, is_enemy: bool) -> void
func set_hp(current: int, max_hp: int) -> void
func set_shield(value: int) -> void
func set_mana(current: int, max_val: int) -> void
func set_cooldown_progress(ratio: float) -> void
func set_active_effects(effects: Array) -> void
```

---

## Hover-Mechanismus

**HoverCardLayer** (CanvasLayer, `layer = 10`) — ein singleton-ähnliches Node in der Haupt-Szene, das eine einzelne `LargeUnitCard`-Instanz hält.

```gdscript
# in main_screen.gd
@onready var _hover_layer: CanvasLayer = $HoverCardLayer
@onready var _hover_card: LargeUnitCard = $HoverCardLayer/LargeUnitCard

func show_hover_card(unit_data: UnitData, is_enemy: bool, anchor_global_pos: Vector2) -> void:
    _hover_card.setup(unit_data, is_enemy)
    _position_hover_card(anchor_global_pos)
    _hover_card.visible = true

func hide_hover_card() -> void:
    _hover_card.visible = false
```

**Positionierung:**  
`LargeUnitCard` erscheint rechts neben dem Tile (`anchor_global_pos.x + 148 + 8`). Wenn kein Platz nach rechts: links. Vertikale Ausrichtung: oben bündig mit dem Tile, geclamppt an Bildschirmrand.

**Verdrahtung:** Jede `SmallUnitCard` emittiert Signals:
```gdscript
signal hovered(unit_data: UnitData, is_enemy: bool, global_pos: Vector2)
signal unhovered
```

`MainScreen` verbindet alle SmallUnitCards beim Spawnen mit `show_hover_card`/`hide_hover_card`.

**In-Battle Sync:** Während der BattleVisualizer läuft, ruft `MainScreen` bei jedem BattleEvent `_update_hover_if_visible(actor_id)` auf — falls die gehovernd Unit betroffen ist, wird `set_hp`, `set_mana`, `set_active_effects` auf der sichtbaren LargeUnitCard aktualisiert.

---

## Architektur-Übersicht

| Komponente | Datei | Schicht |
|---|---|---|
| Design-Token-Konstanten | `scripts/ui/unit_card_tokens.gd` | 1 |
| KeywordChip | `scripts/ui/keyword_chip.gd`, `scenes/keyword_chip.tscn` | 3 |
| SmallUnitCard | `scripts/ui/small_unit_card.gd`, `scenes/small_unit_card.tscn` | 3 |
| LargeUnitCard | `scripts/ui/large_unit_card.gd`, `scenes/large_unit_card.tscn` | 3 |
| colorize_ability_text | in `unit_card_tokens.gd` als static func | 1 |

**Änderungen an ui_visualizer.md:**
- `UnitVisual` → wird durch `SmallUnitCard` ersetzt. Alle Stellen die `unit_visual.tscn` referenzieren verwenden ab jetzt `small_unit_card.tscn`.
- `MainScreen` bekommt `HoverCardLayer` als Kind-Node.
- BattleVisualizer-Dispatch: `_dispatch` ruft zusätzlich `_update_hover_if_visible(actor_id)` nach jedem Event.

---

## Implementierungsreihenfolge

1. **`unit_card_tokens.gd`** — Farb-Konstanten + `colorize_ability_text` (headless testbar)
3. **`keyword_chip.tscn` + Script** — SOLID und DASHED Variante
4. **`small_unit_card.tscn` + Script** — ohne Cooldown-Animation zunächst
5. **Cooldown-Animation** (`GradientTexture1D` + Tween in `set_cooldown_progress`)
6. **`large_unit_card.tscn` + Script** — inkl. RichTextLabel Inline-Coloring
7. **Hover-Integration in `main_screen.gd`** — `HoverCardLayer`, Signals, Positionierungslogik
8. **In-Battle Hover-Sync** — `_update_hover_if_visible` im BattleVisualizer-Dispatch

**Tests (headless):**  
`scripts/tests/test_unit_card_tokens.gd`:
- `colorize_ability_text` wraps bekannte Keywords in BBCode
- `colorize_ability_text` lässt unbekannte Wörter unverändert
- KW_COLORS enthält alle 9 Keywords
- RARITY_COLORS enthält alle 5 Seltenheitsstufen

---

## Out-of-Scope (dieses Dokument)

- Tooltips auf Ability-Rows in der LargeCard (Hover-on-Hover) — zu komplex für MVP
- Compact-Mode (Tweaks-Panel-Option aus Prototyp) — separate Setting-Entscheidung
- Enemy vs. Player Farbdifferenzierung auf dem Board-Grid-Background — liegt in `GridController`
