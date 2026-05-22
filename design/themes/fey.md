# Fey

**Theme-Größe:** Mittel (7 Units)
**Primary Keyword:** HEAL (4/7 = 57%)
**Tags:** `Fey`
**Bridges:** 0 von Fey-Seite (eigenständiges Faerie-Cluster). Cross-Theme via HEAL/SHIELD-Layer für alle DAMAGE-fokussierten Themes (KMR, Xianxia, Nordic) — Fey ist DER Sustain-Provider im Roster.

---

## Theme-Identität

**Vibe:** Faerie-Wesen, Hochelfen, Waldgeister, Natur-Magie. Mischung aus Tolkien-High-Fantasy (Treants, Dryads), keltischer Folklore (Sídhe, Phooka, Banshee), und klassischen Faerie-Tales (Unicorn, Pixie). Themen: **Wachstum, Heilung, Schutz, Bindung durch Wurzeln, naturmagische Eleganz**.

Kanonische Wesen:
- **Pixie:** Kleine Faerie-Lichtwesen, Blessing-Spender
- **Dryad:** Baumgeist-Frau, an einen Baum gebunden, Nature-Mother
- **Phooka:** Irischer Trickster-Shapeshifter (Pferd, Ziegenbock, Hund)
- **Druid:** Naturmagier, oft hochelfisch in High-Fantasy
- **Banshee:** Wailing-Spirit-Frau, ihr Schrei kündigt Tod an
- **Unicorn:** Heiliges Einhorn, reine Heilkraft, gegen Korruption
- **Treant:** Uralter Baum-Wächter, langsam aber gewaltig

**Drei orthogonale Layer pro Unit:**
1. **Keyword-Identität** — HEAL-zentriert, mit SHIELD/SLOW/POISON-Variationen
2. **Theme-Mechanik:** **Nature-Growth-Scaling** via Base-Kit ON_HEAL_ACTION-Triggers
3. **Permanente Buffs** — "Nature's-Blessing" run-scope-Wachstum

---

## Fey-Mechanik: Nature-Growth (Zero-Engine-Extension)

Wie Wuxia/Chin.Myth/Yokai/Nordic ist Fey ein **Zero-Engine-Extension-Theme**. Keine neue Engine-Bits.

**Theme-Signatur via existierender Engine:**
- **Nature-Growth-Scaling:** Jede Fey-Unit hat Base-Kit `ON_HEAL_ACTION → +N Stat (stacks)` ODER `ON_HEAL_RECEIVED → +N Stat (stacks)`. Existing STAT_BONUS duration=0.
- **Heal-Layer-Priorität:** 4/7 Units haben HEAL — größte HEAL-Konzentration im Roster. Fey ist die **erste Theme mit HEAL als unbestrittener Primary-Identity** (Wuxia, KMR, Xianxia, Nordic haben HEAL nur als Sekundär).
- **Cross-Theme-Sustain:** Fey-Units splashen in JEDE DAMAGE-fokussierte Comp als Sustain-Layer. Pixie 1× = Cheap Heal-Splash. Unicorn 1× = Mega-Heal-Splash. Dryad/Treant = Tank-Frontline mit Heal/Shield.

**Build-Identität:** Fey ist **Pure-Healer-Cluster + Nature-Growth-Theme**. Spielt sich völlig anders als jedes andere Theme — fast keine eigene Damage-Quelle (nur Phooka + Banshee), sondern als Lebenslinie für DAMAGE-Allies aus anderen Themes.

**Permanent-Buff-Flavor:** "Nature's-Blessing" — per-Heal-Action permanenter Heal-Value-Gewinn oder BATTLE_END team-wide Heal/Shield-Buffs ("Wachsende Natur stärkt jeden Run").

**Engine-Cost:** **ZERO neue Engine-Bits.**

---

## Roster — 9 Units

| # | Tier | Name | Class | Inspiration | Tags | Primary Keywords | Chain-Pattern |
|---|---|---|---|---|---|---|---|
| 1 | T1 | Pixie | Support | Faerie-Lichtwesen | Fey | HEAL (pure) | A (Heal-Mastery) |
| 2 | T2 | Dryad | Tank | Baumgeist-Frau | Fey | HEAL + SHIELD | A (Heal→Shield-Stack) |
| 3 | T1 | Phooka | Assassin | Trickster-Shapeshifter | Fey | DAMAGE + SLOW (Crit) | A (Crit-Cunning) |
| 4 | T3 | Druid | Support | Natur-Magier | Fey | HEAL + HASTE | A (Heal-Mastery + Nature-Quickening) |
| 4.5 | T3 | **Beast-Druid** 🌿🐺 | Carry | Tier-Bändiger-Druid (Absurd-Cross) | Fey + **Tiere** | DAMAGE + HEAL | A (Pack-Hunt-Bond) |
| 5 | T4 | Banshee | Carry | Wailing-Spirit-Frau | Fey | DAMAGE + POISON | A (Poison-Mastery) |
| 5.5 | T2 | **Punk-Banshee** 🎸💀 | Carry | Death-Metal-Schrei-Hexe (Absurd-Cross) | Fey + **Memes** | DAMAGE + POISON | A (Death-Metal-Scream + Mosh-Pit) |
| 6 | T4 | Unicorn 🦄 | Support | Heiliges Einhorn | Fey | HEAL (pure mega) | A (Heal-Aura-Wachstum) |
| 7 | T5 | Treant 🌳 | Tank | Uralter Baum-Wächter | Fey | SHIELD + SLOW | A (Shield-Endurance) |

**Cooldown-Spread:** 3 · 3 · 4 · 5 · 5 · 6 · 8 — 5 distinkte CDs.

**Class-Verteilung:** Tank 2 · Support 3 · Assassin 1 · Carry 1 — 4 distinkt vertreten (kein Fighter — Fey ist nicht für direkte Konfrontation gemacht, sondern für Support/Trickery).

**Keyword-Coverage:**
- HEAL: 4 (57%) — primary, dominant
- SHIELD: 2 (Dryad, Treant)
- DAMAGE: 2 (Phooka, Banshee) — **bewusst minimal**, Fey ist Heal-Cluster
- SLOW: 2 (Phooka, Treant)
- POISON: 1 (Banshee)
- HASTE: 1 (Druid)
- BURN/STUN: 0

**Pure-Single-Keyword Units:** Pixie (HEAL), Unicorn (HEAL) — Fey hat die meisten Pure-HEAL-Identitäten

---

## T1 — Pixie — Support [Fey]

**Vibe:** Pixie — kleines Faerie-Lichtwesen aus klassischer Folklore und Fantasy (Tinker Bell, Disney-Style + Folklore-Pixies). Schwirrt, schillert, spendet kleine Heilungen. Cheap T1 Support für jedes Roster.

```
HP: 180 | Range: 3 | Mana: / | CD: 3s | Target: Lowest_HP_Ally
Action: Heal 15
Keywords: HEAL  (pure — Faerie-Blessing, nichts anderes)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Pixie-Sparkle)
                    (Pixie's Heilung wird mit jedem Funken stärker, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_HEAL_RECEIVED → next ally damage +5 for this fight (Cheers-Buff)
       (Pixie's Magie inspiriert geheilte Allies)
Lv 3 = +30 HP & +5 Heal
Lv 4 = +1 Action Target on Action (Multi-Sparkle)
Lv 5 = ON_KILL (by any ally she healed) → +1 permanent Heal (run-scope, cap +10)
       (Symbiotic-Bond — geheilte Allies füttern Pixie's Mastery)
Lv 6 = +5 Heal
…
Lv 8 = +1 Action Target & ON_HEAL_ACTION → +1 Damage to healed ally for fight (stacks)
```

**Funktion:** Cheap T1 Pure-Healer. Klare Single-Keyword-Identität — HEAL only. Macht Fey-Splash in jeder Comp viable: 1× Pixie = günstige Heal-Quelle die mit Run wächst. Cheers-Buff (Lv 2) inspiriert geheilte Allies — kleine Cross-Theme-Damage-Synergie.

---

## T2 — Dryad — Tank [Fey]

**Vibe:** Dryad — Baumgeist-Frau aus griechischer und keltischer Mythologie + High-Fantasy. An einen Baum gebunden, Nature-Mother-Energie, schützt mit Bark-Armor. Iconic-Tank mit Heal-Aura.

```
HP: 380 | Range: 2 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 22 & Shield 12
Keywords: HEAL + SHIELD  (Compound — Bark-Armor + Nature-Heal)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Shield-Value for this fight (stacks, Bark-Hardening)
                    (Dryad's Rinde verdichtet sich mit jeder Heilung, ab Tick 1)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 1 → ON_HIT_RECEIVED → Heal 3 (Tree-Roots-Aura)
       (Dryad heilt adjacent Allies passiv via Wurzelnetz)
Lv 3 = +60 HP & +8 Heal
Lv 4 = +5 Shield Value
Lv 5 = +60 HP & ON_SHIELD_GIVEN → +1 permanent Shield-Value (run-scope, cap +10)
Lv 6 = +1 Action Target (multi-Bless)
…
Lv 8 = BATTLE_END → +1 permanent Heal AND +1 permanent Shield-Value to all Allies (cap +5 each)
```

**Funktion:** Mid-Tank-Support-Hybrid. Action heilt + shieldet dual-target. Lv 2 Tree-Roots-Aura ist ihre Signature — sie heilt passiv adjacent Allies. Macht sie zur **Frontline-Wurzelnetz-Heilerin** — anders als Pure-Tank-Tanks wie Einherjar (Nordic).

---

## T1 — Phooka — Assassin [Fey]

**Vibe:** Phooka (Púca, *ˈpuː-kə*) — irischer Trickster-Shapeshifter aus keltischer Folklore. Erscheint als schwarzes Pferd, Ziegenbock, Hund oder Hase. Verspielt aber gefährlich. In Fey-Lore die "dunkle" Faerie — listig, schnell, tödlich.

```
HP: 230 | Range: 1 | Mana: / | CD: 3s | Target: Highest_Threat
Action: 18 Damage & Slow 30 Ticks (0.5s)
Crit: 20% | Crit Damage: 220%
Keywords: DAMAGE + SLOW  (Compound — Shapeshifter-Strike)

Passive (Base-Kit): ON_CRIT → +1 Damage for this fight (stacks, Trickster-Cunning)
                    (Phooka lernt mit jedem Treffer, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. SLOWED-Target → +30% Crit Damage (Charm-Finisher)
Lv 3 = +12 Damage
Lv 4 = +10% Crit Chance & +30 Ticks Slow-Duration
Lv 5 = ON_CRIT → +1 permanent Crit Chance (run-scope, cap +10)
Lv 6 = +12 Damage & ON_KILL → +0.5s Slow-Duration next action (Shape-Change-Hunt)
…
Lv 8 = ON_CRIT → next 2 actions next_actions_damage_mult +30%
```

**Funktion:** Schneller Fey-Crit-Assassin (3s CD). Phooka ist die einzige Fey-DPS-Quelle — sie ist die "Dunkle-Faerie" Variante mit echtem Damage-Output. Self-Combo via Slow→Crit-Damage-Bonus. Bringt DAMAGE in ein ansonsten Heal/Shield-Roster.

---

## T3 — Beast-Druid 🌿🐺 — Carry [Fey + Tiere] *(Absurd-Cross)*

**Vibe:** **CROSS zu Tiere.** Druid der mit Tieren symbiotisch lebt — trägt Wolf-Pelz, hat Adler-Companion auf Schulter, kann sich kurz in Wolf-Form verwandeln. Halb-Fey-Naturmagier, halb-Tier-Bändiger. Bridge zwischen Fey-Nature-Magic und Tiere-Predator-Cluster.

```
HP: 260 | Range: 2 | Mana: 60 | CD: 4s | Target: Highest_Threat
Action: 22 Damage & Heal 12 (Lowest_HP_Ally)
Keywords: DAMAGE + HEAL (Compound — Beast-Strike + Nature-Heal)

Passive (Base-Kit): ON_ACTION → +1 Damage AND +1 Heal-Value for this fight (dual-stacks, Druid-Beast-Mastery)
                    ("Mit jeder Verwandlung wird Tier-Bond stärker")

Lv 2 = Unlock Passive 2: ON_KILL → next Action +0.5s Haste (self) (Wolf-Pounce-Rush)
Lv 3 = +50 HP & +8 Damage
Lv 4 = ON_ACTION → if adjacent Tiere-Ally → +20% Action Damage (Pack-Hunt-Bond)
Lv 5 = +1 Action Target on Action
Lv 6 = ON_KILL → +1 permanent Damage AND +1 permanent Heal (run-scope, cap +15/+5)
…
Lv 8 = ON_KILL → next 2 actions guaranteed Crit (Beast-Mode-Awakening)
```

**Funktion:** T3 Hybrid-Damage+Heal-Carry mit Beast-Pack-Aura. Lv 4 buffed wenn adjacent Tiere-Ally — Cross-Theme-Synergie. Bringt Damage in das ansonsten Heal-fokussierte Fey-Theme.

---

## T3 — Druid — Support [Fey]

**Vibe:** Druid — Hochelfischer Natur-Magier oder Keltischer Eichen-Priester. Symbiose mit Tieren und Pflanzen, ruft Storms, beschleunigt Pflanzenwachstum. Standard High-Fantasy-Druid wie in D&D/Pathfinder.

```
HP: 250 | Range: 3 | Mana: / | CD: 5s | Target: Lowest_HP_Ally
Action: Heal 25 & Haste 1.5s
Keywords: HEAL + HASTE  (Compound — Nature-Quickening)

Passive (Base-Kit): ON_HEAL_ACTION → +1 Heal-Value for this fight (stacks, Druid-Mastery)
                    (Druid's Naturheilung wächst mit jeder Anwendung, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_ALLY_HASTED → +1 Damage for that Ally for this fight (stacks)
       (Nature-Quickening — gehastete Allies werden auch stärker)
Lv 3 = +60 HP & +8 Heal
Lv 4 = +0.5s Haste Duration (auf 2s)
Lv 5 = +1 Action Target on Action
Lv 6 = ON_HEAL_ACTION (5th in fight) → AoE Heal 10 to ALL_ALLIES
       (Nature-Surge — alle 5 Heals kommt ein Burst-Aoe-Heal)
…
Lv 8 = BATTLE_END → +1 permanent Heal to all Allies (run-scope, cap +5)
```

**Funktion:** Heal+Haste Support, parallels Skald (Nordic), Bai Mei (Xianxia), Soo-Yeon (KMR). Lv 6 Nature-Surge ist seine Signature: alle 5 Heils triggert ein team-wide Heal-Burst. Macht ihn zum Late-Fight-Save-Provider.

---

## T4 — Banshee — Carry [Fey]

**Vibe:** Banshee (Bean Sídhe, "Frau aus der Faerie-Welt") — irische Folklore. Ihr Wail kündigt den Tod an, ihr Klang vergiftet Geister. Sonic-Damage + Poison-Curse. Iconic für gefährliche Female-Spirit-Carry.

```
HP: 240 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 16 Damage & Poison 2
Keywords: DAMAGE + POISON  (Compound — Sonic-Scream)

Passive (Base-Kit): ON_POISON_DEALT (by self) → +1 own Poison-Value for this fight (stacks, Wail-Mastery)
                    (Banshee's Schrei wird mit jeder Anwendung intensiver, ab Tick 1)

Lv 2 = Unlock Passive 2: vs. POISON ≥ 3-Target → +30% Action Damage (Death-Wail Self-Combo)
Lv 3 = +50 HP & +1 Poison Stack on Action
Lv 4 = +8 Damage
Lv 5 = ON_KILL → +1 permanent Poison-Value (run-scope, cap +5)
Lv 6 = +1 Action Target on Action (multi-Wail)
…
Lv 8 = ON_ALLY_DEATH → next 3 actions guaranteed Crit-Sonic-Damage
       (Death's Herald — Banshee verstärkt nach Verlust)
```

**Funktion:** Sonic-Carry mit DAMAGE+POISON dual-DoT. Base-Kit Wail-Mastery skaliert ihre Poison-Output. Self-Combo via vs.-POISON-Target-Bonus. Lv 8 Death's-Herald macht sie zur **Reactive-Power-Spike-Unit** — wenn Allies fallen, wird sie zur Vengeance-Caster.

---

## T2 — Punk-Banshee 🎸💀 — Carry [Fey + Memes] *(Absurd-Cross)*

**Vibe:** **CROSS zu Memes.** Banshee die nicht trauernd in der Heide klagt, sondern auf einer Underground-Death-Metal-Bühne kreischt. Smudged Eyeliner, zerrissene Jeans, E-Gitarre statt Wand. Ihr Schrei ist nicht mehr Death-Omen — er ist ein **Live-Konzert-Wail**. Mosh-Pit-Energy für jeden Yokai/Fey/Memes-Mix. *"WAAAAAAA-... ähm, AAAARRRHH! YEAAAH!"*

```
HP: 240 | Range: 3 | Mana: / | CD: 4s | Target: Highest_Threat
Action: 14 Damage & Poison 2  (Death-Metal-Scream — sonisches Akustik-Trauma)
Keywords: DAMAGE + POISON  (Compound — Sonic-Toxin)

Passive (Base-Kit): ON_ACTION → +1 Damage AND +1 Poison-Value for this fight (dual-stacks, Encore-Crescendo)
                    (Punk-Banshee wird mit jedem Riff wütender, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_ACTION → Damage all Adjacent Enemies for 6 Damage (Mosh-Pit-AoE-Splash)
Lv 3 = +30 HP & +4 Damage
Lv 4 = vs. POISON-Target → +20% Damage (Resonance-Frequency)
Lv 5 = ON_KILL → next 2 Actions +1 Action Target (Encore-Tour, Multi-Stage-Performance)
Lv 6 = +1 Poison Stack on Action (Base auf Poison 3)
…
Lv 8 = ON_KILL → +1 permanent Damage AND +1 permanent Poison-Value (run-scope, both cap +10, Discography-Mastery)
```

**Funktion:** T3 dual-DoT-Carry mit AoE-Mosh-Pit-Mechanik. Verglichen mit Banshee (Lv 5+ Reactive): Punk-Banshee ist **proaktive Action-Stack-Carry** — sie skaliert linear pro Action, statt auf Ally-Deaths zu warten. Mosh-Pit-Splash macht sie zur Sub-T5-Sweeper-Unit. Bridge zu Memes via absurde Death-Metal-Aesthetic + Wordplay (Wail → Riff).

---

## T4 — Unicorn 🦄 — Support [Fey]

**Vibe:** Einhorn — heiliges Wesen aus mittelalterlicher Folklore und Fantasy. Symbol für Reinheit, Heilkraft, Anti-Korruption. Iconic ist die Idee dass nur reines Wesen ein Einhorn berühren kann. In unserem Kontext: **Pure-Heal-Mega** — die mächtigste Healer-Unit im Roster.

```
HP: 380 | Range: 3 | Mana: / | CD: 6s | Target: Lowest_HP_Ally
Action: Heal 45
Keywords: HEAL  (pure mega — Sacred-Restoration)

Passive (Base-Kit): ON_HEAL_ACTION → +2 Heal-Value for this fight (stacks, Sacred-Power)
                    (Einhorn's Heilkraft wächst stärker als andere Healer, ab Tick 1)

Lv 2 = Unlock Passive 2: ON_HEAL_ACTION → if target has DoT (Burn/Poison) → cleanse ALL DoT-Stacks
       (Purification — Einhorn-Heilung reinigt Korruption komplett)
Lv 3 = +80 HP & +10 Heal
Lv 4 = +1 Action Target on Action (multi-Bless)
Lv 5 = +12 Heal & ON_HEAL_ACTION → if target HP < 50% → +50% Heal (Crisis-Surge)
Lv 6 = +80 HP
Lv 7 = +1 Action Target
…
Lv 8 = BATTLE_END → +2 permanent Heal to all Allies (run-scope, cap +10)
```

**Funktion:** Pure-HEAL T4 Mega-Healer. Klare Single-Keyword-Identität — Einhorn heilt NUR, mit überlegener Heal-Power (45 vs. 22-25 anderer Healer). Lv 2 Purification cleansed DoT-Stacks vollständig — natural Counter zu Burn/Poison-Themes. Lv 5 Crisis-Surge macht ihn zum Save-the-Team-Healer wenn Allies einbrechen.

---

## T5 — Treant 🌳 — Tank [Fey]

**Vibe:** Treant (Tolkien Ent-style) — uralter Baum-Wächter. Langsam, gewaltig, beweglich. Spricht alte Sprachen. Beschützt den Wald, bindet Eindringlinge mit Wurzeln. Iconic massive Tank-Identität.

```
HP: 800 | Range: 1 | Mana: 100 | CD: 8s | Target: Lowest_HP_Ally
Action: Shield 40 & Slow 60 Ticks (1s) auf nearest enemy
Keywords: SHIELD + SLOW  (Compound — Bark-Armor + Root-Binding)

Passive (Base-Kit): ON_HIT_RECEIVED → +1 Shield-Value for this fight (stacks, Bark-Hardening)
                    (Treant's Rinde verdichtet sich, ab Tick 1)

Lv 2 = Unlock Passive 2: ALLIES_IN_RANGE 2 → +20% Action Damage vs. SLOWED-Target
       (Forest-Hold — wenn der Wald hält, schlagen Allies härter)
Lv 3 = +200 HP & +10 Shield Value
Lv 4 = Unlock Active: "Ancient-Grove-Roots" — Spend 80 Mana →
       Slow 120 Ticks (2s) auf ALL_ENEMIES + Shield 30 auf ALL_ALLIES
Lv 5 = +200 HP & +30 Ticks Slow-Duration
Lv 6 = ON_SHIELD_GIVEN → +5 permanent HP to that Ally (run-scope, cap +30)
Lv 7 = +1 Action Target on Action (multi-Shield)
…
Lv 8 = BATTLE_END → +1 permanent Shield-Value to all Allies (cap +10) &
       -1s Cooldown (auf 7s)
```

**Funktion:** Massive Frontline-Tank mit SHIELD+SLOW Compound. Klare Identität: Treant **schützt UND bindet** — kein eigener Damage, sondern Control + Sustain. Lv 4 Ancient-Grove-Roots ist seine Win-Condition-Active: AoE-Slow + AoE-Shield für gesamtes Team. Parallels Kappa/Jötunn als Pure-Control-Tank, aber mit Shield-Output-Layer.

---

## Build-Paths

**Pure-Fey-Run** (kein Bridge-Reliance):
Core: Pixie, Dryad, Phooka, Druid, Banshee, Unicorn, Treant (alle 7). Spielt sich als **Heal-Sustain-Run mit langem Battle-Survival** — der Damage kommt langsam (nur Phooka + Banshee), aber das Team stirbt nicht. Treant + Dryad sind unbesiegbare Frontline. Pure-Fey braucht Geduld und Damage-Patience, aber gewinnt durch Überleben.

**Fey + Xianxia** (Heal-Cultivation-Combo):
Core: Pixie + Unicorn + Druid + **Xianxia Late-Game-DPS** (Long Yan, Tian Mo, Lei Tian). Fey-Healer halten Xianxia-Carries am Leben während deren STAT_BONUS-Stacks (flavored als Cultivation) wachsen. Lv 7 Unicorn-Crisis-Surge + Lv 6 Druid-Nature-Surge = team-wide Heal-Bursts triggern in Notfällen.

**Fey + Nordic** (Heal-Rage-Combo):
Core: Druid + Pixie + Dryad + **Nordic Damage** (Berserker, Thor, Jötunn). Druid's Haste-Inspiration + Berserker's Below-50%-Rage = Berserker bleibt strategisch low-HP für Damage-Boost, Druid heilt strategisch zurück. Pixie/Dryad halten Frontline.

**Fey + KMR** (Heal-Awakening-Cluster):
Core: Druid + Pixie + Unicorn + **KMR Healers** (Joo-Hee, Soo-Yeon, Jin-Yong). Mega-Heal-Cluster mit 4-5 Healers. Awakening-Cascades feuern auf low-HP-Triggers, danach Heal-Cluster restored alle. Unicorn cleanses Burn/Poison von gegnerischen Themes.

**Fey + Yokai** (Heal-Slow-Control-Cluster):
Core: Treant + Phooka + **Yokai Slow-Layer** (Kappa, Tanuki, Yurei). Maximum-SLOW-Layer mit Treant's AoE-Root-Active. Phooka liefert DPS. Yurei + Druid + Pixie heilen.

**Fey als Universal-Splash** (das wichtigste!):
- 1× Pixie = **Cheapster Heal-Splash** für JEDES Roster — billiger T1 Heal-Provider
- 1× Unicorn = **Mega-Heal-Splash** für Mid-Game-Sustain in Comps die DoT-Cleanse brauchen
- 1× Treant = T5-Tank-Splash mit AoE-Slow-Active
- 1× Druid = Heal+Haste-Splash für jede Comp mit HASTE-Triggern (Junger Meister, Berserker, etc.)

**Cross-Theme-Synergie-Triggers für andere Themes:**
- ON_HEAL_RECEIVED: Junger Meister Lv 7 (Xianxia, +3 Cult), Pixie Lv 2 (Cheers-Buff), Joo-Hee/Soo-Yeon (KMR)
- vs. SLOWED-Target: Phooka/Treant slowt, viele Themes profitieren (Lei Tian/Tian Mo Xianxia, Jin-Woo KMR, Oni Yokai)
- BURN/POISON-Cleanse via Unicorn: Counter-Pick vs Burn-heavy oder Poison-heavy enemy-Comps

---

## Engine-Bedarfs-Zusammenfassung

**Neue SimChampion-Felder:** keine
**Neue UnitData-Felder:** keine
**Neue AbilityData-Felder:** keine
**Neue Trigger:** keine
**Neue Effects:** keine
**Erweiterte Conditions:** keine

**Fey ist das fünfte Zero-Engine-Extension-Theme in Folge** (nach Wuxia, Chin.Myth, Yokai, Nordic). Alle Mechaniken nutzen existing Engine-Bits.

Bemerkenswert: Unicorn's "Purification" (cleanse DoT auf Heal) nutzt die existing Heal-Interaction-Mechanik aus keywords.md (Healing reduziert Burn-Stacks um 10% des Heilwerts, Poison-Stacks um 10%). Lv 2 Purification fügt nur "ALL DoT-Stacks → 0" als Spezialfall hinzu, was via `KEYWORD_APPLY HEALING` mit speziellem Side-Effect-Flag implementierbar wäre. Aber das ist Detail-Implementation, kein neuer Engine-Pfad.

---

## Referenzen

- Theme-Guideline: [_guideline.md](_guideline.md)
- Cross-Theme-Konsumer der Fey-HEAL-Layer:
  - Alle Themes profitieren von Sustain
  - Xianxia Junger Meister (Lv 7 ON_HEAL_RECEIVED → +3 Cult)
  - KMR Heilers können in Mega-Heal-Cluster mit Fey
  - Nordic Berserker (Below-50%-Rage → Druid/Pixie healing strategically)
- Cross-Theme-Konsumer der Fey-SLOW-Layer (Phooka/Treant):
  - Xianxia Lei Tian/Tian Mo (via SLOW als Setup für Stun-Synergie)
  - Yokai SLOW-Layer-Konsumer
- Engine-Extensions (alle Reuse): [../units.md](../units.md) §13 Theme-System

**Mythologische Inspirationen:**
- Tolkien — *Lord of the Rings* (Treants, Elves)
- Keltische Folklore — Sídhe, Phooka, Banshee
- Mittelalterliche Bestiarien — Unicorn (Pliny's Natural History, mittelalterliche Tapisserien)
- D&D / Pathfinder — Druid-Class, Pixie/Sprite
- Klassische Faerie-Tales — Brothers Grimm, Shakespeare's *A Midsummer Night's Dream* (Puck = Phooka-equivalent)
