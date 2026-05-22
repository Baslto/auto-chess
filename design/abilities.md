# Abilities

**Abhängigkeiten:** [combat.md](combat.md) · [keywords.md](keywords.md)  
**Referenziert von:** [units.md](units.md)

---

## Was es ist

Jede Unit kann eine **Active Ability** und/oder eine **Passive Ability** haben. Das System ist datengetrieben und erweiterbar — neue Trigger, Effekte und Targets können jederzeit hinzugefügt werden ohne die Kernarchitektur zu ändern.

---

## Typen

| Typ | Auslöser | Beispiel |
|---|---|---|
| **Active** | Mana voll (`mana_current >= mana_cost`) | "Heilt alle Verbündeten für 40" |
| **Passive** | Definierter Trigger | "Beim Erhalten von Heilung: +5 Damage diese Runde" |

---

## Aufbau einer Ability

Eine Ability hat einen Trigger und führt **eine oder mehrere** Effekt-Einträge aus. Compound-Abilities (z.B. "BURN auf Feinde + SHIELD auf Allies") werden als mehrere `AbilityEffectData` im selben `AbilityData` kodiert.

```
AbilityData:
  ability_id:     String                   # eindeutige Quelle (für Modifier-Matching)
  trigger:        Trigger                  # wann feuert sie (Passive) / MANA_FULL (Active)
  trigger_param:  int                      # Interval bei EVERY_N_TICKS, sonst 0
  effects:        Array[AbilityEffectData] # 1..N Effekt-Einträge

AbilityEffectData:
  effect:               Effect       # STAT_BONUS oder KEYWORD_APPLY
  target:               Target       # wen trifft dieser Effekt
  target_param:         int          # Anzahl bei NEAREST_N, Reichweite bei *_IN_RANGE; sonst 0
  value:                int          # Effekt-Wert (Stacks, Damage, Heal, %)
  duration:             int          # 0 = dauerhaft, >0 = Ticks (nur STAT_BONUS)

  # STAT_BONUS-Spezifika
  stat:                 String       # "hp", "damage", "action_cooldown_ticks"
  stat_is_percent:      bool         # true = value als % vom Basiswert

  # KEYWORD_APPLY-Spezifika
  keyword:              int          # KeywordType-Konstante; -1 = unset

  # Optionaler Target-Filter (greift nach Target-Resolution)
  condition_keyword:    int          # KeywordType-Konstante, -1 = kein Filter
  condition_value_min:  int          # Mindeststacks/Wert auf dem Target
```

Jeder `AbilityEffectData` resolved seine eigenen Targets, optional gefiltert durch `condition_keyword`. Der einzelne `ABILITY`-Event am Ende sammelt die Vereinigung aller getroffenen Target-IDs.

---

## Trigger (erweiterbar)

| Trigger | Beschreibung | ctx_target |
|---|---|---|
| `MANA_FULL` | Mana erreicht `mana_cost` — nur für Active | aktuelles Aktions-Ziel der Unit |
| `COMBAT_START` | Einmal beim Kampfbeginn (vor Tick 1) | — |
| `ON_ACTION` | Wenn diese Unit ihre Cooldown-Aktion ausführt | aktuelles Aktions-Ziel |
| `ON_HIT_RECEIVED` | Wenn diese Unit direkten DAMAGE-Schaden erhält (DoT-Ticks lösen diesen Trigger **nicht** aus) | Angreifer |
| `ON_HEAL_RECEIVED` | Wenn diese Unit geheilt wird | Heiler |
| `ON_ALLY_HEALED` | Feuert auf der **heilenden Unit**, wenn ihre HEALING-Anwendung landet | geheilte Ally |
| `ON_KILL` | Wenn diese Unit einen Feind durch direkten DAMAGE tötet (nicht DoT) | gekillter Feind |
| `ON_ALLY_DEATH` | Wenn ein Verbündeter stirbt | toter Verbündeter |
| `ON_DEATH` | Wenn diese Unit stirbt | — |
| `EVERY_N_TICKS` | Periodisch — Interval in `trigger_param` (z.B. 50 → tick 50, 100, 150 …) | — |
| `ON_SHIELD_RECEIVED` | Wenn diese Unit per SHIELD-Keyword einen Shield-Wert erhält (Action-Apply, nicht Ability-Apply) | Shielder |

*Neue Trigger können hinzugefügt werden ohne bestehende Abilities zu verändern.*

---

## Effect (erweiterbar)

| Effect | Beschreibung |
|---|---|
| `STAT_BONUS` | Modifiziert einen Stat (`hp`, `damage`, `action_cooldown_ticks`); permanent oder zeitbegrenzt |
| `KEYWORD_APPLY` | Appliziert ein Keyword mit Wert `value` auf das aufgelöste Ziel |

`STAT_BONUS`-Stats:
- `hp` — modifiziert `max_hp` und aktuelle `hp` um denselben Delta
- `action_cooldown_ticks` — clampt nach unten auf 1
- **Keyword-Values** (alle 8 Keywords): `damage`, `burn`, `poison`, `stun`, `slow`, `healing`, `haste`, `shield` — modifiziert `keyword_values[<keyword>]`. Wirkungslos auf Units ohne den entsprechenden Keyword-Eintrag (Buff zählt nichts wenn die Unit das Keyword nicht hat). Werte werden nach unten auf 0 geclamped.

Wenn `stat_is_percent = true`: Delta = `round(base_stat × value / 100)`.

*Neue Effects können hinzugefügt werden ohne bestehende Abilities zu verändern.*

---

## Target

| Target | Beschreibung | nutzt `target_param` |
|---|---|---|
| `SELF` | Die Unit selbst | — |
| `ALL_ALLIES` | Alle lebenden Verbündeten (inkl. Caster) | — |
| `ALL_ENEMIES` | Alle lebenden Feinde | — |
| `TARGET_CONTEXT` | Der Trigger-spezifische Kontext-Target (siehe Trigger-Tabelle) | — |
| `TARGET_ALLY` | Verbündeter mit wenigsten HP (Tiebreaker `sim_index`) | — |
| `TARGET_ALLY_HIGHEST_HP` | Verbündeter mit meisten aktuellen HP (Tiebreaker `sim_index`) | — |
| `TARGET_ALLY_MOST_TARGETED` | Verbündeter auf den die meisten Feinde in diesem Tick aktiv zielen — `targeting_count` wird von `BattleSimulation` vor der Action-Phase berechnet (Tiebreaker `sim_index`) | — |
| `NEAREST_N` | N nächste Feinde (Chebyshev, Tiebreaker `sim_index`) | Anzahl N |
| `ENEMIES_IN_RANGE` | Alle Feinde mit Chebyshev-Distanz ≤ R | Reichweite R |
| `ALLIES_IN_RANGE` | Alle Verbündeten mit Chebyshev-Distanz ≤ R | Reichweite R |

Pro Effekt kann zusätzlich ein **Condition-Filter** angewandt werden: `condition_keyword` + `condition_value_min` filtert die Target-Liste auf Units mit Mindeststacks (`BURN`/`POISON`/`STUN`/`SHIELD`).

*Neue Targets können ohne Änderung bestehender Abilities hinzugefügt werden.*

---

## Caster-skalierte Werte (KEYWORD_APPLY)

`AbilityEffectData` kann den `value` aus einem Caster-Stat ableiten statt statisch:

```
value_from_caster_stat:  String   # leer = statisch (default)
value_scale_percent:     int      # Prozent vom Caster-Stat
```

Wenn `value_from_caster_stat != ""`:
```
final_value = round(caster_stat × value_scale_percent / 100)
```

Sonst greift `value` direkt (bestehende Logik unverändert).

**Erlaubte Caster-Stats:**

| Stat | Quelle |
|---|---|
| `shield_current` | aktuelle Shield-Stacks des Casters |
| `hp_current` | aktuelle HP |
| `max_hp` | maximale HP |
| `mana_current` | aktueller Mana-Stand |
| `damage` / `burn` / `poison` / `stun` / `slow` / `healing` / `haste` / `shield` | `caster.keyword_values[<keyword>]` |

Beispiel — "Action: DAMAGE = 10% × eigenes Shield auf TARGET_CONTEXT":
```
ability_id: "shield_burst"
trigger:    ON_ACTION
effects:
  - effect:               KEYWORD_APPLY
    target:               TARGET_CONTEXT
    keyword:              DAMAGE
    value_from_caster_stat: "shield_current"
    value_scale_percent:    10
```

Greift nur bei `KEYWORD_APPLY`. Für `STAT_BONUS` ist dynamische Skalierung nicht implementiert (würde die Modifier-Lifecycle-Semantik komplizieren).

---

## Duration & Stacking (nur STAT_BONUS)

- `duration = 0` — Effekt gilt für den gesamten Kampf (permanent), kein Modifier-Eintrag nötig
- `duration > 0` — temporärer Effekt, wird nach `duration` Ticks rückgängig gemacht

**Stacking-Verhalten bei erneutem Trigger (Stack + Refresh):**
- Wert akkumuliert: `current_value += effect.value`
- Duration wird zurückgesetzt: `remaining_ticks = duration`
- Unbegrenzt stapelbar — kein Maximum

**Beispiel:** "Wenn geheilt: +5 Damage für 100 Ticks"
- Heilung 1 → +5 Damage, 100 Ticks
- Heilung 2 (Tick 40) → +10 Damage, 100 Ticks (neu)
- Heilung 3 (Tick 80) → +15 Damage, 100 Ticks (neu)

Temporäre Effekte werden pro `(ability_id, stat)` als einzelner `ActiveModifier` auf dem SimChampion gespeichert. Gleiche Quelle = selber Modifier wird aktualisiert, kein neuer Eintrag.

```
ActiveModifier:
  ability_id:       String   # Quelle (= AbilityData.ability_id)
  stat:             String   # "damage", "hp", "action_cooldown_ticks"
  value:            int      # akkumulierter Delta-Wert
  remaining_ticks:  int      # zählt pro Tick runter, ≤ 0 = revert + entfernen
```

`KEYWORD_APPLY`-Effekte ignorieren `duration` — die Keyword-Lebensdauer steckt in der Keyword-Mechanik selbst (Burn-Decay, Stun-Remaining, Slow-once-per-action; siehe [keywords.md](keywords.md)).

---

## Beispiele

**"Alle Verbündeten +20% HP beim Kampfstart"** (single effect)
```
ability_id: "rally_hp"
trigger:    COMBAT_START
effects:
  - effect:           STAT_BONUS
    target:           ALL_ALLIES
    stat:             "hp"
    value:            20
    stat_is_percent:  true
    duration:         0
```

**"Wenn geheilt: +5 Damage für 100 Ticks"**
```
ability_id: "blessed"
trigger:    ON_HEAL_RECEIVED
effects:
  - effect:    STAT_BONUS
    target:    SELF
    stat:      "damage"
    value:     5
    duration:  100
```

**"Active: BURN(3) auf alle Feinde in Reichweite 2"**
```
ability_id: "fire_aura"
trigger:    MANA_FULL
effects:
  - effect:        KEYWORD_APPLY
    target:        ENEMIES_IN_RANGE
    target_param:  2
    keyword:       BURN
    value:         3
```

**"Active: STUN(12) auf 2 nächste Feinde"**
```
ability_id: "thunderclap"
trigger:    MANA_FULL
effects:
  - effect:        KEYWORD_APPLY
    target:        NEAREST_N
    target_param:  2
    keyword:       STUN
    value:         12
```

**Compound: "Active: BURN(10) auf alle Feinde + SHIELD(80) auf alle Verbündeten"** (Ashkeeper)
```
ability_id: "ashkeeper_pyrebloom"
trigger:    MANA_FULL
effects:
  - effect:   KEYWORD_APPLY
    target:   ALL_ENEMIES
    keyword:  BURN
    value:    10
  - effect:   KEYWORD_APPLY
    target:   ALL_ALLIES
    keyword:  SHIELD
    value:    80
```

**Conditional: "Passive ON_ACTION: STUN(10) auf Ziel — wenn Ziel ≥ 3 BURN-Stacks"** (Emberclaw)
```
ability_id: "emberclaw_synergy"
trigger:    ON_ACTION
effects:
  - effect:               KEYWORD_APPLY
    target:               TARGET_CONTEXT
    keyword:              STUN
    value:                10
    condition_keyword:    BURN
    condition_value_min:  3
```

**Periodisch: "Alle 50 Ticks: HASTE(8) auf alle Verbündeten"**
```
ability_id:    "metronome"
trigger:       EVERY_N_TICKS
trigger_param: 50
effects:
  - effect:   KEYWORD_APPLY
    target:   ALL_ALLIES
    keyword:  HASTE
    value:    8
```

---

## Mana

- Jede Active Ability hat einen `mana_cost` (definiert in [units.md](units.md))
- Mana-Quellen siehe [combat.md](combat.md) (Aktion +10, Schaden erhalten +5, Verbündeter stirbt +15)
- Wenn `mana_current >= mana_cost`: Ability feuert beim nächsten Aktions-Schritt **nach** den regulären Keywords und nach dem Cooldown-Reset (siehe [combat.md](combat.md#active-ability-beim-aktions-schritt)); danach `mana_current = 0`

### Invariante

`active_ability != null` ⇔ `mana_cost > 0`. `mana_cost = 0` bedeutet **immer** `active_ability = null`.

**AbilityHandler-Trigger-Bedingung für Active:**
```
active_ability != null AND mana_cost > 0 AND mana_current >= mana_cost
```

Validierung: [test_unit_data.gd](../scripts/tests/test_unit_data.gd) prüft alle 40 .tres-Files auf Einhaltung der Invariante.

---

## Nicht in Scope

- Abilities die andere Abilities modifizieren
- Charges / mehrfach nutzbare Actives pro Mana-Zyklus
- Beschwörungen / Spawn von neuen Units
- Ability-Interaktionen untereinander (kein Ability-Chaining)
- **DoT-Kills (`BURN`/`POISON`-Tick tötet Unit) feuern kein `ON_KILL`** — die DoT-Stacks werden ohne Applier-Attribution auf der Ziel-Unit gespeichert (`kw_burn_stacks`, `kw_poison_stacks`). `ON_KILL` greift damit nur bei direkten `DAMAGE`-Kills (über `last_damaged_by` auf `SimChampion`). Falls Attribution für DoTs später nötig wird: jedem Stack-Feld ein `_applier`-Feld zur Seite stellen und in `apply_keyword(BURN/POISON, ...)` setzen.

---

## Implementierungsanweisungen

**Schicht:** 1 — `scripts/data/`, `scripts/battle/`

**Dateien:**
- [`scripts/data/ability_data.gd`](../scripts/data/ability_data.gd) — Resource mit `ability_id`, `trigger`, `trigger_param`, `effects: Array[Resource]`
- [`scripts/data/ability_effect_data.gd`](../scripts/data/ability_effect_data.gd) — Resource mit Effekt/Target/Wert/Bedingung
- [`scripts/battle/ability_handler.gd`](../scripts/battle/ability_handler.gd) — RefCounted, führt Abilities aus
- [`scripts/battle/active_modifier.gd`](../scripts/battle/active_modifier.gd) — RefCounted, hält temporäre Stat-Boni

**SimChampion bekommt:**
- `passive_ability: AbilityData` (null wenn keine)
- `active_ability: AbilityData` (null wenn keine)
- `active_modifiers: Array[ActiveModifier]` — temporäre Stat-Boni mit `remaining_ticks`
- `last_damaged_by: SimChampion` — für `ON_KILL`-Attribution
- `mana_cost`, `mana_current` (bereits aus combat.md)

**AbilityHandler-API:**
- `fire(ability, caster, allies, enemies, tick, ctx_target) -> Array[BattleEvent]` — iteriert `effects`, resolved Targets pro Effekt, wendet `STAT_BONUS` oder `KEYWORD_APPLY` an, emittiert `KEYWORD_APPLY`-Events plus einen abschließenden `ABILITY`-Event mit der Vereinigung aller Target-IDs
- `tick_modifiers(unit)` — dekrementiert `remaining_ticks` aller `active_modifiers`, reverted ausgelaufene Modifier
- Keine Seiteneffekte außerhalb der übergebenen Units / Arrays

**Trigger-Punkte in [battle_simulation.gd](../scripts/battle/battle_simulation.gd):**
- `COMBAT_START` → einmal in `run()` vor Tick 1, in Reihenfolge `team0 → team1` nach `sim_index`
- `EVERY_N_TICKS` → in `_tick()` wenn `tick % ability.trigger_param == 0`
- `ON_HIT_RECEIVED` → bei DoT-Tick mit Schaden (im DoT-Sweep) und nach jedem schadensverursachenden `apply_keyword`-Aufruf
- `MANA_FULL` (Active) → in `_perform_action()` **nach** den regulären Keywords und nach dem Cooldown-Reset auf `action_cooldown_ticks`; danach `mana_current = 0`. So wirken `HASTE`/`CDR_APPLY` auf `SELF` korrekt auf den gerade zurückgesetzten Cooldown.
- `ON_HEAL_RECEIVED` → in `_perform_action()` nach HEALING-Apply (auf dem geheilten Ziel)
- `ON_ALLY_HEALED` → in `_perform_action()` nach HEALING-Apply (auf dem **Heiler**, mit dem geheilten Ziel als ctx)
- `ON_SHIELD_RECEIVED` → in `_perform_action()` nach SHIELD-Apply (auf dem geshieldedten Ziel, mit dem Shielder als ctx); feuert nur bei Action-Apply, nicht bei Ability-Apply
- `ON_ACTION` → am Ende von `_perform_action()`
- `ON_DEATH` → in `_process_deaths()` direkt vor dem `DEATH`-Event
- `ON_KILL` → in `_process_deaths()` auf `u.last_damaged_by`, falls dieser noch lebt
- `ON_ALLY_DEATH` → in `_process_deaths()` auf alle lebenden Allies des gestorbenen Verbündeten

**`BattleEvent`-Typ `ABILITY`:** Felder `ability_id`, `actor_id`, `targets: Array[String]`, `tick`.

**Tests:** [`scripts/tests/test_abilities.gd`](../scripts/tests/test_abilities.gd) — jede Trigger-Art, jedes Target, jeder Effect-Typ, Modifier-Lifecycle, Compound-Abilities, Condition-Filter mindestens je ein Test.
