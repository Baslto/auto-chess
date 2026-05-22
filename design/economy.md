# Economy

**Abhängigkeiten:** [run_loop.md](run_loop.md)  
**Referenziert von:** [shop.md](shop.md) · [run_loop.md](run_loop.md)

---

## Was es ist

Die Economy verwaltet alle Ressourcen des Spielers: Gold und Spieler-XP. Beide werden pro Runde automatisch generiert und können aktiv investiert werden. Gutes Economy-Management (Gold sparen für Zinsen vs. sofort ausgeben) ist ein Kernelement des Gameplays.

---

## Gold

### Income pro Runde

| Quelle | Betrag |
|---|---|
| Basis-Income | +4 Gold |
| Runde gewonnen | +1 Gold |
| Win-Streak Bonus | +1 / +2 / +3 Gold |
| Zinsen | +10% des aktuellen Golds (max +5) |

**Reihenfolge:** Zinsen werden **vor** dem Basis-Income berechnet, basierend auf dem Gold das der Spieler zu Rundenende übrig hat.

### Zinsen

- **Rate:** 10% des aktuellen Golds, abgerundet
- **Cap:** maximal +5 Gold pro Runde
- **Beispiele:**

| Gold | Zinsen (10%) | Tatsächlich |
|---|---|---|
| 10 | +1 | +1 |
| 30 | +3 | +3 |
| 50 | +5 | +5 |
| 80 | +8 | **+5** (gedeckelt) |

### Win-Streak Bonus

| Aufeinanderfolgende Wins | Bonus |
|---|---|
| 0–1 | +0 |
| 2 | +1 Gold |
| 3–4 | +2 Gold |
| 5+ | +3 Gold |

- Streak zählt nur PvP-Wins
- Streak bricht bei PvP-Niederlage auf 0 zurück
- PvE-Runden unterbrechen die Streak **nicht**

### Startgold

10 Gold (→ [run_loop.md](run_loop.md))

---

## Spieler-XP & Level

XP bestimmt das Spieler-Level, das die Shop-Wahrscheinlichkeiten und Board-Slots kontrolliert (→ [shop.md](shop.md) · [run_loop.md](run_loop.md)).

### XP-Income pro Runde

| Quelle | Betrag |
|---|---|
| Automatisch pro Runde | +2 XP |
| XP kaufen (Shop) | 4 Gold → +4 XP (beliebig oft pro Pre-Runde) |

### XP zum Level-Up

| Level | XP benötigt | Gesamt-XP |
|---|---|---|
| 1 → 2 | 2 | 2 |
| 2 → 3 | 4 | 6 |
| 3 → 4 | 8 | 14 |
| 4 → 5 | 14 | 28 |
| 5 → 6 | 24 | 52 |
| 6 → 7 | 40 | 92 |
| 7 → 8 | 60 | 152 |

*Alle Werte sind Tuning-Konstanten.*

### Level 3 Gate

Level 3 ist mit Auto-XP allein nicht erreichbar (4 XP bis Pre-Runde 3 < 6 XP für Level 3). Mindestens eine zusätzliche Investition ist nötig:

- **Common PvE-Win** (+3 XP) — oder höher (→ [pve.md](pve.md))
- **XP-Kauf** (4 Gold → +4 XP)

Beide Wege sind valide. Wer XP kauft statt PvE zu gewinnen, gibt das Gold-Reward des PvE-Sieges auf und hat tendenziell ein schwächeres Board — das ist die natürliche Strafe.

---

## Economy-Entscheidungen

Das System erzeugt folgende Abwägungen:
- **Gold sparen** → mehr Zinsen, aber weniger Units im Shop kaufen
- **Gold ausgeben** → stärkeres Board, aber keine Zinsen
- **XP kaufen** → frühere Level-Ups und bessere Shop-Odds, kostet aber Gold
- **Streak halten** → konstanter Bonus, aber PvP-Druck steigt mit höheren Runden

---

## Nicht in Scope

- Loss-Streak Boni
- Income-Skalierung über den Run
- Zinsstufen (z.B. +1 pro 10 Gold)

---

## Implementierungsanweisungen

**Schicht 2:** `autoloads/gold_manager.gd` · `autoloads/level_manager.gd`

**`gold_manager.gd`:**
```gdscript
const START_GOLD      := 10
const INCOME_BASE     := 4
const INCOME_WIN      := 1
const INTEREST_RATE   := 0.1
const INTEREST_CAP    := 5
const REROLL_COST     := 2
const XP_BUY_COST     := 4

func calculate_interest() -> int:
    return mini(int(gold * INTEREST_RATE), INTEREST_CAP)

func award_round_income(won: bool, streak: int) -> void:
    add(calculate_interest())
    add(INCOME_BASE)
    if won: add(INCOME_WIN)
    add(_streak_bonus(streak))
```

**`level_manager.gd`:**
```gdscript
const MAX_LEVEL       := 8
const XP_PER_ROUND    := 2
const XP_BUY_COST     := 4
const XP_BUY_AMOUNT   := 4
const XP_TABLE: Array[int] = [0, 2, 4, 8, 14, 24, 40, 60]
# SHOP_ODDS: 2D-Array [level-1][rarity] — Wahrscheinlichkeiten gemäß shop.md
const SHOP_ODDS: Array[Array[float]] = [...]

func board_slots() -> int:
    return mini(current_level, 7)
```

**`streak_manager.gd`** (Schicht 2, neu):
- `current_streak: int`
- `record_pvp_result(won: bool) -> void` — inkrementiert oder resettet Streak
- PvE-Runden rufen `record_pvp_result` nicht auf
- Signal: `streak_changed(new_streak: int)`
