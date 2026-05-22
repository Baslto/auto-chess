# Yokai

**Theme-Größe:** Mittel (7 Units, 100% non-human)
**Primary Keyword:** SLOW (6/7 = 86%)
**Tags:** `Yokai`
**Bridges:** 0 von Yokai-Seite (eigenständiges Japan-Cluster). Cross-Theme-Play via shared Keywords (SLOW liefert vs.-SLOWED-Conditions für andere Themes).

---

## Theme-Identität

**Vibe:** Japanische Geister, Dämonen, übernatürliche Wesen aus klassischer Folklore (Yokai-Pantheon), Anime/Manga (Inuyasha, Mononoke, Natsume's Book of Friends). Tricksters, Schamanen-Curses, Stealth-Magie, Shapeshifting. Im Gegensatz zum chinesischen Cluster (Cultivation/Sects) ist Yokai **Naturgeister + Folklore** — animistisch, nicht hierarchisch.

Kanonische Wesen:
- **Kappa (河童):** Wasser-Schildkröten-Yokai, Trickster und Wrestler
- **Tanuki (狸):** Marderhund-Yokai, Shapeshifter, Illusionist
- **Nure-onna (濡れ女):** Schlangen-Frau, charmant aber tödlich
- **Yurei (幽霊):** Rachegeist-Frau, oft tragisch
- **Kitsune (狐):** 9-Tail-Fuchsgeist, mächtigster Trickster, oft als Götterbote
- **Tengu (天狗):** Berg-Yokai-Krieger mit Vogel-Features
- **Oni (鬼):** Massiver Hörner-Dämon mit Eisenkeule, brutal

**Drei orthogonale Layer pro Unit:**
1. **Keyword-Identität** — SLOW-zentriert, mit Crit/HEAL/POISON/STUN Variationen
2. **In-Fight-Scaling-Pfad** — alle Units haben Base-Kit-Scaling ab Tick 1
3. **Permanente Buffs** — "Curse-Mastery" run-scope-Wachstum

---

## Yokai-Mechanik: Curse-Layer (Zero-Engine-Extension)

Wie Wuxia und Chin.Myth ist Yokai ein **Zero-Engine-Extension-Theme**. Alle Mechaniken nutzen bestehende Engine-Bits:

- **SLOW-Keyword** (existing) — Yokai-Units appliziieren SLOW als Curse
- **`condition_target_keyword: SLOW + condition_value_min: 1`** — "vs. SLOWED-Target → +X% Damage" Self-Combos
- **Crit-System (M15)** — Trickster-Yokai (Tanuki, Kitsune) nutzen hohe Crit-Chance
- **POISON** (Nure-onna), **HEAL** (Yurei), **STUN** (Oni) als sekundäre Keywords
- **Cross-Theme:** Andere Themes (Xianxia Donner-Cultivator, KMR Jin-Woo, Tian Mo) nutzen vs.-STUNNED-Conditions — Yokai-SLOW-Layer setzt diese Bedingungen mid-fight

**Build-Identität:** Yokai ist der **Curse-Layer** — er bindet, slowt, verflucht. Eigene Self-Combos (vs.-SLOWED-Damage-Boost) UND Cross-Theme-Synergie (SLOW als Vorbedingung für andere Themes).

**Permanent-Buff-Flavor:** "Curse-Mastery" — per-Slow-Apply oder per-Kill permanente Stat-Gewinne.

**Engine-Cost:** **ZERO neue Engine-Bits.**

---

## Roster — 9 Units

| # | Tier | Name | Class | Inspiration | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|---|
| 1 | T1 | Kappa 🐢 | Tank | Wasser-Schildkröten-Wrestler | Yokai | SLOW (pure) | A (Slow-HP-Scaling + Ally-Aura) |
| 2 | T2 | Tanuki 🦝 | Carry | Marderhund-Trickster | Yokai | SLOW + DAMAGE (Crit) | A (Crit-Stack) |
| 2.5 | T1 | **Inugami-Doge** 🐕👹 | Carry | Such-Yokai-Doge (Absurd-Cross) | Yokai + **Memes** | DAMAGE + POISON (Crit) | A (Curse-Spread) |
| 3 | T3 | Nure-onna 🐍 | Carry | Schlangen-Frau | Yokai | POISON + SLOW | A (Poison-Mastery) |
| 4 | T4 | Yurei 👻 | Support | Rachegeist-Frau | Yokai | HEAL + SLOW | A (Heal-Mastery) |
| 4.5 | T2 | **Pop-Idol-Kitsune** 🦊🎤 | Support | Mahou-Idol-Fuchs (Absurd-Cross) | Yokai + **Magical-Girls** | HASTE + SLOW | A (Encore-Energy + Fan-Aura) |
| 5 | T4 | Kitsune 🦊 | Assassin | 9-Tail Fuchsgeist | Yokai | SLOW + DAMAGE (Crit) | A (Crit-Power) |
| 6 | T3 | Tengu 🦅 | Fighter | Berg-Krieger, Wind-Magie | Yokai | SLOW + DAMAGE | A (Action-Stack) |
| 7 | T5 | Oni 👹 | Fighter | Hörner-Dämon mit Keule | Yokai | DAMAGE + STUN | A (Kill-Bloodlust) |

**Cooldown-Spread:** 2 · 3 · 4 · 5 · 5 · 6 · 8 — 6 distinkte CDs (sehr divers).

**Class-Verteilung:** Tank 1 · Carry 2 · Support 1 · Assassin 1 · Fighter 2 — **alle 5 Classes vertreten**.

**Keyword-Coverage:**
- SLOW: 6 (86%) — primary
- DAMAGE: 5 (compound) · STUN: 1 · POISON: 1 · HEAL: 1
- BURN/SHIELD/HASTE: 0

---

## T1 — Kappa 🐢 — Tank [Yokai]

**Vibe:** Kappa (河童) — Wasser-Schildkröten-Yokai. Trickster aber auch starker Ringer. Iconic für das Hineinziehen von Menschen ins Wasser. Hat eine Schale auf dem Rücken und ein Wasser-gefülltes Becken auf dem Kopf.

```
HP: 380 | Range: 1 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Slow 90 Ticks (1.5s)
Keywords: SLOW  (pure — Wrestler-Hold, kein Damage)

Passive (Base-Kit): ON_SLOW_APPLIED (by self) → +5 HP for this fight (stacks, Water-Spirit-Endurance)
                    (Kappa wird mit jedem geslowten Gegner zäher, ab Tick 1)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +20% Action Damage vs. SLOWED-Target
       (Wrestler-Hold — wenn Kappa fest hält, schlagen Gefährten in seiner Nähe härter)
Lv 3 = +60 HP & +30 Ticks Slow-Duration (auf 2s)
Lv 4 = +60 HP & ON_SLOW_APPLIED → also Slow next-nearest enemy (Multi-Grab)
Lv 5 = ON_KILL → +5 permanent HP (run-scope, cap +30)
Lv 6 = +1 Action Target on Action (Multi-Wrestler-Grab)
…
Lv 8 = +60 HP & ON_HIT_RECEIVED → Heal 5 (Water-Regen)
```

**Funktion:** Pure-Control-Tank-Identität — Kappa schlägt nicht, er HÄLT. Sein Wrestler-Grab immobilisiert Gegner, und seine Lv 2 Aura buffed alle adjacent Allies +20% Damage gegen seine geslowten Targets. Klassischer Setup-Tank ohne eigene Damage-Action. Base-Kit-HP-Scaling über Slow-Anwendungen macht ihn übers Match zur immer-stärkeren Wand.

---

## T2 — Tanuki 🦝 — Carry [Yokai]

**Vibe:** Tanuki (狸) — Marderhund-Yokai-Trickster. Bekannt aus japanischer Folklore und Ghibli-Filmen. Shapeshifter, Illusionist, schelmisch. Treffen oft als verkleidete Wanderer auf, mit großem Bauch und Hut. Crit-Carry mit Slow-Charm-Strikes.

```
HP: 240 | Range: 3 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 12 Damage & Slow 60 Ticks (1s)
Crit: 20% | Crit Damage: 200%
Keywords: SLOW + DAMAGE  (Compound — Illusionary-Strike)

Passive (Base-Kit): ON_CRIT → +1 Damage for this fight (stacks, Trickster's-Cunning)
                    (Tanuki lernt mit jedem Treffer, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +30% Crit Damage (Illusion-Finisher)
Lv 3 = +50 HP & +5 Damage
Lv 4 = +5% Crit Chance & +30 Ticks Slow-Duration
Lv 5 = ON_CRIT → +1 permanent Crit Chance (run-scope, cap +10)
Lv 6 = +5 Damage & +1 Action Target on Action
…
Lv 8 = ON_KILL → next 2 actions guaranteed Crit
```

**Funktion:** Schneller Crit-Carry (3s CD). Base-Kit Crit-Damage-Stacking gibt ihm das ganze Match dynamisches Wachstum. Self-Combo via vs.-SLOWED-Crit-Damage — seine eigene Slow-Anwendung setzt die Bedingung.

---

## T3 — Nure-onna 🐍 — Carry [Yokai]

**Vibe:** Nure-onna (濡れ女) — Schlangen-Yokai-Frau, oft mit langen schwarzen Haaren und Schlangen-Körper. Aus japanischer Volkstradition, manchmal als Verführerin, manchmal als Bedrohung. Iconic für gepaarte POISON + SLOW (Schlangen-Gift).

```
HP: 220 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Poison 2 & Slow 30 Ticks (0.5s)
Keywords: POISON + SLOW  (Compound — Venomous-Coil)

Passive (Base-Kit): ON_POISON_DEALT (by self) → +1 own Poison-Value for this fight (stacks, Snake-Mastery)
                    (Nure-onna's Gift wird mit jedem Stich tödlicher, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. POISON-Target → +0.5s Slow-Duration on next Action
       (Coil-Tightening — vergiftete Gegner können langsamer entkommen)
Lv 3 = +50 HP & +1 Poison Stack on Action
Lv 4 = +1 Poison Stack on Action
Lv 5 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5)
Lv 6 = +30 Ticks Slow-Duration (Base auf 1s) & vs. SLOWED-Target → +1 Poison Stack extra
…
Lv 8 = +1 Action Target on Action
```

**Funktion:** Dual-DoT-Carry — POISON + SLOW Compound. Base-Kit Poison-Mastery skaliert sie kontinuierlich. Self-Combo Lv 6: ihre eigenen Slows triggern extra Poison-Stacks → exponentielle Stack-Generation gegen langsam-werdende Targets.

---

## T1 — Inugami-Doge 🐕👹 — Carry [Yokai + Memes] *(Absurd-Cross)*

**Vibe:** **CROSS zu Memes.** **Inugami** (犬神) — japanischer Hund-Geist-Yokai aus traditioneller Folklore. Hier in der Form des Doge-Memes manifestiert — Shiba-Inu-Spirit mit Comic-Sans-Gedankenblasen UND echter Curse-Magic. "Such bork. Much haunt. Very Yokai." Absurd-Bridge zwischen ernster Yokai-Mythologie und Internet-Doge-Meme.

```
HP: 220 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 12 Damage & Poison 1
Crit: 20% | Crit Damage: 200%
Keywords: DAMAGE + POISON (Compound — Curse-Bite)

Passive (Base-Kit): ON_CRIT → +1 Poison-Stack on Target (Such-Curse-Spread)
                    ("Wow such crit. Such poison. Very Inugami.")

Lv 2 = Unlock Passive 2: vs. POISON-Target → +30% Crit Damage (Doge-Curse-Finisher)
Lv 3 = +40 HP & +5 Damage
Lv 4 = +5% Crit Chance & +1 Poison Stack on Action
Lv 5 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5, Many-Hunt-Memory)
Lv 6 = +5 Damage
…
Lv 8 = ON_CRIT → next 2 actions guaranteed Crit (Wow-Cascade)
```

**Funktion:** T2 Hybrid-Crit-Carry mit POISON+DAMAGE. Pendant zu Cabin-Boy (Pirates) und Trollface (Memes) als Crit-Poison-Assassin. Bridge zwischen Yokai-Lore (Inugami real-Yokai-Wesen) und Memes-Doge (modernes Internet-Meme).

---

## T4 — Yurei 👻 — Support [Yokai]

**Vibe:** Yurei (幽霊) — Rachegeist-Frau aus japanischer Folklore. Klassisch in weißem Kimono, mit langen schwarzen Haaren über das Gesicht. Tragisch, oft an einen Ort/Person gebunden. Hier mechanisch: cursed-blessing — heilt Allies UND verflucht Feinde simultan.

```
HP: 260 | Range: 3 | Mana: / | CD: 6s | Target: Lowest_HP_Ally (Heal) / Highest_Threat (Slow)
Action: Heal 22 (ally) & Slow 60 Ticks (enemy)
Keywords: HEAL + SLOW  (Compound, dual-target — vengeful-blessing-and-curse)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Ghost-Mastery)
                    (Yurei's Heilkraft wächst mit jeder geheilten Wunde, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_SLOW_APPLIED → +5 Heal on next Heal-Action (stacks for the next-action-only)
       (Death-Mirror — Curse strengthens her next healing surge)
Lv 3 = +60 HP & +8 Heal
Lv 4 = +30 Ticks Slow-Duration & +5 Heal
Lv 5 = vs. SLOWED-Target → next Action's Heal-Target bekommt +50% Heal
Lv 6 = +1 Action Target on Slow (multi-curse)
Lv 7 = +1 Action Target on Heal (multi-blessing)
…
Lv 8 = BATTLE_END → +1 permanent Heal to all Allies (run-scope, cap +5)
```

**Funktion:** Dual-Role Support — Heilt+Curst simultan via Compound-Action. Base-Kit Heal-Mastery stackt ihren Output durchgehend. Lv 5 Self-Combo: ihre eigenen Slows triggern bonus-Heal. Spielt sich wie "die Seele heilt durch das Verfluchen der Gegner".

---

## T2 — Pop-Idol-Kitsune 🦊🎤 — Support [Yokai + Magical-Girls] *(Absurd-Cross)*

**Vibe:** **CROSS zu Magical-Girls.** Kitsune die statt mystischer Trickster-Magie eine **Mahou-Shoujo-Pop-Idol-Karriere** gewählt hat. Twin-Tail-Pigtails, Holo-Mikrofon, glitzerndes Outfit mit Fox-Tail-Anhängern. Performt auf der Battle-Bühne — ihre Songs hypen Allies (Haste) und hypnotisieren Gegner (Slow). *"Senpai-Encore!"*

```
HP: 280 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Haste 1.2s (target Ally) & Slow 60 Ticks (nearest Enemy)  (Stage-Spotlight)
Keywords: HASTE + SLOW  (Compound — Performance-Buff/Debuff)

Passive (Base-Kit): ON_SLOW_APPLIED → +6 Ticks Haste-Duration for next Haste-Action (stacks, Encore-Building)
                    (Pop-Idol baut Show-Energie auf, ab Tick 1 — je mehr Enemies eingelullt, desto stärker das nächste Hype-Solo)

Lv 2 = Unlock Passive 2: Adjacent Yokai-Allies → +10% Crit Chance (Fan-Cheering-Aura)
Lv 3 = +40 HP & +30 Ticks Slow-Duration
Lv 4 = ON_ACTION → All Allies in Range 3: +0.3s Haste (Concert-Hype-Burst)
Lv 5 = Per 5 ON_SLOW_APPLIED → +1 permanent Haste-Duration on ally Haste-Actions (run-scope, cap +0.5s, World-Tour-Fame)
Lv 6 = +1 Action Target (Dual-Mic-Performance)
…
Lv 8 = COMBAT_START: All Allies +0.5s Haste & all Enemies Slow 30 Ticks (Opening-Number)
```

**Funktion:** T3 Dual-Buff/Debuff Support. Compound-Action liefert Haste + Slow gleichzeitig — Yokai-Slow-Spam + Magical-Girls-Haste-Pace gemischt. Encore-Building macht aus Yokai-Slow-Cascade ein Haste-Crescendo: je länger der Fight, desto schneller die Allies. Bridge zu Magical-Girls via Mahou-Pop-Idol-Transformation. Lv 4 AoE-Haste skaliert mit Crit-Komps (Tanuki, Kitsune).

---

## T4 — Kitsune 🦊 — Assassin [Yokai]

**Vibe:** Kitsune (狐) — 9-Tail-Fuchsgeist, der mächtigste Yokai. Oft als Götterbote (Inari-shrine) oder Trickster. Höhere Form mit 9 Schwänzen ist nahezu göttlich. Ähnlich Huli Jing (Chin.Myth) aber distinktiv japanischer Stil — präziser, eleganter, tödlicher.

```
HP: 230 | Range: 1 | Mana: / | CD: 2s | Target: Highest_Threat
Action: 22 Damage & Slow 30 Ticks (0.5s)
Crit: 25% | Crit Damage: 220%
Keywords: SLOW + DAMAGE  (Compound — Charm-Strike)

Passive (Base-Kit): ON_CRIT → +2 Damage for this fight (stacks, Nine-Tail-Power)
                    (Kitsune wächst mit jedem Crit, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +50% Crit Damage
       (Charm-Finisher — verzauberte Gegner sind tödlich schmerzempfindlich)
Lv 3 = +12 Damage
Lv 4 = +10% Crit Chance & +30 HP
Lv 5 = ON_CRIT → +1 permanent Crit Damage (run-scope, cap +30 Ticks = +3%)
Lv 6 = +12 Damage & ON_KILL → +0.5s Slow-Duration next action
…
Lv 8 = ON_CRIT → next 2 actions next_actions_damage_mult +30% (Combo-Strike Cascade)
```

**Funktion:** Maschinengewehr-Crit-Assassin (2s CD!). Base-Kit Damage-Stack auf Crit + Lv 5 perm Crit-Damage = run-langfristig zur Crit-Maschine. Sehr starkes Self-Combo: ihre eigenen Slows triggern +50% Crit Damage. Lv 8 Combo-Strike-Cascade chained ähnlich Yang Guo (Wuxia).

---

## T3 — Tengu 🦅 — Fighter [Yokai]

**Vibe:** Tengu (天狗) — Berg-Yokai-Krieger mit Vogel-Features (lange Nase oder Schnabel). Schwertmeister, Wind-Magier, oft Lehrer von Helden in japanischer Folklore. Trägt Feder-Fächer (Ha-uchiwa) und kämpft mit übermenschlicher Geschwindigkeit.

```
HP: 480 | Range: 1 | Mana: 60 | CD: 5s | Target: Highest_Threat
Action: 35 Damage & Slow 60 Ticks (1s)
Keywords: SLOW + DAMAGE  (Compound — Wind-Slash)

Passive (Base-Kit): ON_ACTION → +1 Damage for this fight (stacks, Mountain-Mastery)
                    (Tengu wird mit jedem Schlag erfahrener, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +30% Action Damage (Wind-Strike Self-Combo)
Lv 3 = +80 HP & +15 Damage
Lv 4 = +1 Action Target on Action (multi-Wind-Slash)
Lv 5 = Unlock Active: "Karasu-Storm" — Spend 50 Mana →
       150% Action Damage + Slow 90 Ticks on 2 NEAREST_N enemies
Lv 6 = ON_KILL → +3 permanent Damage (run-scope, cap +30)
Lv 7 = +80 HP & +15 Damage
…
Lv 8 = -1s Cooldown (auf 4s)
```

**Funktion:** Mid-Frontline-Fighter mit dependable Slow-Generation. Base-Kit Action-Damage-Stack über Match-Dauer macht ihn skalierend. AoE-Active "Karasu-Storm" für Multi-Target-Slow-Burst.

---

## T5 — Oni 👹 — Fighter [Yokai]

**Vibe:** Oni (鬼) — der archetypische Yokai-Dämon: massiv, gehörnt, mit Eisenkeule (Kanabō), brutal stark. Oft rot- oder blauhäutig. In Folklore Wächter der Unterwelt oder kämpferische Antagonisten. Iconic Brute-Damage-Class.

```
HP: 720 | Range: 1 | Mana: 100 | CD: 8s | Target: Highest_Threat
Action: 90 Damage & Stun 60 Ticks (1s)
Crit: 10% | Crit Damage: 250%
Keywords: DAMAGE + STUN  (Compound — Iron-Club-Crush)

Passive (Base-Kit): ON_KILL → +5 Damage for this fight (stacks, Oni-Bloodlust)
                    (Oni wird mit jedem Kill brutaler, ab Tick 1)

Lv 2 = +150 HP & +25 Damage
Lv 3 = +30 Ticks Stun Duration (auf 1.5s)
Lv 4 = Unlock Active: "Demon-Slam" — Spend 80 Mana →
       200% Action Damage + Stun 2s to Highest_Threat
Lv 5 = vs. STUNNED-Target → +50% Action Damage (Self-Combo — own stun feeds damage)
Lv 6 = ON_KILL → +3 permanent Damage (run-scope, cap +30) & +1 perm HP
Lv 7 = +1 Action Target on regular Action
…
Lv 8 = -1s Cooldown (auf 7s) & ON_KILL → next action guaranteed Crit
```

**Funktion:** Pure-Yokai T5-Anker (kein Bridge). Brute-Damage mit Self-Stun-Combo (vs.-STUNNED +50%). Base-Kit Kill-Bloodlust-Stacking macht ihn snowballend bei längerem Fight. Active "Demon-Slam" ist die single-target Win-Condition gegen Bosses.

---

## Build-Paths

**Pure-Yokai-Run** (kein Bridge-Reliance):
Core: Kappa, Tanuki, Nure-onna, Yurei, Kitsune, Tengu, Oni (alle 7). Spielt sich als **Curse-Layer-Run** — fast jede Action appliziert SLOW, eigene Units profitieren von vs.-SLOWED-Conditions, Kitsune Crit-Cascade ist Win-Condition. Yurei heilt durch das Verfluchen. Oni und Tengu liefern hartes Damage hinter dem Curse-Layer.

**Yokai + Xianxia** (Slow-Stun-Crit-Cross):
Core: Kitsune + Tanuki + Tengu + **Lei Tian** (Xianxia, vs.-STUNNED) + **Tian Mo** (Xianxia, vs.-STUNNED Double-Damage) + **Tian Jian** (Xianxia, Crit). Oni stunt mit Lv 2 Action, dann triggern Lei Tian/Tian Mo ihre vs.-STUNNED-Bonus-Damages. Kitsune liefert Slow-Stacks für Xianxia Crit-Carries die vs.-SLOWED-Conditions tragen würden.

**Yokai + Wuxia** (Curse-Poison-Combo):
Core: Nure-onna + Yokai-Slow-Layer + Wuxia Poison-Layer (Mei Niang, Ouyang, Dongfang). Nure-onna ist die natürliche Bridge — sie generiert sowohl POISON als auch SLOW. Wuxia/Xianxia-Crit-Carrys (Yang Guo, Su Yi) finishen vs.-POISON UND vs.-SLOWED-Targets.

**Yokai + KMR** (Awakening-Curse):
Core: Slime-Returner (KMR, Slime-Reinkarnation) + Kitsune + Tanuki + Yokai-Slow-Layer. Slime-Returner's 3rd-Slow-Awakening triggert mit Yokai-Slow-Spam sofort und konvertiert dann seine Actions zu Stuns (Lv 5 Predator-Burst). Hwa-Yeon (KMR Hexenmeisterin) + Nure-onna dual-DoT-stacking.

**Yokai als Universal-Splash:**
- 1× Kappa = Cheap T1-Tank-Splash mit SLOW-Setup
- 1× Tanuki = Crit-Carry-Splash für jedes Comp das vs.-SLOWED-Bonuses hat
- 1× Yurei = Heal+Slow Support-Splash, vielseitig
- 1× Oni = T5 Stun-Carry-Splash für Stun-orientierte Comps

**Cross-Theme-Synergie-Triggers für andere Themes:**
- vs. SLOWED-Target: Lei Tian (Xianxia, Lv 7 vs-STUNNED via own stun), Tian Mo (Xianxia, vs-STUNNED Double-Damage) — können auch vs-SLOWED via condition
- ON_SLOW_APPLIED-Trigger: Wer auch immer ein ON_SLOW_APPLIED-Trigger hat (Slime-Returner Lv 7 → +1 Cult to Xianxia) profitiert massiv
- Cross-Theme Curse-Layer ist der wertvolle Beitrag von Yokai

---

## Engine-Bedarfs-Zusammenfassung

**Neue SimChampion-Felder:** keine
**Neue UnitData-Felder:** keine
**Neue AbilityData-Felder:** keine
**Neue Trigger:** keine
**Neue Effects:** keine
**Erweiterte Conditions:** keine

**Yokai ist (wie Wuxia und Chin.Myth) ein Zero-Engine-Extension-Theme.** Alle Mechaniken nutzen existing Engine-Bits (SLOW, POISON, STUN, HEAL, Crit, `condition_target_keyword`, `next_actions_damage_mult`, `once_per_fight`-flag von M38, RunModifierManager). Drittes Reuse-Theme in Folge — bestätigt Engine-Stabilität.

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md)
- Cross-Theme-Konsumer der Yokai-SLOW-Stacks:
  - Xianxia: Lei Tian (vs. STUNNED, kann auf vs.-SLOWED erweitert werden), Tian Mo (vs.-STUNNED)
  - KMR: Slime-Returner (ON_SLOW_APPLIED-Trigger, Predator-Stun-Burst), Jin-Woo (post-Awaken vs.-STUNNED)
  - Wuxia: kann mit Nure-onna die POISON+SLOW-Bridge schlagen
- Engine-Extensions (alle Reuse): [../units.md](../units.md) §13 Theme-System, §15-22

**Mythologische Inspirationen:**
- Klassische japanische Folklore (Edo-Period Yokai-Encyclopedias wie *Gazu Hyakki Yagyō*)
- Moderne Adaptionen: *InuYasha*, *Mononoke*, *Natsume's Book of Friends*, *Spirited Away*, *Pom Poko* (Ghibli — Tanuki-fokussiert)
- Yo-kai Watch (Game-Franchise mit gleicher Yokai-Tradition)
