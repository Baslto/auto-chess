# Units & Roster

**Abhängigkeiten:** [combat.md](combat.md) · [keywords.md](keywords.md) · [abilities.md](abilities.md) · [unit_levels.md](unit_levels.md)  
**Referenziert von:** [shop.md](shop.md)

---

## Übersicht

**92 Units** in 9 thematischen Gruppen. Rollen (Tank/Fighter/Carry/Support/Assassin) dienen nur als Orientierung für Base-Stats — kein Gameplay-Mechanismus.

| Gruppe | Units | Keywords |
|---|---|---|
| Damage | 13 | DAMAGE, HASTE, SHIELD |
| Damage-Support | 5 | SHIELD, HASTE |
| Burn | 12 | BURN, DAMAGE, SHIELD, HEAL |
| Poison | 12 | POISON, DAMAGE, HEAL, SLOW |
| Shield | 12 | SHIELD, BURN, STUN, SLOW, HASTE |
| Heal | 12 | HEAL, DAMAGE, HASTE |
| Haste | 12 | HASTE, DAMAGE |
| Slow | 8 | SLOW, DAMAGE, BURN, POISON |
| Stun | 6 | STUN, BURN, POISON, HASTE |
| **Gesamt** | **92** | |

---

## Implementation-Notes (Roster-Overhaul ab 2026-05-10)

Die folgenden Architektur-Entscheidungen gelten für die Implementierung der hier definierten Units. Sie ergänzen [abilities.md](abilities.md) / [combat.md](combat.md) — bei Widerspruch hat units.md Vorrang, bis die abhängigen Designs nachgezogen sind.

### 1. Crit-System
- Neue Stats auf `SimChampion` / `UnitData`: `crit_chance: int` (0–100), `crit_damage_pct: int` (Default 200), `crit_guaranteed_charges: int`
- DAMAGE-Roll deterministisch: `seed = hash(tick * 7919 + caster.sim_index * 31 + roll_index_in_tick)`, `is_crit = (seed % 100) < crit_chance`
- Bei Crit: `final_damage = base_damage * crit_damage_pct / 100`
- Neue Trigger: `ON_CRIT` (Crit-Akteur), `ON_ALLY_CRIT` (Allies des Akteurs)
- Reward-Stat: `crit_chance` zulässig in `STAT_BONUS` / `STAT_BONUS_PCT`
- "Next attack guaranteed Crit" → konsumiert `crit_guaranteed_charges`

### 2. Multi-Target-Aktionen
- Neuer Stat `action_targets: int` (Default 1) auf `UnitData` / `SimChampion`
- Action-Phase resolved bis zu N Ziele (offensiv via target_mode, supportiv via lowest-HP-Ally)
- Reward "+1 Action Target" → `STAT_BONUS(stat="action_targets", value=1)`

### 3. Erweiterte Target-Modes
- Enum-Erweiterung `TargetMode`: `RANDOM`, `LOWEST_MAX_HP`, `SELF`
- Erweiterung `AbilityEffectData.Target` (Ally-Targets): `TARGET_ALLY_HIGHEST_DAMAGE`, `TARGET_N_ALLIES_HIGHEST_DAMAGE`, `TARGET_N_ALLIES_LOWEST_HP`, `RANDOM_ALLIES`
- "Lowest_current_HP" = bestehender `LOWEST_HP` (alias, kein neuer Mode)

### 4. Per-Fight Tracker auf SimChampion
Reset zu Fight-Start in `BattleSimulation.run()`:
- `total_damage_dealt: int`
- `total_actions_taken: int`
- `kill_count: int`
- `kill_damage_total: int` (Summe der `damage`-Werte gekillter Targets, für Warlord)

### 5. Run-scope Permanent-Buffs
- Neuer Autoload (Schicht 2): `RunModifierManager`
  - `instance_modifiers: Dictionary` — `instance_id` → `Array[PermanentModifier {stat, value}]`
  - `add_modifier(iid, stat, value)`
  - `apply_to_champion(iid, champion)` (vor Fight-Start)
  - Reset bei neuem Run; Eintrag entfernt bei `unregister_unit(iid)` (Sell)
- `BattleSimulation.run()` sammelt Grants in `result.permanent_grants: Array[{instance_id, stat, value}]`; `RunController` schreibt sie nach Fight-Ende in den Manager.
- "Permanent" in Reward-Texten = run-scope (überlebt Fights, weg bei neuem Run)
- "for this fight" = fight-scope via `ActiveModifier` mit `duration = -1` (revert bei BATTLE_END)

### 6. Caster-Stat-skalierte Action-Damage
Aktuell nur für `KEYWORD_APPLY` per `value_from_caster_stat`. Erweitern auf `UnitData`:
- `damage_from_caster_stat: String` + `damage_scale_percent: int` für Action-DAMAGE-Wert (z.B. Lifewall: `damage = max_hp × 4%`)

### 7. Neue Ability-Trigger
Erweitert `AbilityTrigger` (zusätzlich zu bestehenden):
- `ON_DAMAGE` — Akteur, ctx = beschädigtes Ziel (nach erfolgreichem direkten DAMAGE-Apply, nicht DoT)
- `ON_HEAL_ACTION` — Heiler, ctx = geheilter Ally (vs. `ON_ALLY_HEALED`: feuert nur bei aktiver Heal-Aktion, nicht bei Side-Effect-Heals)
- `ON_SHIELD_BREAK` — eigene Unit, ctx = Angreifer (wenn `shield` von >0 auf 0 fällt)
- `ON_SHIELD_GIVEN` — Shielder, ctx = beschilderter Ally
- `ON_BURN_DEALT` / `ON_POISON_DEALT` — alle Allies des Appliers, ctx = Applier
- `ON_SLOW_APPLIED` / `ON_STUN_APPLIED` — Akteur, ctx = Ziel
- `ON_ALLY_HASTED` — alle Allies (außer dem Hasted selbst), ctx = Hasted-Ziel; **feuert nicht bei CDR**
- `ON_ANY_ENEMY_STUNNED` — Allies des Stunners, ctx = Ziel
- `ON_CRIT` / `ON_ALLY_CRIT` — siehe Crit-System

### 8. Conditional Effects (Threshold-Passives)
Continuous Evaluation: Bedingung wird zum Zeitpunkt der Wirkung geprüft, kein Edge-Trigger.

Erweiterung `AbilityEffectData`:
```
condition_self_hp_pct_below: int = -1     # -1 = aus
condition_self_has_shield:   int = 0      # 1=true, -1=false, 0=ignore
condition_target_stunned:    int = 0
condition_target_slowed:     int = 0
condition_self_hasted:       int = 0
```

Neuer `Effect`-Typ `ACTION_DAMAGE_MULT`: Multipliziert die Action-DAMAGE-Komponente des laufenden Action-Tick um `value%` wenn Bedingung erfüllt — kein Modifier-Lifecycle, ausgewertet pro Action.

### 9. Stack-Manipulation-Effekte
Neue `Effect`-Werte:
- `KEYWORD_MULTIPLY` — `target.kw_<keyword>_stacks *= value/100` (z.B. Plaguereaper: 200 = ×2)
- `KEYWORD_CONSUME_AS_DAMAGE` — `damage = target.kw_<keyword>_stacks * value`, dann `stacks = 0`
- `KEYWORD_SPREAD` — appliziert `value` Stacks auf die `target_param` nächsten Feinde
- `SHIELD_CONSUME_AS_DAMAGE` — `damage = caster.shield * value/100`, dann `caster.shield = 0`

### 10. Target-Mode-Change & Range-Reward
- Neuer Reward-Typ `TARGET_MODE_CHANGE` (`value` = neuer TargetMode-Enum-Wert)
- `attack_range` als gültiger Stat in `STAT_BONUS` (für "+1 Range" Rewards)

### 11. CDR (getrennt von Haste)
- Neuer Effekt-Typ `CDR_APPLY` — reduziert `target.current_cooldown` um `value` Ticks
- Triggert **kein** `ON_ALLY_HASTED`
- "Permanent CDR" (Tempest, Swiftborn) = Reduktion von `action_cooldown_ticks` via STAT_BONUS

### 12. Action-Multiplier
- `next_actions_damage_mult: float` + `next_actions_remaining: int` auf SimChampion (Dashfury Active)
- `kill_multiplier: float` (Warlord) — multipliziert DAMAGE bei letztem Hit der ein Ziel killt

### 13. Theme-System (M37+, Roster-Overhaul Phase 5)

**Themes als Tags** (Bazaar-Style, kein TFT-Threshold). Vollständiges Design: [themes/_guideline.md](themes/_guideline.md).

**Neue UnitData-Felder:**
- `themes: PackedStringArray` (Default `[]`) — Theme-Tags der Unit
- Pro Signatur-Mechanik weitere Skaler-Felder (siehe unten)

**Neue Trigger:**
- `BATTLE_END` — feuert nach letztem Tick auf alle überlebenden Units. ctx = none.
- `ON_CULTIVATION_GAIN` (Xianxia-spezifisch) — Trigger-Param N: feuert pro N Stacks gained.

**Neue Effects:**
- `CULTIVATION_GAIN` (value = Anzahl Stacks gained) — analog zu KEYWORD_APPLY mit Cultivation-Stack-Counter
- `ACTION_TRIGGER` — setzt `target.current_cooldown = 0` und markiert Unit für sofortige Action im aktuellen Sub-Tick. **Safety:** Max 1× ACTION_TRIGGER pro Unit pro Tick (per `_action_triggered_this_tick` Flag). Deterministische Reihenfolge nach `sim_index`.

**Erweiterte Conditions** (in `AbilityEffectData`):
- `condition_target_theme: String` — Filter via target.themes-Array (z.B. `"Xianxia"`)
- `condition_self_theme: String` — Filter auf caster.themes
- `condition_self_cultivation_min: int` — vs. own Cultivation Stacks ≥ X

**Theme-Filter in Trigger-Conditions:** `ally_theme_filter`, `target_theme_filter` für `ON_ALLY_*` und `ON_*_DEALT` Trigger.

### Cultivation-System (M37 — Xianxia-spezifische Erweiterung)

**Neuer SimChampion-Counter:**
- `cultivation_stacks: int` (Default 0, kein Decay, per-Fight Reset)

**Neue UnitData-Felder** (Cultivation-Scaler, alle Default 0):
- `cultivation_damage_per_stack: int`
- `cultivation_hp_per_stack: int`
- `cultivation_crit_per_stack: int` (Crit-Chance Prozent)
- `cultivation_crit_damage_per_stack: int` (Ticks Crit-Damage; 10 Ticks = 1%)
- `cultivation_heal_per_stack: int`
- `cultivation_shield_per_stack: int`
- `cultivation_haste_duration_per_5_stacks: int` (Ticks)
- `cultivation_cdr_per_5_stacks: int` (Ticks, reduziert `action_cooldown_ticks`)

**Apply-Logik:** Bei jedem Stack-Change werden effektive Stats aus base + scaler × stacks neu berechnet (Continuous-Update). Implementiert in `SimChampion._recompute_cultivation_stats()`, aufgerufen aus `apply_cultivation_gain()`.

### Awakening-System (M38 — KMR-spezifische Erweiterung)

**Vollständiges Design:** [themes/korean_murim_returner.md](themes/korean_murim_returner.md).

**Neue SimChampion-Felder:**
- `awakened: bool` (Default false, per-Fight Reset)
- `ally_death_count: int` (per-Fight Counter)
- `crit_count: int` (per-Fight Counter, separat von kill_count)
- `slow_applied_count: int` (per-Fight Counter — für Counter-Awakening)
- `dot_stacks_applied_count: int` (Burn+Poison Sum, per-Fight Counter)
- `fired_once_per_fight_ability_ids: Set[String]` — Tracking für `once_per_fight` Abilities

**Neue AbilityData-Felder:**
- `once_per_fight: bool` (Default false) — Ability feuert max 1× pro Fight, geteilt über mehrere Themes
- `is_awakening: bool` (Default false) — bei Auslösung: setzt `awakened=true`, feuert `ON_AWAKEN` Trigger global

**Neuer Trigger:**
- `ON_AWAKEN` — feuert nach is_awakening-Ability. ctx = awakener. Trigger fires on awakener + alle Allies.

**Erweiterte Conditions:**
- `condition_self_awakened: int` (0=ignore, 1=true required, -1=false required)
- `condition_ally_death_count_min: int`
- `condition_crit_count_min: int`
- `condition_slow_applied_count_min: int`
- `condition_dot_stacks_applied_min: int`

**Apply-Logik:** AbilityHandler prüft `once_per_fight` via Set-Lookup. Bei `is_awakening`-Ability: setzt `awakened=true`, emit `ON_AWAKEN`-BattleEvent, dann run effects normal.

### Reward-Pfade — Lv 6/7 Slots
Die units.md-Listings zeigen meist Lv 2–5 + Lv 8 explizit, Lv 6/7 sind in `…` zusammengefasst. Wo in dieser Datei keine konkreten Lv 6/7 stehen, definiert die `.tres`-Datei sinnvolle Stat-Boni (HP/Damage/Cooldown) im Stil der Stufe.

---

## Damage-Gruppe — 13 Units

### Common

**Ironhide — Fighter**
```
HP: 350 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 16 Damage
Passive: Unlock Lv 8 | Active: /

Lv 2 = +12 Damage
Lv 3 = +100 HP
Lv 4 = +50 HP & +6 Damage
Lv 5 = +50 HP & +6 Damage
…
Lv 8 = Unlock Passive: ON_DAMAGE → Shield equal to Damage dealt
       & If own Shield breaks by enemy hit → deal 50% of Shield as Damage to attacker
```

---

**Vaultfist — Fighter**
```
HP: 300 | Range: 1 | Mana: 40 | CD: 7s | Target: Highest_Threat
Action: 8 Damage
Passive: / | Active: Self Shield equal to Damage dealt this fight

Lv 2 = +12 Damage
Lv 3 = -1s Cooldown
Lv 4 = +50 HP & +6 Damage
Lv 5 = +50 HP & +6 Damage
…
Lv 8 = -1s Cooldown
```

---

**Rushcaller — Support**
```
HP: 200 | Range: 3 | Mana: / | CD: 5s | Target: Random
Action: Haste 2 random Allies for 1s
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP & +1 Action Target
Lv 3 = Unlock Passive: Hasted Allies get +6 Damage for this fight
Lv 4 = +100 HP
Lv 5 = +50 HP & +1s Haste Duration
…
Lv 8 = -1s Cooldown
```

---

**Rampart — Tank**
```
HP: 500 | Range: 3 | Mana: / | CD: 6s | Target: Nearest_Enemy
Action: 50 Damage
Passive: / | Active: /

Lv 2 = +100 HP
Lv 3 = +100 HP
Lv 4 = +50 HP & +20 Damage
Lv 5 = +100 HP
Lv 6 = Against Stunned/Slowed Target → +100% Damage
…
Lv 8 = -1s Cooldown
```

---

### Uncommon

**Twinshot — Carry**
```
HP: 250 | Range: 3 | Mana: 40 | CD: 4s | Target: Highest_Threat
Action: 32 Damage
Passive: / | Active: Unlock Lv 3

Lv 2 = +16 Damage
Lv 3 = Unlock Active: Deal Damage equal to Action Value to 2 Highest_Threat Targets
Lv 4 = +16 Damage
Lv 5 = +16 Damage
…
Lv 8 = -1s Cooldown
```

---

**Bloodtracker — Assassin**
```
HP: 250 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 24 Damage
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: ON_KILL → +6 permanent Damage & Change Target to Lowest Max HP
Lv 3 = +25 HP
Lv 4 = +16 Damage
Lv 5 = +4 to Passive Damage gain
…
Lv 8 = +95% Crit Chance
```

---

**Ironmend — Support**
```
HP: 200 | Range: 3 | Mana: / | CD: 4s | Target: Lowest_current_HP
Action: Heal 25
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: ON_ACTION → +6 Damage to 2 Allies with Damage Keyword for this fight
Lv 3 = +25 HP
Lv 4 = +25 Heal
Lv 5 = +8 to Passive Damage gain
…
Lv 8 = +16 Passive Damage gain
```

---

**Lastblood — Fighter**
```
HP: 360 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 28 Damage
Passive: Unlock Lv 3 | Active: /

Lv 2 = +20 Damage
Lv 3 = Unlock Passive: Below 50% HP → +50% Damage
Lv 4 = +50 HP & +10 Damage
Lv 5 = +50 HP
…
Lv 8 = Passive Threshold → 65% HP
```

---

### Rare

**Sharpmark — Carry**
```
HP: 330 | Range: 3 | Mana: 50 | CD: 5s | Target: Highest_Threat
Action: 44 Damage
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: ON_CRIT → +5% permanent Crit Chance
Lv 3 = +16 Damage
Lv 4 = +16 Damage
Lv 5 = Unlock Active: Next attack guaranteed Crit
Lv 6 = While Shielded → +15% Crit Chance
…
Lv 8 = +5% to Passive Crit Chance gain
```

---

**Grudgehide — Fighter**
```
HP: 460 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: 52 Damage
Passive: Unlock Lv 2 | Active: Unlock Lv 4

Lv 2 = Unlock Passive: ON_HIT_RECEIVED → +8 Damage for this fight
Lv 3 = +60 HP
Lv 4 = Unlock Active: Deal 150% Action Damage to Target
Lv 5 = +10 to Passive Damage gain
…
Lv 8 = -1s Cooldown
```

---

### Ultra

**Crescendo — Fighter**
```
HP: 600 | Range: 1 | Mana: 70 | CD: 4s | Target: Highest_Threat
Action: 78 Damage
Passive: ja | Active: Unlock Lv 3

Lv 2 = +20 Damage
Lv 3 = Unlock Active: Deal Damage equal to 20% of total Damage dealt this fight to Target
Lv 4 = +100 HP
Lv 5 = Passive Threshold: 250 Damage (statt 300)
…
Lv 8 = -1s Cooldown
```
*Passive: Every 300 Damage dealt this fight → +15 permanent Damage*

---

**Critveil — Support**
```
HP: 510 | Range: 3 | Mana: 80 | CD: 5s | Target: 2 highest Damage Allies
Action: Shield 40 on Target
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +10 Shield Value
Lv 4 = +1 Action Target
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_ALLY_CRIT → +5 permanent Damage to that Ally*
*Active: All Allies +20% Crit Chance for 5s*

---

### Legendary

**Warlord — Fighter**
```
HP: 800 | Range: 1 | Mana: 100 | CD: 4s | Target: Highest_Threat
Action: 125 Damage
Passive: ja | Active: ja

Lv 2 = +25 Damage
Lv 3 = +150 HP
Lv 4 = Kill-Multiplier ×1.5
Lv 5 = +25 Damage
Lv 6 = Against Stunned Target → guaranteed Crit
…
Lv 8 = Kill-Multiplier ×2
```
*Passive: ON_KILL → gain Damage equal to killed unit's current Damage value permanently*
*Active: Deal Damage equal to all Kill-Damage accumulated this fight to Target + Shield self for half that value*

---

## Damage-Support-Gruppe — 5 Units

### Common

**Shieldmark — Support**
```
HP: 195 | Range: 3 | Mana: / | CD: 5s | Target: Lowest HP Ally
Action: Shield 30 on Target
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP
Lv 3 = Unlock Passive: ON_SHIELD_GIVEN → +8 Damage to Target for this fight
Lv 4 = +25 Shield Value
Lv 5 = +50 HP & +4 to Passive Damage gain
…
Lv 8 = -1s Cooldown
```

---

### Uncommon

**Swiftguard — Support**
```
HP: 240 | Range: 3 | Mana: / | CD: 4s | Target: Lowest HP Ally
Action: Shield 25 & Haste 2s on Target
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP & +10 Shield Value
Lv 3 = Unlock Passive: COMBAT_START → CDR 1s to all Allies
Lv 4 = +1s Haste Duration on Action
Lv 5 = +50 HP
…
Lv 8 = +1 Action Target
```

---

### Rare

**Bladeward — Support**
```
HP: 320 | Range: 3 | Mana: 60 | CD: 5s | Target: 2 highest Damage Allies
Action: Shield 35 on Target
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: Every 10s → +2% permanent Crit Chance to all Allies
Lv 3 = +70 HP
Lv 4 = +10 Shield Value
Lv 5 = Unlock Active: All Allies +20% Crit Chance for 5s
…
Lv 8 = -1s Cooldown
```

---

### Ultra

**Windcrown — Support**
```
HP: 520 | Range: 3 | Mana: 80 | CD: 5s | Target: 2 highest Damage Allies
Action: Haste 3s on Target
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +0.5s Haste Duration on Action
Lv 4 = +1 Action Target
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 15s → +5 permanent Damage to all Allies*
*Active: +20% Damage to all Allies for 5s*

---

### Legendary

**Crownguard — Support**
```
HP: 720 | Range: 3 | Mana: 100 | CD: 4s | Target: 3 highest Damage Allies
Action: Haste 3s & Shield 40 on Target
Passive: ja | Active: ja

Lv 2 = +150 HP
Lv 3 = +1 Action Target
Lv 4 = +10 Shield Value & +1s Haste Duration
Lv 5 = +150 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_ALLY_CRIT → all Allies +4 Damage for this fight*
*Active: +50% Damage to all Allies for 6s*

---

## Burn-Gruppe — 12 Units

### Common

**Ashborn — Fighter**
```
HP: 290 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 18 Damage + Burn 2
Passive: Unlock Lv 8 | Active: /

Lv 2 = +10 Damage
Lv 3 = +100 HP
Lv 4 = +1 Burn Stack on Action
Lv 5 = +50 HP & +10 Damage
…
Lv 8 = Unlock Passive: Against burning Target → +35% Damage
```

---

**Scorchhide — Tank**
```
HP: 520 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 22 Damage
Passive: Unlock Lv 3 | Active: /

Lv 2 = +100 HP
Lv 3 = Unlock Passive: ON_HIT_RECEIVED → Burn 2 on attacker
Lv 4 = +100 HP
Lv 5 = +1 Burn Stack on Passive
…
Lv 8 = -1s Cooldown
```

---

**Cindershot — Carry**
```
HP: 170 | Range: 3 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Burn 3
Passive: / | Active: /

Lv 2 = +1 Burn Stack
Lv 3 = +70 HP
Lv 4 = +1 Burn Stack
Lv 5 = +70 HP
…
Lv 8 = +1 Range
```

---

**Emberseer — Support**
```
HP: 190 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_current_HP
Action: Heal 20
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP
Lv 3 = Unlock Passive: Burning enemies take +15% more damage
Lv 4 = +5% to Passive damage bonus
Lv 5 = +50 HP
Lv 6 = ON_ACTION → all Allies +1 Burn Stack for this fight
…
Lv 8 = -1s Cooldown
```

---

### Uncommon

**Blazelash — Fighter**
```
HP: 340 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 26 Damage + Burn 2
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: Target has 4+ Burn stacks → Stun 1.5s
Lv 3 = +50 HP
Lv 4 = +14 Damage & +1 Burn Stack
Lv 5 = +50 HP
…
Lv 8 = Passive Threshold → 3 Burn stacks
```

---

**Cinderweave — Carry**
```
HP: 230 | Range: 3 | Mana: / | CD: 5s | Target: 2 highest Threat
Action: Burn 2 on 2 Targets
Passive: Unlock Lv 3 | Active: /

Lv 2 = +1 Action Target
Lv 3 = Unlock Passive: ON_ACTION → if Target already burning → +1 Burn extra
Lv 4 = +70 HP & +1 Burn Stack
Lv 5 = +70 HP
…
Lv 8 = -1s Cooldown
```

---

**Ashwright — Support**
```
HP: 250 | Range: 3 | Mana: 40 | CD: 5s | Target: Lowest HP Ally
Action: Heal 22
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: ON_BURN_DEALT (by any Ally) → Shield 15 on that Ally
               & ON_ANY_ALLY_HEALED → all Allies +1 Burn Stack for this fight
Lv 3 = +50 HP
Lv 4 = +8 Heal & +5 Shield Value
Lv 5 = Unlock Active: Shield 30 on all Allies + Burn 3 on all enemies
…
Lv 8 = +8 Heal
```

---

### Rare

**Scorchguard — Tank**
```
HP: 820 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: 45 Damage + Burn 3
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +1 Burn Stack on Action
Lv 4 = +20 Damage
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_SHIELD_RECEIVED → Burn 4 on nearest enemy*
*Active: Shield self 50 + Burn 4 on all enemies in Range 2*

---

**Emberthorn — Carry**
```
HP: 300 | Range: 3 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Burn 3 + Poison 2
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: If Target has Burn AND Poison → +2 Burn stacks on each Action
Lv 3 = +70 HP
Lv 4 = +1 Burn Stack & +1 Poison Stack
Lv 5 = +70 HP
…
Lv 8 = -1s Cooldown
```

---

### Ultra

**Blazecleave — Fighter**
```
HP: 590 | Range: 1 | Mana: 70 | CD: 4s | Target: Highest_Threat
Action: 82 Damage + Burn 4
Passive: ja | Active: ja

Lv 2 = +25 Damage
Lv 3 = +150 HP
Lv 4 = +1 Burn Stack
Lv 5 = +25 Damage
…
Lv 8 = -1s Cooldown
```
*Passive: ON_KILL (Target was burning) → Burn 5 spreads to 2 nearest enemies*
*Active: Deal Damage to all burning enemies equal to Burn stacks × 20*

---

**Ashstoke — Support**
```
HP: 490 | Range: 3 | Mana: 80 | CD: 5s | Target: Lowest HP Ally
Action: Heal 35 & Haste 2s on Target
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +10 Heal
Lv 4 = Passive interval: 7s
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 8s → all burning enemies +2 Burn stacks & ON_HEAL_ACTION → all Allies +2 Burn Stacks for this fight*
*Active: All enemies +4 Burn stacks*

---

### Legendary

**Ignis — Fighter**
```
HP: 840 | Range: 1 | Mana: 100 | CD: 4s | Target: Highest_Threat
Action: 115 Damage + Burn 6
Passive: ja | Active: ja

Lv 2 = +30 Damage
Lv 3 = +200 HP
Lv 4 = +2 Burn Stacks on Action
Lv 5 = +30 Damage
…
Lv 8 = -1s Cooldown
```
*Passive: Every 12s → Burn 3 on ALL enemies*
*Active: Burn 8 on ALL enemies + Stun 2s on all enemies with 5+ Burn stacks*

---

## Poison-Gruppe — 12 Units

### Common

**Venombite — Fighter**
```
HP: 280 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 16 Damage + Poison 2
Passive: Unlock Lv 8 | Active: /

Lv 2 = +10 Damage
Lv 3 = +100 HP
Lv 4 = +1 Poison Stack on Action
Lv 5 = +50 HP & +10 Damage
…
Lv 8 = Unlock Passive: Against poisoned Target → +35% Damage
```

---

**Blighthide — Tank**
```
HP: 510 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 20 Damage
Passive: Unlock Lv 3 | Active: /

Lv 2 = +100 HP
Lv 3 = Unlock Passive: ON_HIT_RECEIVED → Poison 2 on attacker
Lv 4 = +100 HP
Lv 5 = +1 Poison Stack on Passive
…
Lv 8 = -1s Cooldown
```

---

**Plagueshot — Carry**
```
HP: 165 | Range: 3 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Poison 3
Passive: / | Active: /

Lv 2 = +1 Poison Stack
Lv 3 = +70 HP
Lv 4 = +1 Poison Stack
Lv 5 = +70 HP
…
Lv 8 = +1 Range
```

---

**Rotseer — Support**
```
HP: 185 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_current_HP
Action: Heal 20
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP
Lv 3 = Unlock Passive: Poisoned enemies take +15% more damage
Lv 4 = +5% to Passive damage bonus
Lv 5 = +50 HP
Lv 6 = ON_ACTION → all Allies +1 Poison Amp for this fight
…
Lv 8 = -1s Cooldown
```

---

### Uncommon

**Venomcoil — Fighter**
```
HP: 330 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 24 Damage + Poison 2
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: Target has 4+ Poison stacks → Slow 3s
Lv 3 = +50 HP
Lv 4 = +12 Damage & +1 Poison Stack
Lv 5 = +50 HP
…
Lv 8 = Passive Threshold → 3 Poison stacks
```

---

**Plaguespray — Carry**
```
HP: 220 | Range: 3 | Mana: / | CD: 5s | Target: 2 highest Threat
Action: Poison 2 on 2 Targets
Passive: Unlock Lv 3 | Active: /

Lv 2 = +1 Action Target
Lv 3 = Unlock Passive: ON_ACTION → if Target already poisoned → +1 Poison extra
Lv 4 = +70 HP & +1 Poison Stack
Lv 5 = +70 HP
…
Lv 8 = -1s Cooldown
```

---

**Blightwright — Support**
```
HP: 240 | Range: 3 | Mana: 40 | CD: 5s | Target: Lowest HP Ally
Action: Heal 22
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: ON_ANY_ALLY_HEALED → all Allies +1 Poison Amp for this fight
               & ON_POISON_DEALT (by any Ally) → Shield 15 on that Ally
Lv 3 = +50 HP
Lv 4 = +8 Heal & +5 Shield Value
Lv 5 = Unlock Active: Poison 3 on all enemies + Heal all Allies 20
…
Lv 8 = +8 Heal
```

---

### Rare

**Venomcleave — Fighter**
```
HP: 450 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: 42 Damage + Poison 3
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +1 Poison Stack on Action
Lv 4 = +20 Damage
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Target has 5+ Poison stacks → +50% Damage*
*Active: Slow all enemies 3s*

---

**Toxicsnare — Carry**
```
HP: 295 | Range: 3 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: Poison 3 + Slow 2s
Passive: ja | Active: ja

Lv 2 = +1 Poison Stack
Lv 3 = +70 HP
Lv 4 = +1 Poison Stack & +0.5s Slow
Lv 5 = +70 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Slowed targets receive +2 Poison stacks on each Action*
*Active: Slow all enemies 3s + Poison 3 on all enemies*

---

### Ultra

**Plaguereaper — Fighter**
```
HP: 570 | Range: 1 | Mana: 70 | CD: 4s | Target: Highest_Threat
Action: 80 Damage + Poison 4
Passive: ja | Active: ja

Lv 2 = +25 Damage
Lv 3 = +150 HP
Lv 4 = +1 Poison Stack
Lv 5 = +25 Damage
…
Lv 8 = -1s Cooldown
```
*Passive: ON_KILL (Target was poisoned) → Poison 5 spreads to 2 nearest enemies*
*Active: Double all Poison stacks on all enemies*

---

**Rotstoke — Support**
```
HP: 480 | Range: 3 | Mana: 80 | CD: 5s | Target: Lowest HP Ally
Action: Heal 35 & Haste 2s on Target
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +10 Heal
Lv 4 = Passive interval: 7s
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 8s → all poisoned enemies +2 Poison stacks & ON_HEAL_ACTION → all Allies +2 Poison Amp for this fight*
*Active: All enemies +4 Poison stacks*

---

### Legendary

**Pestilence — Fighter**
```
HP: 830 | Range: 1 | Mana: 100 | CD: 4s | Target: Highest_Threat
Action: 110 Damage + Poison 5
Passive: ja | Active: ja

Lv 2 = +30 Damage
Lv 3 = +200 HP
Lv 4 = +2 Poison Stacks on Action
Lv 5 = +30 Damage
…
Lv 8 = -1s Cooldown
```
*Passive: Every 10s → Poison 3 on ALL enemies*
*Active: All enemies with 5+ Poison stacks → deal stacks × 25 as Damage + consume all stacks*

---

## Shield-Gruppe — 12 Units

### Common

**Ironveil — Tank**
```
HP: 570 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Shield 40 on self
Passive: Unlock Lv 3 | Active: /

Lv 2 = +100 HP & +10 Shield Value
Lv 3 = Unlock Passive: ON_HIT_RECEIVED → Burn 2 on attacker
Lv 4 = +100 HP
Lv 5 = +1 Burn Stack on Passive
…
Lv 8 = -1s Cooldown
```

---

**Crashguard — Tank**
```
HP: 550 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Shield 35 on self
Passive: Unlock Lv 4 | Active: /

Lv 2 = +100 HP & +10 Shield Value
Lv 3 = +100 HP
Lv 4 = Unlock Passive: ON_SHIELD_BREAK (own) → Stun attacker 1.5s
Lv 5 = +50 HP
…
Lv 8 = +0.5s Stun Duration
```

---

**Wardblade — Fighter**
```
HP: 320 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 20 Damage + Shield 30 on self
Passive: Unlock Lv 3 | Active: /

Lv 2 = +15 Damage & +10 Shield Value
Lv 3 = Unlock Passive: ON_SHIELD_BREAK (own) → +20 permanent Damage
Lv 4 = +50 HP & +10 Damage
Lv 5 = +50 HP
…
Lv 8 = +10 to Passive Damage gain
```

---

**Quickveil — Support**
```
HP: 185 | Range: 3 | Mana: / | CD: 5s | Target: Lowest HP Ally
Action: Shield 30 on Target
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP & +10 Shield Value
Lv 3 = Unlock Passive: ON_SHIELD_GIVEN → Haste 1s on Target
Lv 4 = +15 Shield Value
Lv 5 = +50 HP
…
Lv 8 = +0.5s Haste Duration on Passive
```

---

### Uncommon

**Cragguard — Tank**
```
HP: 720 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Shield 50 on self
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: ON_HIT_RECEIVED → Shield 20 on self
Lv 3 = +150 HP
Lv 4 = +15 Shield Value on Passive
Lv 5 = +150 HP
…
Lv 8 = -1s Cooldown
```

---

**Shieldweave — Carry**
```
HP: 250 | Range: 3 | Mana: 40 | CD: 5s | Target: 2 lowest HP Allies
Action: Shield 25 on 2 Targets
Passive: Unlock Lv 3 | Active: Unlock Lv 5

Lv 2 = +1 Action Target & +10 Shield Value
Lv 3 = Unlock Passive: While self Shielded → +20% Damage
Lv 4 = +15 Shield Value
Lv 5 = Unlock Active: Deal Damage equal to own current Shield to Highest_Threat + consume Shield
…
Lv 8 = -1s Cooldown
```

---

**Overmend — Support**
```
HP: 250 | Range: 3 | Mana: 40 | CD: 5s | Target: Lowest HP Ally
Action: Heal 25
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: When healing Ally at full HP → give Shield 25 instead
Lv 3 = +50 HP
Lv 4 = +10 Heal & +10 Shield overflow Value
Lv 5 = Unlock Active: Heal all Allies 20 + Shield 30 on all Allies
…
Lv 8 = +10 Heal
```

---

### Rare

**Ironlock — Tank**
```
HP: 880 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: Shield 60 on self + Slow 2s on Target
Passive: ja | Active: ja

Lv 2 = +150 HP & +15 Shield Value
Lv 3 = +0.5s Slow Duration
Lv 4 = +20 Shield Value
Lv 5 = +150 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_HIT_RECEIVED while Shielded → +2 permanent Damage*
*Active: Consume own Shield → deal consumed amount × 1.5 as Damage to all enemies in Range 2*

---

**Guardmark — Carry**
```
HP: 310 | Range: 3 | Mana: 50 | CD: 5s | Target: Highest_Threat
Action: 40 Damage + Shield 30 on self
Passive: Unlock Lv 2 | Active: Unlock Lv 4

Lv 2 = Unlock Passive: ON_SHIELD_RECEIVED (any Ally) → +6 Damage to that Ally for this fight
Lv 3 = +16 Damage & +10 Shield Value
Lv 4 = Unlock Active: Shield all Allies 30 + 40 Damage to all enemies
…
Lv 8 = -1s Cooldown
```

---

### Ultra

**Aegisborn — Tank**
```
HP: 1080 | Range: 1 | Mana: 80 | CD: 5s | Target: Highest_Threat
Action: Shield 80 on self + Shield 40 on 2 nearest Allies
Passive: ja | Active: ja

Lv 2 = +200 HP & +20 Shield Value
Lv 3 = +1 Ally Target on Action
Lv 4 = +25 Shield Value
Lv 5 = +200 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 8s → Shield 50 on all Allies*
*Active: Shield all Allies 80 + Stun all enemies 1.5s*

---

**Veilcrown — Support**
```
HP: 500 | Range: 3 | Mana: 80 | CD: 5s | Target: Lowest HP Ally
Action: Shield 50 & Haste 2s on Target
Passive: ja | Active: ja

Lv 2 = +100 HP & +15 Shield Value
Lv 3 = +1 Action Target
Lv 4 = +1s Haste Duration
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_ANY_ALLY_HEALED → Shield 20 on that Ally*
*Active: +30% Shield Value to all Allies for 5s*

---

### Legendary

**Bastion — Tank**
```
HP: 1400 | Range: 1 | Mana: 100 | CD: 4s | Target: Highest_Threat
Action: Shield 100 on self + Shield 60 on all Allies
Passive: ja | Active: ja

Lv 2 = +250 HP & +20 Shield Value
Lv 3 = +20 Shield Value
Lv 4 = Passive interval: 7s
Lv 5 = +250 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 8s → Shield all Allies equal to 50% of own current Shield*
*Active: Give all Allies Shield equal to own current Shield + Stun all enemies 2s*

---

## Heal-Gruppe — 12 Units

### Common

**Mendstrike — Support**
```
HP: 200 | Range: 3 | Mana: / | CD: 4s | Target: Lowest HP Ally
Action: Heal 25
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP & +5 Heal
Lv 3 = Unlock Passive: ON_ACTION → +8 Damage to healed Target for this fight
Lv 4 = +5 to Passive Damage gain
Lv 5 = +50 HP
…
Lv 8 = -1s Cooldown
```

---

**Swiftmend — Support**
```
HP: 190 | Range: 3 | Mana: / | CD: 4s | Target: Lowest HP Ally
Action: Heal 22
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP & +5 Heal
Lv 3 = Unlock Passive: ON_ACTION → Haste 1.5s on healed Target
Lv 4 = +0.5s Haste Duration on Passive
Lv 5 = +50 HP
…
Lv 8 = -1s Cooldown
```

---

**Lifewall — Tank**
```
HP: 600 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Damage = own max HP × 4%
Passive: Unlock Lv 5 | Active: /

Lv 2 = +100 HP
Lv 3 = +100 HP
Lv 4 = +100 HP
Lv 5 = Unlock Passive: ON_HEALED → +50 max HP permanently
…
Lv 8 = -1s Cooldown
```

---

**Lifeblade — Fighter**
```
HP: 320 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 22 Damage
Passive: Unlock Lv 3 | Active: /

Lv 2 = +15 Damage
Lv 3 = Unlock Passive: ON_HEALED → +10 Damage for this fight
Lv 4 = +50 HP & +8 Damage
Lv 5 = +8 to Passive Damage gain
…
Lv 8 = -1s Cooldown
```

---

### Uncommon

**Growthward — Support**
```
HP: 240 | Range: 3 | Mana: 40 | CD: 5s | Target: Lowest HP Ally
Action: Heal 28
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: ON_ACTION → +60 max HP to healed Target permanently
Lv 3 = +50 HP & +8 Heal
Lv 4 = +20 to Passive max HP gain
Lv 5 = Unlock Active: Heal all Allies 30 + +100 max HP to all Allies permanently
…
Lv 8 = +20 to Passive max HP gain
```

---

**Lifeweave — Support**
```
HP: 230 | Range: 3 | Mana: / | CD: 4s | Target: 2 lowest HP Allies
Action: Heal 20 on 2 Targets
Passive: Unlock Lv 3 | Active: /

Lv 2 = +1 Action Target & +5 Heal
Lv 3 = Unlock Passive: ON_ANY_ALLY_HEALED → +6 Damage to all Allies for this fight
Lv 4 = +50 HP
Lv 5 = +4 to Passive Damage gain
…
Lv 8 = -1s Cooldown
```

---

**Vitalfist — Fighter**
```
HP: 420 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Damage = own max HP × 5%
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: ON_HEALED → +8 permanent Damage & +30 max HP permanently
Lv 3 = +80 HP
Lv 4 = +8 to Passive Damage gain
Lv 5 = +80 HP
…
Lv 8 = +5 to Passive max HP gain
```

---

### Rare

**Vitalsage — Support**
```
HP: 340 | Range: 3 | Mana: 70 | CD: 4s | Target: Lowest HP Ally
Action: Heal 45
Passive: ja | Active: ja

Lv 2 = +80 HP & +10 Heal
Lv 3 = +20 to Passive max HP gain
Lv 4 = +10 Heal
Lv 5 = +80 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_ACTION → +80 max HP permanently to healed Target*
*Active: Heal all Allies 50 + +200 max HP to all Allies*

---

**Bloomcleave — Fighter**
```
HP: 500 | Range: 1 | Mana: 70 | CD: 5s | Target: Highest_Threat
Action: Damage = own max HP × 6%
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = Passive HP gain: +30
Lv 4 = +100 HP
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_HEALED → +25 max HP permanently*
*Active: Deal Damage to all enemies = own max HP × 12%*

---

### Ultra

**Lifecrown — Support**
```
HP: 540 | Range: 3 | Mana: 80 | CD: 4s | Target: 2 lowest HP Allies
Action: Heal 60 on Target
Passive: ja | Active: ja

Lv 2 = +100 HP & +15 Heal
Lv 3 = +1 Action Target
Lv 4 = Passive interval: 9s
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 10s → +100 max HP to all Allies permanently*
*Active: Heal all Allies 60 + +300 max HP to all Allies*

---

**Vitalborn — Fighter**
```
HP: 680 | Range: 1 | Mana: 80 | CD: 4s | Target: Highest_Threat
Action: Damage = own max HP × 8%
Passive: ja | Active: ja

Lv 2 = +150 HP
Lv 3 = +1% to Action Damage scaling
Lv 4 = +150 HP
Lv 5 = Passive HP gain: +40
…
Lv 8 = -1s Cooldown
```
*Passive: ON_HEALED → +30 max HP permanently + Haste 2s*
*Active: Deal Damage to all enemies = own max HP × 20%*

---

### Legendary

**Lifebringer — Support**
```
HP: 750 | Range: 3 | Mana: 100 | CD: 4s | Target: 3 lowest HP Allies
Action: Heal 80 on Target
Passive: ja | Active: ja

Lv 2 = +150 HP & +20 Heal
Lv 3 = +1 Action Target
Lv 4 = Passive interval: 7s
Lv 5 = +150 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 8s → Heal all Allies 40 + +50 max HP permanently to all Allies*
*Active: +500 max HP to all Allies + Heal all Allies 100*

---

## Haste-Gruppe — 12 Units

### Common

**Swiftfang — Fighter**
```
HP: 270 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 18 Damage
Passive: Unlock Lv 3 | Active: /

Lv 2 = +10 Damage
Lv 3 = Unlock Passive: ON_ACTION → +1 permanent Damage
Lv 4 = +50 HP & +8 Damage
Lv 5 = +50 HP
…
Lv 8 = -1s Cooldown
```

---

**Blurdash — Carry**
```
HP: 175 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 22 Damage + Haste self 1s
Passive: Unlock Lv 4 | Active: /

Lv 2 = +10 Damage
Lv 3 = +60 HP
Lv 4 = Unlock Passive: While Hasted → +15% Crit Chance
Lv 5 = +0.5s Haste Duration on Action
…
Lv 8 = +10% to Passive Crit Chance
```

---

**Windcry — Support**
```
HP: 185 | Range: 3 | Mana: / | CD: 5s | Target: 2 random Allies
Action: Haste 2s on 2 Targets
Passive: Unlock Lv 3 | Active: /

Lv 2 = +50 HP & +1 Action Target
Lv 3 = Unlock Passive: ON_ALLY_HASTED → +6 Damage to that Ally for this fight
Lv 4 = +1s Haste Duration on Action
Lv 5 = +50 HP
…
Lv 8 = +4 to Passive Damage gain
```

---

**Tempoward — Support**
```
HP: 180 | Range: 3 | Mana: / | CD: 5s | Target: Highest Damage Ally
Action: Haste 1s & CDR 0.5s on Target
Passive: Unlock Lv 4 | Active: /

Lv 2 = +50 HP
Lv 3 = +0.5s CDR on Action
Lv 4 = Unlock Passive: ON_ACTION → CDR 0.5s to all Allies
Lv 5 = +50 HP
…
Lv 8 = -1s Cooldown
```

---

### Uncommon

**Dashfury — Fighter**
```
HP: 310 | Range: 1 | Mana: 50 | CD: 3s | Target: Highest_Threat
Action: 24 Damage
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: ON_ACTION → +2 permanent Damage
Lv 3 = +60 HP
Lv 4 = +12 Damage
Lv 5 = Unlock Active: Next 4 Actions deal double Damage
…
Lv 8 = +1 to Passive Damage gain
```

---

**Swiftmark — Carry**
```
HP: 230 | Range: 3 | Mana: 40 | CD: 4s | Target: Highest_Threat
Action: 32 Damage + Haste self 1.5s
Passive: Unlock Lv 2 | Active: Unlock Lv 4

Lv 2 = Unlock Passive: While Hasted → guaranteed Crit
Lv 3 = +12 Damage
Lv 4 = Unlock Active: Haste self 5s
Lv 5 = +0.5s Haste Duration on Action
…
Lv 8 = -1s Cooldown
```

---

**Windchain — Support**
```
HP: 220 | Range: 3 | Mana: / | CD: 4s | Target: 2 highest Damage Allies
Action: Haste 2.5s on 2 Targets
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: ON_ALLY_HASTED → CDR 0.5s to hasted Ally
Lv 3 = +50 HP
Lv 4 = +0.5s Haste Duration
Lv 5 = +1 Action Target
…
Lv 8 = -1s Cooldown
```

---

### Rare

**Tempoblade — Fighter**
```
HP: 420 | Range: 1 | Mana: 60 | CD: 3s | Target: Highest_Threat
Action: 35 Damage
Passive: ja | Active: ja

Lv 2 = +80 HP
Lv 3 = +15 Damage
Lv 4 = +80 HP
Lv 5 = Passive scaling: +3 per Haste event (was +2)
…
Lv 8 = -1s Cooldown
```
*Passive: For each Haste event applied this fight → +2 Damage for this fight*
*Active: Haste self 4s + CDR 1.5s*

---

**Blurshot — Carry**
```
HP: 295 | Range: 3 | Mana: 50 | CD: 2.5s | Target: Highest_Threat
Action: 28 Damage
Passive: Unlock Lv 2 | Active: Unlock Lv 4

Lv 2 = Unlock Passive: ON_ACTION while Hasted → deal extra Damage equal to Action Damage
Lv 3 = +14 Damage
Lv 4 = Unlock Active: Haste self 4s
Lv 5 = +60 HP
…
Lv 8 = -0.5s Cooldown
```

---

### Ultra

**Swiftborn — Fighter**
```
HP: 560 | Range: 1 | Mana: 70 | CD: 2.5s | Target: Highest_Threat
Action: 72 Damage
Passive: ja | Active: ja

Lv 2 = +25 Damage
Lv 3 = +120 HP
Lv 4 = +25 Damage
Lv 5 = +120 HP
…
Lv 8 = -0.5s Cooldown
```
*Passive: ON_ACTION → +2 permanent Damage & if Hasted → additionally CDR 0.5s permanently*
*Active: Haste self 5s + CDR 2s*

---

**Tempocrown — Support**
```
HP: 510 | Range: 3 | Mana: 80 | CD: 5s | Target: All Allies
Action: Haste 4s on all Allies
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +1s Haste Duration
Lv 4 = +100 HP
Lv 5 = Passive trigger: +6 (was +5)
…
Lv 8 = -1s Cooldown
```
*Passive: ON_ALLY_HASTED → +5 Damage to all Allies for this fight*
*Active: CDR 2s to all Allies + Haste 4s to all Allies*

---

### Legendary

**Tempest — Fighter**
```
HP: 780 | Range: 1 | Mana: 100 | CD: 2s | Target: Highest_Threat
Action: 100 Damage
Passive: ja | Active: ja

Lv 2 = +30 Damage
Lv 3 = +150 HP
Lv 4 = +30 Damage
Lv 5 = +150 HP
…
Lv 8 = Passive scaling: +15 per 5 actions (was +10)
```
*Passive: Every 5 Actions taken → +10 permanent Damage & CDR 0.5s permanently*
*Active: Haste self 8s + deal Damage equal to total Actions taken this fight × 8*

---

## Slow-Gruppe — 8 Units

### Common

**Siltclaw — Fighter**
```
HP: 300 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 20 Damage + Slow 2s
Passive: Unlock Lv 5 | Active: /

Lv 2 = +10 Damage
Lv 3 = +80 HP
Lv 4 = +0.5s Slow Duration
Lv 5 = Unlock Passive: Against Slowed Target → +40% Damage
…
Lv 8 = +10% to Passive Damage bonus
```

---

**Cindermire — Carry**
```
HP: 165 | Range: 3 | Mana: / | CD: 5s | Target: 2 highest Threat
Action: Slow 3s on 2 Targets
Passive: Unlock Lv 3 | Active: /

Lv 2 = +1 Action Target
Lv 3 = Unlock Passive: ON_SLOW_APPLIED → +2 Burn stacks on Target
Lv 4 = +60 HP & +0.5s Slow Duration
Lv 5 = +60 HP
…
Lv 8 = +1 Burn Stack on Passive
```

---

### Uncommon

**Bogvenom — Carry**
```
HP: 220 | Range: 3 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Slow 3s + Poison 2 on Target
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: Slowed Target receives +1 Poison stack on each hit from any Ally
Lv 3 = +70 HP & +1 Poison Stack
Lv 4 = +0.5s Slow Duration
Lv 5 = +70 HP
…
Lv 8 = +1 Poison Stack on Action
```

---

**Murkwarden — Support**
```
HP: 210 | Range: 3 | Mana: 40 | CD: 5s | Target: Lowest HP Ally
Action: Heal 20
Passive: Unlock Lv 2 | Active: Unlock Lv 5

Lv 2 = Unlock Passive: Slowed enemies take +20% more damage from all sources
Lv 3 = +50 HP & +5 Heal
Lv 4 = +5% to Passive damage bonus
Lv 5 = Unlock Active: Slow all enemies 3s
…
Lv 8 = -1s Cooldown
```

---

### Rare

**Scorchmire — Fighter**
```
HP: 430 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: 42 Damage + Slow 2s + Burn 3
Passive: ja | Active: ja

Lv 2 = +80 HP
Lv 3 = +1 Burn Stack on Action
Lv 4 = +20 Damage
Lv 5 = +80 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Against Slowed Target → +60% Damage*
*Active: Slow all enemies 3s + Burn 3 on all enemies*

---

**Plaguebog — Carry**
```
HP: 280 | Range: 3 | Mana: / | CD: 5s | Target: 3 highest Threat
Action: Slow 3s + Poison 3 on 3 Targets
Passive: Unlock Lv 2 | Active: /

Lv 2 = Unlock Passive: Slowed targets receive +2 Poison stacks per Action from any Ally
Lv 3 = +70 HP & +1 Poison Stack
Lv 4 = +1 Action Target
Lv 5 = +70 HP
…
Lv 8 = -1s Cooldown
```

---

### Ultra

**Grimfang — Carry**
```
HP: 450 | Range: 2 | Mana: 80 | CD: 5s | Target: 3 highest Threat
Action: 60 Damage + Slow 3s on 3 Targets
Passive: ja | Active: ja

Lv 2 = +100 HP
Lv 3 = +1 Action Target
Lv 4 = +20 Damage
Lv 5 = +100 HP
…
Lv 8 = -1s Cooldown
```
*Passive: Every 8s → Slow all enemies 2s*
*Active: Slow all enemies 5s + all Slowed enemies take double damage for 3s*

---

### Legendary

**Mirewraith — Fighter**
```
HP: 800 | Range: 2 | Mana: 100 | CD: 5s | Target: Highest_Threat
Action: 100 Damage + Slow 4s on all enemies in Range
Passive: ja | Active: ja

Lv 2 = +30 Damage
Lv 3 = +150 HP
Lv 4 = +2 Burn & +2 Poison Stacks on Passive
Lv 5 = +150 HP
…
Lv 8 = -1s Cooldown
```
*Passive: ON_ACTION against Slowed Target → +2 Burn stacks & +2 Poison stacks on Target*
*Active: Slow all enemies 6s + Burn 5 + Poison 4 on all enemies*

---

## Stun-Gruppe — 6 Units

### Common

**Shockwall — Tank**
```
HP: 520 | Range: 1 | Mana: / | CD: 5s | Target: Self
Action: Shield 35 on Self
Passive: ja | Active: nein

Lv 2 = +100 HP & +10 Shield
Lv 3 = +100 HP
Lv 4 = +10 Shield
Lv 5 = +100 HP
…
Lv 8 = Stun-Threshold 4× → 3×
```
*Passive: ON_HIT_RECEIVED 4× → Stun attacker 1.5s*

---

**Stunstrike — Fighter**
```
HP: 320 | Range: 1 | Mana: / | CD: 4s | Target: nearest Enemy
Action: 65 Damage + Stun 1.5s on Target
Passive: nein | Active: nein

Lv 2 = +70 HP
Lv 3 = +15 Damage
Lv 4 = +70 HP
Lv 5 = +15 Damage
…
Lv 8 = Stun 1.5s → 2s
```

---

### Uncommon

**Punisher — Carry**
```
HP: 240 | Range: 2 | Mana: / | CD: 4s | Target: 2 highest Threat
Action: 55 Damage + Stun 1.5s on 2 Targets
Passive: ja | Active: nein

Lv 2 = +60 HP
Lv 3 = +15 Damage
Lv 4 = +60 HP
Lv 5 = Damage-Bonus +65% → +75%
…
Lv 8 = Stun 1.5s → 2s
```
*Passive: Against Stunned enemies → +65% Damage*

---

### Rare

**Shockburn — Fighter**
```
HP: 430 | Range: 1 | Mana: 60 | CD: 4s | Target: highest Threat
Action: 85 Damage + Stun 2s on Target
Passive: ja | Active: ja

Lv 2 = +80 HP
Lv 3 = +20 Damage
Lv 4 = +80 HP
Lv 5 = +20 Damage
…
Lv 8 = ON_STUN_APPLIED → Burn 5 → 7
```
*Passive: ON_STUN_APPLIED → Burn 5 on Target*
*Active: Stun all enemies 2s*

---

### Ultra

**Stunweaver — Support**
```
HP: 500 | Range: 2 | Mana: 70 | CD: 5s | Target: 2 lowest HP allies
Action: Heal 45 on 2 lowest HP allies
Passive: ja | Active: ja

Lv 2 = +100 HP & +10 Heal
Lv 3 = +100 HP
Lv 4 = +10 Heal
Lv 5 = +1 Heal Target
Lv 6 = +100 HP
Lv 7 = +100 HP
Lv 8 = Haste 1.5s → 2s
```
*Passive: ON_ANY_ENEMY_STUNNED → all allies Haste 1.5s*
*Active: Stun all enemies 2s*

---

### Legendary

**Paralox — Carry**
```
HP: 780 | Range: 2 | Mana: 80 | CD: 3.5s | Target: 3 highest Threat
Action: 95 Damage + Stun 2.5s on 3 Targets
Passive: ja | Active: ja

Lv 2 = +150 HP
Lv 3 = +1 Action Target
Lv 4 = +25 Damage
Lv 5 = +150 HP
Lv 6 = +25 Damage
Lv 7 = +150 HP
Lv 8 = Stun 2.5s → 3s
```
*Passive: Against Stunned enemies → apply +3 Poison stacks*
*Active: Stun all enemies 3s + Burn 6 + Poison 4 on all*
