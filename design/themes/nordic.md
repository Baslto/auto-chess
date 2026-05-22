# Nordisch

**Theme-Größe:** Mittel (7 Units)
**Primary Keyword:** STUN (4/7 = 57%)
**Tags:** `Nordic`
**Bridges:** 0 von Nordic-Seite (eigenständiges Norse-Cluster). Cross-Theme via STUN-Layer (Xianxia Lei Tian/Tian Mo, KMR Jin-Woo, Yokai Oni profitieren von Nordic-Stun-Generation).

---

## Theme-Identität

**Vibe:** Norse-Mythologie + Wikinger-Kultur. Walhalla, Valkyrien, Berserker, Riesen (Jötunn), Donner-Gott Thor, Sehrer (Völva), Skalden. Themen: **Rage, Ehre, Glorreiche Tode, Donner, Frost-Magie**. Iconic-Quellen: Marvel Thor (popkulturell), aber primär Edda-Mythologie + Wikinger-Saga.

Kanonische Wesen/Klassen:
- **Einherjar:** Geehrte Tote in Walhalla, ewig kämpfend
- **Skald:** Wikinger-Bard, erzählt Sagas zur Inspiration
- **Berserker:** Bär/Wolf-Hide-Krieger im Rage-Trance
- **Valkyrie:** Battle-Maiden, wählt die Gefallenen für Walhalla
- **Völva:** Norse Seer-Witch, beherrscht Seiðr-Magie (Runen + Curses)
- **Jötunn:** Frost/Stein/Feuer-Riese aus Niflheim/Muspelheim
- **Thor:** Donner-Gott, Mjölnir-Träger

**Drei orthogonale Layer pro Unit:**
1. **Keyword-Identität** — STUN-zentriert, mit SHIELD/HEAL/SLOW-Variationen
2. **Theme-Mechanik:** **Rage-Scaling** (Base-Kit ON_HIT_RECEIVED/ON_ALLY_DEATH-Triggers) + **Honor-Bond** (ON_ALLY_DEATH → buffs)
3. **Permanente Buffs** — "Valhalla-Honor" run-scope-Wachstum

---

## Nordisch-Mechanik: Rage + Honor-Bond (Zero-Engine-Extension)

Wie Wuxia/Chin.Myth/Yokai ist Nordisch ein **Zero-Engine-Extension-Theme**. Keine neue Engine-Bits.

**Theme-Signatur via existierender Engine:**
- **Rage-Scaling:** Jede Nordic-Unit hat einen Base-Kit-Passive `ON_HIT_RECEIVED → +N Stat (stacks)` ODER `ON_ALLY_DEATH → +M Stat (stacks)`. Über existierenden STAT_BONUS duration=0.
- **Honor-Bond:** ON_ALLY_DEATH-Trigger (M21 existing) → permanente Buffs oder massive Mid-Fight-Power-Spikes. Vikings fight harder when comrades fall.
- **STUN-Layer:** Mehrheit der Units appliziert STUN — füttert vs.-STUNNED-Conditions in anderen Themes (Xianxia Lei Tian/Tian Mo +50%/×2 Damage, KMR Jin-Woo, Yokai Oni).

**Build-Identität:** Nordisch ist **die Rage/STUN-Säule** — jede Unit wird durch Combat-Trauma (eigene Wunden, gefallene Allies) stärker. Spielt sich völlig anders als "Cultivation patient grows" (Xianxia) oder "Awakening one-time-spike" (KMR) — Nordisch baut Power durch ANGREIFEN und VERLIEREN auf.

**Permanent-Buff-Flavor:** "Valhalla-Honor" — per-Kill oder per-Ally-Death permanenter Stat-Gewinn ("Glorreiche Tode werden in Walhalla belohnt").

**Engine-Cost:** **ZERO neue Engine-Bits.**

---

## Roster — 9 Units

| # | Tier | Name | Class | Inspiration | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|---|
| 1 | T1 | Einherjar | Tank | Geehrte Tote, Shield-Wall | Nordic | SHIELD (pure) | A (Hit-Shield-Scaling) |
| 2 | T1 | Skald | Support | Wikinger-Bard | Nordic | HEAL + HASTE | A (Heal-Mastery + Funeral-Song) |
| 3 | T2 | Berserker | Assassin | Rage-Krieger | Nordic | DAMAGE + STUN (Crit) | A (Rage-Stacking) |
| 4 | T4 | Valkyrie | Support | Battle-Maiden | Nordic | HEAL + SHIELD | A (Heal-Shield-Mastery) |
| 4.5 | T2 | **Magical Valkyrie** 💖🛡️ | Support | Mahou-Battle-Maiden (Absurd-Cross) | Nordic + **Magical-Girls** | HEAL + SHIELD | A (Magical-Valkyrie-Mastery) |
| 4.7 | T3 | **Cyber-Viking** ⚔️🤖 | Tank | Cyberpunk-Wikinger mit Holo-Schild (Absurd-Cross) | Nordic + **Roboter** | STUN + SHIELD | A (Holo-Wall + Tech-Endurance) |
| 5 | T3 | Völva | Support | Seer-Witch, Seiðr-Magie | Nordic | STUN + SLOW | A (Rune-Mastery) |
| 6 | T4 | Jötunn | Tank | Frost/Stein-Riese | Nordic | STUN (pure) | A (Endurance-Stacks) |
| 7 | T5 | Thor | Fighter | Donner-Gott, Mjölnir | Nordic | DAMAGE + STUN | A (Kill-Hunger) |

**Cooldown-Spread:** 3 · 4 · 5 · 5 · 6 · 7 · 8 — 6 distinkte CDs.

**Class-Verteilung:** Tank 2 · Support 3 · Assassin 1 · Fighter 1 — 4 distinkt vertreten (kein Carry — akzeptabel für Mittel-Theme).

**Keyword-Coverage:**
- STUN: 4 (57%) — primary
- SHIELD: 2 (Einherjar pure, Valkyrie)
- HEAL: 2 (Skald, Valkyrie)
- DAMAGE: 2 (Berserker, Thor) — **bewusst niedrig**, Nordic ist STUN-fokussiert
- HASTE: 1 · SLOW: 1
- BURN/POISON: 0

**Pure-Single-Keyword Units:** Einherjar (SHIELD), Jötunn (STUN) — klare Identitäten

---

## T1 — Einherjar — Tank [Nordic]

**Vibe:** Einherjar (*aiŋ-ˈhεr-jər*) — geehrte Tote in Walhalla, ewig kämpfend bis Ragnarök. Iconic Wikinger-Krieger mit Schild + Schwert, kämpft in Shield-Wall-Formation. Verteidigt seine Brüder bis in den Tod.

```
HP: 400 | Range: 1 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Shield 22 (on Lowest_HP_Ally)
Keywords: SHIELD  (pure — Shieldwall-Protection, kein eigener Damage)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 Shield-Value for this fight (stacks, Valhalla-Endurance)
                    (Einherjar's Schild wächst mit jeder erlittenen Wunde, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_ALLY_DEATH → +20 HP for this fight (stacks, Avenge-the-Fallen)
       (Honor-Bond — jeder gefallene Bruder macht ihn zäher)
Lv 3 = +60 HP & +5 Shield Value
Lv 4 = +1 Action Target on Action (Multi-Shieldwall)
Lv 5 = +60 HP & ON_ALLY_DEATH → +1 permanent Shield-Value (run-scope, cap +10)
       (Valhalla-Honor — gefallene Kameraden über den Run stärken sein Schild)
Lv 6 = +5 Shield Value
…
Lv 8 = ON_SHIELD_GIVEN → +5 permanent HP to that Ally (run-scope, cap +30)
```

**Funktion:** Pure-SHIELD Honor-Tank. Klare Identität: Einherjar schützt — nichts anderes. Sein Schild-Output skaliert via Combat-Stress (Hits + Ally-Deaths). Permanent Shield-Value-Wachstum macht ihn run-langfristig zur Shield-Maschine. Honor-Bond-Pattern (Lv 2 + Lv 5) ist die Nordic-Theme-Signatur.

---

## T1 — Skald — Support [Nordic]

**Vibe:** Skald — Wikinger-Bard, erzählt Sagas, inspiriert Krieger vor der Schlacht. Wandern zwischen Stämmen, sammeln Geschichten der Helden. Mechanisch: HEAL + HASTE durch bardic-Inspirationen.

```
HP: 240 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 20 & Haste 1.5s
Keywords: HEAL + HASTE  (Compound — Bardic-Inspiration)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Skald-Mastery)
                    (Skald's Sagas werden mit jeder gepflegten Wunde tiefer, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_ALLY_DEATH → Heal 30 + Haste 2s to nearest Ally
       (Funeral-Song — Tod eines Kameraden inspiriert seinen Gesang zum Heilen der Lebenden)
Lv 3 = +50 HP & +8 Heal
Lv 4 = +0.5s Haste Duration (Self-Haste auf 2s)
Lv 5 = +1 Action Target on Action (Multi-Bless)
Lv 6 = ON_ALLY_HASTED → +1 Damage for that Ally for this fight (stacks)
       (Inspiration-Curse — gehastete Krieger schlagen härter)
…
Lv 8 = BATTLE_END → +1 permanent Heal to all Allies (run-scope, cap +5)
```

**Funktion:** Standard Heal+Haste Support mit Honor-Bond (ON_ALLY_DEATH → Burst-Heal+Haste). Funeral-Song-Pattern macht Skald reaktiv stärker wenn Allies fallen — Nordic-typisch.

---

## T2 — Berserker — Assassin [Nordic]

**Vibe:** Berserker (*ber-ˈsεr-kər*) — "Bär-Hemd"-Krieger im Rage-Trance, oft mit Wolf- oder Bär-Pelz bekleidet, ohne Rüstung, ohne Selbstschutz. Iconic Viking-Fury — unaufhaltbarer Damage, niedrige Defense.

```
HP: 220 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 18 Damage & Stun 30 Ticks (0.5s)
Crit: 20% | Crit Damage: 220%
Keywords: DAMAGE + STUN  (Compound — Rage-Smash)

Passive (Base-Kit): ON_HIT_RECEIVED → +2 Damage for this fight (stacks, Berserker-Rage)
                    (Berserker wird mit jeder erlittenen Wunde wütender, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. own HP < 50% → +30% Action Damage (Below-Half-Rage)
Lv 3 = +12 Damage
Lv 4 = +10% Crit Chance & +30 Ticks Stun-Duration (auf 1s)
Lv 5 = ON_KILL → +3 permanent Damage (run-scope, cap +30)
Lv 6 = +12 Damage & ON_CRIT → +1 own Stun-Duration for this fight (stacks)
…
Lv 8 = vs. own HP < 30% → +50% Action Damage (Last-Stand-Rage — kumulativ mit Lv 2)
```

**Funktion:** Schneller Crit-Assassin (3s CD) mit Rage-Scaling. Base-Kit Rage stackt sein Damage pro erlittenem Hit. Lv 2 + Lv 8 Below-HP-Threshold-Boosts = mehr Damage je niedriger HP → klassisches Berserker-Lastsstand-Pattern. Identity: "Je näher dem Tod, desto tödlicher".

---

## T2 — Magical Valkyrie 💖🛡️ — Support [Nordic + Magical-Girls] *(Absurd-Cross)*

**Vibe:** **CROSS zu Magical-Girls.** Valkyrie die in einer Magical-Girl-Transformation steckt — Pink-Battle-Maiden-Outfit mit Flügeln und Glitter, aber trägt Wikinger-Speer. Iconic-Sailor-Moon-meets-Norse-Mythology. Schreit "By the power of Valhalla, makeover!" mid-transform.

```
HP: 280 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 24 & Shield 14
Keywords: HEAL + SHIELD (Compound — Magical-Battle-Bless)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Shield-Value AND +1 Heal-Value for this fight (dual-stacks, Magical-Valkyrie-Mastery)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_ALLY_DEATH →
       STAT_BONUS self: +15 Heal, +12 Shield Value, +1 Action Target
       (Transformation-Moment — "Final-Form Valkyrie!", triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +60 HP & +8 Heal
Lv 4 = +5 Shield Value
Lv 5 = Lv-2-Ability (additional Effect): on trigger, AoE Shield 25 to ALL_ALLIES (Battle-Maiden-Aura)
Lv 6 = +1 Action Target on Action
…
Lv 8 = BATTLE_END → +1 permanent Heal AND +1 permanent Shield-Value to all Allies (cap +5 each)
```

**Funktion:** T3 Dual-Heal+Shield Support mit Doppel-Mastery-Stacking. Awakening trigger Final-Form-AoE-Shield-Burst. Bridge zwischen Nordic Honor-Bond (ON_ALLY_DEATH) und Magical-Girls Transformation. Pendant zu original-Valkyrie aber mit Mahou-Twist.

---

## T4 — Valkyrie — Support [Nordic]

**Vibe:** Valkyrie — Battle-Maiden, gewählt von Odin, fliegt mit Flügeln über das Schlachtfeld. Wählt die Gefallenen, heilt die Lebenden, bringt Ehre. Iconic mit goldener Rüstung und Speer.

```
HP: 320 | Range: 3 | Mana: / | CD: 6s | Target: Lowest_HP_Ally
Action: Heal 28 & Shield 18
Keywords: HEAL + SHIELD  (Compound — Battle-Blessing)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Shield-Value for this fight (stacks, Valkyrie's-Vow)
                    (Valkyrie's Schutz wächst mit jeder geheilten Wunde, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_ALLY_DEATH → Shield 40 to nearest Ally + +1 permanent Heal to caster (cap +5)
       (Chooser-of-the-Slain — ihre Verbindung zu Gefallenen stärkt ihr Heilen)
Lv 3 = +60 HP & +8 Heal
Lv 4 = +5 Shield Value
Lv 5 = +1 Action Target on Action (Multi-Bless)
Lv 6 = +60 HP & +5 Heal
…
Lv 8 = BATTLE_END → +1 permanent Heal AND +1 permanent Shield-Value to all Allies (cap +5 each)
```

**Funktion:** Dual-Mastery Support. Base-Kit Heal→Shield-Stacking. Honor-Bond (Lv 2): wenn ein Ally fällt, schickt sie sofort Shield zum nächsten + verstärkt sich selbst permanent. Run-langfristig Heal+Shield-Aura für gesamtes Team.

---

## T3 — Cyber-Viking ⚔️🤖 — Tank [Nordic + Roboter] *(Absurd-Cross)*

**Vibe:** **CROSS zu Roboter.** Cyberpunk-Wikinger — Helm mit Neon-Hörnern, Bart, augmentierter Arm mit Holo-Schild-Projektor. Hat seine sterbliche Existenz lange überlebt durch Cybernetik. Schreit "Skål!" wenn er den Holo-EMP-Slam auslöst. *Aesthetic: Mjölnir mit USB-Anschluss.*

```
HP: 460 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 18 Damage & Stun 60 Ticks (1s) & Shield 12 self  (Holo-EMP-Slam)
Keywords: STUN + SHIELD  (Compound — Tech-Endurance-Wall)

Passive (Base-Kit): ON_HIT_RECEIVED → +2 Shield-Value for this fight (stacks, Holo-Reinforcement)
                    (Cyber-Viking's Holo-Wall lädt sich mit jedem Hit auf, ab Tick 1)

Lv 2 = Unlock Passive 2: While Shielded → Action gains +1 Stun-Duration (30 Ticks, Berserk-Protocols)
Lv 3 = +60 HP & +4 Shield-Value
Lv 4 = ON_SHIELD_BREAK (self) → Stun 60 Ticks all Adjacent Enemies (EMP-Discharge)
Lv 5 = ON_ALLY_STUNNED_ENEMY → +1 permanent HP (run-scope, cap +30, Battle-Data-Logging)
Lv 6 = +80 HP & ON_ACTION → +0.2s Haste self (Overclock-Mode)
…
Lv 8 = COMBAT_START: Shield 30 self (Boot-Sequence-Armor)
```

**Funktion:** T3 Bridge-Tank zwischen Nordic-Stun-Cluster (Berserker, Völva, Jötunn, Thor) und Roboter-Shield-Backbone. Dual-Trigger-Identity: ON_HIT bauten in-Fight Shield-Value, ON_SHIELD_BREAK feuert AoE-Stun (Pattern-A). Stun + Shield Compound macht ihn zu nem Frontline-Lock-Down-Tank — er steht vorne, kassiert Schläge, antwortet mit Stun-Wellen. Bridge zu Roboter via Augmentierungs-Aesthetik + EMP-Mechanik (komplementär zu EMP-9).

---

## T3 — Völva — Support [Nordic]

**Vibe:** Völva (*ˈvœl-va*) — Norse Seer-Witch. Beherrscht **Seiðr** — die Magie der Schicksalsweber. Liest Runen, sieht die Zukunft, wirkt bindende Curses. Iconic mit langem Stab, Tier-Knochen, Trance-Zustand.

```
HP: 230 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Stun 30 Ticks (0.5s) & Slow 60 Ticks (1s)
Keywords: STUN + SLOW  (Compound — Rune-Curse, kein eigener Damage)

Passive (Base-Kit): ON_STUN_APPLIED → +1 own Stun-Duration for this fight (stacks, Rune-Mastery)
                    (Völva's Runen werden mit jeder Anwendung mächtiger, ab Tick 1)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +30% Action Damage vs. STUNNED-Target
       (Rune-of-Doom — runic-curses verstärken Ally-Damage gegen stunned Targets)
Lv 3 = +50 HP & +30 Ticks Slow-Duration (auf 1.5s)
Lv 4 = +1 Action Target on Action (Multi-Rune)
Lv 5 = ON_STUN_APPLIED → +1 permanent Stun-Duration (run-scope, cap +30 Ticks)
Lv 6 = vs. SLOWED-Target → +30 Ticks extra Stun-Duration on Action
       (Slow-Stun-Combo — bereits geslowte Gegner werden länger stunt)
…
Lv 8 = ON_KILL → next 2 Actions guaranteed Crit-application of Stun (i.e. +Crit-multiplier on Stun-Duration)
```

**Funktion:** Pure-CC-Support — Völva schlägt nicht selbst, sondern bindet Gegner und verstärkt Ally-Damage durch Curse-Conditions. Base-Kit Rune-Mastery skaliert ihre Stun-Duration kontinuierlich. Lv 2 Rune-of-Doom-Aura ist ihre Theme-Signature: adjacent Allies bekommen +30% Damage gegen ihre Stunned-Targets. Klassische "Battle-Field-Controller"-Identität.

---

## T4 — Jötunn — Tank [Nordic]

**Vibe:** Jötunn (*ˈjœ-tʊn*) — Riese aus den nordischen Mythologien. Frost-Jötunn aus Niflheim, Stein-Jötunn aus Jötunheim, Feuer-Jötunn aus Muspelheim. Iconic für Giant-Slam und Stein-Wurf — immobilisiert Gegner ohne sie sofort zu töten.

```
HP: 580 | Range: 1 | Mana: / | CD: 7s | Target: Highest_Threat
Action: Stun 90 Ticks (1.5s)
Keywords: STUN  (pure — Giant-Slam immobilisiert, kein eigener Damage)

Passive (Base-Kit): ON_HIT_RECEIVED → +5 HP for this fight (stacks, Jötunn-Endurance)
                    (Riese wird mit jeder Wunde zäher — Stein-Haut härtet sich, ab Tick 1)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +25% Action Damage vs. STUNNED-Target
       (Giant's-Hold — wenn der Riese hält, schlagen kleinere Allies härter)
Lv 3 = +100 HP & +30 Ticks Stun-Duration (auf 2s)
Lv 4 = +1 Action Target on Action (Multi-Smash)
Lv 5 = ON_KILL → +5 permanent HP (run-scope, cap +30)
Lv 6 = +100 HP
…
Lv 8 = ON_HIT_RECEIVED → also Stun 15 Ticks (0.25s) auf Attacker
       (Stone-Skin-Counter — wer den Riesen schlägt wird selbst getroffen)
```

**Funktion:** Pure-STUN Setup-Tank. Klare Identität: Jötunn schlägt nicht, er **HÄLT**. Sein Giant-Slam immobilisiert Gegner, sein Riesen-Körper schluckt Damage. Lv 2 Aura macht ihn zum **Battle-Setter** — Allies in seiner Nähe profitieren massiv von seinen Stuns. Parallelt Kappa (Yokai) als Pure-Control-Tank, aber STUN-flavored statt SLOW.

---

## T5 — Thor — Fighter [Nordic]

**Vibe:** Thor — Donner-Gott, Sohn Odins, schwingt Mjölnir den Hammer. Iconic für Lightning-Strikes, Hammer-Schläge, Sturm-Beschwörung. Der mächtigste Wikinger-Gott für direkte Kämpfe. In Pop-Kultur (Marvel) und Edda gleichermaßen mächtig.

```
HP: 720 | Range: 1 | Mana: 100 | CD: 8s | Target: Highest_Threat
Action: 95 Damage & Stun 60 Ticks (1s)
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + STUN  (Compound — Mjölnir-Thunder)

Passive (Base-Kit): ON_KILL → +5 Damage for this fight (stacks, Mjölnir-Hunger)
                    (Mjölnir wird mit jeder zerschmetterten Seele tödlicher, ab Tick 1)

Lv 2 = +150 HP & +25 Damage
Lv 3 = +30 Ticks Stun Duration (auf 1.5s)
Lv 4 = Unlock Active: "Donner-Erweckt" — Spend 80 Mana →
       Damage 80 + Stun 1.5s to 3 NEAREST_N enemies (AoE-Mjölnir-Strike)
Lv 5 = vs. STUNNED-Target → +50% Action Damage (Self-Combo — own stun feeds damage)
Lv 6 = ON_ALLY_DEATH → next Action guaranteed Crit + Stun 2s
       (Avenger's-Strike — die Wut über gefallene Brüder energiet Mjölnir)
Lv 7 = +1 Action Target on regular Action
…
Lv 8 = -1s Cooldown (auf 7s) & ON_KILL → next action guaranteed Crit
```

**Funktion:** Pure-Nordic T5-Anker. Mjölnir-Hunger Base-Kit-Stacking macht ihn snowballend bei Kill-Cascade. Self-Combo (Lv 5) via own-Stun + Lv 6 Avenger's-Strike (Honor-Bond Pattern). AoE-Active für Multi-Target-Burst. Late-Game Win-Condition für Pure-Nordic-Runs.

---

## Build-Paths

**Pure-Nordic-Run** (kein Bridge-Reliance):
Core: Einherjar, Skald, Berserker, Valkyrie, Völva, Jötunn, Thor (alle 7). Spielt sich als **Rage-Honor-Cascade-Run** — Combat-Stress (erlittene Hits, gefallene Allies) stackt jede Unit kontinuierlich. Völva + Jötunn liefern Stun-Setup, Berserker + Thor finishen, Einherjar + Valkyrie schützen und heilen. Honor-Bond-Trigger (Lv 2 bei mehreren Units) machen Pure-Nordic resilient — selbst wenn Allies fallen, gewinnt das Team Stärke.

**Nordic + Xianxia** (Stun-Damage-Cascade):
Core: Völva + Jötunn + Thor + **Lei Tian** (Xianxia, vs.-STUNNED +50%) + **Tian Mo** (Xianxia, vs.-STUNNED Double-Damage). Nordic generiert massenhaft Stuns, Xianxia-Crit-Carrys (Lei Tian Crit-Scaler, Tian Mo COMBAT_START AoE-Stun) explodieren durch Crit-vs-Stun-Conditions. Bai Mei's universal CDR-Hub beschleunigt das gesamte Roster.

**Nordic + KMR** (Honor-Awakening):
Core: Berserker (DAMAGE+STUN, Rage) + Jin-Woo (KMR, vs.-STUNNED via Domain) + Hyun-Sung (KMR, Paladin-Shield) + Skald (Heal+Haste). Skald's Funeral-Song-Heal-Burst harmoniert mit KMR's Awakening-Cascade. Berserker's Rage-Stacking + Jin-Woo's Monarch's Hunger sind beide Base-Kit-Scaling — sie wachsen synchron.

**Nordic + Yokai** (Maximum-Control):
Core: Jötunn + Völva + Yokai's Kappa/Tanuki/Tengu. Maximum-STUN/SLOW-Layer-Combo. Targets können kaum agieren. Berserker und Yokai's Kitsune finishen die hilflosen Ziele.

**Nordic als Universal-Splash:**
- 1× Skald = Cheap Heal+Haste-Splash für jedes Team mit HASTE-Triggers (Junger Meister, etc.)
- 1× Jötunn = T4 Stun-Tank-Splash für Stun-Combo-Builds
- 1× Valkyrie = Heal+Shield Support-Splash
- 1× Thor = T5 Stun-Burst-Splash

**Cross-Theme-Synergie-Triggers für andere Themes:**
- vs. STUNNED-Target: Lei Tian (Xianxia, +50% Damage), Tian Mo (Xianxia, Double-Damage), Jin-Woo (KMR), Oni (Yokai, +50% via own stun)
- ON_ALLY_DEATH-Triggers: Dämonen-Cultivator (Xianxia, +Cult+Damage), Sekten-Patriarch der Rückkehr (KMR, Awakening), Han-Bin (KMR, Awakening) — alle profitieren von Nordic-Hochsterblichkeits-Gameplay

---

## Engine-Bedarfs-Zusammenfassung

**Neue SimChampion-Felder:** keine
**Neue UnitData-Felder:** keine
**Neue AbilityData-Felder:** keine
**Neue Trigger:** keine
**Neue Effects:** keine
**Erweiterte Conditions:** keine

**Nordisch ist das vierte Zero-Engine-Extension-Theme in Folge** (nach Wuxia, Chin.Myth, Yokai). Alle Mechaniken nutzen existing Engine-Bits (STUN, SHIELD, HEAL, HASTE, SLOW, DAMAGE, Crit, ON_HIT_RECEIVED, ON_ALLY_DEATH, condition_self_hp_pct_below, condition_target_keyword, STAT_BONUS, RunModifierManager).

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md)
- Cross-Theme-Konsumer der Nordic-STUN-Stacks:
  - Xianxia: Lei Tian (vs.-STUNNED +50%), Tian Mo (vs.-STUNNED ×2)
  - KMR: Jin-Woo (post-Awaken vs.-STUNNED)
  - Yokai: Oni (vs.-STUNNED +50%)
- Cross-Theme-Konsumer der Nordic-ON_ALLY_DEATH-Triggers:
  - Xianxia: (Gui Sha im Expansion-Pool — bei Re-Integration als ON_ALLY_DEATH-Bridge nutzbar)
  - KMR: Sekten-Patriarch der Rückkehr (Awakening), Han-Bin (Awakening)
- Engine-Extensions (alle Reuse): [../units.md](../units.md) §13 Theme-System

**Mythologische Inspirationen:**
- Norse-Mythologie: *Poetische Edda*, *Prosa-Edda* (Snorri Sturluson)
- Wikinger-Sagas: *Egil's Saga*, *Njál's Saga*, *Völsunga Saga*
- Moderne Pop-Kultur: Marvel Thor (Comics + Filme), *Vikings* (Serie), *God of War* (Game-Franchise)
