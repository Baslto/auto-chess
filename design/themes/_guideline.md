# Theme Design Guideline

**Status:** Living Document — abgeleitet aus dem Xianxia-Pilot ([xianxia.md](xianxia.md)).
**Zweck:** Konsistente Theme-Designs für die 17 geplanten Themes des Roster-Overhauls Phase 4+.

---

## Theme-System — Konzeptioneller Überblick

**Bazaar-Style Theme-Tags** statt TFT-Threshold-Synergien. **Pure-Keyword-Mechanik** — keine theme-spezifischen Engine-Counter, Themes existieren nur als Tags + Trigger-Filter.

- Themes sind **Tags** auf Units (`themes: PackedStringArray`)
- Keine automatischen Threshold-Boni ("3 Yokai aktiv = …")
- **Keine theme-spezifischen Engine-Mechaniken** (kein Cultivation-Counter, kein Awakening-Flag, etc.)
- Synergien entstehen über **theme-gefilterte Trigger und Effekte** in individuellen Unit-Abilities — die Mechanik selbst ist immer keyword-basiert (STAT_BONUS, CDR_APPLY, ACTION_TRIGGER, Keyword-Stacks)
- **Multi-Tag (Hybrid):** Meiste Units 1 Theme, ~50% Bridge-Units mit 2 Themes
- **Build-Variety durch Theme-Kombination**, nicht durch Theme-Tiefe
- **"Cultivation" / "Awakening"** sind Flavor-Naming für in-fight Keyword-Stacking bzw. `once_per_fight`-Threshold-Unlock — kein eigener Engine-Counter

**Aktuelle Themes** (12 implementiert + Mythologie-Erweiterungs-Stopp):
- Mythologie-Cluster: **Xianxia · KMR · Yokai · Nordisch · Fey**
- Absurd-Cluster: **Roboter · Piraten · Magical-Girls · Superhelden · Fahrzeuge · Tiere · Memes**
- ~~Wuxia~~, ~~Chin.Mythologie~~ dissolved (Migration zu Xianxia/Pirates)
- Geplante Mythologie-Themes (**ON HOLD, kein weiterer Ausbau**): Celestial, Bestienbändiger, Djinn, Griechisch, Necromancer, Eldritch, Demonic, Schwarm, Ägyptisch, Slawisch

---

## 1. Theme-Identität festlegen

**Vor jedem Roster:**
- **Vibe & Quellen** (welche Tropes/Bilder)
- **1 Signatur-Mechanik** (oder bewusst keine — manche Themes sind reine Keyword-Themes)
- **Bridge-Kandidaten** zu welchen anderen Themes (mechanisch, nicht nur thematisch)
- **Größe:** Groß (8–10) / Mittel (6–7) / Klein (4–5)

> *Xianxia (Post-Refactor):* keine theme-spezifische Mechanik · Keyword-Identität DAMAGE-primary mit SHIELD/BURN/STUN-Sekundär · "Cultivation" als Flavor für STAT_BONUS-Stacking · Bridges zu Roboter (Mecha-Cultivator) / Memes (Office-Cultivator) / KMR (Tian Mo) · Groß = 16 Units

---

## 2. Drei-Layer-Architektur pro Unit

Jede Unit hat **drei orthogonale Identitätslayer**:

| Layer | Was | Beispiel (Donner-Cultivator / Lei Tian) |
|---|---|---|
| 1. **Keyword-Identität** | 1–2 Action-Keywords + ≥1 Condition-Synergie | DAMAGE+STUN; vs. STUNNED → +50% Damage |
| 2. **In-Fight-Scaling-Pfad** ⭐ | Wie die Unit über die Fight-Dauer **dynamisch stärker** wird | ON_KILL → +3 Damage for this fight (stacks); +1 Crit Chance per Stack |
| 3. **Permanenter Buff-Pfad** | Run-scope Wachstum (≥1 Pfad pro Unit) | ON_KILL → +5 permanent Damage |

> *Faustregel:* Wenn eine Unit nur Base-Stats + Keyword-Action hat, fühlt sich der Fight statisch an. Mid-Fight-Power-Spikes oder kontinuierliches Stat-Growth machen Kämpfe dynamisch. **Jede Unit braucht Layer 2.**

> *Historischer Hinweis:* Frühere Designs (Pre-Refactor) hatten ein 4. "Theme-Mechanik-Interaktion"-Layer (Cultivation Stacks, Awakening-States). Dieser wurde komplett eliminiert — alle Themes sind jetzt Zero-Engine-Extension. "Cultivation" und "Awakening" leben als Flavor-Begriffe in Unit-Beschreibungen weiter, mechanisch sind sie aber identisch zu generic STAT_BONUS-Stacking bzw. `once_per_fight`-Counter-Unlocks.

### Layer 2 — In-Fight-Scaling-Pfad (Pflicht)

**Jede Unit braucht mindestens einen aktiven in-fight Scaling-Pfad.** Statische Units, die nur durch Base-Keyword-Values funktionieren, fühlen sich langweilig an — der Fight-Verlauf hat kein Crescendo.

**Scaling-Patterns:**

| Pattern | Mechanik | Beispiel |
|---|---|---|
| **Continuous-Stack** | `ON_X → +N Stat for this fight (stacks)` via STAT_BONUS duration=0 | Lei Tian: ON_STUN_APPLIED → +1 Crit Chance for this fight |
| **Threshold-Spike** | `Lv 2 Unlock Passive (once_per_fight): trigger → STAT_BONUS self (duration=0)` | "Awakening" Joo-Hee HP<50%, Phönix-Rebirth, Lastblood-Below-50% |
| **Combo-Multiplier** | next_actions_damage_mult via M26 | Yang Guo: ON_CRIT → next 2 actions +30% |
| **Counter-Driven** | Per N Actions/Kills/Crits → `once_per_fight` unlock | 5-Crit-Threshold-Burst, 3rd-Slow-Threshold |
| **Conditional Power** | vs. Target-State → bonus damage/effect | vs. POISON-Target +50% Crit Damage |

**Wichtige Konvention:** Jede einmalige Mid-Fight-Transition nutzt `once_per_fight: bool` + ein Trigger (Counter-Threshold, HP-Threshold, Tick-Threshold, COMBAT_START). Diese Mechanik ist **theme-agnostisch** und wird in jedem Theme genutzt — KMR ist nur das Theme mit der höchsten Density an Threshold-Spike-Units, nicht der exklusive Träger.

**Timing-Regel:** Scaling-Pfad muss bei **Lv 2-3** verfügbar sein, nicht erst Lv 6-8. Spieler sollte die Scaling-Dynamik im Early-Game-Run sehen, nicht erst im Late-Run.

**Bevorzugt: Base-Kit-Scaling (Lv 1 ab Tick 1 aktiv)**

**Scaling muss nicht über Level-Up freigeschaltet werden — Base-Kit-Scaling ist sogar erwünscht.** Eine Unit kann ihre Scaling-Mechanik bereits zu Lv 1 in ihrem Base-Kit haben, sodass sie vom allerersten Tick des allerersten Fights an wächst.

**Format-Konvention:**

```
HP: ... | Range: ... | Mana: ... | CD: ... | Target: ...
Action: ...
Keywords: ...

Passive (Base-Kit): ON_X → +N Stat for this fight (stacks)
                    (Beschreibung — ab Tick 1 aktiv)

Lv 2 = Unlock Passive 2: ...  (weitere Mechaniken)
Lv 3 = +Stats
...
```

**Vorteile von Base-Kit-Scaling:**
- Unit fühlt sich von Anfang an dynamisch — kein "wartet auf Lv 2"-Gefühl
- Lv 2-3 Unlocks können für **größere Power-Spikes oder neue Mechaniken** reserviert werden (Awakening, Conditional-Effects, Triggers)
- Lv 4+ kann sich auf Stat-Boosts und Reward-Pfade konzentrieren

**Beispiel (Mei Niang, Wuxia T2):**
- *Base-Kit Passive:* ON_POISON_DEALT → +1 own Poison-Value (stacks) — sie wird mit jeder Anwendung tödlicher, ab Tick 1
- *Lv 2 Unlock:* ON_ACTION → +1 Poison Stack on adjacent enemy — Spread-Mechanik
- *Lv 4:* Conditional vs.-POISON-Cascade — situativer Damage-Boost

**Anti-Pattern:** Unit bei Lv 2-5 nur Stat-Boosts (HP, Damage, Range), ihr Scaling-Pfad erst Lv 7-8 freigeschaltet. → "Lv 7 ist zu spät, Run ist meist schon vorbei". Reorganisiere Lv-Tree so dass Scaling **im Base-Kit oder spätestens Lv 2** ist, Stat-Boosts können in mittleren Levels bleiben.

**Beide Layer 3-Stile sind valide:**
- **Base-Kit-Scaling** (ab Lv 1) — Always-on Wachstum, kein Unlock nötig
- **Lv-2-Unlock-Scaling** — Scaling braucht 1 Level-Up Investment, aber Lv 2 ist günstig genug

---

## 3. Keyword-Diversität im Roster

- **Keine Mono-Keyword-Themes.** Verteilung über 4+ verschiedene Keywords als Ziel.
- **Compound-Actions sind möglich, aber nicht Pflicht.** ~40-60% Compound ist gesund. **Pure-Single-Keyword-Units sind erwünscht** wenn sie eine klare Identität haben (z.B. Pure-BURN Phoenix-Caster, Pure-SHIELD Paladin, Pure-SLOW Crowd-Controller).
- **DAMAGE als Compound-Keyword sparsam einsetzen** — nicht jede Unit muss DAMAGE haben. Tanks können pure SHIELD/SLOW sein, Supports pure HEAL/HASTE, Carries pure BURN/POISON. Klare Single-Keyword-Identität schlägt unklare DAMAGE-Compound-Mischung.
- **Jede Unit hat mindestens eine Keyword-Condition-Synergie:**
  - Target-Conditions: `vs. BURN-Target`, `vs. STUNNED-Target`, `vs. SHIELDED-Ally`
  - Self-Conditions: `While Shielded`, `While Hasted`, `own HP < 50%`, `own action_count ≥ N`
  - Trigger-Conditions: `ON_ALLY_HASTED`, `ON_SHIELD_GIVEN`, `ON_BURN_DEALT`, `ON_ALLY_ONCE_PER_FIGHT_FIRED`

> *Xianxia-Verteilung:* DAMAGE 10 · HEALING 2 · SHIELD 3 · HASTE 3 · BURN 3 · STUN 2 · POISON 0 · SLOW 0 — 10/15 Compound.

---

### Single-Keyword Identity (klare-Single-Keyword-Identität)

**Beispiele guter Single-Keyword-Identitäten:**

| Class | Pure Keyword | Identität-Pattern |
|---|---|---|
| **Pure-BURN Carry** | BURN only | Phoenix/Dragon/Burn-Mage. Skaliert via Burn-Stack-Spread, vs.-BURNING-Conditions, AoE-Burn-Active. *Beispiele: Fenghuang (ChinMyth), Eruhaben (KMR), Long Yan (Xianxia), Brand-Talisman-Schüler, Talisman-Meister* |
| **Pure-POISON Carry** | POISON only | Snake/Witch/Assassin-Poisoner. Skaliert via Poison-Value-Stacking, vs.-POISON-Conditions. *Beispiele: Mei Niang (Wuxia), Tae-Kyung (KMR)* |
| **Pure-HEAL Support** | HEAL only | Pure Healer. Skaliert via Heal-Value-Stacking. *Beispiele: Joo-Hee (KMR)* |
| **Pure-SHIELD Tank/Support** | SHIELD only | Paladin/Bulwark. Schützt Allies, kein eigener Damage. Skaliert via Shield-Value-Stacking. *Beispiele: Hyun-Sung (KMR), Shieldmark (legacy)* |
| **Pure-SLOW Tank/Support** | SLOW only | Crowd-Controller. Bindet Gegner, buffed adjacent Ally-Damage gegen Slowed-Targets. *Beispiele: Kappa (Yokai), Huli Jing (ChinMyth)* |
| **Pure-HASTE Support** | HASTE only | Tempo-Bringer. Beschleunigt Allies. *Beispiele: Rushcaller (legacy)* |
| **Pure-STUN Carry** | STUN only | Control-Specialist. Stunt Gegner für Ally-Setup. *Beispiele: noch ungenutzt — Yokai-Oni hat DAMAGE+STUN* |

**Anti-Pattern:** "Carry mit DAMAGE+random_Keyword als Compound" wenn der Carry eigentlich nur durch sein Theme-Keyword definiert ist. Wenn eine Unit's Hauptidentität BURN ist, sollte ihr Action nur BURN sein — nicht "Damage X + Burn Y" als arbiträre Mischung.

**Test:** Wenn du eine Unit beschreibst, sollte ein Satz reichen ("Phoenix-Burn-Caster", "Paladin-Shield-Tank", "Trickster-Slow-Controller") — nicht "DPS der auch was anderes macht".

## 4. Cooldown-Diversität

- **Range:** 2s–8s primär, 12s als Outlier-Slot für Legendaries
- **Mindestens 5 verschiedene CDs pro 10 Units**, keine Cluster
- **CD-Profil = Identität:**
  - 2–3s: Trigger-Frequenz-Carry (Crit-Stacker, per-Action-Stacker)
  - 4–5s: Standard-Mid
  - 6–7s: Tank-Burst oder Caster-Burst
  - 8s+: Aura-Support oder Heavy-Hitter

> *Xianxia:* 2 · 3 · 3 · 4 · 4 · 4 · 4 · 5 · 5 · 5 · 5 · 5 · 6 · 6 · 7 · 8 · 12 — sehr divers über 15 Units

---

## 5. Multi-Tag-Strategie

- **~50% single-tag, ~50% multi-tag.** Bridges sind kein Sonderfall, sondern Architektur.
- **Bridges über Tiers verteilen** — nicht nur Legendary. Bridge auf T2 macht Frühphase interessant.
- **Mechanische Komplemente:** Eine Bridge-Unit ist ein "Doppelagent" — sie nutzt Mechaniken beider Themes, nicht nur den Look.

> *Xianxia-Bridges (7/15):* Wandernder Schwertkämpfer (T1) + Schwertschüler (T2) + Sekten-Patriarch (T4) → Wuxia; Brand-Talisman-Schüler (T2) + Drachen-Immortal (T5) → Chin.Myth; Junger Meister (T3) + Trib.-Überlebender (T5) → KMR.

---

## 6. Tier-Roster-Komposition + Class-Zuweisung

**Standard-Verteilung pro Theme-Größe:**

| Tier | Klein (4–5) | Mittel (6–7) | Groß (8–10) | Groß-Plus (12–15) |
|---|---|---|---|---|
| T1 | 0–1 | 1 | 1 | 2 |
| T2 | 1 | 1–2 | 2 | 2–3 |
| T3 | 2 | 2 | 2–3 | 3–5 |
| T4 | 1 | 1–2 | 2 | 2 |
| T5 | 1 | 1 | 2 | 2–3 |

**Archetyp-Slots:**
- T1 — Kern-Mechanik-Einführung (billig, simpel, signature)
- T2 — Carry + Support-Variante
- T3 — Tank / AoE-Caster / Bridge
- T4 — Strong-Carry (oft Crit-skalierend) + Aura-Spreader / Chain-Hub
- T5 — Late-Scale (skaliert mit Match-Länge) + Instant-Power (COMBAT_START burst)

**Pure-vs-Bridge an T5:** Mind. eine T5-Unit sollte Pure-Theme sein (kein Bridge) — sonst sind Pure-Theme-Runs ohne Cross-Theme schwächer.

### Class-Zuweisung (Tank/Fighter/Carry/Support/Assassin)

**Jede Unit bekommt eine Class** (wie in [../units.md](../units.md) §Übersicht). Class dient als **Orientierung für Base-Stats**, kein Gameplay-Mechanismus.

**Class-Heuristik nach Range + HP + Rolle:**

| Class | Range | HP-Range | Identität | Beispiele |
|---|---|---|---|---|
| **Tank** | 1–3 | 480+ | Hohe HP, Survival-Rolle, hält Druck aus | Body-Cultivator, Elementar-Schwertmeister, Scorchguard |
| **Fighter** | 1 | 280–800 | Melee-DPS, balanced HP, heavy Hits | Outer Disciple, Himmlischer Schwert-Heiliger, Schatten-Monarch, Warlord |
| **Carry** | 2–3 | 220–620 | Ranged-DPS, fokussierter Damage | Schwertschüler, Drachen-Immortal, Frost-Magier, Sharpmark |
| **Support** | 2–3 | 200–540 | Ally-Buff/Heal/Shield/Haste-Provider | Pill-Koch, Sekten-Patriarch, Erwachte Heilerin, Formation-Master |
| **Assassin** | 1 | 220–360 | Squishy melee, hoher Single-Target-Burst, Crit | Wandernder Schwertkämpfer, Dämonen-Cultivator, Bloodtracker |

**Verteilungs-Erwartung pro Theme (Richtwert, nicht strikt):**
- Mind. 1 Tank ODER Fighter (Frontline)
- Mind. 1 Support (Ally-Buff)
- Mind. 1 Carry (Ranged-DPS)
- Assassin optional — passt zu Burst-/Stealth-Themes (Wuxia, Yokai), nicht jedes Theme braucht einen

**Class-Verteilung als Quality-Check:** Bei Class-Verteilung wie "5 Carry, 0 Tank, 0 Support" → Frontline/Backline-Balance fehlt, Theme spielt sich unausgewogen. Streben nach mind. 3 verschiedenen Classes im Roster.

> *Xianxia (15 Units):* Carry 6 · Support 3 · Assassin 3 · Fighter 3 · Tank 1 — 5 Classes vertreten.
> *KMR (10 Units):* Carry 4 · Support 3 · Fighter 2 · Tank 1 · Assassin 0 — 4 Classes vertreten (kein Assassin bewusst, da Returner-Genre selten Stealth-fokussiert).

---

## 7. Scaler-Konventionen

- **Flach, keine Prozent** (`+#`, nicht `+#%`)
- **Tier-skaliert:** T1 +1 · T2 +1–2 · T3 +2–3 · T4 +2–3 · T5 +3–5 pro Stack/Trigger
- **Alternative Scaler-Stats** für Variety:
  - `+1 Crit Chance per Stack`
  - `+2 Ticks Crit-Damage per Stack` (= +0.2% Crit-Damage)
  - `-1 Tick Cooldown per 5 Stacks`
  - `+6 Ticks Haste-Duration per 5 Stacks`

> *Faustregel:* T5-Endgame-Units sollten flache Scaler in der Größenordnung haben, die bei 30+ Stacks substantiell ist (z.B. +5 Damage × 30 = +150 Damage = run-defining).

---

## 8. Permanente-Buff-Pfade (Theme-Flavor)

**Jede Unit braucht ≥1 Pfad zu run-scope-permanenten Stats** (via `RunModifierManager`, M19).

Jedes Theme prägt diese Pfade thematisch:

| Theme | Permanent-Buff-Flavor (alle via Keyword-Trigger, kein theme-eigener Counter) |
|---|---|
| Xianxia | "Cultivation-Breakthroughs" → Per N Actions/Crits/Kills → +permanent Stat (BATTLE_END if condition) |
| Korean Murim Returner | "Erwachen" → `once_per_fight`-Threshold-Trigger setzt permanent +Stat ON_AWAKENING-Moment |
| Necromancer | Per-Corpse-Sammlung (ON_ALLY_DEATH / ON_KILL) |
| Nordisch | Per-Glorious-Death (ON_DEATH → Ally erbt) |
| Eldritch | Per-Sanity-Verlust (Sacrifice eigener Stats für permanent) |
| Schwarm | Per-X-Summoned-Units (Mass-Effekt-Trigger) |
| Celestial | Per-Heal-Crit (BATTLE_END if condition) |

**Trigger-Variety pro Roster:** Mind. 3 verschiedene Trigger-Quellen über das Roster verteilen.
Beispiele: `ON_KILL`, `ON_ALLY_DEATH`, `ON_SHIELD_BREAK`, `ON_CRIT`, `BATTLE_END (mit Condition)`, `Per N action_count → +X`, `ON_BURN_DEALT`, `ON_ALLY_ONCE_PER_FIGHT_FIRED`.

**Caps sind Pflicht:** Jeder permanente Buff hat einen Cap (z.B. `cap +20 Damage`, `cap +5 Burn-Value`) — sonst skaliert das Spiel sich selbst kaputt über lange Runs.

---

## 9. Engine-Extensions limitieren — Zero-Theme-Specific-Engine-Bits

**Striktes Ziel: ALLE Themes sind Zero-Engine-Extension.** Keine theme-spezifischen Counter, Flags, Effects, Triggers oder Conditions. Alle Mechaniken werden über das bestehende Keyword-System + die generischen Cross-Theme-Engine-Bits realisiert.

**Generische Engine-Bits (über alle Themes geteilt, einmalig implementiert):**
- `themes: PackedStringArray` auf UnitData
- Theme-Filter in Trigger/Target-Conditions (`theme_filter: "Xianxia"`)
- `BATTLE_END` Trigger
- `ACTION_TRIGGER` Effect mit Tick-Safety (max 1×/Tick per Unit)
- `once_per_fight: bool` AbilityData-Flag + `fired_once_per_fight_ability_ids: Set[String]` Tracking
- `ON_ALLY_ONCE_PER_FIGHT_FIRED` Trigger (cross-Cascade-Mechanik, theme-agnostisch)
- Generic Counter-Felder auf SimChampion (`action_count`, `kill_count`, `crit_count`, `ally_death_count`, `slow_applied_count`, `dot_stacks_applied_count`, `hit_received_count`, …)
- Permanent-Buff-Triggers + `RunModifierManager` (M19)

**Anti-Pattern:** Neue theme-eigene Counter (z.B. `cultivation_stacks`) oder neue theme-spezifische Effects (z.B. `CULTIVATION_GAIN`). Wenn eine Mechanik nur in einem Theme funktioniert, ist sie zu spezifisch — refactor zu generic Keyword-/Counter-Mechanik.

**Beispiel-Refactor (Pre → Post):**

| Pre (theme-specific) | Post (generic) |
|---|---|
| `cultivation_stacks` + `CULTIVATION_GAIN` Effect + `+N per Stack` Scaler | `STAT_BONUS duration=0` mit `ON_X → +N Stat for this fight (stacks)` |
| `awakened: bool` Flag + `is_awakening` + `ON_AWAKEN` Trigger | `once_per_fight: bool` Ability + `ON_ALLY_ONCE_PER_FIGHT_FIRED` Trigger |
| Cult-Permanent-Buff "Per 10 Cult Stacks gained → +X permanent" | `Per N action_count → +X permanent (RunModifierManager)` |

---

## 10. Single-Keyword-Focus pro Theme

**Jedes Theme hat genau eine primäre Keyword-Identität.** Sekundäre Keywords decken nur Support-Rollen ab (1–2 Heal, 1–2 Shield, etc.) — sie sind keine eigenen Build-Paths innerhalb des Themes.

**Build-Variety entsteht durch Theme-Kombination, nicht durch Theme-Tiefe.**

| Falsch (Bazaar-Hero-Style) | Richtig (Theme-Combo-Style) |
|---|---|
| "Pick Xianxia. Wähle Sword-Path ODER Pill-Sect ODER Talisman-Path." | "Pick Xianxia + Wuxia = Sword-Poison-Crit. Pick Xianxia + Celestial = DPS + Heavy-Shield." |
| Jedes Theme braucht 12–15 Units für alle Sub-Paths. | Themes bleiben klein (4–10), Variety kommt aus Pairing. |
| Spieler committen früh auf einen Sub-Path. | Spieler committen auf 2–3 Themes, mixen dynamisch. |

**Konsequenz für Roster-Design:**
- **Primary Keyword:** 60–80% des Rosters
- **Cross-Theme-Bridges sind das Build-Variety-Werkzeug** — nicht in-Theme-Diversity
- **Themes können später inkrementell wachsen** — Pflicht-Erweiterung gibt es nicht

**Anti-Pattern explizit vermeiden:**
- "Hero-Decks" wo ein Theme allein einen Full-Build trägt
- Sub-Paths innerhalb eines kleinen Themes (zerstreut die Identität)
- Themes mit 0% Coverage in einem Support-Keyword (lieber 1 Heal + 1 Shield als 0+0)

### Absurd-Cross-Combos (innerhalb von Themes)

**Absurde Cross-Genre-Units innerhalb eines Themes sind explizit erwünscht.** Sie verstärken den Bazaar-Style "Why-not?"-Charme und brechen die Theme-Erwartung auf eine spaßige Weise.

**Beispiele guter Absurd-Cross-Combos:**

| Theme | Absurd-Cross-Unit | Konzept |
|---|---|---|
| Magical-Girls | **Cure Muscle** 💪 | Body-Builder-Cure die mit Fäusten kämpft |
| Magical-Girls | **Cure Cyber** 🤖 | Cyborg-Magical-Girl mit Mech-Arm |
| Robots | **BOOST-3 + Cult-Stack-Feed** | Cyborg-Drohne füttert mythologische Cultivators |
| Pirates | **Navigator + Cult-Stack-Feed** | Karten-Master füttert Xianxia-Cultivators |

**Prinzipien für Absurd-Cross-Units:**
1. **2-3 pro Theme** ist gesund — nicht jede Unit muss absurd sein, aber mind. eine "What-the-heck"-Unit pro Theme
2. **Mechanisch nutzbar** — die Absurdität ist visual/narrative; mechanisch sollte sie ins Theme/Build passen
3. **Cross-Theme-Bridge nur zu EXISTIERENDEN Themes** — Cross-Units müssen zu Themes bridgen, die im Spiel verwendet werden (Cure Cyber = MagicalGirls + Robots ✓, NICHT Cure Body-Builder ohne Body-Builder-Theme ✗)
4. **Naming verstärkt Absurdität** — explizite Cross-Genre-Codenames (Cure Muscle als Mahou-Berserker, Drachen-Bus als Cultivation-Vehicle)
5. **Tier-Verteilung egal** — absurde Units können auf jedem Tier sein

**Wichtige Klarstellung:** Wenn ein Theme "Absurd-Aesthetic" haben soll (z.B. Ice-Cream-Truck in Vehicles, Bumper-Car in Vehicles), aber NICHT zu einem existierenden Theme bridged, dann ist es **kein Cross-Unit**, sondern einfach **absurd-aesthetic**. Cross-Claim nur wenn echter Theme-Bridge.

**Bridge-Anatomie:**
- Cure Cyber (MagicalGirls + Robots) — Mech-Tech-Bridge zu Robots-Theme
- Cure Muscle (MagicalGirls + Nordic) — Berserker-Brawler-Bridge zu Nordic-Theme
- Drachen-Bus (Vehicles + Xianxia) — Cultivation-Drache-Bridge zu Xianxia-Theme
- Wizard-Broom (Vehicles + Fey) — Magic-Witch-Bridge zu Fey-Theme
- UFO (Vehicles + Robots) — Alien-Tech-Bridge zu Robots-Theme

**Retrofit-Sweep-Status (✅ Phase 1+2 vollständig abgeschlossen — Guideline-Target "2-3 Cross-Units pro Theme" erreicht):**

| Theme | Cross-Units | Cross-Ziele | Methode |
|---|---|---|---|
| Xianxia | Mecha-Cultivator (T3), Office-Cultivator (T4) | Roboter, Memes | Add + Replace (Yaoguai) |
| KMR | Cure Returner (T3), Slime-Returner (T3) | Magical-Girls, Memes | Add + Replace (Seol-Ah) |
| Yokai | Inugami-Doge (T2), Pop-Idol-Kitsune (T3) | Memes, Magical-Girls | Add + Add |
| Nordic | Magical Valkyrie (T3), Cyber-Viking (T3) | Magical-Girls, Roboter | Add + Add |
| Fey | Beast-Druid (T3), Punk-Banshee (T3) | Tiere, Memes | Add + Add |
| Roboter | RUST-BUCKET-666 (T3), MAHOU-Δ (T4) | Piraten, Magical-Girls | Add + Add |
| Piraten | Magical Sailor (T3), Pirate-Doge (T3) | Magical-Girls, Memes | Add + Add |
| Magical-Girls | Cure Muscle, Cure Cyber | Nordic, Roboter | nativ |
| Superhelden | 2 Cross-Units | — | nativ |
| Fahrzeuge | Wizard-Broom, UFO, Drachen-Bus | Fey, Roboter, Xianxia | nativ |
| Tiere | Wolf, Spinne, Krake | Nordic, Yokai, Piraten | nativ |
| Memes | Doge | Tiere | nativ |

**Wichtiger Replace-Pattern:** Xianxia und KMR sind groß genug — eine der 2 Cross-Units wird via **Replace-Swap** integriert (Yaoguai → Office-Cultivator, Seol-Ah → Slime-Returner), nicht via Add. Bei Replace muss der neue Unit die Keyword-Identität + Counter-Felder der entfernten Unit erhalten (z.B. Slime-Returner behält SLOW + `slow_applied_count` + Xianxia-Cult-Bridge), damit bestehende Build-Paths nicht brechen.

**Cross-Target-Verteilung über die 14 Add-Cross-Units:** Memes 6× · Magical-Girls 6× · Roboter 3× · Piraten 2× · Tiere 2× · Xianxia 1× · Fey 1× · Yokai 1× · Nordic 1× — Memes und Magical-Girls sind die stärksten Cross-Hubs (passt: beide sind absurd-Splash-by-design).

### Broad-Spectrum-Exception

**Ein Theme darf §10 brechen, wenn die thematische Identität explizit Vielfalt ist.** Beispiel: **Korean Murim Returner** (siehe [korean_murim_returner.md](korean_murim_returner.md)) — die Isekai/Returner-Genre-Bibliothek umfasst jede vorstellbare Klasse (Heilerin, Frost-Magier, Hexenmeisterin, Schwert-Heiliger, Tank-Ritter, …). Dort entsteht Theme-Identität **nicht durch ein Primary-Keyword**, sondern durch eine **theme-spezifische Mechanik** (bei KMR: Awakening States).

**Voraussetzungen für Broad-Spectrum:**
- Es muss eine **starke theme-spezifische Mechanik** geben, die alle Units verbindet (sonst ist es kein Theme, sondern eine Mischung von Solo-Units)
- Maximal **1–2 Broad-Spectrum-Themes** im gesamten Roster — sonst verliert Theme-Combo-Design seine Schärfe
- Broad-Spectrum-Themes funktionieren gut als **Universal-Splash** in viele Builds (1–2 Units splashen)
- Bridges zu anderen Themes sollten **mechanisch funktional** sein, nicht nur Keyword-basiert

**Wann NICHT broad-spectrum:**
- Wenn das Theme schon eine klare keyword-fokussierte fiction-Quelle hat (Xianxia=Sword-Damage, Wuxia=Poison, Necromancer=Death)
- Wenn das Theme klein ist (4–7 Units) — Diversität braucht Volumen

---

## 11. Trigger-Chains & Cross-Unit-Cascades

**Nicht jede Unit braucht eine Chain.** Pro Theme reichen **2–4 Chain-Partizipanten** plus optional 1 Hub. Andere Units sind reine Keyword/Mechanik-Spieler — das ist erwünscht.

### Drei Chain-Patterns (von kleinster zu größter Eingriffstiefe)

**Pattern A: Stack/Stat-Cascade** (sicher, kein Loop-Risiko)
- `ON_ALLY_X → STAT_BONUS +N Stat for this fight (stacks)` auf Target via STAT_BONUS duration=0
- Wirkt nur in die Tiefe (Stat-Stacks bauen sich auf), kein literal-Infinite
- Beispiel: *"Talisman-Meister: ON_BURN_DEALT → +1 Damage for this fight auf alle Allies in Range 3"*

**Pattern B: CDR-Chain** (mittel, natürliche Caps via current_cooldown ≥ 0)
- `ON_ALLY_X → CDR_APPLY N Ticks auf Y`
- Beschleunigt Tempo, aber Actions haben eigene CDs → kein Single-Tick-Infinite
- Beispiel: *"Sekten-Patriarch: ON_ALLY_ACTION → CDR 6 Ticks auf random Xianxia"*

**Pattern C: Action-Echo** (mächtig, braucht Safety)
- `ON_X → ACTION_TRIGGER target` (sofortige Action)
- **Pflicht-Safety:** Max 1× ACTION_TRIGGER pro Unit pro Tick **oder** `once_per_fight` Flag
- Sparsam einsetzen — 1–2× pro Theme reichen
- Beispiel: *"Trib.-Überlebender: ON_KILL → ACTION_TRIGGER auf random Xianxia"*

**Pattern D: Threshold-Cascade** (cross-Theme, via generic Trigger)
- `ON_ALLY_ONCE_PER_FIGHT_FIRED → STAT_BONUS / ACTION_TRIGGER / CDR_APPLY`
- Wenn irgendein Ally seinen `once_per_fight`-Threshold (= "Awakening", Rebirth, etc.) auslöst, feuert die Reaction. Theme-agnostisch.
- Sichern via: Trigger feuert nur einmal pro Source-Unit (kein Doppel-Trigger durch gleichen Threshold-Event)
- Beispiel: *"Soo-Yeon: ON_ALLY_ONCE_PER_FIGHT_FIRED → unlock own `once_per_fight` (Follower-Style)"*

### Tier-Staffelung (early vs. late game)

| Game-Phase | Tier-Bereich | Chain-Typ | Wirkung |
|---|---|---|---|
| **Early-Game** | T1–T2 (Lv 2–4) | Pattern A (Stack-Cascade) | Subtile passive Stack-Gewinne. Spieler merkt es als "die Stacks bauen sich schneller auf als ich dachte." |
| **Mid-Game** | T3–T4 (Lv 4–6) | Pattern B (CDR-Chain) | Sichtbare Tempo-Beschleunigung — Allies handeln häufiger. Build beginnt "zu funktionieren". |
| **Late-Game** | T4–T5 (Lv 6–8) | Pattern C (Action-Echo) | Spektakuläre Cascade — definiert die Win-Condition. |

**Faustregel:** Mindestens **1 Pattern-A bei Lv 2–3 sichtbar**, mindestens **1 Pattern-C bei T5/Lv 6+** als Build-Payoff.

### Chain-Engine pro Theme

Designe **eine Unit** als zentralen Chain-Hub (vergleichbar mit Bazaar's "Lord Arken's Astrolabe"-Items).

| Theme | Chain-Flavor | Hub-Unit-Rolle |
|---|---|---|
| Xianxia | Qi-Resonanz | Sekten-Patriarch verteilt CDR ON_ALLY_ACTION |
| Necromancer | Soul-Cascade | Lich CDR-buffed Allies ON_ALLY_DEATH |
| Schwarm | Hive-Mind | Queen ACTION_TRIGGER ON_X_SUMMONED |
| Celestial | Divine-Choir | Erzengel CDR ON_ALLY_HEALED |
| Korean Murim Returner | Power-Spike-Chain | Returner-Patriarch ACTION_TRIGGER on threshold-hit |

### Anti-Pattern (vermeiden)

- Zwei Units die sich gegenseitig ACTION_TRIGGER (außer mit harten 1×/Fight-Caps)
- CDR-Chains ohne Quellen-Trigger (Compile-Time-Loop)
- Chain-Effekte die nicht durch min. eine Cooldown-/Stack-/Mana-Barriere müssen

**Design-Test:** Wenn du eine Chain entwirfst, frage: *"Was bricht den Loop?"* Wenn die Antwort "nichts" ist → Safety einbauen.

### Theme-Filter-Sparsamkeit (Keyword-First-Prinzip)

**Wichtigstes Refactor-Prinzip:** Triggers und Effekte sollten **nur dann Theme-gefiltert sein, wenn der Filter nicht-redundant ist.**

**Zwei Filter-Kategorien (Post-Refactor — keine theme-spezifischen Mechaniken mehr):**

| Kategorie | Beispiel | Filter notwendig? |
|---|---|---|
| **Effektiver Filter (universal Stat-Buff)** | `+1 permanent Damage to all Xianxia-Allies` | NEIN (meistens) — Universal-Stat-Buff funktioniert für alle Allies. Öffnen für Cross-Theme. |
| **Thematischer Filter** | Tian Mo's "Returner-Aura" — bewusst nur an Returner-Allies | JA — wenn explizit thematisch gewollt, bewusst-restriktiv für Identität |

**Faustregel:** Theme-Filter werden **nur** behalten wenn der Filter eine bewusste thematische Aussage macht ("Returner-Aura", "Crew-Bond"). Da es keine theme-spezifischen Mechaniken mehr gibt, kann jeder Trigger/Effekt universal genutzt werden — sparsame Filter erhöhen Cross-Theme-Build-Potential.

**Pattern-Filter-Hinweise:**

| Chain-Pattern | Filter-Empfehlung |
|---|---|
| **Pattern A (Stat-Cascade)** | Trigger OFFEN. STAT_BONUS-Effekt wirkt universal. |
| **Pattern B (CDR-Chain)** | Trigger OFFEN. CDR wirkt universal. |
| **Pattern C (Action-Echo)** | Trigger OFFEN. ACTION_TRIGGER wirkt universal. Safety-Cap (1×/Tick) bleibt. |
| **Pattern D (Threshold-Cascade)** | Trigger OFFEN. `ON_ALLY_ONCE_PER_FIGHT_FIRED` reagiert auf jeden Once-Per-Fight-Trigger, egal welches Theme. Erlaubt cross-Theme-Awakening-Cascades. |

**Anti-Pattern:** `ON_X (XXXTheme) → KeywordEffekt` wenn der KeywordEffekt **nicht** durch XXXTheme limitiert ist. Filter ist limitierend ohne Schutz-Funktion.

**Wann Filter trotzdem behalten:**
- Bewusst-thematische Auras (z.B. "Returner-Aura" — nur an Returner-Allies)
- Cross-Theme-Bridges die EXPLIZIT eine andere Theme triggern (z.B. "Brand-Talisman-Schüler: ON_BURN_DEALT → +1 Damage for this fight to NEAREST Xianxia-Ally" — explizit cross-theme statement)

**Effekt der Sparsamkeit:**
- Cross-Theme-Builds gewinnen Synergie-Tiefe (mehr Trigger feuern in Mixed Comps)
- Pure-Theme-Builds verlieren keine Synergie (Theme-Mechaniken bleiben Pure-Theme-spezifisch durch Mechanik selbst)
- Spieler können "arbitrary keyword-combinations" bauen ohne Theme-Lock

---

## 12. Theme-Design-Checkliste

### Pre-Roster (Konzept)

- [ ] Theme-Vibe + Quellen klar
- [ ] Signatur-Mechanik definiert (oder bewusst keine)
- [ ] **1 Primary-Keyword festgelegt** (60–80% Anteil)
- [ ] Bridges zu 2–3 anderen Themes identifiziert (mechanisch, für Build-Combos)
- [ ] Theme-Größe + Tier-Verteilung festgelegt
- [ ] Permanent-Buff-Flavor bestimmt
- [ ] Engine-Extensions max 1–2 aufgelistet

### Roster-Design

- [ ] Primary-Keyword 60–80%, mind. 1 Unit pro Support-Keyword in Reach
- [ ] Jede Unit: Keyword-Condition-Synergie + Theme-Mechanik-Interaktion + **In-Fight-Scaling-Pfad** + Permanent-Buff
- [ ] **In-Fight-Scaling bei Lv 2-3 verfügbar**, nicht erst Lv 6-8
- [ ] **Jede Unit hat eine Class** (Tank/Fighter/Carry/Support/Assassin)
- [ ] Mind. 3 verschiedene Classes im Roster vertreten
- [ ] CDs spannen 2–8s, mind. 5 distinkte Werte
- [ ] Multi-Tag ~50%, über Tiers verteilt
- [ ] Bridges öffnen unterschiedliche Cross-Theme-Builds
- [ ] Scaler flach, tier-appropriate
- [ ] Permanente-Buffs haben Caps
- [ ] Permanent-Trigger-Variety: ≥3 verschiedene Trigger-Quellen
- [ ] Mind. 1 Pure-Theme-T5-Anker (kein Bridge)

### Chains

- [ ] ≥1 Pattern-A bei T1–T2 / Lv 2–3 sichtbar (Early-Game)
- [ ] ≥1 Pattern-B bei T3–T4 / Lv 4–6 (Mid-Game)
- [ ] ≥1 Pattern-C bei T4–T5 / Lv 6–8 (Late-Game, mit Safety-Cap)
- [ ] 1 Chain-Hub-Unit identifiziert
- [ ] 2–4 Chain-Partizipanten total — nicht jede Unit
- [ ] Chain-Flavor passt zum Theme-Narrative
- [ ] "Was bricht den Loop?"-Test bestanden

### Final-Validierung

- [ ] Pure-Theme-Run ohne Bridges spielbar (Pure-T5-Anker funktioniert solo)
- [ ] Mind. 3 Cross-Theme-Build-Combos via Bridges denkbar
- [ ] Engine-Bedarf in separater Sektion am Ende des Theme-Docs aufgelistet

---

## Theme-Doc-Struktur

Jede neue Theme-Datei in `design/themes/<theme>.md` folgt dieser Struktur:

```
# <Theme-Name>

**Theme-Größe:** ...
**Primary Keyword:** ...
**Tags:** ...
**Bridges:** ...

## Theme-Identität
(Vibe, Quellen, 3-Layer-Architektur)

## <Signatur>-Mechanik
(Engine-Details, Stack-Quellen, Permanent-Buffs)

## Roster — N Units
(Übersichts-Tabelle)

## T1 — <Unit-Name> [Tags]
(Stat-Block, Funktion-Beschreibung)
... (pro Unit)

## Build-Paths
(Pure-Theme + Bridge-Combos)

## Engine-Bedarfs-Zusammenfassung
(Neue Felder, Trigger, Effects, Conditions)
```

---

## Referenzen

- Pilot-Theme: [xianxia.md](xianxia.md)
- Bestehende Engine-Doku: [../abilities.md](../abilities.md) · [../keywords.md](../keywords.md) · [../units.md](../units.md)
- Engine-Extensions M15–M26: [../units.md](../units.md) §Implementation-Notes
