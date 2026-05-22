# Magical-Girls

**Theme-Größe:** Mittel (9 Units)
**Primary Keyword:** DAMAGE+HEAL dual-tied (4/9 = 44% & 3/9 = 33%)
**Tags:** `MagicalGirls`
**Bridges:** 0 — Magical-Girls sind maximaler Absurd-Kontrast zum Mythologie-Roster.

---

## Theme-Identität

**Vibe:** **Anime-Pop-Trope-Cluster** — Sailor Moon, Madoka Magica, Pretty Cure, Card Captor Sakura. Iconic für:
- **Transformations-Sequenzen** (normal-girl → magical-girl)
- **Love-Power, Friendship, Hope-Magic**
- **Glitzer-Effekte, Heart-Symbols, magische Wänden**
- **Color-coded Teams** (jede Cure hat eine Farbe/Element)
- **Final-Form-Power-Ups** als Late-Fight-Win-Condition

**Absurd-Cluster:** Magical-Girls + Roboter + Piraten bilden das **Out-of-Mythologie-Cluster** — bewusst-absurd platziert im Roster aus Cultivators, Vikings und Faerie. Plus zwei **Absurd-Cross-Combo-Units** (Cure Muscle + Cure Cyber) die selbst innerhalb des Themes Genres mixen.

**Naming-Convention:** **"Cure XXXX"** im Pretty-Cure-Franchise-Style. Klar-erkennbar als Magical-Girl-Genre.

---

## Magical-Girls-Mechanik: Transformation + Heart-Resonance (Zero-Engine-Extension)

**Theme-Signatur via existierender Engine:**
- **Transformation** = `once_per_fight: bool` Ability (shared generic Pattern mit KMR-Awakening, Fenghuang-Rebirth, Superhelden Plus-Ultra). Jede Magical-Girl hat eine Transformations-Threshold-Ability die sie zur "Final-Form" macht. Mid-Fight Power-Spike. Triggert `ON_ALLY_ONCE_PER_FIGHT_FIRED` für Cross-Theme-Cascade.
- **Heart-Resonance** = ON_HEAL_RECEIVED-Triggers verstärken Cures gegenseitig. "Mit Liebe und Freundschaft wachsen wir" als mechanisches Pattern.
- **Color-Element-Distinct-Keywords:** Jede Cure repräsentiert ein Element via Keyword (Aqua=SLOW, Inferno=BURN, Frost=HEAL, Sparkle=HASTE+DAMAGE, etc.)

**Build-Identität:** Magical-Girls ist **Heal+Damage-Hybrid-Cluster mit Transformation-Power-Spikes**. Spielt sich anders als Fey (Pure-Healer) — Magical-Girls heilen UND zerstören Feinde mit Love-Power-Bursts.

**Permanent-Buff-Flavor:** "Memory-of-Friendship" — per-Heal-Received perm-Stat-Gains. Cures werden stärker mit jedem Mal dass sie sich gegenseitig retten — "we'll never forget what we learned from each other!"

**Engine-Cost:** **ZERO neue Engine-Bits.** Achtes Reuse-Theme.

---

## Roster — 9 Units

| # | Tier | Codename | Class | Color/Element | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|---|
| 1 | T1 | Cure Sparkle ⭐ | Assassin | Gelb / Licht | MagicalGirls | DAMAGE+HASTE (Crit) | A (Crit-Sparkle) |
| 2 | T2 | Cure Aqua 💧 | Carry | Blau / Wasser+Eis | MagicalGirls | SLOW (pure) | A (Aqua-Mastery + Ally-Aura) |
| 3 | T1 | Cure Bloom 🌿 | Support | Grün / Pflanze | MagicalGirls | HEAL+SHIELD | A (Heart-Resonance) |
| 4 | T2 | Cure Frost ❄️ | Support | Weiß / Schnee | MagicalGirls | HEAL (pure mega) | A (Sacred-Heart-Mastery) |
| 5 | T3 | Cure Inferno 🔥 | Carry | Rot / Feuer | MagicalGirls | BURN (pure) | A (Inferno-Charge) |
| 6 | T4 | **Cure Muscle** 💪 | Fighter | Berserker-Mahou (Cross zu Nordic) | MagicalGirls + **Nordic** | DAMAGE+STUN | A (Magical-Pump) |
| 7 | T5 | Cure Heart 💖 | Fighter | Pink / Leader | MagicalGirls | DAMAGE+HEAL | A (Love-Power) |
| 8 | T4 | **Cure Cyber** 🤖 | Tank | Cyborg-Mahou (Absurd-Cross) | MagicalGirls | SHIELD+HASTE | A (Mech-Hardening) |
| 9 | T5 | Cure Eclipse 🌑 | Fighter | Schwarz / Dark-Fallen | MagicalGirls | DAMAGE+POISON | A (Shadow-Mastery) |

**Cooldown-Spread:** 2 · 3 · 4 · 4 · 5 · 5 · 5 · 6 · 7 — 6 distinkte CDs ✓
**Class-Verteilung:** Tank 1 · Carry 2 · Support 2 · Assassin 1 · Fighter 3 — **alle 5 Classes**
**Keyword-Coverage:** Alle 8 Keywords vertreten (broad-spectrum-ish, parallels Pirates)
**Pure-Single-Keyword Units (3):** Aqua (SLOW), Frost (HEAL), Inferno (BURN)
**Absurd-Cross Units (2):** Cure Muscle (MagicalGirls + **Nordic**, Berserker-Mahou), Cure Cyber (MagicalGirls + **Robots**, Cyborg-Mahou)

---

## T1 — Cure Sparkle ⭐ — Assassin [MagicalGirls]

**Vibe:** Gelbe/Licht-Magical-Girl, kleinste und schnellste der Gruppe. Genki-Persönlichkeit, springt überall hin, Wand mit Stern-Spitze. Iconic "fast-Cure" Archetype.

```
HP: 220 | Range: 1 | Mana: / | CD: 2s | Target: Highest_Threat
Action: 14 Damage & Haste 0.5s (self)
Crit: 20% | Crit Damage: 200%
Keywords: DAMAGE + HASTE (Compound — Star-Burst-Strike)

Passive (Base-Kit): ON_CRIT → +1 Damage for this fight (stacks, Sparkle-Lock)

Lv 2 = Unlock Passive 2: While Hasted → next Action guaranteed Crit (Sparkle-Strike)
Lv 3 = +30 HP & +5 Damage
Lv 4 = +10% Crit Chance
Lv 5 = ON_CRIT → +1 permanent Crit Chance (run-scope, cap +10, Memory-of-Friendship)
Lv 6 = +5 Damage
…
Lv 8 = ON_KILL → next 2 actions guaranteed Crit (Killstreak-Sparkle)
```

**Funktion:** 2s-CD Maschinengewehr-Crit-Assassin. Yellow-Star-Mahou-Trope.

---

## T2 — Cure Aqua 💧 — Carry [MagicalGirls]

**Vibe:** Blau-Wasser-Cure, cool-strategist. Verwendet Eis-Magie um Feinde zu binden. Sailor-Mercury-Trope.

```
HP: 220 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Slow 90 Ticks (1.5s)
Keywords: SLOW (pure — Ice-Bind, kein Damage)

Passive (Base-Kit): ON_SLOW_APPLIED → +1 Damage AND +5 HP for this fight to nearest Ally
                    via STAT_BONUS duration=0 (Aqua-Cure spendet Magic-Energy an benachbarte Allies, ab Tick 1)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +30% Action Damage vs. SLOWED-Target (Ice-Bind-Aura)
Lv 3 = +50 HP & +30 Ticks Slow-Duration (auf 2s)
Lv 4 = +1 Action Target on Slow (multi-Ice)
Lv 5 = ON_KILL → +1 permanent Slow-Duration (run-scope, cap +30 Ticks)
Lv 6 = +30 Ticks Slow-Duration (Base auf 2.5s)
…
Lv 8 = ON_SLOW_APPLIED → ALL_ALLIES +3 Damage for this fight (universal Aqua-Empowerment)
```

**Funktion:** Pure-SLOW Setup-Carry. Parallels Kappa/Huli Jing/CRYO-X als Pure-Control. Lv 2 Ally-Aura buffed Damage gegen ihre Slowed-Targets.

---

## T1 — Cure Bloom 🌿 — Support [MagicalGirls]

**Vibe:** Grün-Pflanze-Cure, gentle. Heilt mit Natur-Magie, schützt mit Blumen-Schild. Parallels Dryad (Fey) aber Magical-Girl-Style.

```
HP: 240 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 22 & Shield 12
Keywords: HEAL + SHIELD (Compound — Blossom-Power)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Bloom-Mastery)

Lv 2 = Unlock Passive 2: ON_HEAL_RECEIVED → +1 Damage for that Ally for this fight (Heart-Resonance)
Lv 3 = +50 HP & +8 Heal
Lv 4 = +5 Shield Value
Lv 5 = +1 Action Target on Action (multi-Bloom)
Lv 6 = ON_HEAL_ACTION → if Target HP < 50% → +30% Heal (Crisis-Bloom)
…
Lv 8 = BATTLE_END → +1 permanent Heal AND +1 permanent Shield-Value (cap +5 each)
```

**Funktion:** Dual-Mastery Support. Heart-Resonance (Lv 2) ist die Magical-Girls-Signature: jede Heilung buffed Ally's Damage. Friendship-feeds-Strength-Pattern.

---

## T2 — Cure Frost ❄️ — Support [MagicalGirls]

**Vibe:** Weiß-Schnee-Cure, älteste/heiligste der Gruppe. Magical-Girls-Großmutter-Trope mit Pure-Heal-Power.

```
HP: 280 | Range: 3 | Mana: / | CD: 6s | Target: Lowest_HP_Ally
Action: Heal 40
Keywords: HEAL (pure mega — Sacred-Heart-Power)

Passive (Base-Kit): ON_HEAL_ACTION → +2 Heal-Value for this fight (stacks, Sacred-Mastery)
                    (Frost-Cure heilt extra-stark — größeres Wachstum als Bloom)

Lv 2 = Unlock Passive 2: ON_HEAL_ACTION → if Target has DoT (Burn/Poison) → cleanse all DoT-Stacks
       (Purification — Magical-Girl-Reinheit löscht Korruption)
Lv 3 = +60 HP & +10 Heal
Lv 4 = +1 Action Target on Action (multi-Bless)
Lv 5 = +10 Heal & ON_HEAL_ACTION → if Target HP < 50% → +50% Heal (Crisis-Surge)
Lv 6 = +60 HP
…
Lv 8 = BATTLE_END → +2 permanent Heal to all Allies (cap +10)
```

**Funktion:** Pure-HEAL Mega-Cure. Parallels Unicorn (Fey) als T3-Mega-Healer mit Purification-Cleanse.

---

## T3 — Cure Inferno 🔥 — Carry [MagicalGirls]

**Vibe:** Rot-Feuer-Cure, aggressive Persönlichkeit. Verwendet Phoenix-ähnliche Feuer-Magie. Iconic "Red-Cure" Archetype.

```
HP: 240 | Range: 3 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Burn 5
Keywords: BURN (pure — Phoenix-Fire-Magic)

Passive (Base-Kit): ON_BURN_DEALT (by self) → +1 own Burn-Value for this fight (stacks, Inferno-Charge)

Lv 2 = Unlock Passive 2: vs. BURNING-Target → next Action +1 extra Burn Stack (Heat-Spread)
Lv 3 = +50 HP & +1 Burn Stack on Action
Lv 4 = +1 Action Target on Action (multi-Fire)
Lv 5 = ON_KILL → +1 permanent Burn-Value (run-scope, cap +5)
Lv 6 = +1 Burn Stack on Action
…
Lv 8 = ON_ACTION (10th in fight) → AoE Burn 5 on ALL_ENEMIES (Inferno-Burst)
```

**Funktion:** Pure-BURN Carry. Parallels Fenghuang/Eruhaben/INFERNO-1. Pendant in Burn-Combo-Builds.

---

## T4 — Cure Muscle 💪 — Fighter [MagicalGirls]

**Vibe:** **ABSURD-CROSS zu Nordic.** Frilly Magical-Girl-Outfit mit Tutu, aber massive Bizeps und Berserker-Rage. Kämpft mit **bloßen Fäusten** wie ein Wikinger-Berserker. Magical-Girl-Genre meets Nordic-Brawler. Iconisch-absurd: Mahou-Berserker mit Pump-Energie.

```
HP: 380 | Range: 1 | Mana: 60 | CD: 3s | Target: Highest_Threat
Action: 22 Damage & Stun 30 Ticks (0.5s)
Keywords: DAMAGE + STUN (Compound — Magical-Powered-Uppercut)

Passive (Base-Kit): ON_HIT_RECEIVED → +2 Damage for this fight (stacks, Magical-Pump)
                    (Cure Muscle pumpt sich mit jeder Wunde auf — "Schmerz macht stärker!")

Lv 2 = Unlock Passive 2 (once_per_fight): ON_KILL →
       STAT_BONUS self: +25 Damage, +30 Ticks Stun-Duration (auf 1s), +1 Action Target
       (MEGA-FORM Transformation — Cure-Outfit reißt unter Muskel-Druck! Triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +60 HP & +10 Damage
Lv 4 = +5% Crit Chance
Lv 5 = vs. STUNNED-Target → +50% Action Damage (Pump-and-Slam Self-Combo)
Lv 6 = Lv-2-Ability (additional Effect): on trigger, all Allies +5 Damage for this fight (Inspiration-Burst — "alle krieg fit!")
Lv 7 = ON_KILL → +1 permanent HP (run-scope, cap +30, Workout-Memories)
…
Lv 8 = ON_KILL → +3 permanent Damage (run-scope, cap +30, Protein-Powered)
```

**Funktion:** **Absurd-Cross Cyborg-Cure.** Body-Builder + Magical-Girl ist unmöglich-zu-sehen aber mechanisch starker T3 Fighter. Awakening triggert "Mega-Form-Transformation" — sie wird zur ultimate-Brawler. Self-Combo via own-Stun → +50% Damage. Lv 6 Inspiration-Burst empowert alle Allies — "alle krieg fit!". Cross-Theme-Funktion: passt mechanisch in jede Comp die DAMAGE+STUN braucht (parallels Berserker Nordic, Oni Yokai).

---

## T5 — Cure Heart 💖 — Fighter [MagicalGirls]

**Vibe:** **Pink-Leader-Cure**. Anführerin der Gruppe. Verkörpert Love-Power. Heart-shaped Wand, big-eyes, romantic-aesthetic. Sailor-Moon/Madoka-Trope.

```
HP: 480 | Range: 2 | Mana: 70 | CD: 5s | Target: Highest_Threat
Action: 30 Damage & Heal 18 (Lowest_HP_Ally)
Keywords: DAMAGE + HEAL (Compound — Love-Power-Burst)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Damage for this fight (stacks, Love-Power)
                    (Heart-Cure wird mit jeder geheilten Wunde tödlicher — paradox aber Mahou-typisch)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_HIT_RECEIVED with own HP < 50% →
       STAT_BONUS self: +20 Damage, +12 Heal, +1 Action Target
       (FINAL-FORM Transformation! Triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +80 HP & +12 Damage
Lv 4 = +1 Action Target on Action (multi-Love-Burst)
Lv 5 = Lv-2-Ability (additional Effect): on trigger, ALL_ALLIES +5 Damage for this fight (Love-Power-Inspires-All)
Lv 6 = +8 Heal & vs. own HP > 80% → +30% Action Damage (Full-Heart-Power)
…
Lv 8 = ON_KILL → +2 permanent Damage AND +1 permanent Heal (run-scope, cap +20/+10)
```

**Funktion:** Dual-Hybrid Leader-Cure. Heilt + zerstört simultan. Awakening bei low-HP ist das **iconic Mahou-Shoujo "Friendship-Final-Form-Power-Spike"** — Heart-Cure transformiert in Final-Form und buffed alle Allies team-wide.

---

## T4 — Cure Cyber 🤖 — Tank [MagicalGirls]

**Vibe:** **ABSURD-CROSS Cyborg-Magical-Girl.** Magical-Girl mit Mech-Arm und Glow-Circuit-Tiara. Halb-Cure, halb-Roboter. Frilly-Outfit mit Stahlplatten und LED-Streifen. Iconisches "Cyber-Mahou"-Anime-Trope (Ghost in the Shell trifft Sailor Moon).

```
HP: 500 | Range: 2 | Mana: 70 | CD: 4s | Target: Lowest_HP_Ally
Action: Shield 25 & Haste 1s
Keywords: SHIELD + HASTE (Compound — Magical-Mech-Boost)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 Shield-Value for this fight (stacks, Mech-Hardening)
                    (Cyber-Cure's Mech-Armor verstärkt sich mit jedem Hit, ab Tick 1)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_HIT_RECEIVED with own HP < 50% →
       STAT_BONUS self: +15 Shield Value, +1 Action Target, +0.3s Haste Duration
       (FINAL-FORM Mech-Transformation! Triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +80 HP & +5 Shield Value
Lv 4 = +0.5s Haste Duration (auf 1.5s)
Lv 5 = Lv-2-Ability (additional Effect): on trigger, ALLIES_IN_RANGE 2 → Shield 20 (Magical-Force-Field-Burst)
Lv 6 = +1 Action Target on Action (multi-Mech-Boost)
Lv 7 = ON_ACTION → +1 Shield-Value AND +0.1s Haste for this fight to nearest Ally
       (STAT_BONUS-Spread Cross-Theme — parallels BOOST-3 Robots, absurder Mahou-Tech-Spende)
…
Lv 8 = BATTLE_END → +1 permanent Shield-Value to all Allies (cap +5)
```

**Funktion:** **Absurd-Cross Cyborg-Tank.** SHIELD+HASTE Compound macht sie zum Defensive-Tempo-Hub. Awakening triggert "Final-Form-Mech-Transformation" mit AoE-Shield-Burst. Lv 7 Tech-Boost ist das **Cross-Theme-Wahnsinn** — eine Magical-Girl füttert Xianxia-Cultivators mit Magical-Tech-Energy. Parallels Robots' BOOST-3 aber im Mahou-Genre.

---

## T5 — Cure Eclipse 🌑 — Fighter [MagicalGirls]

**Vibe:** **Schwarz/Dark-Fallen-Cure.** Antagonistin oder verdorbene-Cure (Tragic-Backstory-Trope). Dark-purple Outfit, schwarze Aura, vergiftete-Wand. Madoka-Magica-Witch-Form-Trope.

```
HP: 620 | Range: 1 | Mana: 90 | CD: 7s | Target: Highest_Threat
Action: 70 Damage & Poison 4
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + POISON (Compound — Dark-Mahou-Curse)

Passive (Base-Kit): ON_KILL → +5 Damage for this fight (stacks, Shadow-Mastery)
                    (Eclipse-Cure absorbiert Seelen-Energie mit jedem Kill)

Lv 2 = +150 HP & +25 Damage
Lv 3 = +1 Poison Stack on Action
Lv 4 = Unlock Active: "Eclipse-Burst" — Spend 70 Mana →
       150% Action Damage + Poison 4 to 2 NEAREST_N enemies (Dark-Mahou-AoE)
Lv 5 = vs. POISON-Target → +30% Action Damage (Self-Curse-Combo)
Lv 6 = ON_KILL → +3 permanent Damage (run-scope, cap +30)
Lv 7 = +1 Action Target on regular Action
…
Lv 8 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5, Soul-Corruption)
```

**Funktion:** Pure-MagicalGirls T5-Anker. Dark-flavored mit DAMAGE+POISON. Active "Eclipse-Burst" für AoE-Burst. Cross-Theme-Wert: passt in Wuxia/Pirate-Poison-Builds (Soul-Corruption-Synergy).

---

## Build-Paths

**Pure-Magical-Girls-Run** (kein Bridge-Reliance):
Core: Sparkle, Aqua, Bloom, Frost, Inferno, Muscle, Heart, Cyber, Eclipse (alle 9). Spielt sich als **Color-Element-Cluster mit Transformation-Cascade** — verschiedene Cures haben verschiedene Keyword-Identities. Mid-Fight triggern Awakenings (Heart, Cyber, Muscle, Eclipse) team-weite Power-Spikes. Heart-Resonance (HEAL → +Damage für geheilte Allies) ist Cross-Cure-Synergie.

**Magical-Girls + Robots** (Cyber-Mahou-Combo):
Core: Cure Cyber + Cure Sparkle + **Robots** (WART-1, BOOST-3, GOLIATH-MK4). Cyber-Cure spendet Cult-Stacks an Robots-Tech-Boost (oder umgekehrt). Sehr-absurd-aber-perfekt-passend Tech-Mahou-Cluster.

**Magical-Girls + Nordic** (Muscle-Berserker-Combo):
Core: Cure Muscle + Berserker (Nordic) + **Brawler-Synergy**. Beide DAMAGE+STUN-Fighters mit Rage-Scaling (ON_HIT_RECEIVED → +Damage). Body-Builder-Cure + Wikinger-Berserker ist **maximum-absurder Bro-Cluster**.

**Magical-Girls + Fey** (Heal-Cluster-Mega):
Core: Cure Frost + Cure Bloom + Cure Heart + **Fey Heal-Cluster** (Pixie, Druid, Unicorn). 6 Healers in einem Roster — unkillable Comp. Magical-Girl-Heart-Resonance + Fey Nature-Growth = doppelt-Heal-Mastery-Scaling.

**Magical-Girls als Universal-Splash:**
- **1× Cure Sparkle** = 2s-CD Yellow-Crit-Assassin-Splash für any Roster
- **1× Cure Bloom** = günstiger HEAL+SHIELD-Splash mit Heart-Resonance-Buff
- **1× Cure Frost** = Pure-HEAL-Mega-Splash für Sustain-Comps
- **1× Cure Cyber** = Defensive-Tempo-Tank-Splash + Cross-Theme-Tech-Boost
- **1× Cure Muscle** = Brawler-Fighter mit Rage-Scaling für Damage-Comps

**Cross-Theme-Synergie-Triggers für andere Themes:**
- ON_HEAL_RECEIVED-Triggers: Junger Meister (Xianxia, was im Expansion-Pool), Pixie (Fey, Cheers-Buff) — Magical-Girls' Heal-Output stärkt diese
- vs. STUNNED-Target: Lei Tian (Xianxia), Tian Mo (Xianxia), Cure Muscle's eigene Stuns + Jin-Woo (KMR), Oni (Yokai), Thor (Nordic) — Cure Muscle's STUN feedt all diese
- ON_AWAKEN-Cascade: KMR + Magical-Girls (Heart, Cyber, Muscle, Eclipse alle awakened) = Mega-Awakening-Roster
- vs. BURNING-Target: Cure Inferno applies BURN für Xianxia/ChinMyth/Roboter-vs-BURN-Synergies

---

## Engine-Bedarfs-Zusammenfassung

**Neue SimChampion-Felder:** keine
**Neue UnitData-Felder:** keine
**Neue AbilityData-Felder:** keine
**Neue Trigger:** keine
**Neue Effects:** keine
**Erweiterte Conditions:** keine

**Magical-Girls ist Zero-Engine-Extension.** Transformation-Mechanik via shared generic `once_per_fight: bool` Pattern. Heart-Resonance via existierende ON_HEAL_RECEIVED-Triggers. Cross-Cascade via `ON_ALLY_ONCE_PER_FIGHT_FIRED`.

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md) (siehe Absurd-Cross-Combos-Sektion für Cross-Genre-Units)
- Cross-Theme-Konsumer der Magical-Girls Heart-Resonance:
  - Junger Meister (Xianxia, Expansion-Pool) — ON_HEAL/HASTE_RECEIVED → +Cult
  - Pixie (Fey) — ON_HEAL_RECEIVED → +Damage
- Cross-Theme-Konsumer der Cure Cyber Tech-Boost:
  - Xianxia Cultivators (Cult-Stacks)
  - Parallels BOOST-3 Robots
- Engine-Extensions (alle Reuse): [../units.md](../units.md) §13 Theme-System

**Anime/Pop-Culture-Inspirationen:**
- *Sailor Moon* (Bishoujo Senshi Sailor Moon) — Color-coded Sailor-Team
- *Pretty Cure / Glitter Force* — "Cure XXXX" Naming-Convention
- *Madoka Magica* — Dark-Magical-Girl Trope (Cure Eclipse)
- *Card Captor Sakura* — Card-based-Mahou
- Body-Builder-Anime-Tropes: Tatsumaki (OPM), Kale (DBZ), Riza (FMA)
- Cyber-Mahou: *Ghost in the Shell* meets *Mahou-Shoujo-Aesthetics*
