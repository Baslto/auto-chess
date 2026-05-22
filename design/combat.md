# Combat — Battle Simulation

**Abhängigkeiten:** keine  
**Referenziert von:** [keywords.md](keywords.md) · [abilities.md](abilities.md) · [units.md](units.md)

---

## Was es ist

Die Kampfsimulation ist eine deterministische, headless Schicht-1-Logik. Sie berechnet das vollständige Ergebnis eines Kampfes ohne UI, gibt eine geordnete Liste von Events zurück und wird vom Battle Visualizer abgespielt.

---

## Grid

- **Größe:** 7 Spalten × 6 Reihen
- **Gegner:** Rows 0–2 (Row 0 = hinterste Reihe Gegner)
- **Spieler:** Rows 3–5 (Row 5 = hinterste Reihe Spieler)
- Teams starten direkt gegenüber — kein Buffer
- Max. **7 Units pro Team**

```
Col:  0   1   2   3   4   5   6
      ─────────────────────────
Row 0 [ ] [ ] [ ] [ ] [ ] [ ] [ ]  ← Gegner Backline
Row 1 [ ] [ ] [ ] [ ] [ ] [ ] [ ]
Row 2 [ ] [ ] [ ] [ ] [ ] [ ] [ ]  ← Gegner Frontline
Row 3 [ ] [ ] [ ] [ ] [ ] [ ] [ ]  ← Spieler Frontline
Row 4 [ ] [ ] [ ] [ ] [ ] [ ] [ ]
Row 5 [ ] [ ] [ ] [ ] [ ] [ ] [ ]  ← Spieler Backline
```

---

## Tick-System

- **Rate:** 20 Ticks/Sekunde
- **Maximum:** 900 Ticks (= 45 Sekunden)
- Bei Tick 900 ohne Sieger: **Unentschieden** (nur wenn beide Teams gleichzeitig ausgelöscht werden)
- Ab Tick 700 (35 s) startet der **Sturm** (siehe unten)
- `tick_scale: int = 1` (auf `BattleSimulation`) streckt alle tick-basierten Mengen (Cooldowns, MAX_TICKS, Burn/Poison-Cadence, STUN/SLOW/HASTE-Dauer, EVERY_N_TICKS-Intervall, Modifier-Dauer) um den Faktor. Default 1; kann erhöht werden um längere Kämpfe ohne Balance-Änderung zu erzeugen.

### Sturm (Storm)

Ab Tick `STORM_START_TICK = 700` (skaliert mit `tick_scale`) erhält jede lebende Unit alle `STORM_DAMAGE_INTERVAL` Ticks Schaden. Schaden feuert alle 0,5 s, verdoppelt sich aber nur alle 1,5 s (drei Ticks pro Stufe):

```
elapsed     = tick - storm_start
scale_step  = elapsed / STORM_SCALE_INTERVAL
schaden     = 0                     wenn scale_step == 0
schaden     = 2 ^ (scale_step - 1)  sonst
```

- `STORM_DAMAGE_INTERVAL = 5` — alle 5 Ticks (0,5 s bei tick_scale=1) ein Sturm-Tick
- `STORM_SCALE_INTERVAL  = 15` — alle 15 Ticks (1,5 s bei tick_scale=1) verdoppelt sich der Schaden
- Schaden trifft **Shield zuerst** (normales `take_damage`)
- Kein Mana-Gewinn, keine Passiv-Trigger durch Storm-Schaden
- Pro getroffener Unit wird ein `STORM_TICK`-Event emittiert (`target_id`, `damage`, `hp_after`)
- Sterben beide Teams im selben Tick durch den Sturm: Unentschieden (`winner_team = -1`)

**Schadenstabelle (Beispiel, tick_scale = 1):**

| Sekunden nach Storm-Start | scale_step | Schaden pro Tick | Kumulativ |
|---------------------------|------------|------------------|-----------|
| 0,0 / 0,5 / 1,0           | 0          | 0                | 0         |
| 1,5 / 2,0 / 2,5           | 1          | 1                | 3         |
| 3,0 / 3,5 / 4,0           | 2          | 2                | 9         |
| 4,5 / 5,0 / 5,5           | 3          | 4                | 21        |
| 6,0 / 6,5 / 7,0           | 4          | 8                | 45        |
| 7,5 / 8,0 / 8,5           | 5          | 16               | 93        |
| 9,0 / 9,5 / 10,0          | 6          | 32               | 189       |
| 10,5 / 11,0 / 11,5        | 7          | 64               | 381       |
| 12,0 / 12,5 / 13,0        | 8          | 128              | 765       |

### Initialzustand (vor Tick 1)

- Jede Unit startet mit `current_cooldown = action_cooldown_ticks` — die erste Aktion erfolgt nach voller Cooldown-Dauer
- `mana_current = 0`
- `COMBAT_START`-Trigger feuern direkt vor Tick 1, unabhängig vom Cooldown

---

## Tick-Ablauf (Reihenfolge pro Tick)

1. **Cooldown-Countdown** — alle lebenden Units: `current_cooldown -= 1` (min 0)
2. **Keyword-Ticks** — DoT / HoT auf alle lebenden Units anwenden (→ [keywords.md](keywords.md))
3. **Tode verarbeiten** — Units mit HP ≤ 0 als tot markieren, DEATH-Event emittieren
4. **Kampfende prüfen** — ein Team komplett tot → BATTLE_END emittieren, Simulation endet
5. **Unit-Aktionen** — jede lebende, nicht gestunnte Unit mit `current_cooldown == 0` handelt:
   - Ziel suchen
   - In Reichweite: Aktion ausführen (Keywords anwenden)
   - Nicht in Reichweite: Bewegung
   
   **Reihenfolge der Abhandlung (deterministisch):**
   1. Team 0 (Spieler) vor Team 1 (Gegner)
   2. Innerhalb des Teams: aufsteigend nach `row`, dann nach `col`
   3. Tiebreaker: stabile `sim_index: int`, die jeder SimChampion bei Sim-Initialisierung erhält
6. **Tode verarbeiten** — erneut (Aktions-Kills)

---

## Bewegung

- **Typ:** Alle 8 Nachbar-Tiles werden als mögliche Schritte betrachtet (diagonale Bewegung erlaubt)
- **Distanzmetrik:** Manhattan — Schritt zum Tile gewählt, das die Manhattan-Distanz zum Ziel am stärksten reduziert
- **Geschwindigkeit:** `move_speed_ticks: int = 15` pro `SimChampion` — Unit darf sich frühestens alle 15 Ticks (= 0.75 s) um 1 Tile bewegen; `current_move_cooldown` wird jeden Tick dekrementiert (auch bei Stun). Skaliert mit `tick_scale`.
- **Richtung:** direkt auf das aktuelle Ziel zu
- Bewegung setzt den Aktions-Cooldown nicht zurück; Aktions-Cooldown setzt den Move-Cooldown nicht zurück

### Kollision / Ausweich-Algorithmus

Wenn das ideale Schritt-Tile (`dx = sign(col_t - col_x), dy = sign(row_t - row_x)`) besetzt ist, wähle aus den 8 Nachbar-Tiles deterministisch:

1. Bevorzuge Tiles, die die **Chebyshev-Distanz zum Ziel** am stärksten reduzieren
2. Bei Gleichstand: Tile bevorzugen, das zur Ziel-Spalte aufschließt (`|new_col - col_t| < |col_x - col_t|`)
3. Bei weiterhin Gleichstand: feste Tiebreaker-Reihenfolge `[N, E, S, W, NE, SE, SW, NW]` (relativ zur Welt, nicht zur Bewegungsrichtung)

Wenn kein Nachbar-Tile die Distanz reduziert oder alle reduzierenden Tiles besetzt sind: **stehen bleiben** (Unit bewegt sich diesen Tick nicht, kein Event).

---

## Aktion (Cooldown-Tick)

Jede Unit löst auf `current_cooldown == 0` eine Aktion aus. Es gibt keinen separaten "Auto-Attack" — die Aktion besteht ausschließlich aus dem Anwenden der Keywords der Unit.

- **Schaden entsteht ausschließlich über Keywords** (DAMAGE, BURN, POISON)
- Units ohne offensive Keywords (reine Support) führen ihre Aktion aus, ohne direkten Schaden
- **Cooldown nach Aktion:** `current_cooldown = action_cooldown_ticks`
- Bei Aktion wendet die Unit alle ihre Keywords gleichzeitig an (→ [keywords.md](keywords.md))
- Trifft Shield vor HP (außer POISON, das Shield ignoriert)
- **Kein** Armor, kein damage_type
- Mana-Gewinn pro Aktion: siehe Mana-Sektion

### Minimum-Cooldown (Hardcap)

Zwischen zwei aufeinanderfolgenden Aktionen einer Unit liegen **mindestens `MIN_ACTION_COOLDOWN_TICKS = 20` Ticks (= 1 s @ tick_scale 1)**. Skaliert mit `tick_scale` (bei `tick_scale = 2` → 40 Ticks Realzeit). Der Cap greift an drei Stellen:

1. **`action_cooldown_ticks`-Modifier (Abilities, `STAT_BONUS`):** `target.action_cooldown_ticks` wird beim Anwenden eines Deltas auf `max(MIN * target.tick_scale, current + delta)` gefloored.
2. **Unit-Level-Boni (`UnitLevelHandler`):** identische Schwelle, aber ohne `tick_scale` (Level-Boni werden vor dem Combat-Setup berechnet, dort wird `action_cooldown_ticks` von `BattleSimulation.run` mit `tick_scale` multipliziert).
3. **`CDR_APPLY` (Cycle-Floor):** CDR reduziert `current_cooldown` höchstens so weit, dass die nächste Aktion frühestens `last_action_tick + MIN * tick_scale` stattfindet — also nie unter 1 s seit der letzten Aktion. `last_action_tick` wird beim Aktions-Reset gesetzt; vor der ersten Aktion einer Unit ist es weit negativ initialisiert, sodass CDR uneingeschränkt funktioniert.

UnitData-Resources sollen `action_cooldown_ticks >= 20` setzen (Audit-Test `test_min_cooldown.gd`).

---

## Targeting

Jede Unit hat einen `target_mode: TargetMode` der ihr Zielverhalten bestimmt. Das System ist unit-spezifisch und erweiterbar.

### Feind-Targeting (offensive Keywords)

**Reichweite:** Angriff nur wenn `dist(unit, enemy) <= attack_range`. Die verwendete Distanzmetrik hängt von `unit.allow_diagonal_attacks` ab:

- `false` → **Manhattan-Distanz** (orthogonale Angriffe, keine Diagonalen) — Default für Nahkampf-Units (`attack_range == 1`)
- `true` → **Chebyshev-Distanz** (Diagonalangriffe erlaubt) — automatisch gesetzt für Range-Units (`attack_range > 1`)

Das Flag wird in `UnitData.to_sim_champion()` aus `attack_range > 1` abgeleitet — kein separates UnitData-Feld. Die gleiche Metrik gilt auch für die "in Reichweite"-Prüfung im Bewegungs-Schritt (Move-Stop, sobald Ziel erreichbar).

| TargetMode | Beschreibung |
|---|---|
| `HIGHEST_THREAT` | Feind mit höchstem Threat-Wert (Standard) |
| `LOWEST_THREAT` | Feind mit niedrigstem Threat-Wert |
| `LOWEST_HP` | Feind mit wenigsten aktuellen HP |
| `NEAREST` | Nächster Feind (Chebyshev für Sortierung) |

### Verbündeten-Targeting (supportive Keywords)

Supportive Keywords wählen ihr Ziel über das separate `ally_target_mode` der Unit. Default ist `LOWEST_HP_PCT` — der Verbündete mit dem niedrigsten `hp / max_hp`-Verhältnis (Tiebreaker `sim_index`). Damit landen Shields/Heals beim tatsächlich gefährdeten Tank, nicht automatisch bei der Backline-Unit mit dem kleineren HP-Pool. Verfügbare Modi: `LOWEST_HP_PCT` (Default), `LOWEST_HP` (absolut), `HIGHEST_DAMAGE`, `RANDOM`, `SELF` (→ [keywords.md](keywords.md)).

### Threat-Formel

Wird von HIGHEST_THREAT und LOWEST_THREAT verwendet:

```
threat = base_threat + 8/dist + 2×(hp/max_hp) + (2 if shield > 0)
```

`dist` = Chebyshev-Distanz zwischen der targeting Unit und dem potentiellen Ziel, minimum 1

### Implementierungshinweis

- `TargetMode` als enum in `scripts/data/target_mode.gd`
- `_find_target(unit: SimChampion, enemies: Array[SimChampion]) -> SimChampion` wertet `unit.target_mode` aus
- Neue Modi können hinzugefügt werden ohne bestehende Units zu verändern

---

## Mana

- Jede Unit hat `mana_cost` (0 = keine Ability) und `mana_current`
- → Ability-Details in [abilities.md](abilities.md)

### Active-Ability beim Aktions-Schritt

Im Aktions-Schritt einer Unit (Tick-Ablauf Schritt 5) gilt folgender Ablauf:

1. Reguläre Aktion läuft zuerst — Keywords werden auf gewählte Ziele angewandt
2. Cooldown setzt: `current_cooldown = action_cooldown_ticks`
3. **Active-Check nach Cooldown-Reset:** Wenn `mana_current >= mana_cost` und `active_ability != null` → Active feuert. Danach `mana_current = 0`
4. Mana-Gewinn aus dieser Aktion (`+10` über `grant_mana(ACTION_MANA)`) wird erst **nach** dem Active-Check angerechnet, damit die Cadenz erhalten bleibt (Active feuert mit dem Mana-Stand vor der aktuellen Aktion)

**Konsequenzen für Self-Targets:**
- Active-Effekte die `current_cooldown` modifizieren (`HASTE`/`CDR_APPLY` auf `SELF`) wirken auf den gerade zurückgesetzten Cooldown — verkürzen also die Wartezeit bis zur **nächsten** Aktion
- `NEXT_N_ACTIONS_DAMAGE_MULT` und `CRIT_GUARANTEED_CHARGES_ADD` wirken auf die wörtlich nächsten N Aktionen, nicht auf die aktuelle
- `STAT_BONUS` auf Damage/Crit-Stats wirkt ab der nächsten Aktion des Casters (auch bei `ALL_ALLIES`-Targets, da der Caster zu diesem Zeitpunkt seinen Schaden bereits verteilt hat)

### Mana-Quellen

| Ereignis | Mana-Gewinn |
|---|---|
| Eigene Aktion ausgeführt (Akteur) | +10 |
| Schaden erhalten (Ziel) | +5 pro schadensverursachendem Keyword (DAMAGE, BURN-Stack, POISON-Stack) |
| Verbündeter stirbt | +15 für alle lebenden Verbündeten |

- **Geheilte/geschildete Verbündete erhalten kein Mana** — supportive Keywords erzeugen Mana nur beim Akteur
- Bei kombinierten Keywords (offensiv + supportiv): nur das offensive Ziel bekommt +5

---

## Events

Alle Events sind immutable Datenpakete für den Visualizer:

| Event | Felder |
|---|---|
| MOVE | tick, actor_id, to_col, to_row |
| ACTION | tick, actor_id, target_enemy_id, target_ally_id (gesetzt nur bei supportivem Keyword) |
| KEYWORD_APPLY | tick, actor_id, target_id, keyword, stacks, damage, hp_after |
| KEYWORD_TICK | tick, actor_id, target_id, keyword, stacks, damage, hp_after |
| DEATH | tick, actor_id |
| BATTLE_END | tick, winner_team (-1 = draw) |
| ABILITY | tick, actor_id, ability_id, targets[] |
| STORM_TICK | tick, target_id, damage, hp_after |

`BattleEvent` ist eine flache Datenstruktur mit Default-Werten — alle Felder sind technisch immer gesetzt, semantisch je nach `type` relevant.

`ACTION` markiert den Cooldown-Trigger einer Unit (Animation/Cast-Cue). Schadens- und Effekt-Delivery laufen über `KEYWORD_APPLY`. `damage` ist signed: `> 0` = HP-Schaden, `< 0` = Heilung, `0` = nicht-schadensverursachendes Keyword (Stun/Slow/Haste/Shield/Burn-Apply/Poison-Apply — nur Stack-Aufbau). `KEYWORD_TICK` feuert nur für DoT-Keywords (BURN alle 30 Ticks, POISON alle 30 Ticks) mit `damage > 0`. `STORM_TICK` feuert ab Tick `STORM_START_TICK * tick_scale` einmal pro lebendem Unit pro Tick — kein Mana-Gewinn, kein Passiv-Trigger.

---

## Nicht in Scope

- Armor / damage_type
- Reactions
- Mehrstufige Fähigkeiten (Channeling, Charges)
- Spawn / Beschwörungen

---

## Implementierungsanweisungen

**Schicht:** 1 (RefCounted — keine Node, keine Autoload-Referenzen)  
**Dateien:** `scripts/battle/battle_simulation.gd`, `sim_champion.gd`, `battle_event.gd`, `battle_result.gd`

- Grid-Konstanten `GRID_COLS = 7`, `GRID_ROWS = 6` zentral in `battle_simulation.gd`
- Spieler-Rows: 3–5, Gegner-Rows: 0–2 (kein Buffer)
- Alle Parameter typisiert: `Array[SimChampion]`, `-> BattleResult`
- `BattleEvent` als flache Datenstruktur, alle Felder optional außer `type` und `tick`
- Vor Implementierung: Tests in `scripts/tests/test_battle.gd` schreiben
- Tests: `extends SceneTree`, headless ausführbar mit `godot --headless --script`
