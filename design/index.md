# Design Index — Auto-Chess

Jedes Feature hat eine eigene Datei. Reihenfolge = Implementierungsreihenfolge.

## Phase 1 — Foundation (✅ abgeschlossen)

| # | Feature | Datei | Abhängigkeiten |
|---|---|---|---|
| 1 | Kampfsimulation | [combat.md](combat.md) | — |
| 2 | Keywords | [keywords.md](keywords.md) | combat |
| 3 | Abilities | [abilities.md](abilities.md) | combat, keywords |
| 4 | Units & Roster | [units.md](units.md) | combat, keywords, abilities |
| 5 | Shop & Gold | [shop.md](shop.md) | units |
| 6 | Run Loop | [run_loop.md](run_loop.md) | shop, combat |
| 7 | Ghost Pool | [ghost_pool.md](ghost_pool.md) | run_loop |
| 8 | PvE System | [pve.md](pve.md) | run_loop, ghost_pool |
| 9 | Economy | [economy.md](economy.md) | run_loop |
| 10 | Unit Level-Up | [unit_levels.md](unit_levels.md) | units, abilities |
| 11 | Monster Roster | [monsters.md](monsters.md) | combat, keywords, abilities |
| 12 | UI / Battle Visualizer | [ui_visualizer.md](ui_visualizer.md) | combat, shop, run_loop, pve |
| 12a | Unit Cards + Hover | [unit_card.md](unit_card.md) | ui_visualizer, keywords, units |
| 12b | Grid-Details | [grid.md](grid.md) | ui_visualizer, unit_card |
| 12c | Level-Tooltip | [level_tooltip.md](level_tooltip.md) | unit_card, unit_levels |
| 13 | CombatLog | [combat_log.md](combat_log.md) | combat |
| 13a | CombatLog UI | [combat_log_ui.md](combat_log_ui.md) | combat_log, ui_visualizer |
| 14 | CombatStats | [combat_stats.md](combat_stats.md) | combat, keywords, combat_log |

## Phase 2 — Engine Extensions für Roster-Overhaul (✅ abgeschlossen)

Diese Features haben keinen eigenen Design-Doc — sie sind inline in [units.md](units.md) §"Implementation-Notes (Roster-Overhaul ab 2026-05-10)" beschrieben. Die Reihenfolge entspricht den dortigen Punkten 1–12.

| # | Feature | Quelle |
|---|---|---|
| 15 | Crit-System | [units.md](units.md) §1 |
| 16 | Multi-Target-Actions | [units.md](units.md) §2 |
| 17 | Erweiterte Target-Modes + Ally-Target-Modes | [units.md](units.md) §3 |
| 18 | Per-Fight Tracker auf SimChampion | [units.md](units.md) §4 |
| 19 | Run-scope Permanent-Buffs (`RunModifierManager`) | [units.md](units.md) §5 |
| 20 | Caster-Stat-skalierte Action-Damage | [units.md](units.md) §6 |
| 21 | Neue Ability-Trigger | [units.md](units.md) §7 |
| 22 | Conditional Effects (Threshold-Passives) | [units.md](units.md) §8 |
| 23 | Stack-Manipulation-Effekte | [units.md](units.md) §9 |
| 24 | Target-Mode-Change + Range-Reward | [units.md](units.md) §10 |
| 25 | CDR (getrennt von Haste) | [units.md](units.md) §11 |
| 26 | Action-Multiplier (next-N, kill_multiplier) | [units.md](units.md) §12 |

## Phase 3 — Roster Overhaul (✅ abgeschlossen)

92 neue Units ersetzen die initialen 40. Aufgeteilt in 9 thematische Gruppen.

| # | Feature | Datei |
|---|---|---|
| 27–35 | Damage / Damage-Support / Heal / Haste / Shield / Burn / Poison / Slow / Stun (92 Units total) | [units.md](units.md) |

## Phase 4 — Multiplayer (🔜 nächste)

| # | Feature | Datei | Abhängigkeiten |
|---|---|---|---|
| 36 | Asynchroner Multiplayer (Nakama) | [multiplayer.md](multiplayer.md) | ghost_pool, run_loop, units |
| 37 | Modifier-Snapshot kompakter (Schema v4) | inline in [multiplayer.md](multiplayer.md) §Datenformat | multiplayer |
| 38 | Run-History + Player-Stats (Aggregat) | [run_history.md](run_history.md) | multiplayer, run_loop |
| 39 | Profile-Page + Match-History UI | [profile_page.md](profile_page.md) | run_history |
| 40 | Run-Save / Continue-Run | [run_save.md](run_save.md) | multiplayer, run_loop |

## Phase 5 — Theme-Overhaul (📐 in Design)

Bazaar-Style Theme-Tags ersetzen das aktuelle 9-Keyword-Gruppen-System. 12 Themes mit Cross-Theme-Bridges. **Pure-Keyword-Mechanik** — alle Themes sind Zero-Engine-Extension, kein theme-spezifischer Counter/Flag/Trigger. Sammel-Beschreibung in [units.md](units.md) §13 Theme-System.

| # | Feature | Datei | Abhängigkeiten |
|---|---|---|---|
| 41 | Theme-System (Tags, Theme-Filter in Triggers, `once_per_fight` + `ON_ALLY_ONCE_PER_FIGHT_FIRED`, generic Counter-Felder) | [themes/_guideline.md](themes/_guideline.md) | units, abilities, keywords |
| 42 | Xianxia (16 Units, DAMAGE-primary, 2 Absurd-Cross zu Roboter+Memes, "Cultivation" als Flavor) | [themes/xianxia.md](themes/xianxia.md) | theme_system |
| 43 | Korean Murim Returner (15 Units, broad-spectrum, 2 Absurd-Cross zu Magical-Girls+Memes, "Awakening" als Flavor) | [themes/korean_murim_returner.md](themes/korean_murim_returner.md) | theme_system |
| ~~44~~ | ~~Wuxia~~ — **DISSOLVED** (Su Yi/Yao Shi → Xianxia; Mei Niang/Ouyang Feng/Dongfang → Pirates; Hong/Yang Guo gestrichen) | — | — |
| ~~45~~ | ~~Chin. Mythologie~~ — **DISSOLVED** (Fenghuang/Qinglong → Xianxia; Huli Jing/Qilin/Baihu gestrichen) | — | — |
| 46 | Theme: Yokai (mittel, 9 Units, 2 Absurd-Cross zu Memes+Magical-Girls) | [themes/yokai.md](themes/yokai.md) | theme_system |
| 47 | Theme: Nordisch (mittel, 9 Units, 2 Absurd-Cross zu Magical-Girls+Roboter) | [themes/nordic.md](themes/nordic.md) | theme_system |
| 48 | Theme: Fey (mittel, 9 Units, HEAL-primary, 2 Absurd-Cross zu Tiere+Memes) | [themes/fey.md](themes/fey.md) | theme_system |
| 49 | Theme: Roboter (groß, 14 Units, SHIELD-primary + HASTE-secondary, 2 Absurd-Cross zu Piraten+Magical-Girls) | [themes/robots.md](themes/robots.md) | theme_system |
| 50 | Theme: Piraten (mittel, 13 Units, POISON+DAMAGE dual-primary, 2 Absurd-Cross zu Magical-Girls+Memes) | [themes/pirates.md](themes/pirates.md) | theme_system |
| 51 | Theme: Magical-Girls (mittel, 9 Units mit 2 Absurd-Cross-Units) | [themes/magical_girls.md](themes/magical_girls.md) | theme_system |
| 52 | Theme: Superhelden (groß, 10 Units mit 2 Absurd-Cross-Units) | [themes/superheroes.md](themes/superheroes.md) | theme_system |
| 53 | Theme: Fahrzeuge (groß, 12 Units mit 3 Cross-Units zu Fey/Robots/Xianxia) | [themes/vehicles.md](themes/vehicles.md) | theme_system |
| 54 | Theme: Tiere (groß, 10 Units mit 3 Cross-Units zu Nordisch/Yokai/Piraten) | [themes/beasts.md](themes/beasts.md) | theme_system |
| 55 | Theme: Memes (mittel-plus, 9 Units mit 1 Cross-Unit zu Tiere) | [themes/memes.md](themes/memes.md) | theme_system |
| 56–60 | Themes: Celestial · Bestienbändiger · Djinn · Griechisch · Necromancer · Eldritch · Demonic · Schwarm · Ägyptisch · Slawisch | themes/*.md | theme_system |

**Engine-Cost Note:** Alle Themes Zero-Engine-Extension. Einzige neue Engine-Bits (alle generisch in M41 Theme-System): `themes`-Tag-Array, Theme-Filter in Conditions, `once_per_fight`-Pattern, `ON_ALLY_ONCE_PER_FIGHT_FIRED` Trigger, generic Counter-Felder (`crit_count`, `ally_death_count`, `slow_applied_count`, etc.), `BATTLE_END` Trigger, `ACTION_TRIGGER` Effect.

**Design-System für Themes:** Jedes Theme folgt [themes/_guideline.md](themes/_guideline.md) (12-Punkte-Guideline + Checkliste). Doc-Struktur-Vorlage am Ende des Guidelines.

**Retrofit-Sweep Phase 1+2 (✅ abgeschlossen):** Jedes Mythologie-Theme + Roboter/Piraten hat **2 Absurd-Cross-Units** (Guideline-Target erreicht). 12/12 Themes haben ≥1 Cross-Unit, davon 7 mit 2+ Cross-Units.

## Phase 6 — Bazaar-Rework (📐 in Design)

Run-Loop + Shop + PvE bekommen einen Bazaar-Style Rework: pro Pre-Runde wählt der Spieler aus **2 sequenziellen Event-Slots** mit je 2–3 Optionen — Shop-Varianten (Theme/Keyword/Higher-Tier), Gold-Events, Extra-PvE-Kämpfe. PvE-Rewards werden auf eine flachere Kurve (2/4/6/8/10) reduziert, 5 Tiers (Common–Legendary), höhere PvE-Tiers an Spieler-Level gegated. Monster bekommen Theme-Tags. Theme-agnostisches Event-System — Anzahl/Effekt der Themes egal.

| # | Feature | Datei | Abhängigkeiten |
|---|---|---|---|
| 61 | Event-System (EventData-Resource, EventType-Enum, RolledEvent, EventRoller, EventRegistry) | [events.md](events.md) | units, run_loop |
| 62 | Shop-Rework (Event-driven, Theme/Keyword/Rarity-Filter, 2 Reroll-Cap) | [shop.md](shop.md) | events |
| 63 | Run-Loop-Rework (EVENT_SELECTION-Phase, 2-Slot-Flow, PRE_ROUND_INCOME/PREP-Splits) | [run_loop.md](run_loop.md) | events, shop |
| 64 | PvE-Reward-Rework (Kurve 2/4/6/8/10, +Legendary-Tier, Level-Gating, erweiterte Board-Pools) | [pve.md](pve.md) | run_loop |
| 65 | Monster-Roster-Rework (komplett neuer Roster: 75 Monster, 5 Tiers, 9 Themes, theme-driven Mechaniken; alte 31 verworfen; iterativ pro Theme) | [monsters.md](monsters.md) | units, pve |
| 66 | Extra-PvE-Boards (`data/pve/extra/`) — Sub-Pool für `extra_pve_*`-Events | [pve.md](pve.md), [events.md](events.md) | pve, events |
| 67 | UI: Event-Selection-Modal + Slot-Cards | [events.md](events.md) | events |
| 68 | Save-Integration: PreRoundEventState + ShopSnap + PveEncounterState | [events.md](events.md), [run_save.md](run_save.md) | events, run_loop, pve |

**Reihenfolge-Hinweis:** Diese Phase ist **unabhängig von Phase 5** (Theme-Roster) implementierbar — Event-System ist theme-agnostisch. Ideal startend wenn das Theme-System (M41) als Foundation steht, aber Theme-Roster kann parallel weiter wachsen. Phase 4 (Multiplayer M36–M40) und Phase 5 (Theme-Roster) laufen unabhängig weiter.



| Theme | Cross-Unit | Cross-Ziel | Methode |
|---|---|---|---|
| Xianxia | Mecha-Cultivator (T3 Fighter, DAMAGE+SHIELD) | Roboter | Add |
| Xianxia | Office-Cultivator (T4 Support, SHIELD pure) | Memes | Replace Yaoguai |
| KMR | Cure Returner (T3 Support, HEAL+HASTE) | Magical-Girls | Add |
| KMR | Slime-Returner (T3 Carry, DAMAGE+SLOW) | Memes | Replace Seol-Ah |
| Yokai | Inugami-Doge (T2 Carry, DAMAGE+POISON Crit) | Memes | Add |
| Yokai | Pop-Idol-Kitsune (T3 Support, HASTE+SLOW) | Magical-Girls | Add |
| Nordisch | Magical Valkyrie (T3 Support, HEAL+SHIELD) | Magical-Girls | Add |
| Nordisch | Cyber-Viking (T3 Tank, STUN+SHIELD) | Roboter | Add |
| Fey | Beast-Druid (T3 Carry, DAMAGE+HEAL) | Tiere | Add |
| Fey | Punk-Banshee (T3 Carry, DAMAGE+POISON) | Memes | Add |
| Roboter | RUST-BUCKET-666 (T3 Carry, DAMAGE+POISON) | Piraten | Add |
| Roboter | MAHOU-Δ (T4 Carry, DAMAGE+HASTE Crit) | Magical-Girls | Add |
| Piraten | Magical Sailor (T3 Support, HEAL+SHIELD) | Magical-Girls | Add |
| Piraten | Pirate-Doge (T3 Carry, DAMAGE+POISON Crit) | Memes | Add |

---

## Architektur-Regeln (für alle Features)

| Schicht | Basis | Darf referenzieren |
|---|---|---|
| 1 — Pure Logic | RefCounted | nur andere Schicht-1-Dateien |
| 2 — Game State | Node (Autoload) | Schicht 1 |
| 3 — UI Controller | Node | Schicht 1 + 2 |
| 4 — Scene | main.gd | alles |

**Schicht 1:** `scripts/battle/`, `scripts/data/`  
**Schicht 2:** `autoloads/`  
**Schicht 3:** `scripts/board/`, `scripts/shop/`, `scripts/ui/`

## Globale Nicht-in-Scope-Liste

- Armor / damage_type
- Reactions
- Traits / Synergien
- Equipment / Items
- Live-PvP (nur async via Ghost-Pool → [multiplayer.md](multiplayer.md))
