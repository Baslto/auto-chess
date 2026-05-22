# PvE System

**Abhängigkeiten:** [run_loop.md](run_loop.md) · [ghost_pool.md](ghost_pool.md) · [economy.md](economy.md) · [monsters.md](monsters.md) · [events.md](events.md)
**Referenziert von:** [run_loop.md](run_loop.md) · [events.md](events.md)

---

## Was es ist

PvE existiert in **zwei Varianten**:

1. **Reguläre PvE-Runden** — die fixen PvE-Slots im Run-Loop (Runde 1, 2, 6, 9, 12, …). Spieler wählt eine Schwierigkeit aus den verfügbaren Tiers (Level-gegated), kämpft gegen ein vorgefertigtes Monster-Board und bekommt Rewards bei Sieg.
2. **Extra-PvE (Bonus-Encounter)** — über das Event-System (→ [events.md](events.md)) auswählbar in der Pre-Runde. Sofort-Kampf gegen ein einfacheres Bonus-Board mit kleineren Rewards.

Beide Varianten teilen sich die Board-Daten-Struktur und das Reward-System; nur Boards, Reward-Tabellen und Trigger-Punkt unterscheiden sich.

---

## Reward-Kurve (Rework — drastisch reduziert)

Die alte Kurve `3/5/8/12` hat den Run zu fett gemacht (jedes PvE garantiert eine Level-Up-Phase). Neue Kurve:

| Tier | Name | Gold | Spieler-XP | Charakter |
|---|---|---|---|---|
| 1 | Common | +2 | +2 | Sehr leicht. Sicheres Income für L2-Erreichung. |
| 2 | Uncommon | +4 | +4 | Spürbar härter als Common. Bevorzugter Pick frühe Runden. |
| 3 | Rare | +6 | +6 | Erfordert solides Board. |
| 4 | Ultra | +8 | +8 | **Sehr schwer**. Soll auf "den meisten Boards" *nicht* trivial gewinnbar sein — nur mit gutem Setup und Timing. Tuning-Goal: ~40% Win-Rate bei durchschnittlichem Board. |
| 5 | **Legendary** | +10 | +10 | **Endgame-Tier**. Setzt ein gut gelevelt-skaliertes Late-Game-Board voraus. Tuning-Goal: ~20–30% Win-Rate. Existiert primär als Reward-Cap für die letzten Run-Runden. |

**Tier-Namen entsprechen Unit-Rarities:** Common / Uncommon / Rare / Ultra / Legendary. Die Namens-Kollision mit Unit-Rarities ist akzeptiert — Kontext (PvE-Difficulty vs. Unit-Rarity) macht den Unterschied klar.

### Vergleich Alt vs. Neu

| Tier | Alt Gold/XP | Neu Gold/XP | Reduktion |
|---|---|---|---|
| Common | 3/3 | 2/2 | −33% |
| Uncommon | 5/5 | 4/4 | −20% |
| Rare | 8/8 | 6/6 | −25% |
| Ultra | 12/12 | 8/8 | −33% |
| Legendary | — (neu) | 10/10 | neu |

---

## Level-Gating der Tiers

Anders als bisher (alle 4 Tiers ab Runde 1 wählbar) sind **höhere Tiers an Spieler-Level gekoppelt**. Das erzwingt einen progressiven Lernpfad und harmoniert mit dem Shop-Tier-System (→ [shop.md](shop.md) · [events.md](events.md)).

| Tier | Min-Level | Praktisch erreichbar ab |
|---|---|---|
| 1 — Common | 1 | Pre-Runde 1 |
| 2 — Uncommon | 2 | Pre-Runde 2 |
| 3 — Rare | 4 | Pre-Runde ~3–4 |
| 4 — Ultra | 6 | Mid-Run |
| 5 — Legendary | 8 | Late-Run (max level) |

Im Auswahl-Screen sind alle 5 Karten sichtbar, gegated welche **disabled** mit Tooltip *„Level X erforderlich"* angezeigt werden. Der Spieler sieht damit auch früh, was später möglich wird.

---

## Reward-System (datengetrieben — unverändertes Schema)

Jede Schwierigkeitsstufe hat eine `PveRewardData`-Resource:

```gdscript
class_name PveRewardData
extends Resource

@export var difficulty: int        # 1–5
@export var gold:       int
@export var player_xp:  int
@export var min_level:  int = 1    # Neu: Gating-Wert
```

Reward-Dateien: `res://data/pve/rewards/difficulty_{1..5}.tres` — Werte gemäß obiger Tabelle.

Rewards werden **nur bei Sieg** ausgezahlt. Bei Niederlage: kein Gold, kein XP, **kein Prestige-Verlust** (PvE ist risikolos).

---

## Boards

### Herkunft

Kuratierte, vorgefertigte Boards — identisch für alle Spieler eines Runs. Kein dynamischer `GhostGenerator` für PvE.

### Pool pro Slot (erweitert: 3–4 Boards statt 2)

Pro `(round, difficulty)` gibt es einen Pool von **3–4 Boards** (vorher 2). Das spielt zwei Vorteile:
- Mehr Wiederspielwert pro Run-Position
- Möglichkeit, **theme-getaggte Board-Varianten** zu definieren (z.B. Pool enthält ein „Yokai-Board", ein „Beast-Board", ein generisches Board)

Auswahl per deterministischem Seed (unverändert):
```
seed = run_id + round * 10 + difficulty
```

### Speicherpfad

Regulär:
```
res://data/pve/round_{n}/difficulty_{d}/board_{i}.tres
```

Extra-PvE (von Events ausgelöst, niedrigere Reward-Skala):
```
res://data/pve/extra/round_{n}/difficulty_{d}/board_{i}.tres
```

### Board-Format (unverändert)

```
PveBoard:
  round:       int
  difficulty:  int
  units:       Array[GhostUnit]   # unit_id, unit_level, col, row
```

`unit_id` zeigt auf eine `UnitData`-Datei in `data/monsters/`.

---

## Monster mit Theme-Tags (Rework)

Monster bekommen **Theme-Tags** analog zum Theme-Roster (→ [monsters.md](monsters.md)). Beispiele:

| monster_id | themes |
|---|---|
| wolfpup | `["beasts"]` |
| boghealer | `["fey", "beasts"]` |
| iron_sentinel | `["robots"]` |
| inferno_lord | `["xianxia", "demonic"]` |
| void_horror | `["eldritch"]` |

**Was bringt das?**
- Theme-Boards können dramaturgisch kohärenter sein („du kämpfst gegen ein Yokai-Trio")
- Spätere Anti-Synergie-Mechaniken oder Bonus-Effekte können sich darauf stützen, ohne dass das aktuelle System aufgebläht wird
- Optionales Event `extra_pve_themed` (z.B. „Yokai-Invasion") zieht aus dem theme-getaggten Sub-Pool

**Theme-Agnostik bleibt:** Wenn ein Theme keine Monster hat, taucht es einfach nicht in theme-getaggten Boards/Events auf. Keine harten Annahmen.

### PvE-Roster-Overhaul

Parallel zum Theme-Roster (Phase 5) bekommt **jedes Monster** seine Theme-Tags und ggf. Stat-Adjustments. Reihenfolge:
1. Bestehende 31 Monster mit Tags annotieren (→ [monsters.md](monsters.md) Update)
2. Falls Lücken: pro Theme min. 2 Monster über alle Tiers (Tier-1 + Tier-2 reicht für die meisten Themes)
3. Boards in `data/pve/round_*/` selektiv um neue Theme-Variant-Boards erweitern

---

## Ablauf einer regulären PvE-Runde

1. **Auswahl-Screen** (`scenes/pve_selection.tscn`) — zeigt 5 Karten, gegated welche disabled
2. Spieler wählt eine Stufe
3. Board wird per Seed aus dem Pool für `(round, difficulty)` gezogen
4. Kampf läuft (→ [combat.md](combat.md))
5. **Sieg:** Rewards ausgezahlt (Gold + XP)
6. **Niederlage:** kein Reward, kein Prestige-Verlust

---

## Ablauf einer Extra-PvE-Runde (über Event)

1. Spieler wählt im Event-Selection das `extra_pve_*`-Event
2. `EventHandler` startet den Sofort-Kampf gegen ein Board aus `data/pve/extra/round_{n}/difficulty_{d}/`
3. Kampf läuft mit der **aktuellen** Board-Aufstellung des Spielers (keine separate Vorbereitung)
4. **Sieg:** Bonus-Reward gemäß `EventData.payload` (kleiner als reguläre PvE-Rewards)
5. **Niederlage:** kein Reward, kein Prestige-Verlust, Event-Slot 2 läuft normal weiter

### Extra-PvE Reward-Skala (Vorschlag, Tuning offen)

| Event | Difficulty-Board | Bonus-Reward |
|---|---|---|
| `extra_pve_common` | round_n/diff_1 (vereinfacht) | +1 Gold |
| `extra_pve_uncommon` | round_n/diff_2 (vereinfacht) | +2 Gold + 1 XP |
| `extra_pve_rare` | round_n/diff_3 (vereinfacht) | +3 Gold + 2 XP |
| `extra_pve_ultra` | round_n/diff_4 (vereinfacht) | +5 Gold + 3 XP |
| `extra_pve_legendary` | round_n/diff_5 (vereinfacht) | +7 Gold + 4 XP |

Bewusst niedriger als reguläre PvE-Rewards — Extra-PvE ist ein „Spaß-Bonus", nicht der Haupt-Reward-Pfad.

---

## Board-Definitionen — komplett neu (Monster-Roster-Rework)

Mit dem Monster-Roster-Rework (→ [monsters.md](monsters.md)) werden **alle bestehenden Board-Definitionen verworfen**. Der alte Roster (31 Monster mit IDs wie `mudcrawler`, `wolfpup`, …) wird gelöscht; alle aktuell hartcodierten Board-`.tres` referenzieren obsolete `unit_id`s und sind damit unbrauchbar.

**Neue Board-Architektur:**

- **5 Difficulty-Tiers** (Common, Uncommon, Rare, Ultra, Legendary) statt bisher 4
- **3–4 Boards pro `(round, difficulty)`-Slot** statt 2 — mehr Theme-Variation
- **Theme-Variant-Boards** pro Theme das ≥3 Monster im passenden Tier hat (z.B. „Beast-Board T2", „Construct-Board T3", „Demonic-Board T4")
- **Re-Balancing-Goal:** Ultra ~40% Win-Rate, Legendary ~20–30% bei durchschnittlichem Spieler-Board
- **Extra-PvE-Boards** als separater Datenbestand in `data/pve/extra/`

**Implementierungs-Reihenfolge:** Board-Definitionen entstehen **parallel zum Monster-Roster-Sweep** (Iteration pro Theme — siehe [monsters.md](monsters.md) §Iterations-Plan). Mit jeder abgeschlossenen Theme-Iteration werden die passenden Boards aktiviert; bis dahin ist der entsprechende Difficulty-Slot leer (Auto-Fallback: spielt vorherige, niedrigere Difficulty).

**Speicherpfade:**
```
res://data/pve/round_{n}/difficulty_{d}/board_{i}.tres   # d = 1..5
res://data/pve/extra/round_{n}/difficulty_{d}/board_{i}.tres
```

---

## Save-Snapshot

Pro PvE-Encounter wird Folgendes festgehalten:

```
PveEncounterState:
  round:                int
  selected_difficulty:  int     # 0 wenn noch nicht gewählt
  board_index:          int     # welcher aus dem Pool
  result:               int     # 0=pending, 1=win, 2=loss
```

Reload: `selected_difficulty + board_index` reichen um das Board exakt rezukonstruieren.

---

## Nicht in Scope

- Dynamisch generierte PvE-Boards (GhostGenerator bleibt PvP-only)
- Rewards bei Niederlage
- Tier-6 / Höher als Legendary
- Bosse mit eigenen Cutscene-Mechaniken
- Aktive PvE-Modifier (z.B. Curse-Boards)

---

## Implementierungsanweisungen

**Schicht 1:**
- `scripts/data/pve_board.gd` (unverändert)
- `scripts/data/pve_reward_data.gd` — `min_level`-Feld ergänzen

**Schicht 2:**
- `autoloads/pve_manager.gd` — `get_eligible_difficulties(player_level) -> Array[int]` ergänzen; `get_board(round, difficulty, run_id)` unverändert; neuer `get_extra_board(round, difficulty, event_id) -> PveBoard` für Extra-PvE

**Schicht 3:**
- `scripts/pve/pve_controller.gd` — Auswahl-UI erweitert um Disabled-State und Min-Level-Tooltip
- `scripts/pve/extra_pve_controller.gd` (neu) — minimal, wird vom `EventHandler.EXTRA_PVE` instanziiert

**Daten:**
- `res://data/pve/rewards/difficulty_{1..5}.tres` — Werte 2/4/6/8/10 setzen, `min_level` setzen
- `res://data/pve/round_*/difficulty_*/board_*.tres` — Pool-Erweiterung im Roster-Overhaul

**Tests** (`scripts/tests/test_pve.gd` ergänzen):
- Gleicher Seed → gleiches Board (unverändert)
- Rewards korrekt ausgezahlt bei Sieg, neue Werte 2/4/6/8/10
- `min_level`-Filter: Level-3-Spieler sieht Ultra+Legendary disabled
- Extra-PvE-Reward < regulärer Reward derselben Difficulty
- Niederlage → keine Rewards (unverändert)
