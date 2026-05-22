# Superhelden

**Theme-Größe:** Groß (10 Units)
**Primary Keyword:** Broad-Spectrum (DAMAGE 50%, alle 8 Keywords vertreten)
**Tags:** `Superheroes`
**Bridges:** 0 — Superhelden sind eigenständiges Absurd-Genre-Cluster.

---

## Theme-Identität

**Vibe:** **Mix aus allem** — klassische Marvel/DC-Capes + Indie/Watchmen-Vigilantes + Anime BNHA-Quirk-Heroes + Tech-Iron-Man-Billionäre. Jeder Hero hat eigene Vibe und eigene Power. Plus **2 Absurd-Cross-Units** die zeigen wie absurd Superheld-Tropes sein können (TikTok-Influencer-Hero + Strick-Oma-Saviour).

**Theme-Position im Roster:** Drittes Absurd-Genre-Theme (nach Roboter und Magical-Girls) — Mythologie-Roster bekommt mehr modernen-Pop-Culture-Kontrast.

**Naming-Convention:** **Codename + emoji** im Superhero-Code-Style (STREAMER-X, Oma Garn, Plus-Ultra) — mix aus Klassik-Codename und Absurd-Bezeichnungen.

---

## Superhelden-Mechanik: Plus-Ultra-Moment + Hero-Legacy (Zero-Engine-Extension)

**Theme-Signatur via existierender Engine:**
- **Plus-Ultra-Moment** = `once_per_fight: bool` Ability (shared generic Pattern mit KMR-Awakening, Magical-Girls-Transformation, ChinMyth-Rebirth). Heroes haben once-per-fight Power-Up-Transformation. Iconic "anime-power-up-moment" oder "hero-moment-of-truth". Triggert `ON_ALLY_ONCE_PER_FIGHT_FIRED` für Cross-Theme-Cascades.
- **Hero-Legacy** = ON_KILL-Triggers für permanent Stat-Gains (parallel zu Pirates-Plunder-Loot). "Heroes werden mit jedem gerettetem Tag berühmter und mächtiger."
- **Broad-Spectrum-Keyword** = jeder Hero hat distinkte Keyword-Identität (HEAL, SHIELD, HASTE, DAMAGE, SLOW, STUN). Wie KMR / Pirates / Magical-Girls.

**Build-Identität:** Superhelden ist **Hero-League-Cluster** — gemischte Crew aus Damage-Heroes, Support-Heroes, Tank-Heroes. Spielt sich wie Avengers-Team-Roster mit jedem Hero in eigenem Niche.

**Permanent-Buff-Flavor:** "Hero-Legacy" — per-Kill permanent Stats ("der Tag wurde gerettet, Hero wird berühmter").

**Engine-Cost:** **ZERO neue Engine-Bits.** Neuntes Reuse-Theme.

---

## Roster — 10 Units

| # | Tier | Codename | Class | Hero-Vibe | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|---|
| 1 | T1 | STREAMER-X 📱 | Support | TikTok-Influencer-Hero | Superheroes | HEAL + HASTE | A (Live-Stream-Boost) |
| 2 | T1 | Dr. Recovery 💉 | Support | BNHA-Anime-Healer | Superheroes | HEAL (pure) | A (Cure-Mastery) |
| 3 | T2 | Inkblot 🖤 | Assassin | Indie-Vigilante | Superheroes | DAMAGE Crit (pure) | A (Mask-Cunning) |
| 4 | T3 | Oma Garn 🧶 | Tank | Strick-Oma-Saviour | Superheroes | SHIELD (pure) | A (Knit-Hardening) |
| 5 | T3 | Blur ⚡ | Carry | Speed-Demon | Superheroes | HASTE (pure) | A (Speed-Mastery + Ally-Aura) |
| 6 | T2 | Knight-Watch 🌃 | Carry | Batman-Detective | Superheroes | DAMAGE + SLOW | A (Batarang-Lock) |
| 7 | T3 | Plus-Ultra ✨ | Fighter | BNHA-Smash-Quirk-Hero | Superheroes | DAMAGE (pure) | A (Hero-Hunger) |
| 8 | T4 | Tech-Mogul 💎 | Carry | Iron-Man-Billionaire | Superheroes | DAMAGE + SHIELD | A (Suit-Hardening) |
| 9 | T4 | Mindbender 🧠 | Support | Telepath | Superheroes | STUN + SLOW (pure CC) | A (Psychic-Mastery + Ally-Aura) |
| 10 | T5 | Apex 💥 | Fighter | Superman/All-Might | Superheroes | DAMAGE + STUN | A (Hero-Legacy + C @ Lv 7) |

**Cooldown-Spread:** 2 · 2 · 3 · 4 · 4 · 4 · 4 · 5 · 6 · 7 — 6 distinkte CDs ✓
**Class-Verteilung:** Tank 1 · Support 3 · Carry 3 · Assassin 1 · Fighter 2 — **alle 5 Classes**
**Pure-Single-Keyword Units (5):** Dr. Recovery, Oma Garn, Blur, Plus-Ultra, Inkblot
**Absurd-Cross-Units (2):** STREAMER-X (Modern), Oma Garn (Elder)
**Keyword-Coverage:** Alle 8 Keywords (broad-spectrum)
- DAMAGE 5 (50%) · HEAL 2 · SHIELD 2 · HASTE 2 · SLOW 2 · STUN 2 · POISON 0 · BURN 0

---

## T1 — STREAMER-X 📱 — Support [Superheroes]

**Vibe:** **ABSURD-MODERN.** TikTok-Influencer der entdeckt hat dass seine Live-Stream-Energie Allies heilt und beschleunigt. Trägt Ringlicht als Helm, Smartphone als Magic-Wand. Schreit "subscribe to my channel!" mid-fight. Maximum-modern-absurder Hero-Trope.

```
HP: 200 | Range: 3 | Mana: / | CD: 3s | Target: Random_Ally
Action: Heal 15 & Haste 1s
Keywords: HEAL + HASTE (Compound — Live-Stream-Boost)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Engagement-Mastery)
                    ("Mit jedem Follower-Heal werd ich verifizierter")

Lv 2 = Unlock Passive 2: ON_ALLY_HASTED → +1 Damage for that Ally for this fight (Stream-Hype-Buff)
Lv 3 = +30 HP & +6 Heal
Lv 4 = +1 Action Target on Action (Multi-Live-Stream)
Lv 5 = ON_KILL (by hasted ally) → +1 permanent Heal (run-scope, cap +10, Viral-Moment)
Lv 6 = +0.5s Haste-Duration (Algorithmus-Boost)
…
Lv 8 = BATTLE_END → +1 permanent Heal AND +6 Ticks Haste-Duration to all Allies (cap +5/+30, Goes-Viral)
```

**Funktion:** Cheap T1 Heal+Haste-Support mit Absurd-Modern-Vibe. Engagement-Mastery skaliert Heal. Hype-Buff buffed gehastete Allies. Viral-Moment akkumuliert run-permanent. Pendant zu Pixie (Fey) / Skald (Nordic) / Cure Sparkle (Magical-Girls) als T1-Splash-Support, aber Influencer-flavored.

---

## T1 — Dr. Recovery 💉 — Support [Superheroes]

**Vibe:** Anime BNHA-Recovery-Girl / MASH-Style Healer-Hero. Weißer Kittel, Stethoskop, manchmal Hammer-Kuss zum Heilen. Pure-Heal-Anime-Trope.

```
HP: 240 | Range: 3 | Mana: / | CD: 4s | Target: Lowest_HP_Ally
Action: Heal 25
Keywords: HEAL (pure)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Doctor-Mastery)

Lv 2 = Unlock Passive 2: ON_HEAL_RECEIVED → +5 Damage for that Ally for this fight (Healing-Hype)
Lv 3 = +50 HP & +8 Heal
Lv 4 = +1 Action Target on Action
Lv 5 = ON_HEAL_ACTION → if Target HP < 50% → +30% Heal (Emergency-Protocol)
Lv 6 = +60 HP & +5 Heal
…
Lv 8 = BATTLE_END → +1 permanent Heal to all Allies (cap +5)
```

**Funktion:** Pure-HEAL Anime-Doctor-Support. Healing-Hype-Buff macht geheilte Allies stärker. Emergency-Protocol bei low-HP. Parallels Pixie/Cure-Frost als pure Healer.

---

## T2 — Inkblot 🖤 — Assassin [Superheroes]

**Vibe:** **Indie-Comic Vigilante** im Watchmen/Rorschach-Stil. Trenchcoat, Maske mit shifting-Inkblot-Pattern, Brutalist-attitude. Dunkel, morally-grey, no-mercy.

```
HP: 220 | Range: 1 | Mana: / | CD: 2s | Target: Highest_Threat
Action: 14 Damage
Crit: 25% | Crit Damage: 230%
Keywords: DAMAGE (pure Crit)

Passive (Base-Kit): ON_CRIT → +1 Damage for this fight (stacks, Mask-Cunning)

Lv 2 = Unlock Passive 2 (once_per_fight): ON_KILL →
       STAT_BONUS self: +15 Damage, +10% Crit Chance
       (Justice-Moment — triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +5 Damage
Lv 4 = +30 HP & +5% Crit Chance
Lv 5 = ON_KILL → +1 permanent Damage (run-scope, cap +20, Vigilante-Legacy)
Lv 6 = +5 Damage
…
Lv 8 = ON_CRIT → next 2 actions guaranteed Crit (Killstreak-Mask)
```

**Funktion:** Fast T2 Pure-Damage-Crit-Assassin (2s CD). Indie-Vigilante-Vibe. Awakening on first-Kill = "Justice-Moment". Run-langfristig Permanent-Damage-Snowball.

---

## T3 — Oma Garn 🧶 — Tank [Superheroes]

**Vibe:** **ABSURD-ELDER.** Strick-Oma die entdeckt hat dass ihre Garn-Schöpfungen unzerstörbare Schilde sind. Brille, grauer Knot, Strick-Tasche voller Magic-Yarn. Sitzt im Schaukelstuhl mitten im Kampf und strickt **Mecha-Suits** für Allies. Maximum-Absurd-Hero.

```
HP: 380 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Shield 22
Keywords: SHIELD (pure — Magic-Yarn-Armor)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 Shield-Value for this fight (stacks, Knit-Hardening)
                    ("Diese Wolle hat schon den Krieg überlebt")

Lv 2 = Unlock Passive 2: ON_SHIELD_GIVEN → ON_HIT_RECEIVED (target) → Heal 3 (Cozy-Sweater-Regen)
Lv 3 = +60 HP & +5 Shield Value
Lv 4 = +1 Action Target on Action (multi-Strick)
Lv 5 = ON_KILL (by any ally) → +5 permanent HP (run-scope, cap +30, Saved-One-More-Tag)
Lv 6 = +60 HP
…
Lv 8 = BATTLE_END → +1 permanent Shield-Value to all Allies (cap +5)
```

**Funktion:** Pure-SHIELD Tank-Support Absurd-Elder. Knit-Hardening stackt Shield über Hits. Lv 2 Cozy-Sweater-Regen = geshieldete Allies bekommen passiven Heal-Tick. Pure-absurder Hero-Identität — eine alte Frau die alle warm hält und beschützt.

---

## T3 — Blur ⚡ — Carry [Superheroes]

**Vibe:** Speed-Demon (Flash, Quicksilver, Mash). Schnellster Hero. Sieht aus wie Streifen wenn er sich bewegt. Iconic-Speedster-Trope.

```
HP: 220 | Range: 1 | Mana: / | CD: 2s | Target: Highest_Threat
Action: Haste 1s (self) & Haste 0.5s (random Ally)
Keywords: HASTE (pure — Speed-Aura)

Passive (Base-Kit): ON_ACTION → +1 own Haste-Duration for this fight (stacks, Speed-Mastery)
                    ("Je schneller ich werde, desto schneller werd ich noch")

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +20% Action Damage While Hasted (Speed-Aura)
Lv 3 = +30 HP & +0.3s Self-Haste-Duration
Lv 4 = +1 Action Target on Action (multi-Hype)
Lv 5 = ON_KILL (by hasted ally) → +6 Ticks permanent Haste-Duration (run-scope, cap +30 Ticks)
Lv 6 = +0.5s Self-Haste-Duration
…
Lv 8 = ON_ACTION → ALLIES_IN_RANGE 2 → Haste 0.5s (Speed-Burst-Aura)
```

**Funktion:** Pure-HASTE Speed-Carry. Speed-Aura (Lv 2) buffed adjacent Allies' Damage while Hasted. Skaliert Self+Ally-Tempo über Fight-Dauer. Pendant zu Navigator (Pirates) / BOOST-3 (Robots) als Pure-HASTE-Provider.

---

## T2 — Knight-Watch 🌃 — Carry [Superheroes]

**Vibe:** Batman-Style Detective-Hero. Cape, Mask, Bat-Themed Gadgets. Wirft Batarangs (SLOW + DAMAGE), studiert Feinde. Iconic Dark-Knight-Trope.

```
HP: 260 | Range: 3 | Mana: 50 | CD: 4s | Target: Highest_Threat
Action: 22 Damage & Slow 60 Ticks (1s)
Crit: 15% | Crit Damage: 220%
Keywords: DAMAGE + SLOW (Compound — Batarang-Throw)

Passive (Base-Kit): ON_SLOW_APPLIED → +2 Damage for this fight (stacks, Tactical-Analysis)
                    ("Je länger ich Targets studiere, desto präziser werd ich")

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +30% Crit Damage (Detective-Finisher)
Lv 3 = +50 HP & +10 Damage
Lv 4 = +30 Ticks Slow-Duration (auf 1.5s)
Lv 5 = ON_KILL → +1 permanent Damage (run-scope, cap +20, Case-Solved)
Lv 6 = +1 Action Target (Multi-Batarang)
…
Lv 8 = ON_CRIT → ALLIES_IN_RANGE 2 → Slow 30 Ticks on enemy (Tactical-Order)
```

**Funktion:** DAMAGE+SLOW Detective-Carry. Self-Combo via Slow→Crit-Damage. Lv 8 sharing Slow with adjacent Allies' targets. Parallels Tanuki (Yokai) als Crit-Slow-Carry.

---

## T3 — Plus-Ultra ✨ — Fighter [Superheroes]

**Vibe:** **BNHA-Style Smash-Quirk-Hero** (All-Might-Junior / Deku-Style). Bunte Capes, dramatic-poses, screaming "PLUS ULTRA!" before attacks. Pure-DAMAGE-Smash-Hero.

```
HP: 320 | Range: 1 | Mana: 60 | CD: 4s | Target: Highest_Threat
Action: 30 Damage
Crit: 15% | Crit Damage: 220%
Keywords: DAMAGE (pure — Smash-Strike)

Passive (Base-Kit): ON_KILL → +5 Damage for this fight (stacks, Hero-Hunger)
                    ("Mit jedem geretten Bürger werd ich mutiger")

Lv 2 = Unlock Passive 2 (once_per_fight): ON_HIT_RECEIVED with own HP < 50% →
       STAT_BONUS self: +30 Damage, +1 Action Target
       ("PLUS ULTRA!"-Moment — final-form-power-up, triggert ON_ALLY_ONCE_PER_FIGHT_FIRED)
Lv 3 = +60 HP & +15 Damage
Lv 4 = +5% Crit Chance
Lv 5 = Lv-2-Ability (additional Effect): on trigger, next Action gains +30 Ticks Stun (Smash-Punch-Stun)
Lv 6 = ON_KILL → +3 permanent Damage (run-scope, cap +30, Hero-Legacy)
…
Lv 8 = vs. own HP < 30% → +50% Action Damage (Last-Stand-Plus-Ultra)
```

**Funktion:** Pure-DAMAGE Smash-Fighter. Hero-Hunger stackt Damage per Kill. Awakening bei low-HP = "PLUS ULTRA!"-Moment mit Power-Up. Parallels Berserker (Nordic) als Low-HP-Rage-Fighter, aber Anime-Hero-Vibe.

---

## T4 — Tech-Mogul 💎 — Carry [Superheroes]

**Vibe:** Iron-Man-Style Billionaire-Tech-Hero. Power-Armor mit Repulsor-Beams + Shield-Generator. Smug-attitude, makes-it-look-easy.

```
HP: 280 | Range: 3 | Mana: 70 | CD: 4s | Target: Highest_Threat
Action: 28 Damage & Shield 18 (self)
Keywords: DAMAGE + SHIELD (Compound — Suit-Beam-Strike + Force-Shield)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 Shield-Value for this fight (stacks, Suit-Hardening)
                    ("Jeder Hit upgradet meinen Suit weiter")

Lv 2 = Unlock Passive 2: While Shielded → +20% Action Damage (Suit-Powered-Combat)
Lv 3 = +60 HP & +12 Damage
Lv 4 = +5 Shield Value & +1 Action Target on Action
Lv 5 = Unlock Active: "Repulsor-Salvo" — Spend 60 Mana → 150% Action Damage zu 2 NEAREST_N + Shield 30 self
Lv 6 = ON_KILL → +3 permanent Damage (run-scope, cap +30, Funded-Research)
…
Lv 8 = ON_SHIELD_BREAK → ACTION_TRIGGER self (Suit-Override Pattern-C, max 1× per Fight)
```

**Funktion:** Tech-Carry mit Self-Synergy (While Shielded → +Damage). Active für AoE-Burst. Pattern-C Recoil on Shield-Break — Suit-Override triggert sofortige Action.

---

## T4 — Mindbender 🧠 — Support [Superheroes]

**Vibe:** Telepath / Prof-X-Style Mind-Hero. Sitzt im Rollstuhl (oder schwebend), Hand am Schläfen, stunnt mit Gedanken. Mind-Magic-Trope.

```
HP: 260 | Range: 3 | Mana: 70 | CD: 6s | Target: Highest_Threat
Action: Stun 60 Ticks (1s) & Slow 60 Ticks (1s)
Keywords: STUN + SLOW (pure CC, kein eigener Damage)

Passive (Base-Kit): ON_STUN_APPLIED → +1 own Stun-Duration for this fight (stacks, Psychic-Mastery)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +25% Action Damage vs. STUNNED-Target (Psychic-Lock-Aura)
Lv 3 = +50 HP & +30 Ticks Stun-Duration (auf 1.5s)
Lv 4 = +30 Ticks Slow-Duration (auf 1.5s)
Lv 5 = +1 Action Target on Action (Multi-Mind-Lock)
Lv 6 = ON_STUN_APPLIED → +1 permanent Stun-Duration (run-scope, cap +30 Ticks, Mind-Mastery)
…
Lv 8 = ON_KILL → all enemies Slow 60 Ticks (Mass-Mind-Lock)
```

**Funktion:** Pure-CC-Support (STUN+SLOW, kein Damage). Klare Identität als Mind-Lock-Spezialist. Lv 2 Aura buffed adjacent Allies' Damage gegen Stunned. Parallels Volva (Nordic) / EMP-9 (Robots) als CC-Support.

---

## T5 — Apex 💥 — Fighter [Superheroes]

**Vibe:** **Superman / All-Might / Captain Strong-Class.** Maximum-iconic-Cape-Hero. Cape weht, kinnschwer, can-do-attitude, "I AM HERE!"-Energy. Final-Form-Apex-Hero.

```
HP: 720 | Range: 1 | Mana: 100 | CD: 7s | Target: Highest_Threat
Action: 85 Damage & Stun 60 Ticks (1s)
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + STUN (Compound — Super-Punch)

Passive (Base-Kit): ON_KILL → +5 Damage for this fight (stacks, Hero-Legacy)
                    & +3 permanent Damage (run-scope, cap +30, Long-Run-Legacy)
                    ("Mit jedem geretten Tag wird Hero zur Legende")

Lv 2 = +150 HP & +25 Damage
Lv 3 = +30 Ticks Stun-Duration (auf 1.5s)
Lv 4 = Unlock Active: "I AM HERE!" — Spend 80 Mana →
       150% Action Damage + Stun 2s to 3 NEAREST_N enemies (Iconic-Hero-Entrance)
Lv 5 = vs. STUNNED-Target → +50% Action Damage (Hero-Finisher)
Lv 6 = ON_ALLY_DEATH → next Action guaranteed Crit + Stun 2s (Avenger's-Strike)
Lv 7 = ON_KILL → ACTION_TRIGGER self (max 1× per Tick — Hero-Comeback Pattern-C)
…
Lv 8 = -1s Cooldown (auf 6s) & Plunder-Permanent +5 Damage per Kill (cap +50, Mythical-Hero)
```

**Funktion:** T5 Pure-Superhero-Anchor. Doppelt-Hero-Legacy (per-Fight UND per-Run permanent Damage-Stacks). Self-Combo via own-Stun + Lv 6 Avenger-Strike (Crew-Bond). Lv 7 Hero-Comeback Pattern-C-Cascade. Classic-Iconic-Apex-Cape-Identität.

---

## Build-Paths

**Pure-Superhelden-Run** (kein Bridge-Reliance):
Core: alle 10. Spielt sich als **Hero-League-Roster** mit jedem Hero in distinkter Rolle. Mid-Fight triggern Awakenings (Inkblot, Plus-Ultra, Mogul, Apex), Blur und STREAMER-X hasten das Team, Mindbender lockt Gegner, Oma Garn schirmt ab, Dr. Recovery heilt. Sehr ausbalancierte Comp.

**Superhelden + Magical-Girls** (Cape-Mahou-Mashup):
Core: Cure Heart + Apex + Cure Cyber + Tech-Mogul. **Beide Themes haben Awakening + broad-spectrum-Mix** — Mega-Awakening-Cascade-Comp. Heart's Final-Form-Power + Apex's I-AM-HERE-Entrance = Doppelt-Apex-Burst.

**Superhelden + Robots** (Hero-Tech-Combo):
Core: Tech-Mogul + Apex + Robots-Tank-Layer (GOLIATH-MK4, WACHE-2). Tech-Mogul ist effectively Robot-Cousin (Iron-Man), Apex ist Cape-Hero. Defensive-Tech-Frame mit Apex-Burst-Damage.

**Superhelden + Nordic** (Cape-Berserker):
Core: Plus-Ultra + Berserker (Nordic) + Apex + Thor. Beide Anime-/Mythos-Heroic-Trope. Plus-Ultra Awakening + Berserker Below-50%-Rage = doppelt-Low-HP-Self-Buff. Thor + Apex = Doppel-T5-Stun-Damage.

**Superhelden als Universal-Splash:**
- **1× STREAMER-X** = Heal+Haste-Splash mit Modern-Vibe für any Roster
- **1× Oma Garn** = SHIELD-Tank-Splash mit Cozy-Heal-Aura
- **1× Blur** = HASTE-Splash mit Speed-Aura
- **1× Mindbender** = STUN+SLOW-CC-Splash für Stun-Damage-Combos
- **1× Apex** = T5-Damage-Burst-Splash mit Hero-Legacy-Permanent

**Cross-Theme-Synergie-Triggers:**
- Awakening-Cross: Superhelden-Heroes trigger ON_AWAKEN — synergiert mit KMR-Awakening-Cluster und Magical-Girls
- vs. STUNNED-Target: viele Themes (Lei Tian Xianxia, Tian Mo, Jin-Woo KMR, Oni Yokai, Thor Nordic, Apex Superheroes) — Mindbender liefert Stuns
- Hero-Legacy ON_KILL-Triggers: synergiert mit Pirates-Plunder-Loot-Trigger-Cluster

---

## Engine-Bedarfs-Zusammenfassung

**Neue SimChampion-Felder:** keine
**Neue UnitData-Felder:** keine
**Neue AbilityData-Felder:** keine
**Neue Trigger:** keine
**Neue Effects:** keine
**Erweiterte Conditions:** keine

**Superhelden ist Zero-Engine-Extension.** Alle Mechaniken nutzen generic Engine-Bits (`once_per_fight`, ON_KILL, ON_HIT_RECEIVED, condition_self_hp_pct_below, ACTION_TRIGGER, RunModifierManager, ON_ALLY_ONCE_PER_FIGHT_FIRED).

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md)
- Cross-Theme-Konsumer der Superhelden-Awakening:
  - KMR (Awakening-Cluster), Magical-Girls (Transformation), ChinMyth Fenghuang (Rebirth)
- Cross-Theme-Konsumer der Superhelden-CC (Mindbender, Knight-Watch):
  - Stun-Damage-Themes (Xianxia Lei Tian/Tian Mo, KMR Jin-Woo, Yokai Oni, Nordic Thor)
  - Slow-Damage-Themes (Yokai-Layer, Robots CRYO-X)
- Engine-Extensions (alle Reuse): [../units.md](../units.md) §13 Theme-System

**Superhero-Inspirationen:**
- Marvel (Iron Man, Superman, Wonder Woman, Captain America)
- DC (Batman, Flash, Wonder Woman, Superman)
- Watchmen (Rorschach, Dr. Manhattan)
- Boku no Hero Academia (All-Might, Deku, Recovery-Girl)
- Modern-Pop-Culture (TikTok-Influencer-Hero = Absurd-Twist)
- Granny-Saviour-Trope (lots of indie comics + memes)
