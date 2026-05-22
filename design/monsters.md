# Monster Roster (Rework)

**Abhängigkeiten:** [combat.md](combat.md) · [keywords.md](keywords.md) · [abilities.md](abilities.md) · [pve.md](pve.md)
**Referenziert von:** [pve.md](pve.md) · [events.md](events.md)

---

## Was es ist

Monster sind die Gegner in PvE-Runden. Sie nutzen dasselbe technische System wie Spieler-Units (`UnitData`, Keywords, Abilities), tauchen aber nie im Shop auf und haben keine `level_rewards`. Ihr Level ist fest im PvE-Board-`.tres` definiert.

Der **gesamte Monster-Roster wird neu designt** parallel zum Bazaar-Rework (Phase 6). Der alte Roster (31 Monster, 4 Tiers, 3/5/8/12 Reward-Kurve-tuning) wird **verworfen**. Ziel:

- **75 Monster** über **5 Tiers** (1:1 zu PvE-Difficulties Common/Uncommon/Rare/Ultra/Legendary)
- **Theme-driven Mechaniken** — Yokai-Monster spielen sich anders als Robot-Monster, Identität kommt aus theme-charakteristischen Abilities (nicht nur Tags)
- **Stat-Rebalance** auf die neue Reward-Kurve (2/4/6/8/10) und neuen Difficulty-Bogen (Ultra ~40% Win-Rate, Legendary ~20–30%)
- **Klare Rollen pro Tier** (Tank/Fighter/Carry/Support/Assassin) — Spieler kann Monster-Typen lesen

---

## Theme-System (Monster-Seite)

**9 Themes total** — Mix aus eigenen Dark-Themes (für Monster geprägt) und Cross-Themes mit Spieler-Themes aus Phase 5. Theme-agnostisches System: Themes können später ergänzt/entfernt werden ohne Code-Änderungen.

### 4 Major-Themes (Dark, durchgängige Präsenz alle 5 Tiers)

| Theme | Identität | Mechanik-Prinzipien |
|---|---|---|
| **Beasts** | Wilde Tiere, Pack-Mentalität | COMBAT_START → Howl-Buff auf alle Beasts; ON_KILL → bonus damage; bevorzugt FIGHTER + CARRY; Pack-Synergien (Beast-Count-Trigger) |
| **Eldritch** | Mind-Horror, Anti-Carry, Wahnsinn | Snipe LOWEST_HP/LOWEST_THREAT; Mass-DEBUFF (SLOW + POISON); Stack-based Insanity-Effekte; bevorzugt ASSASSIN + CARRY |
| **Demonic** | Aggression, Power-Trades, Burn | BURN-Spread; ON_HIT_RECEIVED → BURN auf Angreifer; self-buff COMBAT_START; Sacrifice-Mechaniken (ON_KILL → +Stats); bevorzugt FIGHTER + CARRY |
| **Constructs** | Mechanisch, Shield-Stack, Engineering | SHIELD-stacking; ON_HIT_RECEIVED → SHIELD auf sich; Construct-Synergie-Buffs; Repair-HEAL auf andere Constructs; bevorzugt TANK + SUPPORT |

### 2 Minor-Themes (Dark, partielle Tier-Präsenz)

| Theme | Identität | Mechanik-Prinzipien |
|---|---|---|
| **Undead** | Tod als Ressource, persistent | ON_ALLY_DEATH → +Stats; ON_KILL → Self-HEAL; ON_DEATH → debuff Feinde; Death-Triggered Effekte überall |
| **Elemental** | Burst-Damage, Element-spezifisch | Hohe DMG-Werte, lange Cooldowns oder Active-Skills; Fire-Elemental = BURN, Frost = SLOW, Storm = STUN; bevorzugt CARRY |

### 3 Cross-Themes (Spiegel der Spieler-Themes)

| Theme | Spieler-Theme | Identität | Mechanik-Prinzipien |
|---|---|---|---|
| **Yokai-Spirits** | yokai | Geister, Curse, Spirit-Stil | POISON + SLOW Combo; target_mode-Tricks; Curse-Stacks |
| **Fey-Wild** | fey | Korrupte Natur, Entangling | HEAL (Nature) + SLOW (Entangle); defensive Setup; COMBAT_START-Field-Buffs |
| **Nordic-Frost** | nordic | Eis, Winter, Verlangsamung | SLOW-Spam; AoE-Ice; Tank+Carry-Mix |

**Theme-Tag-Format auf UnitData:** `themes: PackedStringArray` mit Werten wie `["beasts"]`, `["eldritch", "demonic"]` (Cross-Tags möglich für Monster mit dual identity).

---

## Tier-Struktur

5 Tiers entsprechen 1:1 den PvE-Difficulties:

| Tier | Difficulty | Charakter | Typische Boards |
|---|---|---|---|
| T1 | Common | Basis-Gegner, 1 Keyword, selten Passive, niedrige Stats | 1–2 Monster auf L1 |
| T2 | Uncommon | 1–2 Keywords, fast immer Passive | 2–3 Monster auf L1–2 |
| T3 | Rare | 2 Keywords, Passive obligatorisch, oft Active | 3–4 Monster auf L1–2 |
| T4 | Ultra | 2 Keywords, immer Passive + meist Active, hohe Stats, Boss-Mechaniken | 4–5 Monster auf L2–3 |
| T5 | Legendary | Mythische End-Bosse, eigene mehrstufige Mechaniken, sehr hohe Stats | 1 T5-Boss + 3–4 Supports auf L2–3 |

---

## Stat-Richtwerte pro Tier (Rebalance)

Höhere Bandbreite als bisher, tougher Ultra, neuer Legendary-Tier. DMG-Werte gelten nur für Monster mit DAMAGE-Keyword.

### Tier 1 — Common

| Rolle | HP | DAMAGE | Cooldown | Range |
|---|---|---|---|---|
| TANK | 220–280 | 18–28 | 20–22 | 1 |
| FIGHTER | 170–210 | 28–36 | 18–22 | 1 |
| CARRY | 150–180 | 26–34 | 18–22 | 2–3 |
| SUPPORT | 180–220 | 14–20 | 18–22 | 2 |
| ASSASSIN | 155–195 | 35–46 | 16–20 | 1 |

### Tier 2 — Uncommon

| Rolle | HP | DAMAGE | Cooldown | Range |
|---|---|---|---|---|
| TANK | 440–520 | 42–58 | 18–22 | 1 |
| FIGHTER | 350–420 | 58–76 | 16–20 | 1 |
| CARRY | 290–340 | 64–80 | 16–20 | 2–3 |
| SUPPORT | 360–420 | 26–40 | 16–20 | 2 |
| ASSASSIN | 290–335 | 76–94 | 14–18 | 1 |

### Tier 3 — Rare

| Rolle | HP | DAMAGE | Cooldown | Range |
|---|---|---|---|---|
| TANK | 720–840 | 82–105 | 16–18 | 1 |
| FIGHTER | 640–730 | 100–125 | 14–18 | 1 |
| CARRY | 540–610 | 118–142 | 14–16 | 2–4 |
| SUPPORT | 660–720 | 56–72 | 14–18 | 2 |
| ASSASSIN | 570–630 | 138–164 | 12–16 | 1 |

### Tier 4 — Ultra

| Rolle | HP | DAMAGE | Cooldown | Range |
|---|---|---|---|---|
| TANK | 1150–1380 | 115–150 | 16–20 | 1 |
| FIGHTER | 920–1060 | 144–184 | 13–16 | 1–2 |
| CARRY | 810–920 | 175–210 | 12–14 | 2–4 |
| SUPPORT | 960–1060 | 82–110 (HEAL/SHIELD) | 14–16 | 2 |
| ASSASSIN | 850–945 | 210–250 | 10–14 | 1 |

### Tier 5 — Legendary

End-Bosse. Stats deutlich über T4 für „mythisches" Gefühl. Jeder T5-Boss hat eine **Signature-Mechanik** (Multi-Phase, Self-Resurrect, Stage-Buff, …) — kein generischer Passive/Active.

| Rolle | HP | DAMAGE | Cooldown | Range |
|---|---|---|---|---|
| TANK | 1750–2100 | 165–215 | 14–18 | 1 |
| FIGHTER | 1400–1620 | 210–270 | 12–15 | 1–2 |
| CARRY | 1200–1400 | 250–310 | 11–14 | 2–5 |
| SUPPORT | 1450–1620 | 120–155 (HEAL/SHIELD) | 12–15 | 2–3 |
| ASSASSIN | 1280–1450 | 305–365 | 10–12 | 1 |

**Tuning-Goal:** Mit Stat-Rebalance erreicht ein **durchschnittlich aufgestelltes Board**:
- Common: ~95% Win-Rate
- Uncommon: ~80%
- Rare: ~60%
- Ultra: ~40%
- Legendary: ~20–30%

Werte sind Tuning-Konstanten, finale Zahlen nach Playtesting.

---

## Roster-Verteilung

Pro Theme × Tier wie viele Monster:

| Theme | T1 | T2 | T3 | T4 | T5 | Total |
|---|---|---|---|---|---|---|
| **Beasts** (Major) | 3 | 3 | 2 | 2 | 1 | 11 |
| **Eldritch** (Major) | 2 | 2 | 3 | 3 | 2 | 12 |
| **Demonic** (Major) | 2 | 2 | 2 | 3 | 3 | 12 |
| **Constructs** (Major) | 3 | 2 | 2 | 2 | 2 | 11 |
| **Undead** (Minor) | 1 | 1 | 2 | 1 | 2 | 7 |
| **Elemental** (Minor) | 1 | 1 | 1 | 1 | 1 | 5 |
| **Yokai-Spirits** (Cross) | 1 | 1 | 1 | 1 | 1 | 5 |
| **Fey-Wild** (Cross) | 1 | 2 | 1 | 1 | 0 | 5 |
| **Nordic-Frost** (Cross) | 1 | 1 | 1 | 1 | 3 | 7 |
| **Total** | **15** | **15** | **15** | **15** | **15** | **75** |

Pro Tier 15 Monster — genug für mehrere Board-Varianten pro Difficulty (3–4 Boards × `(round × difficulty)` Slot, siehe [pve.md](pve.md)).

---

## Anker-Beispiele pro Theme

Diese Beispiele dienen als Design-Anker. Vollständige Monster-Definitionen kommen iterativ pro Theme im Implementierungs-Sweep.

**Notation:** `monster_id` · `Name` · `Rolle` · `Stats (hp/dmg/cd/r)` · `Keywords` · `Passive` · `Active`

### Beasts (Major)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Mechanik |
|---|---|---|---|---|---|---|
| T1 | dire_wolf | Dire Wolf | FIGHTER | 195/32/18/1 | DAMAGE(32) | Passive: COMBAT_START → +15% DMG wenn ≥2 Beasts auf Board |
| T3 | pack_alpha | Pack Alpha | FIGHTER | 690/115/15/1 | DAMAGE(115) | Passive: ON_KILL → buff alle Beasts +10% DMG (stackbar) |
| T5 | primal_titan | Primal Titan | TANK | 2050/200/16/1 | DAMAGE(200) + STUN(12) | Signature: bei 50% HP → enrage (CD halbiert, +30% DMG) |

### Eldritch (Major)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Mechanik |
|---|---|---|---|---|---|---|
| T2 | mind_leech | Mind Leech | ASSASSIN | 305/82/15/1 | DAMAGE(82) + POISON(2) | target_mode: LOWEST_HP; Passive: ON_ACTION → +1 POISON Stack |
| T4 | void_seer | Void Seer | CARRY | 880/195/13/4 | DAMAGE(195) + SLOW(15) | Passive: COMBAT_START → POISON(3) auf alle Feinde; Active 80 Mana: AoE-Burst |
| T5 | nameless_horror | Nameless Horror | CARRY | 1320/285/12/4 | DAMAGE(285) + POISON(4) | Signature: jede 15 Ticks → ein zufälliger Feind wird CONFUSED (1 Tick) |

### Demonic (Major)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Mechanik |
|---|---|---|---|---|---|---|
| T1 | imp_brand | Imp Brand | FIGHTER | 180/30/20/1 | BURN(2) + DAMAGE(28) | Passive: ON_KILL → BURN(3) auf 2 nächste Feinde |
| T3 | hellforge_smith | Hellforge Smith | TANK | 760/95/17/1 | DAMAGE(95) + BURN(4) | Passive: ON_HIT_RECEIVED → BURN(3) auf Angreifer |
| T5 | doom_archon | Doom Archon | FIGHTER | 1580/260/13/1 | BURN(8) + DAMAGE(260) | Signature: Aura — alle Demonic +15% DMG; bei 25% HP → permanent +50% DMG + AoE-BURN |

### Constructs (Major)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Mechanik |
|---|---|---|---|---|---|---|
| T1 | rust_sentinel | Rust Sentinel | TANK | 250/22/22/1 | DAMAGE(22) + SHIELD(20) | Passive: ON_HIT_RECEIVED → SHIELD(8) auf sich |
| T4 | siege_juggernaut | Siege Juggernaut | TANK | 1280/135/18/1 | DAMAGE(135) + SHIELD(60) | Active 90 Mana: SHIELD(100) auf alle Constructs + STUN(15) auf alle Feinde |
| T5 | titan_engine | Titan Engine | TANK | 2000/195/16/1 | DAMAGE(195) + SHIELD(120) | Signature: Stage-Mechanik — bei 66% HP: SHIELD(200) auf sich; bei 33% HP: Active wird wieder verfügbar |

### Undead (Minor)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Mechanik |
|---|---|---|---|---|---|---|
| T3 | bone_revenant | Bone Revenant | CARRY | 565/130/14/3 | DAMAGE(130) + POISON(3) | Passive: ON_ALLY_DEATH → +20% DMG (stackbar) |
| T5 | lich_overlord | Lich Overlord | SUPPORT | 1540/140/14/2 | HEALING(140) + SHIELD(80) | Signature: ON_DEATH → resurrect ein gestorbenes Ally auf 50% HP |

### Elemental (Minor)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Mechanik |
|---|---|---|---|---|---|---|
| T2 | flame_djinn | Flame Djinn | CARRY | 315/72/16/3 | DAMAGE(72) + BURN(4) | Active 60 Mana: BURN(6) auf 3 nächste Feinde |
| T5 | storm_archon | Storm Archon | CARRY | 1380/290/12/4 | DAMAGE(290) + STUN(10) | Signature: jede Action trifft 3 zufällige Feinde (Chain-Lightning) |

### Yokai-Spirits (Cross zu Yokai)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Themes |
|---|---|---|---|---|---|---|
| T2 | curse_kappa | Curse Kappa | SUPPORT | 380/30/18/2 | POISON(3) + SLOW(10) | `["yokai-spirits", "yokai"]` |
| T5 | nightmare_oni | Nightmare Oni | FIGHTER | 1510/255/13/1 | DAMAGE(255) + POISON(5) | Signature: ON_HIT_RECEIVED → POISON(2) auf Angreifer + Spread auf 2 nächste |

### Fey-Wild (Cross zu Fey)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Themes |
|---|---|---|---|---|---|---|
| T1 | thornling | Thornling | SUPPORT | 200/16/20/2 | HEALING(18) + SLOW(8) | `["fey-wild", "fey"]` |
| T4 | corrupted_dryad | Corrupted Dryad | SUPPORT | 1020/95/14/2 | HEALING(95) + POISON(3) | Passive: COMBAT_START → HEAL(30) auf alle Fey-Wild |

### Nordic-Frost (Cross zu Nordic)

| Tier | monster_id | Name | Rolle | Stats | Keywords | Themes |
|---|---|---|---|---|---|---|
| T3 | frost_jarl | Frost Jarl | TANK | 770/92/17/1 | DAMAGE(92) + SLOW(15) | Passive: ON_HIT_RECEIVED → SLOW(10) auf Angreifer |
| T5 | rimebound_jotun | Rimebound Jotun | TANK | 2020/190/16/1 | DAMAGE(190) + SLOW(20) | Signature: Aura — alle Feinde in Range 2 verlangsamt; Active 100 Mana: AoE-SLOW(25) + STUN(8) |

**Vollständige 75-Monster-Liste folgt in der Implementierungsphase** (siehe Iterations-Plan unten). Die Anker-Beispiele decken bewusst nicht alle Tier/Theme-Kombinationen ab — sie zeigen das Mechanik-Vokabular pro Theme.

---

## Naming-Konventionen

- `monster_id`: `snake_case`, einprägsam (`primal_titan`, `void_seer`)
- `Name`: 1–3 Wörter, theme-passend (`Primal Titan`, `Void Seer`)
- Theme-Suffix nur wenn doppeldeutig (`nightmare_oni` braucht kein `_yokai`-Suffix, klar genug)

---

## Iterations-Plan (Implementierung)

Statt 75 Monster im Schock zu definieren, **Theme-für-Theme** ausarbeiten. Pro Iteration: 1 Theme komplett (alle Tiers) + Tests + Board-Beispiele.

| Iteration | Theme | Monster-Anzahl | Boards betroffen |
|---|---|---|---|
| 1 | Beasts | 11 | T1–T5 Beast-Boards für jede Difficulty |
| 2 | Constructs | 11 | T1–T5 Construct-Boards |
| 3 | Demonic | 12 | T1–T5 Demonic-Boards |
| 4 | Eldritch | 12 | T1–T5 Eldritch-Boards |
| 5 | Undead | 7 | T3–T5 Undead-Boards |
| 6 | Elemental | 5 | T1–T4 Elemental-Boards |
| 7 | Yokai-Spirits + Fey-Wild + Nordic-Frost | 17 | Cross-Theme-Boards |
| 8 | Mixed-Theme-Boards & Final-Tuning | — | Cross-Pollination, Balance-Pass |

Nach Iteration 1 ist `data/monsters/` schon spielbar (Beasts-only-Encounter füllen alle Tiers). Mit jeder Iteration wächst die Board-Variety.

---

## Save & Datenformat

Unverändert zum bisherigen System:
- `data/monsters/*.tres` mit `UnitData`-Resource
- `cost = 0`, `level_rewards = {}`, `rarity = -1`
- Neues Feld: `themes: PackedStringArray`
- PvE-Boards in `data/pve/round_*/difficulty_*/board_*.tres` (jetzt mit Difficulty 1–5)

---

## Nicht in Scope

- Spieler-Steuerbare Monster (Berufung/Beschwören)
- Monster-spezifische UI-Anzeigen über Standard-Card hinaus
- Theme-Synergien innerhalb der Monster (kein Spieler-Buff durch Monster-Themes)
- Dynamisch generierte Monster (alle hand-designed)

---

## Implementierungsanweisungen

**Schicht:** 1 — gleiche `UnitData`-Resource wie Spieler-Units
**Speicherpfad:** `data/monsters/*.tres`

Monster nutzen exakt dieselbe `UnitData`-Klasse. Unterschiede zur Implementierung:

- `cost = 0` (kein Shop-Wert)
- `level_rewards = {}` (leer)
- `rarity = -1` (kein Rarity-Wert — Tier wird nicht in UnitData gespeichert)
- Werden **nicht** in `LevelManager.SHOP_ODDS` eingetragen
- `themes: PackedStringArray` gesetzt (Theme-Tags + ggf. Cross-Tag)

**Dateinamen:** `data/monsters/{monster_id}.tres` — alte Dateien des Vorgänger-Rosters werden im Rahmen der Implementierungs-Iteration gelöscht oder ersetzt.

**Tests:** Erweiterung von `scripts/tests/test_unit_data.gd` mit Monster-spezifischen Checks:
- Alle `.tres` aus `data/monsters/` laden valide
- Stats im erwarteten Tier-Bereich (HP/DMG/CD pro Rolle)
- `themes`-Tags zeigen auf bekannte Themes
- Cross-Tags (`yokai-spirits` + `yokai`) konsistent

Neuer Test `scripts/tests/test_monster_themes.gd`:
- Pro Theme: ≥1 Monster pro Major-Theme-Tier vorhanden
- Roster-Verteilung match der Roster-Tabelle
- Signature-Mechaniken nur in T5
