# Ghost Pool

**Abhängigkeiten:** [run_loop.md](run_loop.md) · [units.md](units.md)  
**Referenziert von:** [pve.md](pve.md) · [run_loop.md](run_loop.md)

---

## Was es ist

Der Ghost Pool speichert Board-Snapshots von echten Spieler-Runs. In PvP-Runden kämpft der Spieler gegen einen zufällig gezogenen Ghost aus dem Pool der passenden Runde. Ist der Pool zu klein, generiert der `GhostGenerator` ein deterministisches Ersatz-Board.

Zukünftig: asynchroner Multiplayer-Pool (andere Spieler online).

---

## Snapshot

### Wann wird gespeichert?

Einmal **vor jedem Kampf** — der aktuelle Zustand des Spieler-Boards wird als Snapshot gespeichert.

### Was wird gespeichert?

```
GhostSnapshot:
  run_id:        int
  round:         int
  player_level:  int
  gold_remaining: int
  board:         Array[GhostUnit]   # nur besetzte Felder

GhostUnit:
  unit_id:       String
  instance_id:   int      # eindeutig pro Run, ermöglicht Pro-Instanz-XP-Replay
  unit_level:    int
  col:           int
  row:           int      # in Gegner-Koordinaten (0=hinten, 2=vorn) — Snapshot wird row-gespiegelt gespeichert
```

Mirror-Konvention beim Speichern: `gu.row = 5 - p.row` (Spieler-row 3 ↔ Gegner-row 2). Dadurch landet die Frontline des letzten Runs beim Replay wieder vorn am Mittellinien-Rand statt in der Hinterreihe.

### Validierung

- Snapshot wird **nur gespeichert wenn `board` mindestens 1 Unit enthält**
- Leere Boards werden verworfen

### Speicherpfad

```
user://ghosts/round_{round}/run_{run_id}.tres
```

---

## Pool-Logik

### Rundenspezifische Pools

Pro Runde gibt es einen eigenen Pool: `round_3`, `round_4`, `round_5` usw. Der Spieler kämpft gegen Ghosts aus dem Pool der **aktuellen Runde**.

### Eigene Ghosts

Der Spieler begegnet seinen eigenen Ghosts **erst im nächsten Run** — nie im laufenden Run.

### Auswahl

1. Lade alle Snapshots aus `user://ghosts/round_{n}/`
2. Filtere eigene Run-ID heraus (wenn aktueller Run)
3. Wenn **≥ 5 Snapshots** verfügbar: zufällig einen ziehen
4. Wenn **< 5 Snapshots** oder kein passender: `GhostGenerator` als Fallback

Der Fallback ist **immer aktiv** — auch wenn der Pool groß genug ist, kann der Generator manuell erzwungen werden (für Tests).

---

## GhostGenerator

Generiert ein synthetisches gegnerisches Board wenn der Pool zu klein ist.

### Eingabe

| Parameter | Beschreibung |
|---|---|
| `round: int` | Aktuelle Runde — bestimmt Spieler-Stärke |
| `seed: int` | Deterministischer Zufalls-Seed (`run_id * 1000 + round`) |

### Ziel: Match der Spieler-Stärke

Der Ghost soll genau der erwarteten Spieler-Stärke der Runde entsprechen — gleich viele Units, gleiche Rarity-Verteilung wie der Shop sie liefert, gleiches Level-Range.

#### Erwartetes Spieler-Level pro Runde

`expected_level = clamp(1 + round / 2, 2, 8)`

| Runde | Expected Level | Board-Slots / Units |
|---|---|---|
| 3 | 2 | 2 |
| 4 | 3 | 3 |
| 5 | 3 | 3 |
| 6 | 4 | 4 |
| 7 | 4 | 4 |
| 8 | 5 | 5 |
| 10 | 6 | 6 |
| 12 | 7 | 7 |
| 14+ | 8 | 7 (Cap) |

#### Rarity-Verteilung

Pro Slot wird die Rarity gemäß `SHOP_ODDS[expected_level - 1]` (→ [shop.md](shop.md)) gewürfelt — exakt die Verteilung, die der Spieler auf gleichem Level im Shop sieht. Dadurch tauchen Ultra/Legendary-Units erst auf, wenn auch der Spieler realistisch Zugriff darauf hat (Ultra ab Level 4 → Runde 6+, Legendary ab Level 5 → Runde 8+).

Ist im Roster für die gerollte Rarity keine freie Unit verfügbar, fällt der Generator stufenweise auf niedrigere Rarities zurück (bzw. aufwärts als letzten Ausweg).

#### Unit-Level

Der Spieler levelt seine Units realistisch erst spät hoch. Der Cap pro Unit:

| Runde | Max Unit-Level |
|---|---|
| ≤ 7 | 1 |
| 8–12 | 2 |
| 13+ | 3 |

Innerhalb des Caps werden niedrigere Levels stärker gewichtet (L1=4, L2=2, L3=1).

### Algorithmus

1. Initialisiere `RandomNumberGenerator` mit `seed`
2. Berechne `expected_level`, `max_units` und Unit-Level-Cap aus `round`
3. Für jeden der `max_units` Slots:
   - Würfle Rarity gemäß `SHOP_ODDS[expected_level - 1]`
   - Ziehe zufällig eine noch unbenutzte Unit aus dem Roster mit dieser Rarity (Fallback: stufenweise andere Rarities)
   - Würfle Unit-Level gewichtet bis zum Cap
4. Platziere Units rollenbasiert auf dem Gegner-Grid (Rows 0–2): Tanks Row 2, Carry/Support Row 0–1
5. Gib ein `GhostSnapshot`-Objekt zurück (mit `run_id = -1` als Kennzeichnung)

Der Roster ist eindeutig — jede `unit_id` taucht im generierten Board höchstens einmal auf.

### Deterministik

Gleicher Seed + gleiche Runde = immer dasselbe Board. Ermöglicht Reproduzierbarkeit für Debugging.

---

## Nicht in Scope

- Online-Multiplayer Pool (zukünftig)
- Ghost-Ranking oder Bewertung
- Permanente Ghost-Archivierung über mehrere Runs hinweg

---

## Implementierungsanweisungen

**Schicht 1:** `scripts/battle/ghost_generator.gd`  
**Schicht 2:** `autoloads/ghost_pool_manager.gd`

**`ghost_pool_manager.gd`** (Schicht 2):
```gdscript
const MIN_POOL_SIZE := 5

func get_ghost_for_round(round: int, current_run_id: int) -> GhostSnapshot:
    var pool := _load_pool(round, current_run_id)
    if pool.size() >= MIN_POOL_SIZE:
        return pool[randi() % pool.size()]
    return GhostGenerator.generate(round, current_run_id * 1000 + round)

func save_snapshot(snapshot: GhostSnapshot) -> void:
    if snapshot.board.is_empty():
        return
    var path := "user://ghosts/round_%d/run_%d.tres" % [snapshot.round, snapshot.run_id]
    ResourceSaver.save(snapshot, path)

func _load_pool(round: int, exclude_run_id: int) -> Array[GhostSnapshot]:
    # Lädt alle .tres aus user://ghosts/round_{n}/, filtert exclude_run_id
```

**`ghost_generator.gd`** (Schicht 1, RefCounted):
```gdscript
static func generate(round: int, seed: int) -> GhostSnapshot:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed
    # Budget berechnen, Units ziehen, Board aufbauen
```

**`GhostSnapshot`** als Resource (`scripts/data/ghost_snapshot.gd`, Schicht 1):
- `run_id`, `round`, `player_level`, `gold_remaining`, `board: Array[GhostUnit]`

**`GhostUnit`** als Resource (`scripts/data/ghost_unit.gd`, Schicht 1):
- `unit_id`, `instance_id`, `unit_level`, `col`, `row`
- Bei PvE-Boards (Monster) ist `instance_id = 0` (Monster haben keine eigene XP-Spur)

**Tests:** `scripts/tests/test_ghost_generator.gd`
- Gleicher Seed → gleiches Board
- Budget passt zur Runde
- Leere Boards werden nicht gespeichert
