# Events / Bazaar-System

**Abhängigkeiten:** [run_loop.md](run_loop.md) · [shop.md](shop.md) · [pve.md](pve.md) · [economy.md](economy.md) · [units.md](units.md)
**Referenziert von:** [run_loop.md](run_loop.md) · [shop.md](shop.md) · [pve.md](pve.md)

---

## Was es ist

Das **Event-System** ersetzt den fixen Pre-Round-Shop durch eine **Bazaar-Style Auswahl**. In jeder Pre-Runde zieht der Spieler **zwei Events nacheinander**, jeweils aus **2–3 zufällig gerollten Optionen**. Jedes Event ist eine eigenständige Aktion (Spezial-Shop, Gold-Gewinn, Extra-PvE-Kampf, …). Der Spieler kann jede Pre-Runde anders ablaufen — kein Run gleicht dem anderen.

Das System ist **theme-agnostisch**: weder die Anzahl der Themes noch ihre konkrete Mechanik sind im Event-Code hardcoded. Theme-Filter sind reine String-Tags, die Roll-Logik fragt nur den Roster nach „gibt es Units mit diesem Tag?".

---

## Kern-Konzept

Pro Pre-Runde trifft der Spieler **zweimal** eine Event-Auswahl. **Jede Auswahl löst das Event sofort aus.** Erst danach erscheint der nächste Auswahl-Bildschirm.

```
Pre-Runde
├── Auswahl 1 — 2–3 gerollte Events angezeigt
│     └── Spieler klickt eine Option   ──► Event läuft sofort
│           (Shop öffnet / Gold gutgeschrieben / Extra-PvE startet …)
│
├── Auswahl 2 — neue 2–3 gerollte Events angezeigt
│     └── Spieler klickt eine Option   ──► Event läuft sofort
│
└── Combat-Phase der Runde startet
```

- Ein gewähltes **Shop-Event** öffnet *dieses* Shop-Modal direkt beim Klick. Wenn der Spieler den Shop schließt → Auswahl 2 erscheint. Wählt er in Auswahl 2 erneut einen Shop → öffnet sich ein neuer Shop (anderer Variant).
- **Non-Shop-Events** (Gold, XP, Extra-PvE) führen sich direkt beim Klick aus und schließen sich danach automatisch.
- **Wenn keiner der beiden Picks ein Shop ist:** keine Shop-Phase diese Pre-Runde. Bewusster Trade-off — der Spieler bekommt z.B. Gold + Extra-PvE-Reward, aber keine neuen Units. Tab-Toggle bleibt deaktiviert.
- Erst nachdem das zweite Event abgearbeitet ist (Shop geschlossen / Sofort-Effekt verbucht / Extra-PvE beendet), beginnt die Combat-Phase.

---

## Event-Architektur

### Drei Bausteine

| Baustein | Schicht | Aufgabe |
|---|---|---|
| `EventData` (`.tres`) | 1 — Resource | **Template** eines Events. Definiert Typ, Tuning, Filter, Gate. |
| `RolledEvent` (RefCounted) | 1 | **Laufzeit-Instanz** eines Events: enthält die *resolved* Parameter (z.B. konkret gewählter Theme-Tag). Wird beim Rollen erzeugt. |
| `EventHandler` (RefCounted) | 1 | Dispatcht anhand `event_type` an die typspezifische Logik (Shop öffnen, Gold gutschreiben, …). |

**Warum diese Trennung?**
- `EventData.tres` ist statisches Tuning im Inspector — pro Event-Variante eine Datei (z.B. `event_shop_keyword.tres`, `event_gold_small.tres`).
- `RolledEvent` hält den Roll-State (welcher Theme/Keyword wurde gerollt, welcher Reward-Pool wurde gezogen) und ist **serialisierbar** für Run-Save (M40).
- `EventHandler` ist reine Logik ohne Daten — kein Zustand, dispatched per `event_type`-Enum.

### EventData (Resource)

```gdscript
class_name EventData
extends Resource

@export var event_id:    String              # "shop_keyword", "gold_small", "extra_pve_common"
@export var event_type:  EventType           # SHOP | GOLD | EXTRA_PVE | ...
@export var display_name: String
@export var description:  String
@export var icon:         Texture2D

# Gating
@export var weight:       int     = 100      # Roll-Gewicht
@export var min_level:    int     = 1        # Spieler-Level Minimum
@export var max_per_run:  int     = -1       # -1 = unbegrenzt; sonst Cap pro Run

# Filter-Konfiguration (typspezifisch interpretiert)
@export var filter_mode:  FilterMode = NONE  # NONE | THEME | KEYWORD | RARITY
@export var filter_pool:  PackedStringArray  # leer = alle; sonst Subset (z.B. ["yokai","nordic"] → roll randomly)
@export var rarity_focus: int = -1           # -1 = normale Odds; sonst gezielter Boost auf diese Rarity

# Type-spezifisches Payload-Dict (Tuning ohne neue Felder)
@export var payload: Dictionary = {}
```

**Beispiele:**

| event_id | type | filter_mode | filter_pool | payload |
|---|---|---|---|---|
| `shop_standard` | SHOP | NONE | `[]` | — |
| `shop_keyword` | SHOP | KEYWORD | `[]` (= alle) | — |
| `shop_theme` | SHOP | THEME | `[]` (= alle Themes mit ≥3 Units) | — |
| `shop_ultra_focus` | SHOP | RARITY | — | `{rarity_focus: ULTRA, boost: 0.4}` |
| `shop_legendary_focus` | SHOP | RARITY | — | `{rarity_focus: LEGENDARY, boost: 0.4}` |
| `gold_small` | GOLD | — | — | `{gold: 5}` |
| `gold_large` | GOLD | — | — | `{gold: 10}` |
| `gold_interest_doubler` | GOLD | — | — | `{interest_mult: 2.0, this_round: true}` |
| `extra_pve_common` | EXTRA_PVE | — | — | `{difficulty: 1, board_pool: "extra/round_N/diff_1"}` |
| `extra_pve_uncommon` | EXTRA_PVE | — | — | `{difficulty: 2, ...}` |
| `xp_boost` | XP | — | — | `{xp: 4}` |

### RolledEvent (RefCounted)

```gdscript
class_name RolledEvent
extends RefCounted

var event_id:       String              # Verweis zurück auf EventData
var resolved_tag:   String = ""         # Bei filter_mode=THEME/KEYWORD: der konkret gewürfelte Tag
var seed:           int                 # Eigener RNG-Seed für Sub-Rolls (Shop-Slots)
var consumed:       bool = false        # true nach Ausführung
```

`RolledEvent` referenziert das Template nur per ID — beim Reload eines Save-Games wird `EventData` per Resource-Loader rehydriert.

### EventHandler (RefCounted, Schicht 1)

```gdscript
class_name EventHandler
extends RefCounted

static func execute(rolled: RolledEvent, ctx: EventContext) -> void:
    var data := EventRegistry.get_data(rolled.event_id)
    match data.event_type:
        EventType.SHOP:        _open_shop(data, rolled, ctx)
        EventType.GOLD:        _grant_gold(data, ctx)
        EventType.XP:          _grant_xp(data, ctx)
        EventType.EXTRA_PVE:   _start_extra_pve(data, rolled, ctx)
        # ... neue Typen hier andocken
```

`EventContext` ist ein leichtes Dict-Wrapper-Objekt mit Referenzen auf benötigte Autoloads (`gold_manager`, `level_manager`, `shop_controller`, `pve_controller`).

---

## Event-Typen

### SHOP (Spezial-Shop)

Öffnet ein Shop-Modal mit gefilterten Rolls. Details: [shop.md](shop.md).

**Filter-Modi:**

| filter_mode | Bedeutung |
|---|---|
| `NONE` | Standard-Shop (alle Units gemäß `SHOP_ODDS[level]`) |
| `KEYWORD` | Beim Roll des RolledEvent: ein Keyword aus dem aktuellen Roster-Keyword-Pool ziehen (gewichtet nach Verfügbarkeit). Alle 6 Shop-Slots ziehen nur Units mit diesem Keyword. |
| `THEME` | Analog mit Theme-Tags. Wenn `filter_pool` leer: aus allen Themes ziehen die ≥3 Units mit `min_level`-erreichbarer Rarity haben; sonst aus `filter_pool`. |
| `RARITY` | Boost-Verteilung: `payload.boost` (z.B. 0.4) addiert sich auf die `payload.rarity_focus` Wahrscheinlichkeit, der Rest skaliert proportional runter. |

**Wichtig:** `KEYWORD`/`THEME`-Filter haben einen **Roller-Fallback**: wenn nach Filter < 6 Units übrig wären, fallen die übrigen Slots auf den nächst-zulässigen Pool zurück (z.B. Theme → +Cross-Theme → Standard). Die UI markiert sichtbar welche Slots gefiltert wurden.

### GOLD

Einmalig Gold gutschreiben oder einen Income-Modifier aktivieren:

| Variante | Effekt |
|---|---|
| `gold_small` | +5 Gold sofort |
| `gold_large` | +10 Gold sofort (höheres `min_level`) |
| `gold_interest_doubler` | Diese Pre-Runde verdoppeln sich Zinsen (siehe [economy.md](economy.md)). One-shot pro Run. |

### XP

Spieler-XP-Boost als Alternative zum XP-Kauf (kein Gold-Cost).

### EXTRA_PVE (Sofort-PvE-Kampf)

Sofortiger Bonus-Kampf in der Pre-Runde:
1. Spieler wählt das Event → ein vorgefertigtes Bonus-Board wird geladen
2. Kampf läuft **sofort** mit aktueller Board-Aufstellung des Spielers
3. **Sieg:** Reward (Gold + XP) gemäß `payload`
4. **Niederlage:** kein Reward, **kein Prestige-Verlust**, Pre-Runde läuft normal weiter

Boards für Extra-PvE liegen unter `res://data/pve/extra/round_{n}/diff_{d}/board_{i}.tres`. Schwierigkeit der Bonus-Boards ist **bewusst niedriger** als der reguläre PvE-Encounter derselben Difficulty — Bonus, kein Endgame-Test.

### Weitere Event-Typen (Erweiterungspunkte, noch nicht in Scope)

| Typ | Idee |
|---|---|
| `UNIT_GIFT` | Eine zufällige Unit gratis ins Roster |
| `REROLL_BANK` | +N kostenlose Rerolls für die nächste Shop-Phase |
| `LEVEL_BOOST` | Sofort +1 Spieler-Level (teurer Trade) |
| `PRESTIGE_GIFT` | +1 Prestige zurück |
| `SELL_BONUS` | Verkäufe in dieser Pre-Runde geben +50% Gold |

Neue Typen erweitern nur den `EventType`-Enum + einen Branch im `EventHandler`. Keine architektur-relevante Änderung nötig.

---

## Roll-Logik

### Pro Pre-Runde

1. `EventRegistry` lädt alle `EventData.tres` aus `res://data/events/`.
2. Filtere alle Events mit `min_level > player_level` raus.
3. Filtere alle Events mit `max_per_run`-Cap-Erreicht raus.
4. **Auswahl 1 rollen:** 2–3 Events aus dem Pool, gewichtet nach `weight`. Keine Duplikate. `RolledEvent` pro Option (Sub-Roll für `THEME`/`KEYWORD`-Tag falls relevant).
5. **UI zeigt Auswahl 1.** Spieler klickt eine Option → `EventHandler.execute(rolled)` **läuft sofort**. Bei Shop-Event blockiert die Sequenz bis der Spieler den Shop schließt; bei Sofort-Effekt (GOLD/XP) ist es synchron; bei Extra-PvE läuft der Sub-Kampf, danach geht es weiter.
6. **Auswahl 2 rollen:** neuer Pool-Roll. Slot-2-Pool exkludiert den `event_id` der Auswahl-1 (gleicher Effekt zweimal hintereinander wäre langweilig — Doppelung des *Typs* ist erlaubt, z.B. Theme-Shop + Keyword-Shop, aber nicht Theme-Shop + Theme-Shop).
7. **UI zeigt Auswahl 2.** Spieler klickt → Event läuft sofort.
8. Nach Auswahl-2-Abschluss: Run-Loop wechselt zur Combat-Phase.

### Slot-Count (2 oder 3 Optionen?)

Pro Slot werden **3 Optionen** gerollt — wenn nach dem Filter < 3 Events übrig sind, fällt der Pool auf 2 Optionen zurück (theme-agnostisch). Tuning: `EVENT_OPTIONS_MIN = 2`, `EVENT_OPTIONS_MAX = 3`.

### Level-Gating (Defaults — alle als `min_level` auf der EventData)

| Event | min_level |
|---|---|
| `shop_standard` | 1 |
| `gold_small` | 1 |
| `xp_boost` | 1 |
| `extra_pve_common` | 1 |
| `shop_keyword` | 2 |
| `shop_theme` | 3 |
| `extra_pve_uncommon` | 3 |
| `gold_large` | 4 |
| `shop_ultra_focus` | 5 |
| `extra_pve_rare` | 5 |
| `gold_interest_doubler` | 6 |
| `shop_legendary_focus` | 7 |
| `extra_pve_ultra` | 7 |
| `extra_pve_legendary` | 8 |

**Alle Werte sind Tuning-Konstanten in den `.tres`.** Theme-Anzahl egal — der Filter prüft pro Roll dynamisch ob für den gewählten Tag genug Units verfügbar sind.

---

## Theme-Agnostik

Das System weiß nichts über konkrete Themes:

- `EventData.filter_pool` ist `PackedStringArray` — beliebige String-Tags.
- Beim THEME-Filter-Sub-Roll fragt der Roller den `UnitRegistry` (oder einen Theme-Index): *„welche Theme-Tags haben ≥3 Units mit Rarity ≤ aktueller Shop-Pool?"* — diese Liste ist Input für die Sub-Roll-Gewichtung. Ergebnis: solange ein Theme exists, kann es theoretisch in `shop_theme` auftauchen. Sobald ein Theme entfernt wird, taucht es nicht mehr auf. Kein Code-Change nötig.
- Beim KEYWORD-Filter analog mit `UnitRegistry.keywords_with_pool_size(level, threshold)`.

Konsequenz: **Phase 5 (Theme-Roster) und das Event-System sind voneinander entkoppelt.** Wir können Themes parallel weiter ausbauen ohne dass `shop_theme` jemals umgeschrieben werden muss.

---

## Save-Snapshot

Pro Pre-Runde wird folgender Block ans Run-Save (M40) gehängt:

```
PreRoundEventState:
  round:           int
  slot_1_options:  Array[RolledEventSnap]   # Was wurde geboten?
  slot_1_choice:   int                       # Index, -1 = noch nicht gewählt
  slot_2_options:  Array[RolledEventSnap]
  slot_2_choice:   int
  active_shop:     ShopSnap (optional)       # Falls gerade in Shop-Phase

RolledEventSnap:
  event_id:        String
  resolved_tag:    String
  seed:            int
  consumed:        bool
```

Beim Reload: `EventRegistry.get_data(event_id)` rehydriert die Template-Resource, `RolledEvent` wird mit den gespeicherten Feldern rekonstruiert. Wenn `consumed` ist nichts zu tun. Wenn der Spieler mitten in einem aktiven Shop war: `ShopSnap` speichert die 6 Slot-Units + `rerolls_used`.

---

## UI-Skizze

```
┌────────────────────────────────────────────────────┐
│  Pre-Runde 5  ·  Event-Slot 1 / 2                  │
├────────────────────────────────────────────────────┤
│                                                    │
│   ┌──────────┐   ┌──────────┐   ┌──────────┐       │
│   │ Theme    │   │ Gold     │   │ Ultra-   │       │
│   │ Shop:    │   │ + 5      │   │ Shop     │       │
│   │ Yokai    │   │          │   │ +40%     │       │
│   │          │   │          │   │ Ultra    │       │
│   │ [Wählen] │   │ [Wählen] │   │ [Wählen] │       │
│   └──────────┘   └──────────┘   └──────────┘       │
│                                                    │
└────────────────────────────────────────────────────┘
```

Nach Wahl → Slot-2-Roll wird angezeigt. Erst nach Slot-2-Wahl → Combat-Phase.

---

## Spezialfälle

### Pre-Runde 1 (Sonderphase)

Pre-Runde 1 bleibt eine vereinfachte Sonderphase: **nur 1 Event-Slot** mit garantiert `shop_standard` (First-Shop-Odds wie bisher). Kein freier Roll, kein Choice — der Run startet immer mit demselben Setup-Schritt damit Tutorials/erste Eindrücke konsistent sind.

### Wenn `EventRegistry` zu wenig Events liefert

Sollte der Filter alle Optionen wegfiltern (z.B. sehr früher Level, alle Caps erreicht): Fallback ist `shop_standard` als einzige Option (kein Choice). Niemals leere Slots.

### Reroll-Cap für Shop-Events

Innerhalb eines geöffneten Shop-Events: max. **2 paid Rerolls** à 2 Gold (siehe [shop.md](shop.md)). Nach 2 Rerolls ist der Reroll-Button disabled — der Spieler muss kaufen oder Shop verlassen.

---

## Nicht in Scope

- Negative Events (Curses, Reward-Reduktionen)
- Multi-Round-Events (Effekte die über mehrere Runden hinweg laufen außer `interest_doubler` als one-shot)
- Spieler-getriggerte Events außerhalb der Pre-Round
- Event-Synergien (z.B. zwei Shop-Events ergeben einen Super-Shop)

---

## Implementierungsanweisungen

**Schicht 1:**
- `scripts/data/event_data.gd` — Resource-Definition + Enums (`EventType`, `FilterMode`)
- `scripts/data/rolled_event.gd` — RefCounted, Laufzeit-Instanz
- `scripts/battle/event_handler.gd` — RefCounted, Dispatch
- `scripts/battle/event_roller.gd` — RefCounted, deterministisches Sub-Rolling

**Schicht 2:**
- `autoloads/event_registry.gd` — lädt alle `data/events/*.tres`, indexiert nach `event_id`, beantwortet `get_eligible(player_level: int) -> Array[EventData]`

**Schicht 3:**
- `scripts/run/event_controller.gd` — orchestriert Slot 1 → Slot 2 → Combat-Phase, hört auf `GameManager.phase_started(EVENT_SELECTION)`
- `scripts/ui/event_slot_card.gd` — pro Option eine Card mit Title/Icon/Description/Wählen-Button

**Szenen:**
- `scenes/event_selection.tscn` — Modal mit 2–3 Cards nebeneinander
- `scenes/event_slot_card.tscn`

**Daten:**
- `res://data/events/*.tres` — alle Event-Varianten

**Tests** (Schicht 1, headless):
- `scripts/tests/test_event_roller.gd`
  - Gleicher Seed → gleicher Roll
  - Level-Gating: niedrige Level sehen keine High-Tier-Events
  - Theme-Filter zieht nur Tags mit Units im Roster
  - Keyword-Filter analog
  - Fallback bei leerem gefilterten Pool
  - `max_per_run` wird respektiert
- `scripts/tests/test_event_handler.gd`
  - GOLD-Event addiert korrekt
  - SHOP-Event öffnet keinen UI-Controller im Test (Mock-Context), aber setzt erwartete Slot-Configuration
- `scripts/tests/test_event_registry.gd`
  - Alle `data/events/*.tres` laden valide
  - Keine doppelten `event_id`

---

## Implementierungs-Reihenfolge (innerhalb der Phase)

1. `EventType`/`FilterMode`-Enums + `EventData`-Resource + Loader-Test
2. `EventRegistry` Autoload + Test
3. `EventRoller` (Schicht 1) + Test (Deterministik, Gating, Fallback)
4. `EventHandler.execute` für `GOLD`/`XP` zuerst (einfachste Typen) + Test
5. Shop-Refactor: `ShopController` nimmt eine `RolledEvent` als Input statt nur `level` (→ shop.md)
6. `EventHandler` für `SHOP`-Typ
7. `EventHandler` für `EXTRA_PVE` (braucht Bonus-Board-Daten)
8. Run-Loop-Integration: `EVENT_SELECTION`-Phase (→ run_loop.md)
9. UI: `event_selection.tscn` + `event_slot_card.tscn`
10. End-to-End: durch einen Run klicken, alle Event-Typen treffen
