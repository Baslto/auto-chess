# CombatLog — Kampf-Protokoll

**Abhängigkeiten:** [combat.md](combat.md)  
**Referenziert von:** [ui_visualizer.md](ui_visualizer.md)

---

## Was es ist

`CombatLog` ist eine Schicht-1-Utility-Klasse, die `BattleEvent`-Objekte aus einem `BattleResult` in menschenlesbare Textzeilen umwandelt. Sie dient sowohl dem Debugging (headless) als auch der Player-seitigen Anzeige (M12).

Damit Events überhaupt persistent vorliegen, speichert `BattleResult` ab sofort die gesamte Event-Sequenz als `events: Array[BattleEvent]`.

---

## BattleResult — Erweiterung

```gdscript
var events: Array[BattleEvent] = []
```

`BattleSimulation._build_result()` befüllt dieses Feld mit `_events.duplicate()` (flache Kopie — BattleEvents sind immutable).

---

## CombatLog API

**Schicht:** 1 (RefCounted — keine Node, keine Autoload-Referenzen)  
**Datei:** `scripts/battle/combat_log.gd`

```gdscript
class_name CombatLog
extends RefCounted

# Namen-Map: actor_id → Anzeigename (z.B. "Ironwall")
# Fehlende IDs werden als "(id)" dargestellt.
static func format(result: BattleResult, names: Dictionary) -> Array[String]
static func format_event(ev: BattleEvent, names: Dictionary) -> String

# BBCode-Variante: Team-eingefärbte Unit-Namen + Farb-Highlights für
# Schaden/Heilung/Tod/Ability/Tick. teams: actor_id → team (0/1).
static func format_event_rich(ev: BattleEvent, names: Dictionary, teams: Dictionary) -> String
```

### Farbpalette (`format_event_rich`)

Alle Farben sind als Konstanten in `combat_log.gd` definiert. Die Palette ist eigenständig (nicht aus `unit_card_tokens` geteilt — CombatLog bleibt Schicht-1-rein und darf keine Schicht-3-Tokens referenzieren), folgt aber demselben visuellen Schema.

| Element | Farbe |
|---|---|
| Tick-Präfix `[T…]` | `#777777` |
| Team 0 (Spieler) | `#7ec8e3` |
| Team 1 (Gegner) | `#ff8080` |
| Schaden | `#ff6b6b` |
| Heilung | `#86efac` |
| Tod | `#ff4444` |
| Ability-Name | `#fbbf24` |
| Sturm-Präfix / gedimmter Text | `#888888` |
| Keyword-Namen | per Keyword-Map (DAMAGE, BURN, POISON, STUN, SLOW, HEALING, HASTE, SHIELD) |

### Namen-Map (`names: Dictionary`)

- Schlüssel: `SimChampion.id` (instanz-eindeutig, z.B. `"ironwall_2"`)
- Wert: Anzeigename aus `UnitData.display_name` (z.B. `"Ironwall"`)
- Label-Format im Text: `"Ironwall (ironwall_2)"`
- Unbekannte ID: `"(ironwall_2)"`

---

## Event-Formate

Alle Zeilen beginnen mit `[T{tick}]`.

| Event | Format |
|---|---|
| MOVE | `[T5] Ironwall (ironwall_2) → (3,4)` |
| ACTION (Feind) | `[T10] Ironwall (ironwall_2) handelt → Mage (mage_1)` |
| ACTION (Verbündeter) | `[T10] Healer (healer_1) unterstützt Warrior (warrior_0)` |
| ACTION (kein Ziel) | `[T10] Ironwall (ironwall_2) handelt` |
| KEYWORD_APPLY (Schaden > 0) | `[T10] Ironwall (ironwall_2) wendet DAMAGE auf Mage (mage_1) an — 15 Schaden, HP: 45` |
| KEYWORD_APPLY (Heilung < 0) | `[T10] Healer (healer_1) heilt Warrior (warrior_0) um 20 HP → 80` |
| KEYWORD_APPLY (Stacks, kein Schaden) | `[T10] Ironwall (ironwall_2) wendet BURN×3 auf Mage (mage_1) an` |
| KEYWORD_TICK (DoT) | `[T20] Mage (mage_1) erleidet 6 durch BURN (×3), HP: 39` |
| DEATH | `[T25] Mage (mage_1) ist gestorben` |
| BATTLE_END (Sieger) | `[T30] Kampf beendet — Sieger: Team 0` |
| BATTLE_END (Unentschieden) | `[T900] Kampf beendet — Unentschieden` |
| ABILITY | `[T15] Mage (mage_1) setzt fireball ein auf: Warrior (warrior_0), Archer (archer_3)` |
| ABILITY (keine Ziele) | `[T15] Mage (mage_1) setzt fireball ein` |
| STORM_TICK | `[T600] Ironwall (ironwall_2) erleidet 2 durch Sturm, HP: 238` |

---

## Implementierungshinweise

- `format()` gibt `Array[String]` zurück — eine Zeile pro Event, in Event-Reihenfolge
- `format_event()` ist statisch und eigenständig aufrufbar — kein Zustand
- Keyword-Namen: Großgeschrieben wie in `KeywordType` (DAMAGE, BURN, …)
- `winner_team` im BATTLE_END-Event: `-1` = Unentschieden, `0`/`1` = Team-Nummer
- Bei `KEYWORD_APPLY` mit `damage == 0` und `stacks == 0`: neutrale Zeile ohne Zahlen:  
  `[T10] Ironwall (ironwall_2) wendet STUN auf Mage (mage_1) an`
- `KEYWORD_TICK` wird nur für DoT emittiert (BURN, POISON) — Format entspricht `damage > 0`

---

## Nicht in Scope

- Filterung nach Event-Typ (Caller entscheidet, welche Events angezeigt werden)
- Lokalisierung / Mehrsprachigkeit
- Sortierung / Gruppierung nach Unit
