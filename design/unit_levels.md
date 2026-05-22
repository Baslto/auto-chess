# Unit Level-Up

**Abhängigkeiten:** [units.md](units.md) · [abilities.md](abilities.md) · [keywords.md](keywords.md)  
**Referenziert von:** [units.md](units.md)

---

## Was es ist

Jede Unit hat ein eigenes Level das sie durch eingesetzte Kämpfe steigert. Auf bestimmten Levels erhält sie Belohnungen — Stats, neue Keywords oder Abilities. Das System ist vollständig datengetrieben und pro Unit konfigurierbar.

---

## XP & Leveln

- Units erhalten nur XP wenn sie **auf dem Board eingesetzt** waren
- **XP pro Runde:** 2 XP (flat, unabhängig von Win/Loss)
- **XP pro Duplikat-Kauf:** 2 XP
- **Kein Level-Cap**

### XP-Kurve (Threshold-basiert)

| Levels | XP pro Level | Kumulativ bis Ende der Stufe |
|---|---|---|
| 1–5 | 6 XP | 30 XP |
| 6–10 | 15 XP | 105 XP |
| 11–15 | 30 XP | 255 XP |
| 16+ | 60 XP | unbegrenzt |

**Orientierung:** Bei 2 XP/Runde erreicht eine durchgehend platzierte Unit Level 5 nach ~15 Runden — bewusst langsamer als zuvor, sodass Levelups einen Run lang dosiert kommen.

---

## Level-Rewards

Jede Unit definiert ihren eigenen Reward-Pfad. Auf einem bestimmten Level erhält die Unit eine oder mehrere Belohnungen gleichzeitig.

### Reward-Typen

| Typ | Beschreibung | Beispiel |
|---|---|---|
| `STAT_BONUS` | Flat-Bonus auf HP, Damage oder Cooldown | +30 HP auf Level 3 |
| `STAT_BONUS_PCT` | Prozentualer Bonus auf einen Stat | +10% Damage auf Level 6 |
| `KEYWORD_ADD` | Neues Keyword wird hinzugefügt (max 2 total) | Burn hinzufügen auf Level 7 |
| `KEYWORD_UPGRADE` | Wert eines bestehenden Keywords erhöhen | Heal-Wert +10 auf Level 5 |
| `ABILITY_UNLOCK` | Neue Passive oder Active Ability freischalten | Passive auf Level 5 |
| `ABILITY_UPGRADE` | Value einer bestehenden Ability erhöhen | Active-Wert +20 auf Level 10 |

*Neue Reward-Typen können hinzugefügt werden ohne bestehende Units zu verändern.*

### Datenstruktur

```
LevelReward:
  type:          LevelRewardType
  stat:          String          # "hp" / "damage" / "action_cooldown_ticks"
  value:         int             # Flat-Wert oder Prozent
  keyword:       Keyword         # für KEYWORD_ADD / KEYWORD_UPGRADE
  ability:       AbilityData     # für ABILITY_UNLOCK
```

### Beispiel-Pfad einer Unit

```
level_rewards = {
    3:  [STAT_BONUS(hp, +30)],
    5:  [ABILITY_UNLOCK(passive: "Wenn angegriffen: +5 Damage für 100 Ticks")],
    7:  [KEYWORD_ADD(BURN)],
    10: [ABILITY_UNLOCK(active: "3× Burn auf alle Feinde in Reichweite 2", mana: 80)],
    12: [STAT_BONUS_PCT(damage, +15%)],
    15: [KEYWORD_UPGRADE(BURN, +5 Wert), STAT_BONUS(hp, +50)],
}
```

---

## Leitlinien für Unit-Reward-Pfade

| Rarity | Erste Belohnung | Typische Rewards |
|---|---|---|
| Common | Level 5 | Stat-Boni, evtl. 1 Ability |
| Uncommon | Level 4 | Stats + Passive |
| Rare | Level 3 | Stats + Passive, Active bei ~Level 8 |
| Ultra | Level 3 | Frühe Ability-Unlocks, starke Stats |
| Legendary | Level 2 | Früh und häufig, immer beide Abilities |

---

## Persistenz

Unit-Level und XP werden pro Run gespeichert — nicht dauerhaft. Jeder neue Run startet alle Units bei Level 1.

### Eindeutigkeit + Pro-Instanz-XP

Das Roster ist eindeutig: jeder `unit_id` existiert höchstens einmal im Besitz des Spielers. Trotzdem ist die XP-Spur pro **Instanz** geführt, damit Verkauf+Wiederkauf die Unit auf Level 1 zurücksetzt.

- Beim Kauf erhält die Unit eine `instance_id: int` (autoincrement im Run, beginnt bei 0)
- `UnitXpManager` keyed `instance_xp` / `instance_levels` nach `instance_id`
- Zusätzlich: `_owned_units: Dictionary` (`unit_id` → aktuelle `instance_id`) — ermöglicht den `has_unit`/`get_instance_for_unit`-Lookup für Shop und Drag-Drop
- Verkauf einer Unit ruft `unregister_unit(iid)` — entfernt sowohl die XP-Spur als auch den `_owned_units`-Eintrag
- Wiederkauf der gleichen `unit_id` erzeugt eine neue `instance_id`, fängt bei Level 1 / 0 XP an
- Duplikat-Käufe einer bereits besessenen Unit werden vom Shop in `+XP_PER_DUPLICATE_BUY` für die existierende Instanz konvertiert (→ [shop.md](shop.md))
- `instance_id` wird im `GhostSnapshot` mitgeführt, damit Replays die richtige Level-Stufe rekonstruieren können

---

## Nicht in Scope

- Permanente Unit-Progression über Runs hinweg
- Shared XP (alle Units leveln gleichzeitig)
- Level-abhängige Kosten im Shop

---

## Implementierungsanweisungen

**Schicht 1:** `scripts/data/unit_level_data.gd`, `scripts/battle/unit_level_handler.gd`  
**Schicht 2:** `autoloads/unit_xp_manager.gd`

**`unit_level_data.gd`** (Schicht 1, Resource):
```gdscript
class_name LevelReward
extends Resource

@export var type:    int        # LevelRewardType enum
@export var stat:    String
@export var value:   int
@export var keyword: int        # Keyword enum
@export var ability: Resource   # AbilityData
```

**`unit_xp_manager.gd`** (Schicht 2):
- `instance_xp: Dictionary` — instance_id (int) → current_xp
- `instance_levels: Dictionary` — instance_id (int) → current_level
- `next_instance_id: int` — autoincrement, vergibt neue IDs beim Unit-Kauf
- `register_unit(unit_id: String) -> int` — vergibt neue instance_id, init xp=0/level=1, gibt instance_id zurück
- `add_xp(instance_id: int, amount: int) -> Array[int]` — gibt neue Levels zurück
- `get_level(instance_id: int) -> int`
- Signal: `unit_leveled_up(instance_id: int, unit_id: String, new_level: int, rewards: Array[LevelReward])`
- Wird nach jeder Runde aufgerufen für alle eingesetzten Instanzen

**`unit_level_handler.gd`** (Schicht 1):
- `apply_reward(reward: LevelReward, champion: SimChampion) -> void`
- Wendet Level-Rewards auf ein SimChampion-Objekt an
- Kein Autoload-Zugriff — reine Schicht-1-Logik

**XP-Konstanten:**
```gdscript
const XP_PER_ROUND := 2
const XP_PER_DUPLICATE_BUY := 2        # Duplikat-Kauf im Shop → +XP statt 2. Slot
const XP_THRESHOLDS: Array[int] = [6, 6, 6, 6, 6,        # Level 1-5
                                    15, 15, 15, 15, 15,   # Level 6-10
                                    30, 30, 30, 30, 30]   # Level 11-15
# Level 16+: 60 XP pro Level
```

**`UnitXpManager`-Roster-API:**
- `has_unit(unit_id: String) -> bool`
- `get_instance_for_unit(unit_id: String) -> int` — `-1` wenn nicht besessen
- `register_unit(unit_id, unit_data)` setzt zusätzlich `_owned_units[unit_id] = iid`
- `unregister_unit(iid)` räumt `_owned_units` mit auf — defensiv: nur wenn die übergebene `iid` der aktuelle Owner ist (schützt gegen stale Calls nach Sell+Buy)

**Tests:** `scripts/tests/test_unit_levels.gd`
- XP-Kurve korrekt (Level 5 bei 30 XP, Level 10 bei 105 XP)
- Rewards werden korrekt appliziert
- Kein Level-Up ohne ausreichend XP
