# Keywords

**Abhängigkeiten:** [combat.md](combat.md)  
**Referenziert von:** [abilities.md](abilities.md) · [units.md](units.md)

---

## Was es ist

Keywords sind die Bestandteile der Cooldown-Aktion einer Unit. Jede Unit hat 1–2 Keywords. Bei 2 Keywords werden **beide gleichzeitig** bei jeder Aktion angewendet.

Keywords ersetzen den klassischen Auto-Attack — es gibt keine Aktion ohne Keyword, jede Unit handelt ausschließlich über ihre Keywords.

---

## Kategorien

| Kategorie | Keywords | Ziel |
|---|---|---|
| Offensiv | Damage, Burn, Poison, Stun, Slow | Feind mit höchstem/niedrigstem Threat |
| Supportiv | Healing, Haste, Shield | Verbündeter mit niedrigstem HP-Anteil (`hp / max_hp`) — pro Unit über `ally_target_mode` überschreibbar |

Bei einer Kombination aus offensivem + supportivem Keyword (z.B. Damage + Healing) wählt die Unit **gleichzeitig** ein Feind-Ziel und ein Verbündeten-Ziel.

---

## Damage

Reiner Schaden. Kein Effekt, kein DoT.

- Schadenswert liegt in `keyword_values[DAMAGE]` der Unit (definiert in [units.md](units.md))
- Trifft Shield vor HP (normal)
- Kein Decay, kein Stack

---

## Burn

Schaden über Zeit. Baut Stacks auf, die mit der Zeit abklingen.

- **Schaden:** 1 Stack = 1 Damage pro Tick-Interval (gegen HP)
- **Tick-Interval:** alle 30 Ticks
- **Stacks:** unbegrenzt
- **Decay:** −5% der aktuellen Stacks pro Burn-Tick (nach dem Schaden, alle 30 Ticks)
- Stacks werden auf ganze Zahlen abgerundet. Bei < 1 Stack: Stack auf 0 gesetzt.

**Shield-Verhalten:** Burn ignoriert Shield NICHT, macht aber doppelten Schaden gegen Shield. Pro Tick wird `stacks × 2` als verfügbare Burn-Power gegen Shield berechnet:

1. Shield absorbiert bis zu `stacks × 2` Schaden
2. Verbleibender Überschuss = `(stacks × 2) − shield_vor_tick`
3. Wenn Überschuss > 0: HP-Schaden = `floor(Überschuss / 2)`

**Beispiele (5 Stacks Burn):**
- Shield 6 → Shield-Schaden 6, Überschuss 4 → HP-Schaden 2
- Shield 5 → Shield-Schaden 5, Überschuss 5 → HP-Schaden 2 (5/2 abgerundet)
- Shield 0 → Überschuss 10 → HP-Schaden 5
- Shield 12 → Shield-Schaden 10, kein Überschuss → HP-Schaden 0

**Beispiel ohne Shield:** 20 Stacks → 20 HP-Damage → danach −5% → 19 Stacks

**Interaction Healing:** Healing reduziert Burn-Stacks um 10% des Heilwerts (abgerundet).

---

## Poison

Schaden über Zeit. Ignoriert Shield, baut stetig Stacks auf.

- **Schaden:** 1 Stack = 1 Damage pro Tick-Interval
- **Tick-Interval:** alle 30 Ticks
- **Shield-Verhalten:** ignoriert Shield vollständig — trifft direkt HP
- **Stacks:** unbegrenzt
- **Decay:** keiner — Stacks bleiben bis Unit stirbt oder Healing reduziert sie

**Interaction Healing:** Healing reduziert Poison-Stacks um 10% des Heilwerts (abgerundet).

---

## Stun

Verhindert Aktion und Bewegung für eine feste Anzahl Ticks.

- **Wert:** Tick-Dauer (definiert pro Unit in [units.md](units.md))
- Höherer Wert überschreibt aktiven Stun (kein Stacken der Dauer)
- Unit ist während Stun weder angreifbar für Cooldown-Countdown noch handlungsfähig

---

## Slow

Verlangsamt die nächste Aktion des Ziels.

- Erhöht `current_cooldown` des Ziels sofort um den Slow-Wert (in Ticks)
- Höherer Wert überschreibt aktiven Slow
- Wirkt nur einmal pro Anwendung (kein permanenter Debuff)

---

## Healing

Sofortige Heilung eines Verbündeten. Kein Tick-over-Time.

- **Ziel:** Verbündeter mit dem niedrigsten HP-Anteil (`hp / max_hp`); Tiebreaker `sim_index`. Default `ally_target_mode = LOWEST_HP_PCT`, pro Unit umstellbar (z.B. `SELF`, `HIGHEST_DAMAGE`).
- **Wert:** variiert pro Unit (definiert in [units.md](units.md))
- Heilung überschreitet nie `max_hp`
- **Burn-Reduction:** `floor(heal_value × 0.1)` Burn-Stacks entfernt
- **Poison-Reduction:** `floor(heal_value × 0.1)` Poison-Stacks entfernt

---

## Haste

Beschleunigt die nächste Aktion eines Verbündeten.

- **Ziel:** Verbündeter nach `ally_target_mode` (Default `LOWEST_HP_PCT`)
- Reduziert `current_cooldown` des Ziels sofort um den Haste-Wert (in Ticks), minimum 0
- Einmaliger Effekt pro Anwendung

---

## Shield

Gibt einem Verbündeten einen Schadenspuffer.

- **Ziel:** Verbündeter nach `ally_target_mode` (Default `LOWEST_HP_PCT` → der prozentual schwächste Verbündete; deckt damit den tatsächlich gefährdeten Frontline-Tank statt einer noch vollen Backline-Unit ab)
- **Wert:** variiert pro Unit (definiert in [units.md](units.md))
- Stackt additiv mit bestehendem Shield
- Burn macht doppelten Schaden an Shield (→ Burn)
- Poison ignoriert Shield vollständig (→ Poison)

---

## Nicht in Scope

- Rage
- Reactions
- Keyword-Interaktionen außer den explizit definierten (Burn/Poison ↔ Healing)
- Keyword-Immunität

---

## Implementierungsanweisungen

**Schicht:** 1 — `scripts/battle/sim_champion.gd`

- Keywords als `enum { DAMAGE, BURN, POISON, STUN, SLOW, HEALING, HASTE, SHIELD }` in eigenem Script `scripts/data/keyword_type.gd` mit Helpers `is_offensive(kw)` / `is_supportive(kw)`
- Jede Unit hat `keywords: Array[int]` (max 2 Einträge) und `keyword_values: Dictionary` (Keyword → int)
- `apply_keyword(kw: int, value: int, target: SimChampion) -> Dictionary` auf `SimChampion` — alle Apply-Effekte zentral hier; gibt `{keyword, target_id, stacks, damage, hp_after}` zurück, das `BattleSimulation` als `KEYWORD_APPLY`-Event emittiert. `damage` ist signed (`<0` = Heilung)
- DoT-Tick-Logik in `tick_keywords(tick: int, allies: Array) -> Array` — feuert Burn alle 30 Ticks (mit `×2`-Shield-Verhalten) und Poison alle 30 Ticks (Shield-ignorierend); Burn-Decay läuft **nach** dem Schaden beim selben Burn-Tick
- Ziel-Selektion für supportive Keywords (lowest-HP-Ally) macht `BattleSimulation` (`_find_lowest_hp_ally`) und übergibt das resultierende Ziel an `apply_keyword` — `SimChampion` selbst kennt das Team nicht (Schicht 1, kein Autoload)
- Separate Tests für jedes Keyword (Apply + Tick + Integration) in `scripts/tests/test_keywords.gd`
