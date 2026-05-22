# Run Loop

**Abhängigkeiten:** [shop.md](shop.md) · [combat.md](combat.md) · [events.md](events.md)
**Referenziert von:** [ghost_pool.md](ghost_pool.md) · [pve.md](pve.md) · [events.md](events.md)

---

## Was es ist

Ein Run ist eine vollständige Spielsession. Der Spieler kämpft durch PvE- und PvP-Runden, sammelt Wins und verliert Prestige bei PvP-Niederlagen. Ein Run endet mit Sieg (10 Wins) oder Niederlage (0 Prestige).

Das System ist phasenbasiert. Pro Pre-Runde wählt der Spieler aus **Event-Optionen** (Bazaar-Style — siehe [events.md](events.md)) statt einen festen Shop zu durchlaufen.

---

## Run-Start

| | |
|---|---|
| **Startgold** | 10 |
| **Start-Prestige** | 15 |
| **Start-Level** | 1 |
| **Board Slots** | 1 |
| **Bank** | max. 6 Units |
| **Wins benötigt** | 10 |

**Pre-Runde 1 (Sonderphase):**
- **Genau 1 Event-Slot**, kein Choice — garantiert `shop_standard` mit First-Shop-Odds (nur Common/Uncommon/Rare, normale Kosten, 2 Reroll-Cap aktiv)
- Kein automatischer XP-Income, kein XP-Kauf
- Spieler kauft (oder nicht — bewusste Entscheidung bei nur 10 Startgold) und platziert
- Danach: Runde 1

---

## Rundenstruktur

```
Pre-Runde 1 (Sonderphase — 1 fester Event-Slot)
    ↓
Runde 1  [PvE]
    ↓
Pre-Runde N  (EVENT_SELECTION + Combat-Vorbereitung)
    ↓
Runde 2  [PvE]
    ↓
Pre-Runde N  (EVENT_SELECTION + Combat-Vorbereitung)
    ↓
Runde 3  [PvP]
    ↓
...
```

### Rundentypen

| Runde | Typ |
|---|---|
| 1 | PvE |
| 2 | PvE |
| 3 | PvP |
| 4 | PvP |
| 5 | PvP |
| **6** | **PvE** |
| 7 | PvP |
| 8 | PvP |
| **9** | **PvE** |
| 10 | PvP |
| 11 | PvP |
| **12** | **PvE** |
| ... | |

**Regel:** Ab Runde 3 erscheint jede 3. Runde ein PvE-Encounter (Runde 6, 9, 12, 15 ...). Alle anderen Runden sind PvP.

---

## Pre-Runden-Phase (ab Pre-Runde 2 — Rework)

Die Pre-Runde hat **eine Haupt-Phase** (`EVENT_SELECTION`) mit interner Auswahl-1/Auswahl-2-Sequenz und einem stillen Auto-Income-Schritt davor:

```
Pre-Runde N
├── Auto-Income (silent)        ← Gold + XP gemäß economy.md, kein UI-Stop
└── EVENT_SELECTION              ← die einzige interaktive Phase
      ├── Auswahl 1 (2–3 Optionen)
      │     └── Klick → Event läuft sofort (Shop offen / GOLD verbucht / Extra-PvE läuft)
      ├── Auswahl 2 (2–3 Optionen, anderer Pool)
      │     └── Klick → Event läuft sofort
      └── Fight-Button aktiv ⇒ Klick → Combat-Phase
```

**Auto-Income (silent):**
- **+2 XP** automatisch (`LevelManager.XP_PER_ROUND`)
- Gold-Income gemäß [economy.md](economy.md) (Basis + Zinsen + Win-Bonus + Streak)
- Kein UI-Modal — Werte tickern in den Headern hoch

**EVENT_SELECTION:**
- Board ist die ganze Phase über interaktiv (Drag&Drop, Sell-Zone, Bench-Reorder)
- Auswahl-Modale erscheinen sequenziell. Während eines aktiven Shop-Events ist das Modal via Tab togglebar
- **Fight-Button** ist deaktiviert solange noch nicht beide Auswahlen abgeschlossen sind. Nach Abschluss von Auswahl 2 wird er aktiv — der Spieler kann jetzt platzieren wie er mag und dann starten

Details zum Auswahl-Pool, Roll-Logik und Slot-Exklusion: → [events.md](events.md) §Roll-Logik.

---

## Phasen-Enum

```gdscript
enum RoundPhase {
    PRE_ROUND_SPECIAL,    # Pre-Runde 1 mit genau 1 festen Event-Slot
    EVENT_SELECTION,      # Bazaar-Auswahl + Board-Vorbereitung (Haupt-Pre-Round-Phase)
    PVE_ROUND,
    PVP_ROUND,
    EXTRA_PVE,            # Sub-Kampf aus einem Extra-PvE-Event (unterbricht EVENT_SELECTION transient)
}
```

- `EVENT_SELECTION` ist der einzige interaktive Pre-Round-Stop. Auto-Income läuft beim Eintritt in diese Phase als Setup-Step, ohne eigenen Phase-Wert.
- `EXTRA_PVE` unterbricht `EVENT_SELECTION` während des Sub-Kampfs; nach Ende wird `EVENT_SELECTION` weitergeführt (Auswahl 2 erscheint).
- Wenn der Spieler den Fight-Button drückt → `phase_ended(EVENT_SELECTION)` → `phase_started(PVE_ROUND or PVP_ROUND)`.

`GameManager` emittiert `phase_started(phase)` und `phase_ended(phase)` weiterhin — neue Phasen sind einfach zusätzliche Listener-Anker.

---

## Prestige & Niederlage (unverändert)

| Situation | Prestige-Änderung |
|---|---|
| PvE verloren (regulär oder Extra) | ±0 |
| PvP verloren in Runde N | **−(1 + max(0, N − 2))** |
| Prestige ≤ 0 | Run beendet (Niederlage) |

**Loss-Tabelle:**

| Runde | 3 | 4 | 5 | 7 | 8 | 10 | 11 |
|---|---|---|---|---|---|---|---|
| Verlust | 2 | 3 | 4 | 6 | 7 | 9 | 10 |

---

## Wins & Sieg (unverändert)

- PvP gewonnen → **+1 Win**
- PvE gewonnen/verloren → kein Win
- Extra-PvE gewonnen → kein Win (nur Reward)
- **10 Wins** → Run gewonnen

---

## Board Slots & Level (unverändert)

| Level | Board Slots |
|---|---|
| 1 | 1 |
| 2 | 2 |
| 3 | 3 |
| 4 | 4 |
| 5 | 5 |
| 6 | 6 |
| 7 | 7 |
| 8 | 7 (Max) |

---

## Level-Progression-Gate (unverändert in Mechanik, neue Numbers durch PvE-Rework)

- **Level 2:** erreichbar allein durch Auto-XP (kein Win nötig)
- **Level 3:** Auto-XP allein reicht nicht — der Spieler muss entweder einen PvE-Sieg, einen XP-Kauf, oder ein `xp_boost`-Event investieren

**Mit neuer PvE-Reward-Kurve (2/4/6/8/10):**

| Pfad | XP-Gewinn |
|---|---|
| Common-PvE-Sieg | +2 XP (vorher +3) |
| Uncommon-PvE-Sieg | +4 XP (vorher +5) |
| XP-Kauf | +4 XP (4 Gold) |
| `xp_boost`-Event | +4 XP (gratis, falls gerollt) |

Common-Sieg + 2 Pre-Runden Auto-XP (jeweils +2) = 6 XP → reicht für Level 3. Die Reduktion macht den Pfad knapper aber bleibt machbar.

---

## Erweiterbarkeit

Der Run-Loop bleibt **Phasen-Sequenz** mit Signal-driven Handlern. Neue Phasen (Tutorial, Stat-Recap, Save-Prompt) sind als zusätzliche Listener andockbar ohne bestehenden Code zu ändern.

---

## Speicher-Snapshot pro Pre-Runde

Für Run-Save (M40) wird pro Pre-Runde gespeichert:

```
PreRoundState:
  round:                int
  income_applied:       bool       # [1] erledigt?
  event_slot_1:         RolledEventSnap?  # null wenn noch nicht gerollt
  event_slot_1_choice:  int
  event_slot_2:         RolledEventSnap?
  event_slot_2_choice:  int
  active_shop:          ShopSnap?        # falls Shop gerade offen
  active_extra_pve:     PveEncounterState?
```

Details: [events.md](events.md) §Save-Snapshot.

---

## Nicht in Scope

- Bronze/Gold/Diamond Stufen
- Multiplayer / Echtzeit-Lobbys (siehe Phase 4 Multiplayer)
- Endlos-Modus
- Pre-Runden mit > 2 Event-Slots

---

## Implementierungsanweisungen

**Schicht 2:**
- `autoloads/game_manager.gd` — neue Phasen-Werte im `RoundPhase`-Enum, Signal-Emission unverändert
- `autoloads/prestige_manager.gd` — unverändert

**Schicht 3:**
- `scripts/run/run_controller.gd` — orchestriert Phasen-Übergänge; verdrahtet `EventController` für `EVENT_SELECTION`
- `scripts/run/event_controller.gd` (neu, → [events.md](events.md)) — eigene Datei, eigener Lifecycle

**Migrations-Hinweis:**
Der bisherige automatische Shop-Open beim Pre-Round-Start entfällt. `RunController._on_phase_started(PRE_ROUND)` öffnet nicht mehr direkt das Shop-Modal, sondern delegiert an `EventController.start_selection(round)`. Tests die den alten Pfad annahmen müssen migriert werden.

**`game_manager.gd`** (Schicht 2):
- `current_round: int`, `wins: int`, `current_phase: RoundPhase`, `current_run_id: int`
- `get_round_type(round: int) -> RoundType` — gibt PVE oder PVP zurück
- `record_win()` inkrementiert `wins` und emittiert `wins_changed(new_wins: int)`. Bei `wins >= MAX_WINS` zusätzlich `run_won`.
- `enter_phase(phase: int, force: bool = false)` — `force=true` re-emittiert `phase_started` auch bei gleicher Phase (ohne `phase_ended`)
- Signals: `phase_started(phase: int)`, `phase_ended(phase: int)`, `round_started(round_num: int, round_type: int)`, `wins_changed(new_wins: int)`, `run_won`

**`prestige_manager.gd`** (Schicht 2):
- Unverändert (siehe alter Stand)

**`grid_controller.gd`** (Schicht 3) — Board-Slot-Enforcement (unverändert):
- `count_occupied() -> int`
- `has_room() -> bool`
- Signal `capacity_changed(slots_used: int, slots_max: int)`

**`bench_controller.gd`** (Schicht 3) — Bench-Enforcement (unverändert):
- `MAX_SLOTS = 6`
- `place_at()` darf besetzten Slot nicht überschreiben

**`main_screen.gd`** (Schicht 4) — Drop-Koordination (unverändert):
- In `_on_player_grid_drop`: vor `_release_source()` prüfen — wenn `payload.source_kind == "bench"` und `not _player_grid.has_room()` → frühes `return`
