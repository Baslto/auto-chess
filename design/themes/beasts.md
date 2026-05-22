# Tiere

**Theme-Größe:** Groß (10 Units)
**Primary Keyword:** Broad-Spectrum (DAMAGE 60%, POISON 40%)
**Tags:** `Beasts`
**Bridges:** 3 zu existierenden Themes:
- **Wolf** = Beasts + Nordisch
- **Spinne** = Beasts + Yokai
- **Krake** = Beasts + Piraten

---

## Theme-Identität

**Vibe:** **Wilde-Natur-Tiere Beast-Cluster.** Real-world Predators ohne Mythos-Schmuck. Just-Animals-fighting — Roar-Damage, Bite-Poison, Stomp-Stun, Sting-Toxin. Spannt vom kleinen Skorpion bis zum massive Megalodon. Iconisches Animal-Combat-Theme.

**Im Gegensatz zu Chin.Mythologie (aufgelöst) und Fey:** Tiere sind **profane, ungeheime, real-world-Predators**. Kein Drache (mythisch), kein Einhorn (heilig) — sondern Wolf, Tiger, Skorpion etc.

**Theme-Position im Roster:** Fünftes Absurd-Genre-Theme (nach Roboter, Magical-Girls, Superhelden, Fahrzeuge). Bietet Natur-Beast-Layer als Kontrast zu mythologischen Wesen und Sci-Fi-Tech.

**Naming-Convention:** Tier-Namen mit Emoji. Keine Personennamen — die Tiere sind sich-selbst.

---

## Tiere-Mechanik: Predator-Instinct + Hunt-Memory (Zero-Engine-Extension)

**Theme-Signatur via existierender Engine:**
- **Predator-Instinct** = vs.-Conditions auf Targets (low-HP-vs-Wolf-Pack-Hunt, SLOWED-vs-Aerial-Adler, etc.)
- **Hunt-Memory** = ON_KILL permanent-Stat-Gains (parallels Pirates Plunder-Loot, Superheroes Hero-Legacy). "Mit jedem erlegten Opfer wird der Predator gefährlicher."
- **3 explizite Cross-Theme-Bridges** zu Nordic (Wolf-Fenrir-style), Yokai (Spinne-Jorogumo-style), Pirates (Krake-Kraken-style)

**Build-Identität:** Tiere ist **Broad-Spectrum Predator-Cluster** mit starkem POISON-Layer (Schlange/Skorpion/Spinne/Megalodon) und DAMAGE-Layer (Wolf/Tiger/Bär/Elefant/Adler). Krake liefert CC. Synergiert mit Wuxia-Auflösung — Pirates-POISON-Sub-Layer (übernommene Wuxia-Poison-Units) + Tiere-POISON = mega-Poison-Cluster.

**Permanent-Buff-Flavor:** "Hunt-Memory" — per-Kill perm-Stats ("der Predator merkt sich jedes Opfer").

**Engine-Cost:** **ZERO neue Engine-Bits.** Elftes Reuse-Theme.

---

## Roster — 10 Units

| # | Tier | Codename | Class | Vibe | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|---|
| 1 | T1 | Wolf 🐺 | Fighter | Pack-Hunter | Beasts + **Nordisch** | DAMAGE+HASTE | A (Pack-Hunt) |
| 2 | T1 | Adler 🦅 | Carry | Aerial-Predator | Beasts | DAMAGE+HASTE | A (Dive-Mastery) |
| 3 | T2 | Spinne 🕷️ | Carry | Web-Trapper | Beasts + **Yokai** | POISON+SLOW | A (Web-Mastery) |
| 4 | T3 | Bär 🐻 | Tank | Slam-Brute | Beasts | DAMAGE+SHIELD | A (Rage-Stack) |
| 5 | T3 | Schlange 🐍 | Assassin | Venomous-Strike | Beasts | POISON (pure) | A (Venom-Mastery) |
| 6 | T2 | Krake 🐙 | Carry | Tentacle-Grabber | Beasts + **Piraten** | STUN+SLOW | A (Tentacle-Multi-Grab) |
| 7 | T3 | Tiger 🐅 | Carry | Apex-Predator-Cat | Beasts | DAMAGE Crit (pure) | A (Pounce-Cunning) |
| 8 | T4 | Elefant 🐘 | Tank | Stomp-Heavy | Beasts | DAMAGE+STUN | A (Earthquake-Aura) |
| 9 | T4 | Skorpion 🦂 | Assassin | Sting-Venom | Beasts | POISON (pure) | A (Venom-Mastery) |
| 10 | T5 | Megalodon 🦈 | Fighter | Ocean-Apex | Beasts | DAMAGE+POISON | A (Blood-Frenzy) |

**Cooldown-Spread:** 3 · 3 · 3 · 4 · 4 · 4 · 5 · 6 · 7 · 8 — 6 distinkte CDs ✓
**Class-Verteilung:** Tank 2 · Carry 4 · Assassin 2 · Fighter 2 — 4 distinkt (kein Support, Beast-Cluster ist Predator-fokussiert)
**Pure-Single-Keyword Units (3):** Schlange (POISON), Skorpion (POISON), Tiger (DAMAGE-Crit)
**Cross-Theme-Units (3):** Wolf (Nordisch-Cross), Spinne (Yokai-Cross), Krake (Piraten-Cross)

---

## T1 — Wolf 🐺 — Fighter [Beasts + Nordisch]

**Vibe:** **CROSS zu Nordisch.** Klassischer Pack-Hunter-Wolf. In Nordic-Mythologie iconisch (Fenrir, Geri und Freki). Schnelle Pack-Pounce-Strikes, snowballs mit jedem Kill. Verbindet Beast-Nature + Norse-Mythology.

```
HP: 280 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 16 Damage & Haste 0.5s (self)
Crit: 15% | Crit Damage: 200%
Keywords: DAMAGE + HASTE (Compound — Pack-Pounce)

Passive (Base-Kit): ON_KILL → +3 Damage for this fight (stacks, Pack-Hunt-Mastery)
                    ("Wolf wird mit jedem Riss schneller und stärker")

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 1 → +10% Action Damage (Pack-Aura)
       (synergiert mit Nordic-Berserker, Wikinger-Krieger als "Pack-Member-Buff")
Lv 3 = +50 HP & +6 Damage
Lv 4 = +5% Crit Chance & +0.3s Haste-Duration
Lv 5 = ON_KILL → +1 permanent Damage (run-scope, cap +20, Hunt-Memory)
Lv 6 = +6 Damage
…
Lv 8 = ON_KILL → next 2 actions guaranteed Crit (Frenzy-Lock)
```

**Funktion:** T1 fast-Crit-Fighter mit Nordic-Bridge via Fenrir-Wolf-Symbolik. Pack-Aura buffed adjacent Allies — passt in Nordic-Berserker-Pack-Comp. Hunt-Memory accumulates über Run.

---

## T1 — Adler 🦅 — Carry [Beasts]

**Vibe:** Adler/Falcon Aerial-Predator. Sieht alles, dive-bombs Beute. Schnell, präzise. Iconic-Beast-Cluster-Trope.

```
HP: 220 | Range: 3 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 18 Damage & Haste 0.5s (self)
Crit: 20% | Crit Damage: 220%
Keywords: DAMAGE + HASTE (Compound — Dive-Bomb)

Passive (Base-Kit): ON_CRIT → +2 Damage for this fight (stacks, Eagle-Eye-Targeting)

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +30% Crit Damage (Aerial-Strike auf gebundene Beute)
Lv 3 = +8 Damage
Lv 4 = +5% Crit Chance & +0.3s Haste-Duration
Lv 5 = ON_KILL → +1 permanent Crit Chance (run-scope, cap +10)
Lv 6 = +8 Damage
…
Lv 8 = ON_CRIT → next Action guaranteed Crit (Hunting-Dive-Combo)
```

**Funktion:** Fast Crit-Carry mit Slow-Target-Synergie. Synergiert mit Spinne (Web-Slow) + Krake (Slow) für Adler-Combo-Setup.

---

## T2 — Spinne 🕷️ — Carry [Beasts + Yokai]

**Vibe:** **CROSS zu Yokai.** Real-world-Spinne mit Web-Bite. Japanische Mythologie hat **Jorogumo** (Spinnen-Yokai), passt thematisch perfekt — Spinne verbindet Beast-Nature + Yokai-Mythology.

```
HP: 200 | Range: 2 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Poison 2 & Slow 60 Ticks (1s)
Keywords: POISON + SLOW (Compound — Web-Bite)

Passive (Base-Kit): ON_POISON_DEALT (by self) → +1 own Poison-Value for this fight (stacks, Web-Mastery)

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +1 extra Poison Stack on Action (Web-Trap-Combo)
Lv 3 = +30 HP & +1 Poison Stack on Action
Lv 4 = +30 Ticks Slow-Duration (auf 1.5s)
Lv 5 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5, Web-Inheritance)
Lv 6 = +1 Poison Stack on Action
…
Lv 8 = +1 Action Target on Action (Multi-Web-Net)
```

**Funktion:** POISON+SLOW Dual-DoT-Carry. Yokai-Bridge via Jorogumo-Connection. Self-Combo via Slow→+Poison-Stacks.

---

## T3 — Bär 🐻 — Tank [Beasts]

**Vibe:** Grizzly/Brown-Bear-Slam-Brute. Schwere Pratzen, body-block. Tank-Identität.

```
HP: 420 | Range: 1 | Mana: / | CD: 6s | Target: Highest_Threat
Action: 28 Damage & Shield 20 (self)
Keywords: DAMAGE + SHIELD (Compound — Bear-Slam + Fur-Armor)

Passive (Base-Kit): ON_HIT_RECEIVED → +2 Damage for this fight (stacks, Rage-Stack)
                    ("Je mehr Wunden, desto wütender der Bär")

Lv 2 = Unlock Passive 2: While Shielded → +25% Action Damage (Tank-Berserk-Rage)
Lv 3 = +100 HP & +12 Damage
Lv 4 = +8 Shield Value
Lv 5 = ON_KILL → +5 permanent HP (run-scope, cap +30, Hunt-Memory)
Lv 6 = +100 HP
…
Lv 8 = ON_SHIELD_BREAK → ACTION_TRIGGER self (Rage-Burst Pattern-C, max 1× per Fight)
```

**Funktion:** Heavy-Tank mit Rage-Stack-Scaling. While-Shielded-Damage-Synergie (parallels Body-Cultivator Xianxia, Hyun-Sung KMR-pure-Shield).

---

## T3 — Schlange 🐍 — Assassin [Beasts]

**Vibe:** Pure-Venomous-Snake. Iconic Venom-Predator. Pure-POISON-Identität ohne Damage-keyword — die Schlange ist DURCH ihr Gift gefährlich, nicht durch Biss-Damage.

```
HP: 200 | Range: 1 | Mana: / | CD: 4s | Target: Highest_Threat
Action: Poison 3
Keywords: POISON (pure — Venomous-Strike)

Passive (Base-Kit): ON_POISON_DEALT (by self) → +1 own Poison-Value for this fight (stacks, Venom-Mastery)
                    & +1 Damage for this fight (latent damage via venom-toxin-bypass)

Lv 2 = Unlock Passive 2: vs. POISON ≥ 3-Target → +2 extra Poison Stack on Action (Venom-Cascade)
Lv 3 = +30 HP & +1 Poison Stack on Action
Lv 4 = +1 Poison Stack on Action
Lv 5 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5, Venom-Inheritance)
Lv 6 = +1 Poison Stack on Action
…
Lv 8 = +1 Action Target on Action (Multi-Strike)
```

**Funktion:** Pure-POISON Assassin (kein Damage-keyword). Klare Single-Keyword-Identität. Skaliert exponentiell mit eigenem Poison-Build via Venom-Cascade (vs. POISON ≥ 3).

---

## T2 — Krake 🐙 — Carry [Beasts + Piraten]

**Vibe:** **CROSS zu Piraten.** Kraken-style Sea-Monster mit 8 Tentacles. Iconisches Pirat-Folklore-Wesen (Kraken-Captain-Reference in Pirates-Theme). Tentakel-Greifer slowt UND stunt.

```
HP: 320 | Range: 2 | Mana: / | CD: 5s | Target: Highest_Threat
Action: Stun 30 Ticks (0.5s) & Slow 60 Ticks (1s)
Keywords: STUN + SLOW (Compound — Tentacle-Grab, kein Damage)

Passive (Base-Kit): ON_STUN_APPLIED → +1 own Stun-Duration for this fight (stacks, Tentacle-Mastery)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +25% Action Damage vs. STUNNED-Target (Tentacle-Lock-Aura)
Lv 3 = +60 HP & +30 Ticks Stun-Duration (auf 1s)
Lv 4 = +30 Ticks Slow-Duration (auf 1.5s)
Lv 5 = +1 Action Target on Action (Multi-Tentacle-Grab)
Lv 6 = ON_STUN_APPLIED → +1 permanent Stun-Duration (run-scope, cap +30 Ticks, Tentacle-Memory)
…
Lv 8 = +1 Action Target & vs. SLOWED-Target → +30 Ticks extra Stun-Duration
```

**Funktion:** Pure-CC-Carry (STUN+SLOW, kein Damage). Pirates-Bridge via Kraken-Folklore. Lv 2 Aura buffed adjacent Allies vs.-STUNNED-Targets (synergiert mit Pirates-Crew oder Beasts-Tiger/Wolf).

---

## T3 — Tiger 🐅 — Carry [Beasts]

**Vibe:** Apex-Predator-Cat. Pure-Crit-DPS. Lautlos, ein Schlag, ein Kill. Iconisches Beast-Cluster-T3.

```
HP: 240 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 24 Damage
Crit: 30% | Crit Damage: 240%
Keywords: DAMAGE Crit (pure — Apex-Pounce)

Passive (Base-Kit): ON_CRIT → +2 Damage for this fight (stacks, Pounce-Cunning)

Lv 2 = Unlock Passive 2: vs. Target HP < 50% → +50% Action Damage (Predator-Instinct — wounded prey)
Lv 3 = +12 Damage
Lv 4 = +5% Crit Chance
Lv 5 = ON_KILL → +1 permanent Damage AND +1 permanent Crit Chance (run-scope, caps +20/+10, Hunt-Memory)
Lv 6 = +12 Damage
…
Lv 8 = ON_CRIT → next 2 actions guaranteed Crit (Killstreak-Pounce)
```

**Funktion:** Pure-DAMAGE-Crit Apex-Carry. Predator-Instinct vs. low-HP-Target ist Beast-Theme-Signature. Synergiert mit DoT-Themes (Burn/Poison) die Targets schwächen.

---

## T4 — Elefant 🐘 — Tank [Beasts]

**Vibe:** Massive Elephant mit Stomp-Damage und AoE-Earthquake. Iconisches Heavy-Tank-Trope.

```
HP: 620 | Range: 1 | Mana: 80 | CD: 8s | Target: Highest_Threat
Action: 40 Damage & Stun 90 Ticks (1.5s)
Keywords: DAMAGE + STUN (Compound — Heavy-Stomp)

Passive (Base-Kit): ON_HIT_RECEIVED → +3 HP for this fight (stacks, Tough-Hide)
                    ("Elefanten-Haut wird mit jeder Wunde härter")

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +25% Action Damage vs. STUNNED-Target (Earthquake-Aura)
Lv 3 = +150 HP & +20 Damage
Lv 4 = Unlock Active: "Earthquake-Stomp" — Spend 60 Mana →
       50 Damage + Stun 1.5s to ALL_ENEMIES in Range 2 (AoE-Stomp-Burst)
Lv 5 = +150 HP & +30 Ticks Stun-Duration
Lv 6 = ON_KILL → +5 permanent HP (run-scope, cap +30, Stampede-Memory)
Lv 7 = +1 Action Target on Action (Multi-Stomp)
…
Lv 8 = -1s Cooldown (auf 7s) & vs. STUNNED-Target → +30% Action Damage (Self-Combo)
```

**Funktion:** T4 Heavy-Tank mit AoE-Stun-Active. Earthquake-Aura buffed adjacent Allies. Parallels Jötunn (Nordic) als Pure-Stun-Tank, aber DAMAGE-Compound (Stomp = damage + stun).

---

## T4 — Skorpion 🦂 — Assassin [Beasts]

**Vibe:** Wüsten-Skorpion mit tödlichem Stachel. Klein aber tödlich-vergiftet. Pure-POISON-Identität, Range 1 stinger-strike.

```
HP: 240 | Range: 1 | Mana: 60 | CD: 4s | Target: Highest_Threat
Action: Poison 5
Keywords: POISON (pure — Stinger-Sting)

Passive (Base-Kit): ON_POISON_DEALT (by self) → +1 own Poison-Value for this fight (stacks, Venom-Mastery)
                    & +1 Damage for this fight (latent-toxin-damage)

Lv 2 = Unlock Passive 2: vs. POISON ≥ 5-Target → instakill if HP < 15% (Lethal-Sting Execution)
Lv 3 = +50 HP & +1 Poison Stack on Action
Lv 4 = +1 Poison Stack on Action
Lv 5 = Unlock Active: "Lethal-Sting" — Spend 50 Mana → Poison 8 + 100% latent damage to Highest_Threat
Lv 6 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5)
…
Lv 8 = +1 Action Target on Action (Dual-Stinger)
```

**Funktion:** Pure-POISON T4 Assassin. Lv 2 Execution-Mechanic (instakill bei low-HP-Poisoned-Target via "Lethal-Sting" — uses condition_target_hp_pct_below + own poison-stack-condition). Parallels Schlange aber stärker.

---

## T5 — Megalodon 🦈 — Fighter [Beasts]

**Vibe:** **Ocean-Apex-Predator.** Größter Hai der jemals existierte (extinct). Bite + Blood-Trail. Iconic-Ocean-Beast-T5.

```
HP: 720 | Range: 1 | Mana: 100 | CD: 7s | Target: Highest_Threat
Action: 70 Damage & Poison 4
Crit: 15% | Crit Damage: 250%
Keywords: DAMAGE + POISON (Compound — Mega-Bite + Blood-Trail)

Passive (Base-Kit): ON_KILL → +5 Damage AND +1 Poison-Value for this fight (dual-stacks, Blood-Frenzy)
                    & +3 permanent Damage (run-scope, cap +30, Apex-Hunter-Legacy)
                    (Doppel-Layer Hunt-Memory: per-Fight UND per-Run)

Lv 2 = +150 HP & +25 Damage
Lv 3 = +1 Poison Stack on Action
Lv 4 = Unlock Active: "Frenzy-Charge" — Spend 80 Mana → 150% Damage + Poison 5 to 2 NEAREST_N
Lv 5 = vs. POISON-Target → +30% Action Damage (Blood-in-the-Water Self-Combo)
Lv 6 = ON_KILL → +1 Action Target for next 2 Actions (Feeding-Frenzy)
Lv 7 = +1 Action Target on regular Action
…
Lv 8 = -1s Cooldown (auf 6s) & ON_KILL → next Action guaranteed Crit
```

**Funktion:** T5 Pure-Beast-Anker. Doppel-Hunt-Memory (per-Fight + per-Run). Self-Combo via own-Poison + Blood-in-the-Water. Active "Frenzy-Charge" für AoE-Burst. Parallels Apex (Superheroes) und Cheonma (Xianxia/KMR Tian Mo) als T5 Run-Snowball-Carry.

---

## Build-Paths

**Pure-Beasts-Run** (kein Bridge-Reliance):
Core: alle 10 Units. Spielt sich als **Predator-Cluster mit Hunt-Memory-Snowball**. Wolf/Adler/Tiger spammen schnelle Strikes, Bär + Elefant Frontline, Schlange/Skorpion/Spinne Poison-Layer, Krake Setup-CC, Megalodon T5-Apex-Anker. Wenig Sustain (kein Support), aber massive Damage und Run-Long-Snowball via Hunt-Memory.

**Beasts + Nordisch** (Wolf-Pack-Berserker):
Core: Wolf (Bridge) + Berserker (Nordic) + Thor + Einherjar + Skald. Wolf's Pack-Aura buffed Berserker-Crit-Frenzy. Nordic Honor-Bond (ON_ALLY_DEATH) + Beasts Hunt-Memory = doppelt-Snowball-Pattern.

**Beasts + Yokai** (Spinne-Curse-Web):
Core: Spinne (Bridge) + Yokai-Slow-Layer (Kappa, Tanuki, Yurei) + Yokai-Poison (Nure-onna). Maximum-CC-Web-Comp. Adler + Spinne's Slow buffs Yokai's vs.-SLOWED-Conditions. Cross-Themen-CC-Synergie.

**Beasts + Piraten** (Krake-Kraken-Sea-Crew):
Core: Krake (Bridge) + Megalodon + Pirates-Crew. Sea-Apex-Cluster. Captain's Plunder-Loot + Megalodon's Apex-Hunter-Legacy = doppelt-Run-Snowball-Pattern. Krake's STUN-Setup feeds Pirates-Damage-Carrys.

**Beasts als Universal-Splash:**
- **1× Tiger** = T3 Pure-Crit-Damage-Splash mit Predator-Instinct (vs. low-HP)
- **1× Bär** = T2 Tank-Splash mit Rage-Stack-Scaling
- **1× Schlange/Skorpion** = Pure-POISON-Carry für Poison-Builds
- **1× Megalodon** = T5 Heavy-Hitter-Splash mit Doppel-Hunt-Memory

**Cross-Theme-Synergie-Triggers:**
- vs. SLOWED-Target: Adler, Tiger profitieren von Yokai/Robots/Vehicles-Slow-Layer
- vs. STUNNED-Target: Elefant Self-Combo + Krake-Aura — feeds Nordic/Xianxia/Magical-Girls-Stun-Damage-Cluster
- vs. POISON-Target: Megalodon Blood-in-the-Water — pairs mit Pirates-POISON-Sub-Layer (post-Wuxia-Auflösung)
- Pack-Aura (Wolf Lv 2): buffed adjacent Allies — funktioniert in jeder Comp mit Beasts splashed

---

## Engine-Bedarfs-Zusammenfassung

**Neue SimChampion-Felder:** keine
**Neue UnitData-Felder:** keine
**Neue AbilityData-Felder:** keine
**Neue Trigger:** keine
**Neue Effects:** keine
**Erweiterte Conditions:** keine

**Beasts ist das elfte Zero-Engine-Extension-Theme in Folge.** Alle Mechaniken nutzen existing Engine-Bits (Crit, ON_KILL, condition_target_hp_pct_below für Tiger-Predator-Instinct, ON_POISON_DEALT, etc.).

Note zu Skorpion Lv 2 "Lethal-Sting Execution": Instakill bei (target HP < 15% AND target POISON ≥ 5) lässt sich via existing `ACTION_DAMAGE_MULT` mit condition_target_hp_pct_below + condition_target_keyword (POISON) implementieren. Bei "1000× Action-Damage-Multiplier" auf low-HP-Target = effektiver Instakill. Kein neuer Engine-Bit nötig.

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md)
- Cross-Theme-Bridges (zu existierenden Themes):
  - Wolf → Nordisch ([nordic.md](nordic.md)) — Fenrir-style Pack-Wolf
  - Spinne → Yokai ([yokai.md](yokai.md)) — Jorogumo-style Spider-Spirit
  - Krake → Piraten ([pirates.md](pirates.md)) — Kraken-style Sea-Monster
- Engine-Extensions (alle Reuse): [../units.md](../units.md) §13 Theme-System

**Beast-Inspirationen:**
- Reale Wildlife/Nature-Tropes (David Attenborough Vibe)
- Fauna-Folklore: Wolf (Fenrir, Werewolf), Spider (Jorogumo, Arachne), Kraken (Sea-Monster)
- Apex-Predators: Tiger, Krokodil, Megalodon
- Klassische "Animal-Combat"-Tropes (Lion King, Princess Mononoke, Avatar)
