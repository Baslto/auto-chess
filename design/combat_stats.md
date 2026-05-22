# CombatStats — Kampf-Statistik

**Abhängigkeiten:** [combat.md](combat.md) · [keywords.md](keywords.md) · [combat_log.md](combat_log.md)
**Referenziert von:** [run_loop.md](run_loop.md) · [ui_visualizer.md](ui_visualizer.md)

---

## Was es ist

`CombatStats` ist eine Schicht-1-Utility, die aus einem `BattleResult` aggregierte Statistiken pro Unit erzeugt: Damage Dealt / Taken pro Keyword, Healing, Crits, Kills, Ability-Uses. Quelle der Werte sind ausschließlich die `BattleEvent`-Sequenzen aus `BattleResult.events`.

Anzeige erfolgt **nach jedem Kampf vor der Shop-Phase** als eigenes Panel `CombatStatsPanel` (Schicht 3). Der Spieler bestätigt das Panel, danach läuft der bestehende Run-Flow (Shop / nächste Runde) weiter.

---

## Damage-Source-Attribution (DoT)

DoT-Schaden (BURN / POISON) wird heute auf das Opfer akkumuliert, ohne den Auslöser zu speichern — `KEYWORD_TICK.actor_id` ist das Opfer selbst. Damit Stats korrekt zuordnen können, **wird Source-Attribution direkt in der Simulation eingebaut**, nicht post-hoc rekonstruiert.

### SimChampion — Erweiterung

```gdscript
var kw_burn_sources: Dictionary = {}    # source_id (String) → stacks (int)
var kw_poison_sources: Dictionary = {}  # source_id (String) → stacks (int)
```

- `kw_burn_stacks` und `kw_poison_stacks` bleiben als Summe der Buckets erhalten (per Helper synchron gehalten; bestehende Tests/Aufrufer arbeiten unverändert weiter).
- `apply_keyword(BURN/POISON, value, target)`: erhöht zusätzlich `target.<keyword>_sources[self.id] += value`.
- `tick_keywords`: berechnet wie bisher den **Gesamt**-Schaden. Anschließend wird er **proportional** auf die Buckets aufgeteilt (Largest-Remainder-Verfahren, damit die Summe deterministisch dem Gesamtschaden entspricht). Pro Source mit Anteil > 0 wird **eine** `KEYWORD_TICK`-Result-Zeile zurückgegeben.
- Decay (BURN, ×0.95): wird auf jeden Bucket einzeln angewendet (floor). Leere Buckets werden entfernt.
- HEALING-Reduktion: Reduktion wird proportional über alle Buckets verteilt (Largest-Remainder).

### BattleEvent — Erweiterung

Bestehendes Feld `actor_id` trägt bei `KEYWORD_TICK` ab sofort die **Source**-ID (nicht mehr das Opfer). Das Opfer steckt bereits in `target_id`. CombatLog wird angepasst — siehe „Auswirkungen unten".

```gdscript
# Existierendes Feld, geänderte Semantik bei KEYWORD_TICK:
var actor_id: String = ""   # Source der ursprünglichen Stack-Anwendung
```

### Eigenschaden / verlorene Quelle

- Wenn die Source-Unit zum Tick-Zeitpunkt tot ist, bleibt die Zuordnung trotzdem erhalten (ID-basiert). Tote Quellen erscheinen in den Stats — gewollt, sie haben den Schaden verursacht.
- Schaden ohne klare Quelle (z. B. zukünftige Map-Effekte, aktuell nicht vorhanden) → `actor_id = ""`. CombatStats sammelt diesen unter `__environment` ohne Anzeige in der Unit-Tabelle.
- Sturm-Schaden (`STORM_TICK`) zählt **nicht** als Unit-zugeordneter Schaden — er erscheint nur im Damage-Taken-Bucket „Sturm".

---

## BattleResult

`events: Array[BattleEvent]` (bereits vorhanden) ist die einzige Datenquelle. Keine zusätzlichen Felder.

---

## CombatStats API

**Schicht:** 1 (RefCounted)
**Datei:** `scripts/battle/combat_stats.gd`

```gdscript
class_name CombatStats
extends RefCounted

# Aggregiert ein BattleResult zu einer Statistik-Dictionary.
# Rückgabe-Shape (alle Zahlen >= 0, außer wo angegeben):
# {
#   "per_unit": {
#       <actor_id>: {
#           "team": int,                          # 0 / 1
#           "dmg_dealt_total": int,
#           "dmg_dealt_by_kw": {kw: int, ...},    # DAMAGE, BURN, POISON
#           "dmg_taken_total": int,
#           "dmg_taken_by_kw": {kw: int, ...},    # + Sondereintrag "storm"
#           "healing_done": int,
#           "healing_received": int,
#           "shield_granted": int,
#           "crits": int,                          # Anzahl Crit-Hits ausgeteilt
#           "kills": int,                          # eindeutige DEATH-Events, bei
#                                                  # denen actor_id letzter dmg-Dealer war
#           "abilities_used": int,
#           "stun_ticks_applied": int,             # Summe STUN-stacks (= Ticks)
#           "slow_ticks_applied": int,             # Summe SLOW-stacks
#           "haste_ticks_granted": int,
#           "is_alive_at_end": bool,
#       },
#       ...
#   },
#   "totals": {
#       "team0_dmg": int, "team1_dmg": int,
#       "team0_healing": int, "team1_healing": int,
#       "ticks_elapsed": int,
#       "winner_team": int,                        # -1 / 0 / 1
#   }
# }
static func aggregate(result: BattleResult, teams: Dictionary) -> Dictionary
```

- `teams: Dictionary` mapped `actor_id → team`. Caller liefert die Map (wie bei `CombatLog.format_event_rich`).
- Kills: einfacher Heuristik — bei jedem `DEATH`-Event wird der `actor_id` des **letzten** `KEYWORD_APPLY(DAMAGE)` oder `KEYWORD_TICK(BURN/POISON)` auf dieses Opfer als Killer gewertet. CombatStats hält dafür intern eine `last_damager: target_id → actor_id`-Map während der Iteration.
- Eindeutigkeit pro Tick: ein Killer bekommt maximal **einen** Kill pro Opfer.

### Test

`scripts/tests/test_combat_stats.gd` (Schicht-1-Test, headless):
- Aufbau zweier Mini-Teams via direkten SimChampion-Konstruktor.
- Ein deterministisches Kampfszenario mit BURN- und POISON-Anwendung von zwei verschiedenen Quellen auf ein Opfer.
- Assertion: BURN-Tick-Schaden wird proportional korrekt auf die zwei Sources verteilt und die Summe matcht den Gesamttick.
- Assertion: Healing wird auf Healer gezählt, nicht auf Receiver in `dmg_dealt`.
- Assertion: Kills werden eindeutig zugeordnet.

---

## CombatStatsPanel (UI)

**Schicht:** 3
**Dateien:** `scripts/ui/combat_stats_panel.gd` + `scenes/ui/CombatStatsPanel.tscn`

### Aufbau

```
CombatStatsPanel (Control, full-rect)
├── Backdrop (ColorRect, dimmed)
└── Panel (PanelContainer, centered, responsive über Anchors)
    └── VBox
        ├── Title  ("Kampfauswertung — Runde N")
        ├── TabBar  [ Team 0 | Team 1 ]   # nur als Filter, default Team 0
        ├── ScrollContainer
        │   └── StatsTable (GridContainer, columns dynamisch)
        │         Zeilen: pro Unit
        │         Spalten: Unit | DMG | BURN | POISON | Heal | Shield | Crits | Kills | Abil
        └── Continue (Button, "Weiter")
```

- Sortierung: per Default absteigend nach `dmg_dealt_total`.
- Klick auf Spaltenkopf sortiert nach Spalte (auf/ab).
- Bench/Reserveeinheiten erscheinen nicht — nur Units mit Einträgen in `per_unit`.
- Tote Units werden gedimmt dargestellt (Alpha 0.6 + Cross-Out auf dem Namen).

### Signals

```gdscript
signal dismissed
```

### API

```gdscript
func show_stats(result: BattleResult, names: Dictionary, teams: Dictionary,
                round_number: int) -> void
```

---

## Integration in Run-Loop

Aktueller Flow nach Kampf (`main_screen.gd`):

```
_on_battle_finished
    → BattleEndOverlay.show_result(winner)
    → on dismissed: _on_battle_end_dismissed
        → grids cleanen, RunController.report_battle_result
        → ShopPhase (next round) startet
```

Neuer Flow:

```
_on_battle_finished
    → BattleEndOverlay.show_result(winner)
    → on dismissed: CombatStatsPanel.show_stats(...)
    → on dismissed: _on_battle_end_dismissed (unverändert)
        → grids cleanen, report_battle_result
        → ShopPhase
```

`CombatStatsPanel` wird in `main_screen.gd` als `@onready` referenziert (Controller-Pattern), Verkabelung in `post_init()`.

---

## Auswirkungen auf bestehende Module

- **`battle_simulation.gd`**: `_emit_keyword_tick` erhält `source_id`-Parameter und gibt ihn als `actor_id` aus. `tick_keywords` liefert nun mehrere Result-Zeilen pro DoT (eine pro Source). Existierende Tests, die auf `actor_id == target` bei TICK prüfen, müssen angepasst werden.
- **`combat_log.gd`**: `format_event` für `KEYWORD_TICK` zeigt jetzt sowohl Quelle als auch Opfer:
  `[T20] Mage (mage_1) erleidet 6 durch BURN von Pyro (pyro_3) (×3), HP: 39`
- **`sim_champion.gd`**: neue Dictionaries + Helper. `kw_burn_stacks` / `kw_poison_stacks` bleiben als API erhalten (Summe der Buckets) — externe Aufrufer (Cards, Tooltips) ändern sich nicht.
- **Bestehende Tests**: `test_battle.gd`, `test_combat_log.gd` müssen TICK-Erwartungen anpassen (mehrfache TICK-Events bei mehreren Quellen + neuer Format-String).

---

## Nicht in Scope

- Damage-Verlauf-Chart über die Zeit (nur Endwerte).
- Run-übergreifende Aggregation („Gesamt-Run-Stats").
- Export / Persistierung von Stats über die Runde hinaus.
- Vergleich mit Vorrunde / historischer Verlauf.
- Per-Ability-Breakdown (nur Counter `abilities_used`).
