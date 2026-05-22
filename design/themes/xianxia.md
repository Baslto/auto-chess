# Xianxia

**Theme-Größe:** Groß (16 Units, davon 4 non-human + 2 Absurd-Cross) — *getrimmt + Migrations + 2 Retrofit-Cross*
**Primary Keyword:** DAMAGE (9/16 = 56%) · SHIELD secondary (4/16)
**Tags:** `Xianxia`
**Bridges:** Wuxia (3 Units via Migrations), Roboter (Mecha-Cultivator), Memes (Office-Cultivator), Korean Murim Returner (2 Units)
**Engine-Cost:** **ZERO neue Engine-Bits.** "Cultivation" ist Flavor-Naming für STAT_BONUS-Stacking via Keyword-Triggers — kein eigener Counter, keine eigenen Effects.

---

## Theme-Identität

**Vibe:** Daoistische Schwertheilige, Sekt-Patriarchen, Himmelsblitze, Pillen-Alchemisten, junge Genies, Heaven's Tribulation. Webnovel-Logik: *"Ich brauche nur Zeit, dann werde ich unbesiegbar."* — Late-Game-Skalierung schlägt jedes Tempo-Theme, wenn man überlebt.

**Drei orthogonale Layer pro Unit** ([Guideline §2](_guideline.md#2-drei-layer-architektur-pro-unit)):
1. **Keyword-Identität** — Action-Keywords + Condition-Synergien (Cross-Theme-Bridges)
2. **In-Fight-Scaling-Pfad** — meist `ON_X → +N Stat for this fight (stacks)` via STAT_BONUS duration=0, flavored als "Cultivation-Wachstum"
3. **Permanente Buffs** — run-scope-Wachstum via `RunModifierManager` (M19), getriggert durch `Per N action_count`, `ON_KILL`, `BATTLE_END if condition`

---

## "Cultivation" als Flavor (Post-Refactor)

**Cultivation hat keinen eigenen Engine-Counter mehr.** Was früher als "Cultivation Stacks" beschrieben war, ist mechanisch jetzt **STAT_BONUS-Stacking via Keyword-Triggers** — exakt der gleiche Gameplay-Feel, aber Zero-Engine-Extension.

**Vorher (theme-spezifisch):**
```
Cultivation Scaler: +1 Damage per Stack
ON_CRIT → +2 Cultivation Stacks
```

**Nachher (keyword-basiert):**
```
Passive (Base-Kit): ON_CRIT → +2 Damage for this fight (stacks)
                    via STAT_BONUS duration=0
```

**Stack-Stat-Variety pro Unit** — jede Unit hat einen eigenen Scaling-Stat statt eines geteilten Cult-Counters:
- Su Yi: +Damage per Crit
- Tie Yi: +HP per Hit-Received
- Bai Mei: +Heal-Value per Ally-Heal
- Long Yan: +Burn-Value per Burn-Tick
- Lei Tian: +Crit Chance per Stun-Applied
- Office-Cultivator: +Shield-Value per Tick

**Permanente Buffs (run-scope):** Jede Unit hat mindestens einen Pfad zu permanenten Stats über `RunModifierManager`. Trigger sind generisch (`Per N action_count`, `ON_KILL`, `BATTLE_END if condition`) — kein "Per X Cult Stacks gained".

**Engine-Bits genutzt** (alle generisch, geteilt mit anderen Themes):
- `themes: PackedStringArray` auf UnitData
- STAT_BONUS Effect mit `duration=0` (in-fight Stacking)
- `BATTLE_END` Trigger
- `ACTION_TRIGGER` Effect (Pattern-C, max 1×/Tick)
- Generic Counter-Felder (`action_count`, `crit_count`, `kill_count`, `hit_received_count`)
- Theme-Filter in Trigger-Conditions (für Cross-Theme-Bridges)

---

## Roster — 16 Units

| # | Tier | Name | Class | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|
| 1 | T1 | Tie Yi | Tank | Xianxia | SHIELD (pure) | A (passive Hit) |
| 2 | T2 | Su Yi | Assassin | Xianxia | DAMAGE (Crit) | A (ON_CRIT) |
| 3 | T1 | Fu Yan | Carry | Xianxia | BURN | A (ON_ACTION) |
| 4 | T1 | **Ling Shou** 🐯 | Carry | Xianxia | DAMAGE | A (Beast-Bond) |
| 5 | T3 | Gang Shen | Tank | Xianxia | DAMAGE + SHIELD | C (Self-Echo @ Lv 8) |
| 6 | T3 | Yao Shi ⚗️ | Support | Xianxia (ex-Wuxia) | HEAL + POISON | A (Heretic-Mastery) |
| 7 | T3 | **Jian Ling** ⚔️ | Carry | Xianxia | DAMAGE (Crit) | A (ON_CRIT) |
| 8 | T2 | **Mecha-Cultivator** 🤖⚔️ | Fighter | Xianxia + **Roboter** | DAMAGE + SHIELD | A (Mech-Damage-Conversion) |
| 9 | T4 | Lei Tian | Carry | Xianxia | DAMAGE + STUN | A (Stun-Cult) |
| 10 | T4 | Bai Mei | Support | Xianxia | HEALING + HASTE | **B (Chain-Hub)** |
| 11 | T2 | **Office-Cultivator** 💼 | Support | Xianxia + **Memes** | SHIELD (pure) | A (Overtime-Grind + Mentorship) |
| 12 | T3 | **Fenghuang** 🔥🦅 | Carry | Xianxia (ex-Chin.Myth, non-human) | BURN (pure) | A (Rebirth + Burn-Spread) |
| 13 | T5 | Long Yan | Carry | Xianxia | BURN (pure) | — |
| 14 | T4 | Tian Jian | Fighter | Xianxia | DAMAGE (Crit) | — (Kill-Refund) |
| 15 | T5 | Tian Mo | Fighter | Xianxia + KMR | DAMAGE + STUN | C (Action-Trigger) |
| 16 | T5 | **Qinglong** 🐉 | Fighter | Xianxia (ex-Chin.Myth, non-human) | DAMAGE + BURN | A (Dragon-Burn-Combo) |

**Class-Verteilung:** Carry 6 · Tank 2 · Support 3 · Fighter 4 · Assassin 1 — alle 5 Classes vertreten
**Non-human Units (4/16):** Ling Shou, Jian Ling, Fenghuang, Qinglong
**Absurd-Cross-Units (2):** Mecha-Cultivator (Xianxia + Roboter), Office-Cultivator (Xianxia + Memes)

**Cooldown-Spread:** 2 · 3 · 4 · 5 · 5 · 5 · 6 · 6 · 6 · 7 · 7 · 8 · 12 — 7 distinkte CDs, divers.

---

## T1 — Tie Yi — Tank [Xianxia]

```
HP: 360 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: 12 Damage & Shield 10 (self)
Keywords: DAMAGE + SHIELD  (Compound, Shield via ally_target_mode=SELF)

Passive (Base-Kit): ON_HIT_RECEIVED → +6 HP for this fight (stacks, Body-Cultivation)
                    via STAT_BONUS duration=0

Lv 2 = Unlock Passive 2: +2 Shield-Value per Hit-Received-Stack (additional scaling)
Lv 3 = +50 HP & +4 Shield Value
Lv 4 = +50 HP & +5 Damage
Lv 5 = Unlock Passive 3: Per 10 hit_received_count → +20 permanent HP
       (run-scope, cap +100, Body-Hardening)
Lv 6 = While Shielded → +20% Action Damage (mini-Synergy zu Gang Shen)
…
Lv 8 = ON_SHIELD_BREAK → +10 permanent HP (run-scope, cap +50)
```

**Funktion:** Cheap T1 Tank — der frische Body-Cultivation-Anwärter. Frühspiel-Frontline ohne dass Spieler auf Gang Shen (T3) warten muss. Permanenter HP-Wachstum über Run-Länge — Tie Yi wird mit jedem Fight zur stärkeren Wand. Synergy-Pfad zu Gang Shen: gleiche Shielded-Damage-Mechanik, gleiches Hit-basiertes Body-Cultivation-Stack-Wachstum.

---

## T2 — Su Yi — Assassin [Xianxia]

```
HP: 240 | Range: 1 | Mana: / | CD: 2s | Target: Highest_Threat
Action: 10 Damage
Crit: 15% | Crit Damage: 200%
Keywords: DAMAGE

Passive (Base-Kit): ON_CRIT → +2 Damage for this fight (stacks, Sword-Insight-Cultivation)
                    via STAT_BONUS duration=0

Lv 2 = Unlock Passive 2: ON_CRIT → +1 permanent Damage (run-scope, cap +20)
Lv 3 = +8 Damage
Lv 4 = vs. POISON-Target → +50% Crit Damage
Lv 5 = +15% Crit Chance & Per 5 crit_count → -1 Tick own Cooldown (in-fight CDR-Stack via STAT_BONUS)
Lv 6 = Unlock Passive 3: ON_CRIT → CDR 12 Ticks (0.2s) auf adjacent Ally
       (Chain-Cascade — Pattern B!)
…
Lv 8 = ON_CRIT → +3 Damage for this fight (statt +2, upgrade Base-Kit-Scaling)
```

**Funktion:** Maschinengewehr-Crit-Carry (2s CD!). Pro Crit baut er Damage-Stacks (flavored als "Cultivation") + permanenten Damage + chained CDR an adjacent Allies (verdrahtet mit Bai Mei und Lei Tian). Wuxia-Poison-Crit-Combo-Finisher.

---

## T1 — Fu Yan — Carry [Xianxia]

```
HP: 220 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Burn 2
Keywords: BURN

Passive (Base-Kit): Per 5 action_count → +1 Burn-Value for this fight (stacks, Phoenix-Sect-Cultivation)
                    via STAT_BONUS duration=0

Lv 2 = Unlock Passive 2: ON_ACTION → +0.2s Haste self (self-tempo-cultivation)
Lv 3 = +1 Burn Stack on Action
Lv 4 = vs. BURN-Target → +1 extra Burn (refresh-Spread)
Lv 5 = +50 HP & ON_BURN_DEALT (by self) → +1 permanent Burn-Value (run-scope, cap +5)
Lv 6 = +1 Burn Stack on Action
…
Lv 8 = +1 Action Target
```

**Funktion:** T2-BURN-Access — cheap BURN-Carry für Frühspiel. Phönix-Sekt-Apprentice-Flavor → leitet zu Fenghuang/Long Yan/Qinglong T4-T5 Burn-Builds. Skaliert Burn-Value über action_count statt eines geteilten Cult-Counters.

---

## T1 — Ling Shou (灵兽 Spirit Beast) — Carry [Xianxia]

**Vibe:** Gebondetes Tier — Tiger-, Wolf-, oder Schlangen-Geist der mit Xianxia-Kultivatoren kultiviert. Klassischer Companion-Beast aus jedem Cultivation-Roman (z.B. Da Bai aus Battle Through The Heavens, Xiao Hei aus diversen Novels).

```
HP: 260 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 16 Damage
Keywords: DAMAGE

Passive (Base-Kit): ON_ACTION → +1 Damage for this fight to nearest Ally (stacks, Beast-Bond)
                    via STAT_BONUS duration=0 on ally — füttert den Master, nicht sich selbst

Lv 2 = Unlock Passive 2: ON_ACTION → +1 Damage for this fight to self (jetzt both — Self-Cultivation)
Lv 3 = +50 HP & +6 Damage
Lv 4 = +5% Crit Chance
Lv 5 = ON_KILL → +2 Damage for this fight to nearest Ally (additional burst-feed)
Lv 6 = +1 Action Target on Action
…
Lv 8 = ON_KILL → +1 permanent Damage to nearest Ally (run-scope, cap +15)
       (Beast-Loyalty: empowers its master through the run)
```

**Funktion:** T2 Beast-Companion-Carry. Pure DAMAGE mit Ally-Feed-Damage-Stacking. Spielt sich wie ein Pet das den nächsten Xianxia-Ally massiv stärkt. Stand-alone bei Lv 2+ wenn er auch sich selbst feedet. Synergiert besonders gut mit Self-Scalern (Lei Tian, Long Yan) die durch externe Stat-Buffs explodieren.

---

## T3 — Gang Shen — Tank [Xianxia]

```
HP: 480 | Range: 1 | Mana: / | CD: 7s | Target: Highest_Threat
Action: 32 Damage & Shield 25 (self)
Keywords: DAMAGE + SHIELD  (Compound, Shield via ally_target_mode=SELF)

Passive (Base-Kit): ON_HIT_RECEIVED → +8 HP AND +1 Damage for this fight (dual-stacks, Iron-Body-Cultivation)
                    via STAT_BONUS duration=0

Lv 2 = Unlock Passive 2: While Shielded (shield > 0) → +50% Action Damage
Lv 3 = +80 HP
Lv 4 = +12 Damage & +10 Shield Value
Lv 5 = ON_SHIELD_BREAK → STAT_BONUS self (duration=0) +40 HP AND +5 Damage (Eisenleib-Breakthrough)
Lv 6 = Per 5 hit_received_count → +20 permanent HP (run-scope, cap +80, Run-Body-Hardening)
Lv 7 = +80 HP
Lv 8 = Base-Kit upgraded: ON_HIT_RECEIVED → +12 HP (statt +8) &
       ON_SHIELD_BREAK → ACTION_TRIGGER self (Pattern-C, max 1× pro Fight)
```

**Funktion:** Self-Shielding Tank-Striker mit Shield-Damage-Synergie. Eisenleib-Training: erlittene Hits = Dual-Stat-Stacks (HP+Damage). Permanenter HP-Wachstum via hit_received_count macht ihn run-langfristig zur unverwüstlichen Mauer. Lv 8 One-Shot-Self-Echo bei Shield-Break als Pattern-C-Chain.

---

## T3 — Jian Ling (剑灵 Sword Spirit) — Carry [Xianxia]

**Vibe:** Schwebende sentiente Klinge — Geist innerhalb eines uralten Schwerts, dessen Seele über Jahrtausende kultiviert hat. Existiert ohne Körper, attackiert mit purer Schwert-Intention. Klassischer Cultivation-Trope (z.B. Schwert-Heart-Geister aus *A Will Eternal*, *I Shall Seal The Heavens*).

```
HP: 220 | Range: 2 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 25 Damage
Crit: 25% | Crit Damage: 200%
Keywords: DAMAGE

Passive (Base-Kit): ON_CRIT → +2 Damage AND +1 Crit Chance for this fight (dual-stacks, Sword-Spirit-Cultivation)
                    via STAT_BONUS duration=0

Lv 2 = Unlock Passive 2: ON_CRIT → +1 Crit Damage (= +0.1% via Ticks) for this fight (stacks)
Lv 3 = +12 Damage
Lv 4 = +10% Crit Chance
Lv 5 = ON_CRIT → +1 permanent Crit Damage (= +0.1%, run-scope, cap +30 Ticks = +3%)
Lv 6 = +12 Damage & +5% Crit Chance
…
Lv 8 = ON_KILL → next 2 Actions guaranteed Crit (+2 crit_guaranteed_charges)
```

**Funktion:** T3 Crit-Carry ohne menschlichen Körper. Range 2 (schwebt vor Frontline). High Crit-Base + Triple-Stat-Crit-Scaling (Damage + Crit Chance + Crit Damage). Kein-HP-low-Profil dafür hohe Damage-Output. Synergiert mit Bai Mei (CDR-Aura beschleunigt Crit-Spam) und Su Yi (Crit-Build-Cluster).

---

## T2 — Mecha-Cultivator 🤖⚔️ — Fighter [Xianxia + Roboter] *(Absurd-Cross)*

**Vibe:** **CROSS zu Roboter.** Ex-Cultivator der durch einen Tribulations-Unfall halb-mechanisiert wurde. Mech-Arm mit Qi-Conduit-Cables. Cultiviert via Power-Cells statt Meditation. Absurd-Bridge zwischen Xianxia-Mythologie und Sci-Fi-Tech.

```
HP: 380 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: 30 Damage & Shield 18 (self)
Keywords: DAMAGE + SHIELD  (Compound — Mech-Fist + Power-Cell-Armor)

Passive (Base-Kit): ON_HIT_RECEIVED → +2 Damage AND +5 HP for this fight (dual-stacks, Mech-Damage-Conversion)
                    via STAT_BONUS duration=0 — Power-Cell-Charge

Lv 2 = Unlock Passive 2: ON_ACTION → +1 Damage AND +3 HP for this fight to nearest Ally
       (Tech-Boost-Aura — parallels BOOST-3 Roboter, Mech-Cultivator füttert andere via Tech-Energy)
Lv 3 = +60 HP & +10 Damage
Lv 4 = +5 Shield Value
Lv 5 = Unlock Active: "Mech-Override" — Spend 50 Mana → 200% Action Damage + Shield 30 self
       (once_per_fight: false, regular mana-gated active)
Lv 6 = ON_KILL → +1 permanent Damage AND +1 permanent Shield-Value (run-scope, cap +20/+10)
Lv 7 = +1 Action Target on Action
…
Lv 8 = ON_SHIELD_BREAK → ACTION_TRIGGER self (Mech-Recoil-Burst, Pattern-C, max 1× per Fight)
```

**Funktion:** **Erste Xianxia-Roboter-Bridge.** Hit-basierte Dual-Stat-Stacks (Damage+HP) + Tech-Boost-Aura zu adjacent Allies macht ihn zum Xianxia-Roboter-Combo-Pivot. Synergiert mit BOOST-3 (Robots), Cure Cyber (MG), Stonks-Man (Memes) — Tech-Energy als Cross-Theme-Resource.

---

## T4 — Lei Tian — Carry [Xianxia]

```
HP: 320 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 28 Damage & Stun 1s
Crit: 10% | Crit Damage: 250%
Keywords: DAMAGE + STUN  (Compound)

Passive 1 (Base-Kit): ON_ENEMY_STUNNED (durch self oder Ally) → +1 Damage AND +1 Crit Chance for this fight (dual-stacks, Donner-Cultivation)
                       via STAT_BONUS duration=0
Passive 2 (Base-Kit): vs. STUNNED-Target → +50% Action Damage  (Self-Chain — Stunt selbst, profitiert sofort!)

Lv 2 = Unlock Passive 3: ON_KILL → +5 permanent Damage (run-scope, cap +30)
Lv 3 = +60 HP & +1s Stun Duration (auf 2s)
Lv 4 = +14 Damage
Lv 5 = +5% Crit Chance
Lv 6 = +1 Action Target
Lv 7 = ON_CRIT → +1 Damage for this fight (stacks — Crit-Loop-Cultivation)
…
Lv 8 = Base-Kit upgraded: Passive 1 → +2 Damage AND +2 Crit Chance per Stun-Applied
```

**Funktion:** Crit-Carry mit Self-Stun-Chain — er stunnt selbst, gewinnt dann Damage-Bonus gegen Stunned. ON_ENEMY_STUNNED-Trigger (works with Tian Mo's AoE-Stun) macht ihn zum Massive-Stack-Gewinner. Permanenter Damage-Wachstum pro Kill. Cross-Theme zu Yokai (Curse), Greek (Petrify) — alle Stun-Themes feeden seine Stack-Cultivation.

---

## T4 — Bai Mei — Support [Xianxia]

```
HP: 540 | Range: 3 | Mana: 70 | CD: 8s | Target: Lowest_HP_Xianxia_Ally
Action: Heal 38 & Haste 2s
Keywords: HEALING + HASTE  (Compound)

Passive 1 (Base-Kit): EVERY_N_TICKS 300 (5s) → +1 Heal-Value AND +6 Ticks Haste-Duration for this fight to all Allies (Universal-Qi-Aura)
                       via STAT_BONUS duration=0 on each Ally — Xianxia-Mentor-Aura
Passive 2 (Base-Kit): ON_ALLY_HASTED → +1 Heal-Value AND +1 Haste-Duration for this fight to that Ally
                       (chains mit eigener Haste-Action — Self-Combo)

Lv 2 = +100 HP & +10 Heal
Lv 3 = +0.5s Haste Duration
Lv 4 = Unlock Passive 3: ON_ALLY_ACTION (exkl. self) → CDR 6 Ticks (0.1s)
       auf random anderen Ally mit höchstem current_cooldown
       (Qi-Resonanz — CHAIN-HUB DES THEMES, Pattern B)
Lv 5 = Passive 1 Interval → 4s
Lv 6 = BATTLE_END if won → +1 permanent Heal to ALL Allies (run-scope, cap +5)
…
Lv 8 = Passive 3 CDR-Wert → 12 Ticks (0.2s)
```

**Funktion:** **Chain-Hub des Rosters (universal).** Tick-basierte Aura buffed jeden Ally (theme-agnostisch via STAT_BONUS). Qi-Resonanz-CDR (Pattern B): jede Ally-Action beschleunigt einen anderen Ally — funktioniert in Mixed-Builds genauso wie in Pure-Xianxia. BATTLE_END run-scope-Aura macht ihn zum Run-Long-Investment.

---

## T2 — Office-Cultivator 💼 — Support [Xianxia + Memes] *(Absurd-Cross)*

**Vibe:** **CROSS zu Memes.** Salaryman im grauen Anzug der während der Mittagspause am Schreibtisch Tai-Chi-Formen übt und während der 996-Überstunden heimlich Qi grindet. Aktentasche als Schild-Werkzeug, Krawatte wie ein Daoist-Gürtel. Der Cultivation-Manhua trifft auf den Salaryman-Manga. *"Mein Boss ist mein Heaven's Tribulation."*

```
HP: 320 | Range: 3 | Mana: / | CD: 6s | Target: Lowest_HP_Ally
Action: Shield 22  (Aktentaschen-Block)
Keywords: SHIELD  (pure)

Passive (Base-Kit): EVERY_60_TICKS (1s) → +2 Shield-Value for this fight (self, stacks, Overtime-Grind-Cultivation)
                    via STAT_BONUS duration=0
                    (Office-Cultivator grindet Qi während des Fights — Overtime-Mentality, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_SHIELD_GIVEN → +2 Shield-Value for this fight to Target-Ally
       (Mentorship-Coaching — Senior überträgt Wissen an Junior)
Lv 3 = +40 HP & +5 Shield Value
Lv 4 = Per 10 action_count → +5 permanent Shield Value
       (run-scope, cap +30, Career-Promotion)
Lv 5 = EVERY_60_TICKS Passive upgraded: zusätzlich CDR 6 Ticks (0.1s) auf random Ally
       (Productive-Office-Aura — Pattern B Chain-Beitrag)
Lv 6 = +60 HP & +1 Action Target on Action (Multi-Briefing)
…
Lv 8 = COMBAT_START: STAT_BONUS self (duration=0) +30 Shield-Value (10-Years-of-Overtime — instant Career-Boost bei Fight-Start, äquivalent zu 15 Tick-Stacks)
```

**Funktion:** T4 Slow-Burn Support-Hub. Grindet kontinuierlich Shield-Value-Stacks ohne externe Trigger (passive über Zeit) — Salaryman-Overtime-Logik gemechanisiert. Career-Promotion-Trope als Run-Snowball mit permanentem Shield-Value-Wachstum. Bridge zu Memes via absurde "Salaryman-cultiviert-im-Großraumbüro"-Image. Zweite Tick-basierte Stacking-Engine neben Bai Mei — Pure-Theme-Snowball-Pfad gewinnt eine konsistente Tick-Quelle, die unabhängig von Crit/Kill/Hit-Triggern feuert.

---

## T5 — Long Yan — Carry [Xianxia]

```
HP: 620 | Range: 2 | Mana: 80 | CD: 6s | Target: Highest_Threat
Action: Burn 5  (Dragon's Breath)
Keywords: BURN  (pure — Drache atmet reine Flammen, kein Klingen-Damage)

Passive 1 (Base-Kit): Per 5 action_count → +1 Burn-Value for this fight (stacks, Dragon-Breath-Cultivation)
                       via STAT_BONUS duration=0
Passive 2 (Base-Kit, Lv 4): vs. BURNING-Target → next Action +2 extra Burn Stacks (Self-Combo)

Lv 2 = +100 HP
Lv 3 = +1 Burn Stack on Action (base auf Burn 6)
Lv 4 = Unlock Passive 2 (above)
Lv 5 = Unlock Passive 3: Per 10 burn_dealt_count → +1 permanent Burn-Value (run-scope, cap +5, Dragon-Soul-Cultivation)
Lv 6 = Unlock Active (Mana 80): AoE Burn (current_burn_value + 3) to ALL_ENEMIES in Range 3
       & Shield self (action_count × 4) — Drache rasiert das Feld + härtet sich aus geleisteter Arbeit
…
Lv 8 = Per 5 action_count → +2 Burn-Value (statt +1, upgrade Base-Kit-Scaling)
```

**Funktion:** Pure-BURN Late-Game DPS-Skaler. Long Yan ist mit einem Drachen-Geist fusioniert — seine Magie ist 100% Drachen-Feuer. Self-Burn-Spread-Combo (Lv 4): seine eigenen Burns triggern +2 extra Stacks next Action — exponentielles Burn-Stack-Wachstum. Per-Action-Burn-Value-Stacking macht ihn bei 30 Actions zu Burn 11 pro Action statt 5. Active konvertiert action_count in AoE-Burn-Burst.

---

## T4 — Tian Jian — Fighter [Xianxia]

```
HP: 700 | Range: 1 | Mana: 90 | CD: 5s | Target: Highest_Threat
Action: 110 Damage
Crit: 25% | Crit Damage: 250%
Keywords: DAMAGE

Passive 1 (Base-Kit): EVERY_N_TICKS 120 (2s) → +3 Damage AND +1 Crit Chance for this fight (dual-stacks, Heaven-Sword-Cultivation)
                       via STAT_BONUS duration=0
Passive 2 (Base-Kit): vs. Target HP < 50% → next Action guaranteed Crit (consumes crit_guaranteed_charge, one per Tick)

Lv 2 = +150 HP
Lv 3 = +30 Damage
Lv 4 = Unlock Active (Mana 90): Heaven-Sword-Strike — Damage zu Target = (action_count × 12) + 100% Action Damage
       (Mana-gated burst, scales with own Actions performed this fight)
Lv 5 = Unlock Passive 3: ON_CRIT → +2 Ticks permanent Crit-Damage (run-scope, cap +50 Ticks = +5%)
Lv 6 = ON_KILL → next Active fires for free (no Mana cost — Kill-Refund-Cascade)
…
Lv 8 = +5% Crit Chance & Active Damage = (action_count × 18) + 150% Action Damage
```

**Funktion:** Pure-Xianxia-T5-Anker (kein Bridge). Single-Target-Burst-Profil als Kontrast zu Tian Mo's AoE-Stun-COMBAT_START. Lv 6 Kill-Refund macht ihn zum Cascade-Carry — er killt → next Active gratis → killt → next gratis → kaskadiert. Macht Pure-Xianxia-Runs ohne T5-Bridge-Dependency möglich.

---

## T5 — Tian Mo — Fighter [Xianxia + Korean Murim Returner]

```
HP: 780 | Range: 1 | Mana: 100 | CD: 12s | Target: Highest_Threat
Action: 220 Damage & Stun 1s  (Heaven's Strike)
Crit: 20% | Crit Damage: 250%
Keywords: DAMAGE + STUN  (Compound)

Passive 1 (Base-Kit, COMBAT_START): STAT_BONUS self (duration=0): +60 Damage AND +30 Crit Chance AND +60 Ticks Crit-Damage
                                     ("Heavenly-Demon-Returned-at-Peak" — die Cultivation der vergangenen 1000 Jahre, ab Tick 0 aktiv)
Passive 2 (Base-Kit): vs. STUNNED-Target → Action Damage doubled (×2) (Self-Chain + Cross-Theme)

Active (Base-Kit, COMBAT_START): Lightning zu ALL_ENEMIES = 150 Damage & STUN all enemies 1s
                                  (AoE-Opening-Burst, fires automatically on Combat-Start)

Lv 2 = +150 HP
Lv 3 = +50 Damage
Lv 4 = Unlock Passive 3 (COMBAT_START): +1 permanent Damage to ALL Allies (run-scope, cap +10, Returner-Aura — bewusst thematic_filter: theme=KMR/Xianxia)
Lv 5 = -2s Cooldown (auf 10s)
Lv 6 = Active fires twice (start + tick 360 — Second-Lightning-Strike)
Lv 7 = ON_KILL → ACTION_TRIGGER auf random Ally (Pattern-C, max 1× pro Tick — Kill-Cascade-Anker)
…
Lv 8 = COMBAT_START Passive 1 upgraded: +120 Damage AND +50 Crit Chance AND +100 Ticks Crit-Damage
       & Active Damage → 250 Damage
```

**Funktion:** Endgame-Anker mit Heaven's-Strike-CD-Profil (12s, massive Action). COMBAT_START-Burst eröffnet jeden Fight mit massivem Self-Stat-Buff + AoE-Lightning + AoE-Stun → triggert Lei Tian-Synergie + eigene Stun-Double-Damage. Lv 4 run-permanent-Aura macht ihn zur Run-Investition. Lv 7 Pattern-C-Chain (ACTION_TRIGGER) löst Kill-Cascade aus. KMR-Bridge ("ich kehrte zurück mit voller Kraft" = COMBAT_START-Always-Awakened-Pattern, das auch KMR-Cross-Builds als ON_ALLY_ONCE_PER_FIGHT_FIRED-Trigger feedet).

---

## Build-Paths (Xianxia + Bridges)

**Pure-Xianxia-Run** (kein Bridge-Reliance):
Core: Tie Yi + Gang Shen (Tank-Pfad), Fu Yan, Lei Tian, Tian Jian, Ling Shou, Jian Ling, Fenghuang, Qinglong (non-human Carries), Office-Cultivator (Cult-Tick-Engine + Shield-Backbone). Spielt sich als langsame Cultivation-Cascade mit Damage-Burst-Spikes. Tank-Linie über T1 (Tie Yi pure-SHIELD) → T3 (Gang Shen Body-Cultivator) → T4 (Office-Cultivator Backline-Shield + Cult-Engine).

**Xianxia + Wuxia** (Sword-Poison-Crit):
Core: Su Yi + Bai Mei (Xianxia-Bridges) + Wuxia-Poison-Units. Crit-Damage-vs-Poison-Target wird zur Win-Condition. Su Yi's 2s CD spammt Crits → CDR-Cascade via Bai Mei.

**Xianxia + Xianxia** (Drachen-Burn):
Core: Fu Yan, Fenghuang (Rebirth), Long Yan, Qinglong — alle BURN-Carry-Cluster aus Cultivation/non-human-Drache+Phönix-Mix. Burn-Stack-Loop füttert Damage-Skaler. Self-Burn-Combo via vs.-BURNING-Conditions.

**Xianxia + Korean Murim Returner** (Power-Spike-Damage):
Core: Tian Mo + KMR Returner-Units. COMBAT_START-Burst + Mid-Fight-Power-Spikes definieren Tempo. Kill-Cascade via Tian Mo's Lv 7 ACTION_TRIGGER.

**Cross-Theme-Synergie-Triggers für andere Themes:**
- vs. BURN-Target: Long Yan (self-Combo) — pairs mit Phönix-/Burn-Themes
- vs. POISON-Target: Su Yi — Wuxia/Demonic Crit-Bridge
- vs. STUNNED-Target: Lei Tian, Tian Mo — Yokai/Greek/Slawisch
- While Shielded: Gang Shen — Celestial-Shield-Builds
- ON_ALLY_DEATH: (Gui Sha im Expansion-Pool — bei Re-Integration als Necromancer/Schwarm/Demonic-Bridge)
- ON_ALLY_HASTED: Bai Mei — alle Haste-Themes

---

## Engine-Bedarfs-Zusammenfassung — **ZERO theme-spezifische Engine-Bits**

Post-Refactor sind alle Xianxia-Mechaniken keyword-basiert. Es gibt **keine** `cultivation_stacks`, `CULTIVATION_GAIN`, oder Cultivation-Scaler-Felder mehr — was als "Cultivation" beschrieben wird, ist STAT_BONUS-Stacking via Keyword-Triggers.

**Generic Engine-Bits genutzt (geteilt mit allen Themes):**
- `themes: PackedStringArray` auf UnitData (Default [])
- Theme-Filter in Trigger-Conditions (`ally_theme_filter`, `target_theme_filter`)
- STAT_BONUS Effect mit `duration=0` für in-Fight Stacking
- `BATTLE_END` Trigger (für run-scope-Permanent-Buffs)
- `ACTION_TRIGGER` Effect mit Tick-Safety (Pattern-C, max 1×/Tick pro Unit)
- `once_per_fight: bool` Ability-Flag (für Rebirth, Threshold-Spike)
- `ON_ALLY_ONCE_PER_FIGHT_FIRED` Trigger (für Threshold-Cascade)
- Generic Counter auf SimChampion: `action_count`, `crit_count`, `kill_count`, `hit_received_count`, `burn_dealt_count`

**Refactor-Anwendung pro Unit:**
- Alte `Cultivation Scaler: +N <Stat> per Stack` → wird zu `Passive (Base-Kit): ON_<Trigger> → +N <Stat> for this fight (stacks)` via STAT_BONUS duration=0
- Alte `Per N Cultivation Stacks gained → +X permanent` → wird zu `Per N action_count / crit_count / kill_count → +X permanent` (RunModifierManager)
- "Cultivation" / "Cult-Stacks" bleiben als Flavor-Begriff in Beschreibungstexten erhalten

---

## Migrations-Units (von dissolved Wuxia + Chin.Mythologie)

### T3 — Yao Shi ⚗️ — Support [Xianxia] *(migriert von Wuxia)*

**Vibe:** Huang Yaoshi-inspirierter **Heretic-East / Apothecary Yellow**. Master der Peach-Blossom-Insel, beherrscht Medizin, Gifte, Musik-basierte Angriffe und unkonventionelle Techniken. Genie-niveau Polymath, halb-Heiler halb-Poisoner. Re-tagged als Xianxia — fits Pill-Master-Variante mit dunkler-Seite.

```
HP: 320 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally (Heal) / Highest_Threat (Poison)
Action: Heal 24 (ally) & Poison 2 (enemy)
Keywords: HEAL + POISON (Compound, dual-target)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value AND +0.2 Poison-Value (rounded down via every 5th stack) for this fight (stacks, Heretic-Mastery)
                    via STAT_BONUS duration=0 — Heal-Value-Stacking direkt; Poison-Value-Stacking durch Per-5-Action-Counter-Trigger

Lv 2 = +60 HP & +1 Poison Stack on Action
Lv 3 = +8 Heal
Lv 4 = ON_HEAL_ACTION → +1 Poison Stack on Random Highest_Threat enemy (Heretic-Doctor-Spread)
Lv 5 = vs. POISON ≥ 3-Target (any Wuxia/Xianxia-Ally) → +1 extra Poison Stack on action
       (Pressure-Point Resonance — Wuxia/Xianxia-wide Poison-Stack-Bonus)
Lv 6 = +1 Action Target on Poison
…
Lv 8 = BATTLE_END → +1 permanent Poison-Value to all Allies with POISON keyword (run-scope, cap +5)
```

**Funktion:** **Adds POISON-keyword zu Xianxia** — bisher hatte Xianxia kein POISON. Yao Shi schließt diese Lücke als einziger Support-Slot. Heal-Value-Stacking direkt via Heal-Action, Poison-Value-Wachstum durch Counter-Threshold.

---

### T3 — Fenghuang 🔥🦅 — Carry [Xianxia] *(migriert von Chin.Mythologie)*

**Vibe:** Fenghuang (凤凰) — Chinesischer Phönix, eternal-rebirth-creature. Migriert in Xianxia als **non-human Cultivation-Wesen** (Phönix-Geist der mit Cultivators interagiert). Pure-BURN mit Rebirth-Mechanik.

```
HP: 400 | Range: 3 | Mana: 60 | CD: 6s | Target: Highest_Threat
Action: Burn 5
Keywords: BURN (pure — Fire-Bird-Breath)

Passive (Base-Kit): ON_BURN_DEALT (by self) → +1 own Burn-Value for this fight (stacks, Phoenix-Flame-Growth)
                    via STAT_BONUS duration=0 — Phoenix-Flame wächst mit jedem Atem, ab Tick 1

Lv 2 = +1 Burn Stack on Action & +80 HP
Lv 3 = +1 Burn Stack on Action
Lv 4 = Unlock REBIRTH (Passive, once_per_fight):
       ON_HIT_RECEIVED with own HP < 20% →
       KEYWORD_APPLY HEALING target=SELF, value_from_caster_stat="max_hp", value_scale_percent=50
       & STAT_BONUS self (duration=0): +2 Burn Stack on Action
       (triggert ON_ALLY_ONCE_PER_FIGHT_FIRED — Rebirth-Moment als Cascade-Trigger für andere Threshold-Reactors)
Lv 5 = vs. BURNING-Target → next Action +1 extra Burn Stack (Phoenix-Fury Burn-Spread)
Lv 6 = Unlock Active (Mana 50): "Inferno-Wings" — AoE Burn 6 on ALL_ENEMIES in Range 2
Lv 7 = +1 Action Target
…
Lv 8 = REBIRTH-Heal increased to 75% of max_hp & ON_REBIRTH → +1 permanent Burn-Value (cap +5)
```

**Funktion:** T4 Pure-BURN-Carry mit signature **REBIRTH-Mechanik** (jetzt als generic `once_per_fight`-Pattern). Synergiert mit Fu Yan + Long Yan + Qinglong (Xianxia-Burn-Cluster). Burn-Value-Stacking via Self-Burn-Trigger. AoE-Active "Inferno-Wings". Rebirth feuert `ON_ALLY_ONCE_PER_FIGHT_FIRED` — KMR-Cross-Builds können darauf reagieren (z.B. Soo-Yeon Follower).

---

### T5 — Qinglong 🐉 — Fighter [Xianxia] *(migriert von Chin.Mythologie)*

**Vibe:** Qinglong (青龙) — Azure Dragon des Ostens, Wächter des Frühlings. Migriert in Xianxia als **non-human Cultivation-Drache**. Iconic Mount-Beast-Cultivator-Variante. Pure-Dragon-Burn-Damage.

```
HP: 700 | Range: 1 | Mana: 100 | CD: 7s | Target: Highest_Threat
Action: 80 Damage & Burn 3
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + BURN (Compound — Dragon-Breath)

Passive (Base-Kit): ON_BURN_DEALT → +3 Damage for this fight (stacks, Dragon-Roar-Cultivation)
                    via STAT_BONUS duration=0
Passive (Base-Kit, additional): Per 5 burn_dealt_count → +1 Burn-Value for this fight (Dragon-Soul-Burn-Stacking)

Lv 2 = +150 HP & +25 Damage
Lv 3 = +1 Burn Stack on Action & +10 Damage
Lv 4 = Unlock Active (Mana 80): "Roaring Sky-Flame" — Damage 100 + Burn 4 to 2 NEAREST_N enemies
Lv 5 = vs. BURNING-Target → +30% Action Damage (Dragon-Fury Self-Combo)
Lv 6 = ON_KILL → +5 permanent Damage (run-scope, cap +30)
Lv 7 = +1 Action Target on regular Action
…
Lv 8 = ON_KILL → next action guaranteed Crit & Active range → 3 enemies
```

**Funktion:** T5 DAMAGE+BURN Heavy-Hitter mit Dual-Stack-Cultivation (Damage per Burn + Burn-Value per Counter-Threshold). Pendant zu Long Yan (Dragon-Daoist Human-Cultivator) — Qinglong ist die echte Drachen-Variante. AoE-Active "Roaring Sky-Flame" für Multi-Target.

