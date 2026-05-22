# Korean Murim Returner (KMR)

**Theme-Größe:** Groß (14 Units, davon 2 non-human) — *Shao Hua-Bridge entfernt mit Xianxia-Trim*
**Theme-Typ:** **Broad-Spectrum** — alle 8 Keywords vertreten, DAMAGE primär aber nicht dominant (30%)
**Tags:** `KoreanMurimReturner` (kurz: `KMR`)
**Bridges:** Xianxia (3 Units), Wuxia (1 Unit)

---

## Theme-Identität

**Vibe:** Korean Webnovel- und Manhwa-Tropes — *"Ich kehrte 1000 Jahre zurück mit voller Erinnerung"*, *"Ich war der schwächste, dann erwachte mein verborgenes Talent"*. Solo Leveling, TBATE, Trash of the Count's Family, Heavenly Demon Returns, Murim Login.

**Warum Broad-Spectrum:** Die Isekai/Returner/Regression-Genre-Bibliothek deckt **jeden** Archetyp ab — Heiler (Lee Joo-Hee, Min Byung-Gyu, Tessia), Hwa-Yeon (Rosalyn), Slime-Reinkarnationen (Rimuru-Tempest-Style), Sword Saint (Yoo Joonghyuk), Jin-Woo (Sung Jin-Woo), Rok-Soo (Cale Henituse), Murim-Outcasts (Jin Tae-Kyung), Heavenly Demons (Cheonma), … Das Theme bricht **intentional** die 60–80%-Primary-Keyword-Regel der [Guideline](_guideline.md) §10. Die thematische Identität liegt nicht in einem Keyword, sondern in der **Awakening-Mechanik** + der Vielfalt der Returner-Klassen.

**Drei orthogonale Layer pro Unit** ([Guideline §2](_guideline.md#2-drei-layer-architektur-pro-unit)):
1. **Keyword-Identität** — wild gemischt, jede Klasse hat ihre eigene Keyword-Signatur
2. **In-Fight-Scaling-Pfad** — Threshold-Spike-Mechanik (flavored als "Awakening") via `once_per_fight`-Counter-Unlock + STAT_BONUS duration=0
3. **Permanente Buffs** — run-scope-Buffs via `RunModifierManager`, getriggert durch den Awakening-Moment ("Jede Rückkehr macht dauerhaft stärker")

---

## "Awakening" als Flavor (Post-Refactor)

**Awakening hat keinen eigenen Engine-Flag mehr** (kein `awakened: bool`, kein `is_awakening`, kein `ON_AWAKEN`-Trigger). Die Awakening-Mechanik ist mechanisch das **generische `once_per_fight`-Threshold-Pattern**, das in jedem Theme genutzt werden kann. KMR hat einfach die höchste Density an solchen Threshold-Units im Roster — das ist die Theme-Identität.

**Vorher (theme-spezifisch):**
```
Awakening-Trigger: HP < 50%
Awakening-Effect: STAT_BONUS self (duration=0): +20% Heal-Value
                  Fires ON_AWAKEN trigger
```

**Nachher (keyword-basiert):**
```
Lv 2 = Unlock Passive (once_per_fight): own HP < 50% → STAT_BONUS self (duration=0): +20% Heal-Value
       (triggert ON_ALLY_ONCE_PER_FIGHT_FIRED für Cascade-Synergien)
```

**Threshold-Trigger-Varianten** (Unit-spezifisch — alle generisch, nicht KMR-bound):
- HP-Threshold (`condition_self_hp_pct_below`)
- Per N Counter (X Crits, X Kills, X Ally-Deaths, X Slows applied, X DoT-Stacks applied)
- Tick-basiert (nach Y Ticks)
- COMBAT_START (immer "erwacht" — "returned at peak")
- **ON_ALLY_ONCE_PER_FIGHT_FIRED** (Follower-Pattern — Cascade-Trigger, theme-agnostisch)

**Cascade-Mechanik:** Wenn irgendein Ally seinen `once_per_fight`-Threshold auslöst, feuert `ON_ALLY_ONCE_PER_FIGHT_FIRED` global. Andere Units können darauf reagieren (Follower-Style Awakening, Reactive-Buffs). Da der Trigger theme-agnostisch ist, kann ein Yokai Inugami-Doge potentiell auch eine Threshold-Cascade auslösen — Build-Variety durch Cross-Theme.

**Engine-Bits genutzt** (alle generisch, geteilt mit allen Themes):
- `once_per_fight: bool` auf AbilityData + `fired_once_per_fight_ability_ids: Set[String]` Tracking
- `ON_ALLY_ONCE_PER_FIGHT_FIRED` Trigger (cross-Theme-Cascade, theme-agnostisch)
- STAT_BONUS Effect mit `duration=0`
- Generic Counter-Felder (`ally_death_count`, `crit_count`, `slow_applied_count`, `dot_stacks_applied_count`, `kill_count`, `action_count`)
- HP-Threshold-Condition (`condition_self_hp_pct_below`)
- `condition_target_theme: String` (für bewusst-thematische Auras wie "Returner-Aura")

---

## Roster — 15 Units

| # | Tier | Name | Class | Inspiration | Tags | Primary Keywords | Awakening-Trigger | Chain-Pattern |
|---|---|---|---|---|---|---|---|---|
| 1 | T1 | Joo-Hee | Support | Lee Joo-Hee (Solo Leveling) | KMR | HEAL | HP < 50% | A (passive ON_AWAKEN) |
| 2 | T1 | Hyun-Sung | Tank | Lee Hyunsung (ORV) | KMR | SHIELD (pure) | HP < 50% | A (passive ON_AWAKEN) |
| 3 | T2 | Soo-Yeon | Support | Min Byung-Gyu (Solo Leveling) / Tessia (TBATE) | KMR | HEAL + HASTE | ON_ALLY_ONCE_PER_FIGHT_FIRED | A (Follower) |
| 4 | T2 | Tae-Kyung | Carry | Jin Tae-Kyung (Murim Login) | KMR + Wuxia | POISON | ON_FIRST_KILL | A (ON_AWAKEN→Poison) |
| 5 | T1 | **Shadow Soldier** 🕳️ | Fighter | Sung Jin-Woo's Shadows | KMR | DAMAGE | 3rd Ally awakened | A (Follower) |
| 7 | T3 | **Slime-Returner** 🟢 | Carry | Tensura-Style Reincarnated-Slime (Absurd-Cross) | KMR + **Memes** | DAMAGE + SLOW | 3rd Slow applied | A (Predator-Evolution + Slime-Absorb) |
| 8 | T2 | Hwa-Yeon | Carry | Rosalyn (TCF) | KMR | BURN + POISON | 10 DoT-Stacks applied | — |
| 9 | T3 | Han-Bin | Tank | Murim-Bodyguard-Trope | KMR | DAMAGE + SHIELD | ON_FIRST_ALLY_DEATH | B (ON_AWAKEN→CDR) |
| 9 | T2 | **Cure Returner** 💖✨ | Support | Mahou-Returner-Hybrid (Absurd-Cross) | KMR + **Magical-Girls** | HEAL + HASTE | ON_ALLY_DEATH | A (Memory-Restoration) |
| 10 | T4 | Rok-Soo | Tank | Cale Henituse (TCF) | KMR | BURN + SHIELD | Tick 300 (5s) | **B Chain-Hub** |
| 11 | T4 | Jin-Yong | Support | Murim-Sect-Master-Trope | KMR + Xianxia | HEAL + SHIELD | 3rd Ally Death | C (Self-Echo) |
| 12 | T3 | **Eruhaben** 🐉 | Carry | Eruhaben (TCF, Gold Dragon) | KMR | BURN (pure) | Tick 360 (6s) | — |
| 13 | T5 | Jin-Woo | Fighter | Sung Jin-Woo (Solo Leveling) | KMR | DAMAGE + STUN | ON_FIRST_KILL | C (Kill-Cascade) |
| 14 | T5 | Tian Mo | Fighter | Cheonma (Heavenly Demon Returns) | KMR + Xianxia | DAMAGE + STUN | COMBAT_START | C (Kill-Cascade) |
| 15 | T5 | Choi Han | Tank | Choi Han (TCF) | KMR | DAMAGE + SHIELD | COMBAT_START | C (Shield-Break-Echo) |

**Class-Verteilung:** Tank 4 · Carry 5 · Support 3 · Fighter 3 · Assassin 0
*(Kein Assassin — KMR-Returner-Genre fokussiert auf Comeback-Heroes statt Stealth. Tank-Coverage über alle Stages: T1 Hyun-Sung, T3 Han-Bin, T4 Rok-Soo, T5 Choi Han.)*
**Non-human Units (2/15):** Shadow Soldier (Schatten-Minion), Eruhaben (Drache)

**Cooldown-Spread:** 4 · 4 · 4 · 5 · 5 · 5 · 5 · 5 · 5 · 5 · 6 · 6 · 6 · 7 · 12 — 5 distinkte CDs (Cluster bei 5s; falls mehr Diversität gewünscht, könnten Choi Han auf 6s und Hyun-Sung auf 4s).

**Keyword-Coverage:**
- DAMAGE: 3 (30%) · HEAL: 3 · HASTE: 2 · POISON: 2 · BURN: 2 · SHIELD: 2 · STUN: 2 · SLOW: 1
- **Alle 8 Keywords vertreten.** 7/10 Compound-Actions.

---

## T1 — Joo-Hee — Support [KMR]

**Inspiration:** Lee Joo-Hee aus Solo Leveling — die *"kindhearted and timid healer of Sung Jin-Woo's initial group"*. Beginnt als nervöse Heilerin in den Doppel-Dungeons und entdeckt erst durch Trauma ihr volles Heilungs-Potential.

```
HP: 220 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 18
Keywords: HEAL

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Devotion-Growth)
                    (Joo-Hee's Heilkraft wächst mit jedem geheilten Allies, ab Tick 1)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_HIT_RECEIVED with own HP < 50% →
       STAT_BONUS self (duration=0): +12 Heal, +1 Action Target
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED für Cascade)
Lv 3 = +30 HP
Lv 4 = +5 Heal & Lv-2-Stat-Bonus → +20 Heal (statt +12)
Lv 5 = ON_AWAKENING-Moment (gleiche Ability, additional Effect) → +1 permanent Heal (run-scope, cap +10)
Lv 6 = +30 HP & +3 Heal
…
Lv 8 = Lv-2-Trigger lockerer → HP < 60% (easier to trigger)
```

**Funktion:** Cheap T1 Heil-Returnerin. Sie überlebt einen Beinahe-Tod und wird zur besseren Heilerin. Frühspiel-Trauma-Awakener-Mechanik macht den Spieler mit Awakening vertraut. Permanent-Heal-Wachstum macht sie run-langfristig zur Heal-Säule.

---

## T1 — Hyun-Sung — Tank [KMR]

**Inspiration:** Lee Hyunsung aus *Omniscient Reader's Viewpoint* — der Paladin der wiederholt sich selbst opfert um andere zu schützen. Tritt in den Wendepunkten der Geschichte als ruhiger, treuer Beschützer auf. Die Awakening-Mechanik spiegelt seine wiederholten Trauma-Power-Spikes.

```
HP: 380 | Range: 1 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Shield 20 (on Lowest_HP_Ally)
Keywords: SHIELD  (pure — Paladin schützt nur, kein eigener Damage)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 Shield-Value for this fight (stacks, Paladin's Vow)
                    (Hyun-Sung's Schwur stärkt sein Shield mit jeder erlittenen Wunde, ab Tick 1)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_HIT_RECEIVED with own HP < 50% →
       STAT_BONUS self (duration=0): +50 HP, +8 Shield Value, +1 Action Target
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED für Cascade)
Lv 3 = +30 HP & +5 Shield Value
Lv 4 = +1 Action Target on Action (Multi-Shield, base)
Lv 5 = ON_AWAKENING-Moment (additional Effect) → +1 permanent Shield-Value (run-scope, cap +10)
Lv 6 = +30 HP & +5 Shield Value
…
Lv 8 = ON_SHIELD_GIVEN → +5 permanent HP to that Ally (run-scope, cap +30)
```

**Funktion:** Pure-SHIELD Paladin-Tank. Klare Identität: Hyun-Sung's *einzige* Aufgabe ist Allies zu beschützen. Kein eigener Damage — alle Stats fließen in HP, Shield-Value, und Awakening. Lv 4 base Multi-Shield macht ihn extrem ressourcen-effizient. Permanenter Shield-Value-Wachstum macht ihn run-langfristig zur Shield-Maschine.

---

## T2 — Soo-Yeon — Support [KMR]

**Inspiration:** Min Byung-Gyu — *"the only S-Rank Healer in Korea, whose healing magic was very strong to the extent of miraculously re-forming detached limbs and restoring warriors who were on the verge of death"* — kombiniert mit Tessia Eralith (TBATE) die nach ihrem "Tod" mit verstärkten Kräften zurückkehrt. "Heilt-wenn-die-anderen-erwachen"-Pattern.

```
HP: 240 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 25 & Haste 1.5s
Keywords: HEAL + HASTE  (Compound)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_ALLY_ONCE_PER_FIGHT_FIRED →
       STAT_BONUS self (duration=0): +15 Heal, +1 Action Target
       (chains zu weiteren unerwachten Followern — triggert ihrerseits wieder ON_ALLY_ONCE_PER_FIGHT_FIRED, theme-agnostisch)
Lv 3 = +50 HP & +8 Heal
Lv 4 = +0.5s Haste Duration
Lv 5 = ON_AWAKENING-Moment (additional Effect) → +1 permanent Heal to all Allies (cap +5)
Lv 6 = +50 HP
…
Lv 8 = ON_HEAL_ACTION (Target where own_ability_fired_once_per_fight) → +1 Mana to self
```

**Funktion:** "Die Heilerin kehrt zurück, wenn ihre Gefährten erwachen." Follower-Awakener — sie ist die zweite-Welle-Awakenung. Pattern-A Chain via Awakening-Cascade. Zusammen mit Joo-Hee = doppelter Heal-Pfad für KMR-Builds.

---

## T2 — Tae-Kyung — Carry [KMR + Wuxia]

**Inspiration:** Jin Tae-Kyung (Murim Login) und ähnliche Tropes — *moderner Mensch wird in Murim isekai'd, oder Murim-Schüler kehrt mit Gift-Wissen zurück nachdem die Sekte ihn verstoßen hat*. Outsider-Vibe, lernt verbotene Techniken.

```
HP: 220 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Poison 2
Keywords: POISON

Passive (Base-Kit): ON_POISON_DEALT (by self) → +1 own Poison-Value for this fight (stacks, Outcast-Mastery)
                    (Tae-Kyung's verbotenes Gift wird mit jedem Stich tödlicher, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_ALLY_ONCE_PER_FIGHT_FIRED → +1 Poison Stack
       on Random Highest_Threat enemy
       (Pattern A Chain — Threshold-Cascades spreaden Poison)
Lv 3 = +50 HP
Lv 4 = Unlock Passive 3 (once_per_fight): ON_KILL →
       STAT_BONUS self (duration=0): +2 Poison Stack on Action
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 5 = vs. POISON ≥ 3-Target → +1 extra Poison Stack on Action
Lv 6 = +50 HP & +1 Poison Stack on Action
…
Lv 8 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5)
```

**Funktion:** Bridge zu Wuxia — KMR's einzige POISON-Quelle. Pattern-A Chain ab Lv 2 (Awakenings spreaden Poison) ist Early-Game-Cascade-Trigger. Synergie mit Su Yi (Xianxia/Wuxia, vs. POISON Crit-Bonus).

---

## T1 — Shadow Soldier — Fighter [KMR]

**Inspiration:** Sung Jin-Woos beschworene **Shadow Soldiers** aus Solo Leveling — gefallene Hunter und Monster, die als Schatten-Minions wiederauferstehen. Im Manhwa sind sie eine Armee mit individuellen Namen (Igris, Beru, Tank, etc.). Hier mechanisch repräsentiert als eine generische Schatten-Einheit (single Unit-Typ, kein Summon).

```
HP: 280 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 18 Damage
Keywords: DAMAGE

Lv 2 = Unlock Passive 2: ON_ALLY_ONCE_PER_FIGHT_FIRED → +5 Damage for this fight (stacks)
       (Monarch's Call — wird stärker je mehr Threshold-Triggers cascaden, theme-agnostisch)
Lv 3 = +30 HP & +5 Damage
Lv 4 = +5 Damage
Lv 5 = ON_DEATH → +3 permanent Damage to random Ally (run-scope, cap +20)
       (sein Tod feedet den Monarchen)
Lv 6 = +30 HP & +3 Damage
Lv 7 = Unlock Passive 3 (once_per_fight): 3rd ON_ALLY_ONCE_PER_FIGHT_FIRED →
       STAT_BONUS self (duration=0): +20 Damage, +30 HP
       (Awakening-Moment — Self-Threshold nachdem 3 Allies bereits ihre Threshold getriggert haben)
…
Lv 8 = Lv-7-Stat-Bonus → +30 Damage, +50 HP
```

**Funktion:** T2 cheap Fighter mit Follower-Threshold-Pattern — er erwacht erst NACH 3 anderen Threshold-Triggern. Da `ON_ALLY_ONCE_PER_FIGHT_FIRED` theme-agnostisch ist, profitiert er auch von Cross-Theme-Threshold-Units (z.B. Fenghuang Rebirth). Skaliert proportional zu wie viele andere Awakener auf dem Feld sind ("Monarch's Call"). On_Death feedet permanent. Perfekt mit Jin-Woo (T5) der die Cascade anführt.

---

## T3 — Slime-Returner 🟢 — Carry [KMR + Memes] *(Absurd-Cross)*

**Inspiration:** **CROSS zu Memes.** *That Time I Got Reincarnated as a Slime* (Tensura) — Rimuru-Tempest-Style Predator-Evolution-Trope, hier als Korean-Isekai-Returner. Der Held wurde nicht in einen mächtigen Magier reinkarniert, sondern in einen kleinen Acid-Slime — und ist trotzdem zurückgekehrt. Sticky, absorbierend, evolutionsfähig. *"Skill-Acquisition: 'Cool-Looking Sword' obtained."*

```
HP: 320 | Range: 2 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 12 Damage & Slow 90 Ticks (1.5s)  (Acid-Splash)
Keywords: DAMAGE + SLOW  (Compound — acidic-projectile mit sticky-residue)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 HP for this fight (stacks, Slime-Absorb)
                    (Slime absorbiert jeden Hit, wird zäher ab Tick 1 — Predator-Trait)

Lv 2 = Unlock Passive 2 (once_per_fight): 3rd Slow applied this fight (condition_slow_applied_count_min: 3) →
       STAT_BONUS self (duration=0): +30 HP, +6 Damage, +1 Action Target (Acid-Splash hits adjacent enemy)
       (Predator-Evolution-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED, Tensura-Style Form-Change)
Lv 3 = +50 HP & +4 Damage
Lv 4 = vs. SLOWED-Target → +30% Damage (Predator-Instinct)
Lv 5 = Lv-2-Ability (additional Effect): next 3 Actions apply Stun 60 Ticks (1s) statt Slow
       (Predator-Burst — temporäre Keyword-Escalation, liefert STUNNED-Targets für Lei Tian / Tian Mo)
Lv 6 = +1 Action Target (Base) & ON_ALLY_ONCE_PER_FIGHT_FIRED → +1 Action Target for this fight
       (Mimic-Skill — Tensura's Skill-Copying via Threshold-Cascade, theme-agnostisch, Mehrfach-Acquisition möglich)
Lv 7 = ON_SLOW_APPLIED → +1 Damage for this fight to all Xianxia-Allies (Bridge-Chain via STAT_BONUS-Spread)
…
Lv 8 = Lv-2-Ability (additional Effect): +1 permanent Slow-Duration to all Allies (cap +30 Ticks, Predator-Aura-Memory)
```

**Funktion:** T3 Carry mit Absorb-Tank-Hybrid. Slime-Trope mechanisch verkörpert: wird zäher mit jedem Hit (Base-Kit Slime-Absorb), evolves bei 3-Slow-Threshold (Awakening = Predator-Form). DAMAGE+SLOW Compound erweitert Seol-Ah's pure-SLOW um Damage. Awakening-Burst konvertiert temporär zu Stun (liefert STUNNED-Targets für Lei Tian / Tian Mo). Bridge zu Memes via Slime-Reincarnation-Trope. Preserves alle Cross-Build-Pfade von Seol-Ah: Yokai-SLOW-Spam-Bridge, Xianxia-Cult-Stack-Bridge, STUNNED-Setup für Damage-Carries. Mimic-Skill (Lv 6) belohnt Multi-Awakening-Comps mit Action-Target-Skalierung.

---

## T2 — Hwa-Yeon — Carry [KMR]

**Inspiration:** Rosalyn aus Trash of the Count's Family — eine *Fire-Mage* die nach harter Lebensphase zum mächtigen Caster wird. Erweitert um Gift-Magie für dual-DoT-Identität (klassischer Hexen-Trope: Feuer + Hexen-Gift).

```
HP: 230 | Range: 3 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Burn 2 & Poison 1
Keywords: BURN + POISON  (Compound dual-DoT)

Lv 2 = Unlock Passive (once_per_fight): 10 total DoT-Stacks applied this fight
       (condition_dot_stacks_applied_min: 10) →
       STAT_BONUS self (duration=0): +1 Burn-Value on Action, +1 Poison-Value on Action
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +50 HP
Lv 4 = vs. Target with both BURN AND POISON → +1 extra Burn AND Poison
       (Dual-DoT-Spread)
Lv 5 = Lv-2-Ability (additional Effect): on first trigger, AoE Burn 3 + Poison 2 on ALL_ENEMIES (one-time burst)
Lv 6 = +1 Burn Stack on Action
…
Lv 8 = ON_KILL → +1 permanent Burn-Value AND +1 permanent Poison-Value
       (run-scope, both cap +5)
```

**Funktion:** Dual-DoT-Caster. Skaliert mit Stack-Aufbau. Awakening triggert AoE-Burst der das Feld mit DoTs überflutet. Synergie mit Talisman-Meister/Drachen-Immortal (Burn-Builds) und Wuxia-Poison-Carrys.

---

## T3 — Han-Bin — Tank [KMR]

**Inspiration:** *Murim-Bodyguard-Trope* — der stille Beschützer der einer Sekten-Elite zugewiesen ist und erst nach dem ersten Verlust eines Schützlings seine wahre Macht aktiviert. Klassische Reactive-Awakening-Identität.

```
HP: 480 | Range: 1 | Mana: / | CD: 6s | Target: Highest_Threat
Action: 24 Damage & Shield 18 (self)
Keywords: DAMAGE + SHIELD  (Compound, self-Shield)

Lv 2 = Unlock Passive (once_per_fight): ON_ALLY_DEATH (any Ally) →
       STAT_BONUS self (duration=0): +18 Damage, +12 Shield Value
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +60 HP & +10 Damage
Lv 4 = +5 Shield Value
Lv 5 = While Shielded (shield > 0) → +30% Action Damage (Self-Synergie)
Lv 6 = Lv-2-Ability (additional Effect): on trigger, CDR 30 Ticks (0.5s) on ALL Allies
       (Pattern-B Chain — "der Verlust eines Gefährten weckt das Team")
Lv 7 = +60 HP
…
Lv 8 = BATTLE_END if own_ability_fired_once_per_fight → +5 permanent HP to all Allies (run-scope, cap +30)
```

**Funktion:** Mid-Tier Murim-Bodyguard mit Self-Sustain (Self-Shield+While-Shielded-Damage-Bonus). Reactive Awakening triggert team-weites CDR (Pattern-B) — wenn der erste Ally fällt, erwacht Han-Bin und beschleunigt das ganze KMR-Team. Mid-Game-Anchor zwischen Hyun-Sung (T1) und Rok-Soo (T4).

---

## T2 — Cure Returner 💖✨ — Support [KMR + Magical-Girls] *(Absurd-Cross)*

**Vibe:** **CROSS zu Magical-Girls.** Magical-Girl die 1000 Jahre zurückkehrte mit voller Erinnerung an ihre Cure-Form. Pink-Outfit + Sigma-Returner-Energie. "I came back to undo my friends' deaths!" Absurd-Bridge zwischen KMR-Returner und Magical-Girl-Cure-Genre.

```
HP: 240 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 22 & Haste 1.5s
Keywords: HEAL + HASTE (Compound — Cure-Returner-Buff)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value AND +6 Ticks Haste-Duration for this fight (dual-stacks, Memory-Restoration)
                    ("Mit jeder geheilten Erinnerung wird sie stärker")

Lv 2 = Unlock Passive (once_per_fight): ON_ALLY_DEATH →
       STAT_BONUS self: +15 Heal, +1 Action Target, +0.5s Haste-Duration
       (Transformation-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED, "I won't let history repeat!")
Lv 3 = +50 HP & +8 Heal
Lv 4 = +0.5s Haste-Duration (auf 2s)
Lv 5 = Lv-2-Ability (additional Effect): on trigger, AoE Heal 20 to ALL_ALLIES + AoE Haste 1s (Final-Form-Burst)
Lv 6 = +1 Action Target on Action
…
Lv 8 = BATTLE_END → +1 permanent Heal AND +6 Ticks Haste-Duration to all Allies (cap +5/+30, Memory-Legacy)
```

**Funktion:** T3 Hybrid-Heal+Haste-Support mit doppelt-flavored Transformation (KMR-Awakening + MG-Magical-Girl-Final-Form). Awakening triggert AoE-Burst. Synergiert mit beiden Themes: KMR-Awakening-Cascade UND Magical-Girls-Heart-Resonance.

---

## T4 — Rok-Soo — Tank [KMR]

**Inspiration:** Cale Henituse aus Trash of the Count's Family — *der faule Adlige* der die Macht der vier Elementar-Ancient-Powers (Feuer der Zerstörung, indestructibler Schild, Wind-Sound, Wasser-Sky) trägt und am liebsten in Ruhe gelassen wird. Erwacht erst nach 5 Sekunden Fight ("er nimmt es endlich ernst"). Spezialisiert auf Feuer + Schild als Kern-Identität.

```
HP: 480 | Range: 2 | Mana: 70 | CD: 6s | Target: Highest_Threat (Burn),
                                                Lowest_HP_Ally (Shield)
Action: Burn 3 (enemy) & Shield 25 (ally)
Keywords: BURN + SHIELD  (Compound)

Lv 2 = +1 Burn Stack on Action
Lv 3 = +100 HP & +10 Shield Value
Lv 4 = Unlock Passive (once_per_fight): EVERY_N_TICKS 300 (tick 300 = 5s) →
       STAT_BONUS self (duration=0): +2 Burn Stack on Action, +15 Shield Value, +1 Action Target
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED, ab Tick 300)
       & Unlock Active "Indestructible Shield + Fire of Destruction" (Mana 50): AoE Burn 4 on ALL_ENEMIES + Shield 30 on ALL_ALLIES
Lv 5 = Active CD verkürzt (Active ist bereits unlocked aus Lv 4-Threshold)
Lv 6 = Unlock CHAIN-HUB Passive:
       ON_ALLY_ONCE_PER_FIGHT_FIRED → +5 Damage AND +5 HP for this fight to all Xianxia-Allies (via STAT_BONUS)
       & +1 Mana to self
       (Pattern-D Hub — Threshold-Cascades feeden Xianxia-Stacks, theme-agnostisch)
Lv 7 = Lv-4-Ability (additional Effect): on trigger, +1 permanent Burn-Value AND +1 permanent Shield-Value
       to all Allies (run-scope, cap +5 each)
…
Lv 8 = Lv-4-Trigger früher: tick 240 (4s) instead of 300
```

**Funktion:** **Chain-Hub des Themes.** Tick-Awakening = "Er rafft sich endlich auf". Cross-Theme-Chain ins Xianxia (Cult-Cascade) macht ihn zum zentralen Knotenpunkt für KMR+Xianxia-Combo-Builds. Awakening-Cascade-Hub: Soo-Yeon folgt automatisch (Pattern-A Chain).

---

## T4 — Jin-Yong — Support [KMR + Xianxia]

**Inspiration:** *Murim-Sect-Master-Trope* — der alte Sekten-Patriarch der zurückkehrt um seine Sekte vor dem Untergang zu retten. Reaktiv-Awakener: erst wenn die Sekte stirbt (3 Allies tot), aktiviert er seine wahre Macht.

```
HP: 500 | Range: 3 | Mana: 70 | CD: 7s | Target: Lowest_HP_Ally
Action: Heal 30 & Shield 20
Keywords: HEAL + SHIELD  (Compound)

Lv 2 = +100 HP & +8 Heal
Lv 3 = +10 Shield Value
Lv 4 = Unlock Passive (once_per_fight): 3rd Ally-Death this fight (condition_ally_death_count_min: 3) →
       STAT_BONUS self (duration=0): +15 Heal, +15 Shield Value, +1 Action Target
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED, Comeback-Moment)
Lv 5 = +1 Action Target (Base)
Lv 6 = Lv-4-Ability (additional Effect): on trigger, ACTION_TRIGGER self (Pattern-C, max 1× per Tick — late-game Echo)
       & all Allies +1 Damage AND +1 HP for this fight (STAT_BONUS spread, Xianxia-Cross-friendly)
Lv 7 = +60 HP
…
Lv 8 = BATTLE_END if own_ability_fired_once_per_fight → +1 permanent Heal AND +1 permanent
       Shield-Value to all Allies (run-scope, cap +5 each)
```

**Funktion:** Bridge zu Xianxia. Comeback-Anker — wenn der Fight schief läuft, erwacht er und triggert Self-Echo (sofort 2× Heal+Shield in Folge). Run-permanent-Buffs schaffen langfristige Rebound-Stärke.

---

## T3 — Eruhaben — Carry [KMR]

**Inspiration:** Eruhaben-Nim aus *Trash of the Count's Family* — uralter **Gold-Drache** in Menschenform, einer der mächtigsten Wesen des Kontinents. Cynisch, aber loyal zu Cale. Bevorzugt Distanz und Magie über Nahkampf. Mechanisch: Mid-Tier Burn-Carry mit Dragon-Wrath-Synergy gegen brennende Ziele.

```
HP: 360 | Range: 3 | Mana: 80 | CD: 6s | Target: Highest_Threat
Action: Burn 5
Keywords: BURN  (pure — Dragon's-Breath ist Feuer, kein direkter Damage)

Passive (Base-Kit): ON_BURN_DEALT (by self) → +1 own Burn-Value for this fight (stacks)
                    (Dragon-Flame wächst mit jedem Atem, ab Tick 1)

Lv 2 = +1 Burn Stack on Action
Lv 3 = +60 HP & +1 Burn Stack on Action
Lv 4 = Unlock Passive (once_per_fight): EVERY_N_TICKS 360 (tick 360 = 6s) →
       STAT_BONUS self (duration=0): +2 Burn Stack on Action, +1 Action Target
       (Awakening-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
       & Unlock Active "Ancient Dragon's Fire" (Mana 60): AoE Burn 7 to ALL_ENEMIES in Range 3
Lv 5 = vs. BURNING-Target → next Action +2 extra Burn Stacks (Dragon's Wrath — Burn-Spread Self-Combo)
Lv 6 = Active CD verkürzt
Lv 7 = ON_KILL → +1 permanent Burn-Value (run-scope, cap +5)
…
Lv 8 = Lv-4-Trigger früher: tick 240 (4s) instead of 360
```

**Funktion:** Pure-BURN Dragon-Mage. Klare Identität: Eruhaben wirkt reine Feuer-Magie aus Distanz — kein Krieger, kein Schwertkämpfer, nur Flammen-Bringer. Post-Awakening transformiert zum 2-Burn-Stack-Caster mit 2 Action Targets. AoE-Active "Ancient Dragon's Fire" (Burn 7 auf Range 3) ist Win-Condition. Pairs perfekt mit Rok-Soo (Cale Henituse — Eruhaben's Buddy in TCF) und Hwa-Yeon (T3 dual-DoT-Burn-Generation).

---

## T5 — Jin-Woo — Fighter [KMR]

**Inspiration:** Sung Jin-Woo aus Solo Leveling — *der schwächste E-Rank Hunter der nach einem Trauma-Dungeon zum Shadow Monarch erwacht*. Ruler's Authority (telekinetische Stun-Burst), Shadow Soldiers (re-attack via ACTION_TRIGGER), Monarch's Domain. Dies ist die ikonischste Returner-Figur des Genres.

```
HP: 700 | Range: 1 | Mana: 90 | CD: 5s | Target: Highest_Threat
Action: 60 Damage & Stun 30 Ticks (0.5s)
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + STUN  (Compound)

Passive (Base-Kit): ON_KILL → +5 Damage for this fight (stacks, Monarch's Hunger)
                    (Jin-Woo's Hunger nach Macht wächst mit jedem Kill, ab Tick 1 aktiv)

Lv 2 = +150 HP & Unlock Passive 2 (once_per_fight): ON_KILL →
       STAT_BONUS self (duration=0): +40 Damage, +15% Crit Chance, +30 Ticks Stun-Duration (auf 1s)
       (Awakening-Moment — "vom schwächsten zum stärksten", triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
       & Unlock Active "Monarch's Domain" (Mana 80): Damage zu 3 NEAREST_N = 150% Action Damage each + Stun 1s each
Lv 3 = +20 Damage
Lv 4 = Active CD verkürzt
Lv 5 = ON_KILL → +3 permanent Damage (run-scope, cap +30)
Lv 6 = Lv-2-Stat-Bonus → +60 Damage (statt +40)
Lv 7 = ON_KILL → ACTION_TRIGGER self (max 1× per Tick — Shadow-Soldier-Cascade, Pattern-C)
…
Lv 8 = +1 Action Target on regular Action & Lv-2-Bonus → +20% Crit Chance
```

**Funktion:** Pure-KMR-T5-Anker — "vom schwächsten zum stärksten". Awakening-Transformation nach erstem Kill. Kill-Cascade via ACTION_TRIGGER simuliert die Shadow Soldiers die mit ihm angreifen. Permanenter Damage-Wachstum macht ihn run-langfristig zur Endgame-Win-Condition.

---

## T5 — Tian Mo — Fighter [KMR + Xianxia]

**Inspiration:** Cheonma (천마 — "Heavenly Demon") aus *Heavenly Demon Returns* und ähnliche Heaven-Tribulation-Returner-Tropes. *Der Returner kehrt mit voller Kraft zurück* — kein langsames Hochleveln, sondern sofortige Überlegenheit ab dem ersten Tick. *(Bridge-Unit, vollständige Definition in [xianxia.md](xianxia.md))*

```
HP: 780 | Range: 1 | Mana: 100 | CD: 12s | Target: Highest_Threat
Action: 220 Damage & Stun 1s  (Heaven's Strike)
Crit: 20% | Crit Damage: 250%
Keywords: DAMAGE + STUN

KMR-Tag-Funktion: COMBAT_START "Always-Awakened" Variante.
                  Passive 1 (COMBAT_START, once_per_fight): Self-Stat-Burst
                                                             (volle Definition in xianxia.md)
                                                             
                  Da COMBAT_START + once_per_fight = automatischer Threshold-Trigger,
                  feuert ON_ALLY_ONCE_PER_FIGHT_FIRED bei Tick 0 → triggert sofort
                  Soo-Yeon's Follower-Pattern, Shadow Soldier's Monarch's Call,
                  Tae-Kyung's Poison-Spread (Pattern-A).
```

**Funktion in KMR-Builds:** Eröffnet jeden Fight mit globalem ON_ALLY_ONCE_PER_FIGHT_FIRED-Sprint via COMBAT_START. Verkürzt das gesamte Threshold-Cascade-Onboarding auf Tick 0. Heavenly-Demon-Flavor + Returner-Mechanik kombiniert.

---

## T5 — Choi Han — Tank [KMR]

**Inspiration:** Choi Han aus *Trash of the Count's Family* — der Schwert-Träger der den Black-Dragon-Sword führt. Junge dunkle Haare, unbarmherzige Kampfkraft, beschützt seine Familie / Gefährten mit Schwert UND HP. Always-Awakened-from-Start ("seine Stärke ist schon da, nicht erworben").

```
HP: 720 | Range: 1 | Mana: 90 | CD: 5s | Target: Highest_Threat
Action: 55 Damage & Shield 30 (self)
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + SHIELD  (Compound, self-Shield)

Passive 1 (COMBAT_START, once_per_fight): STAT_BONUS self (duration=0): +20 Damage, +15 Shield Value
                                           (Always-Awakened-from-Start — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED
                                            sofort bei Tick 0, analog zu Tian Mo aber als Tank-Variante)

Lv 2 = +150 HP
Lv 3 = +25 Damage & +10 Shield Value
Lv 4 = Unlock Active "Black-Dragon-Sword Strike" (Mana 80): 150% Action Damage zu Highest_Threat + Shield 50 (self)
Lv 5 = ON_KILL → +3 permanent Damage (run-scope, cap +20) & +5 permanent HP (run-scope, cap +30)
Lv 6 = ON_SHIELD_BREAK → ACTION_TRIGGER self (max 1× pro Fight, Pattern-C Self-Echo)
Lv 7 = +50 HP & +10 Shield Value
…
Lv 8 = COMBAT_START Passive upgraded: +30 Damage, +25 Shield Value, +Shield 80 self
```

**Funktion:** T5 Tank-Fighter-Hybrid mit massiver Frontline-Präsenz. COMBAT_START Awakening triggert das ganze KMR-Team-Awakening sofort (zweiter Hub neben Rok-Soo). Self-Shield + Always-Awakened-Bonus = übersteht heftige Burst-Phasen. Shield-Break Pattern-C macht ihn zum Comeback-Carry — er kassiert Schaden, sein Shield bricht, ACTION_TRIGGER feuert sofort einen weiteren Hit.

---

## Build-Paths

**Pure-KMR-Run** (kein Bridge-Reliance):
Core: Joo-Hee, **Hyun-Sung**, Soo-Yeon, Slime-Returner, Hwa-Yeon, **Han-Bin**, Rok-Soo (Hub), Jin-Woo, **Choi Han**.
Spielt sich als **Awakening-Cascade-Run** mit Comp aus Heilern (Joo-Hee + Soo-Yeon), Control (Slime-Returner Slow→Predator-Stun-Burst), DoT (Hwa-Yeon), durchgängiger Tank-Linie (Hyun-Sung T1 → Han-Bin T3 → Rok-Soo T4 → Choi Han T5) und Damage-Carries (Jin-Woo, Choi Han Hybrid). Rok-Soo @ Tick 300 triggert Team-Awakening-Snowball; Choi Han triggert dasselbe als COMBAT_START-Variante (zweiter Hub). Slime-Returner Lv 6 Mimic-Skill profitiert von jedem Ally-Awakening = mehr Action-Targets.

**KMR + Xianxia** (Power-Spike-Damage):
Core: Jin-Yong, Tian Mo + KMR-Awakener.
COMBAT_START via Tian Mo triggert sofort `ON_ALLY_ONCE_PER_FIGHT_FIRED` → alle KMR-Follower-Awakenings (Soo-Yeon, Shadow Soldier) feuern in der Cascade. Cross-Chain durch Jin-Yong + Rok-Soo. Xianxia-Stat-Stacks der Allies werden über Tick-Auras und Action-Triggers parallel aufgebaut.

**KMR + Wuxia** (Poison-Awakening-Combo):
Core: Tae-Kyung + Wuxia-Poison-Units + KMR-Awakener. Awakenings spreaden Poison via Tae-Kyung Lv 2. Crit-Carrys (Schwert-Meister etc.) finishen Poisoned Targets. Hwa-Yeon verstärkt Poison-Layer dual mit Burn.

**KMR als Universal-Splash:**
KMR ist Broad-Spectrum — perfekt zum Splashen in andere Builds:
- 1× Joo-Hee = günstiger Heal-Splash für jeden Build
- 1× Slime-Returner = SLOW+DAMAGE-Splash mit Predator-Awakening-Burst (Stunned-Setup für Stun-Themes Yokai/Lei Tian)
- 1× Hwa-Yeon = Dual-DoT-Splash für Burn- oder Poison-Themes
- 1× Soo-Yeon = Heal+Haste-Splash, perfekt für jede tempo-orientierte Comp

**Cross-Theme-Synergie-Triggers für andere Themes:**
- ON_ALLY_ONCE_PER_FIGHT_FIRED: alle KMR-Units feuern diesen Trigger — Themes mit Threshold-Reactors bridgen leicht (theme-agnostisch)
- vs. STUNNED-Target: Jin-Woo (post-Awaken), Tian Mo — Yokai/Greek-Synergie
- vs. SLOWED-Target: Slime-Returner baut Slow auf — wer SLOWED-Conditions hat profitiert
- ON_KILL → ACTION_TRIGGER (T5 Cascade): Kill-Cascade-Themes (Schwarm/Necromancer)

---

## Engine-Bedarfs-Zusammenfassung — **ZERO theme-spezifische Engine-Bits**

Post-Refactor: kein `awakened: bool`, kein `is_awakening`, kein `ON_AWAKEN`-Trigger. Awakening ist `once_per_fight`-Threshold-Pattern (generic), Cascade läuft über `ON_ALLY_ONCE_PER_FIGHT_FIRED` (generic).

**Generic Engine-Bits genutzt (geteilt mit allen Themes):**

*SimChampion-Felder (alle generic):*
- `ally_death_count: int` (per-Fight Counter)
- `crit_count: int` (per-Fight Counter, separat von kill_count)
- `kill_count: int` (per-Fight Counter)
- `slow_applied_count: int` (per-Fight Counter)
- `dot_stacks_applied_count: int` (Burn+Poison Sum, per-Fight Counter)
- `action_count: int` (per-Fight Counter)
- `hit_received_count: int` (per-Fight Counter)
- `fired_once_per_fight_ability_ids: Set[String]` — Tracking für `once_per_fight`

*AbilityData-Felder:*
- `once_per_fight: bool` (Default false) — generic, in jedem Theme nutzbar
- (KEIN `is_awakening` mehr)

*Trigger (alle generic):*
- `ON_ALLY_ONCE_PER_FIGHT_FIRED` — feuert wenn ein Ally seinen once_per_fight-Threshold auslöst. ctx = source-ally. Theme-agnostisch.
- `BATTLE_END` — feuert nach letztem Tick auf alle überlebenden Units.
- `COMBAT_START` — feuert vor Tick 1.
- Counter-basierte Trigger via Condition (z.B. `ON_ACTION` + `condition_crit_count_min: 5` für 5-Crit-Threshold)

*Conditions (alle generic):*
- `condition_self_hp_pct_below: int`
- `condition_ally_death_count_min: int`
- `condition_crit_count_min: int`
- `condition_kill_count_min: int`
- `condition_slow_applied_count_min: int`
- `condition_dot_stacks_applied_min: int`
- `condition_target_theme: String` / `condition_ally_theme: String` (für bewusst-thematische Filter wie "Returner-Aura")

**Engine-Internal Logic:**
- AbilityHandler prüft `once_per_fight` via `fired_once_per_fight_ability_ids` Set per Champion
- Wenn eine `once_per_fight`-Ability feuert: ID wird ins Set eingetragen, dann emit `ON_ALLY_ONCE_PER_FIGHT_FIRED` global
- Counter-Felder werden in jeweiligen Trigger-Punkten von BattleSimulation hochgezählt

**Refactor-Anwendung pro Unit:**
- Alte `Awakening-Trigger: X` / `Awakening-Effect: STAT_BONUS ... Fires ON_AWAKEN` → wird zu `Lv 2 = Unlock Passive (once_per_fight): X → STAT_BONUS self (duration=0): ...`
- Alte `ON_AWAKEN`-Reaktion auf Self → wird zu `condition: own_ability_id IN fired_once_per_fight_ability_ids` oder umstrukturiert in der gleichen Ability
- Alte `ON_ALLY_AWAKENED`-Reaktion auf Allies → wird zu `ON_ALLY_ONCE_PER_FIGHT_FIRED`
- "Awakening" bleibt als Flavor-Begriff in Beschreibungstexten erhalten

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md) (KMR ist Broad-Spectrum-Exception der §10-Single-Keyword-Regel)
- Xianxia (Bridge-Partner): [xianxia.md](xianxia.md)
- Engine-Extensions: [../units.md](../units.md) §13 Theme-System

**Character-Inspirationen (Recherche-Quellen):**
- Solo Leveling — Sung Jin-Woo (Jin-Woo), Lee Joo-Hee (Joo-Hee), Min Byung-Gyu (Soo-Yeon)
- Trash of the Count's Family — Cale Henituse (Rok-Soo), Rosalyn (Hwa-Yeon)
- The Beginning After The End — Tessia Eralith (Soo-Yeon, alternativ)
- Heavenly Demon Returns — Cheonma (Tian Mo)
- Murim Login — Jin Tae-Kyung (Tae-Kyung)
