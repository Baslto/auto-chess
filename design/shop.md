# Shop & Gold

**Abhängigkeiten:** [units.md](units.md) · [economy.md](economy.md) · [events.md](events.md)
**Referenziert von:** [run_loop.md](run_loop.md) · [events.md](events.md)

---

## Was es ist

Der Shop ist **nicht länger** das fixe Pre-Round-Modal. Er wird über **Shop-Events** geöffnet (→ [events.md](events.md)) und existiert in mehreren **Varianten**: Standard, Keyword-gefiltert, Theme-gefiltert oder mit Rarity-Boost. Pro Pre-Runde kann es **0, 1 oder 2 Shops** geben — je nachdem welche Events der Spieler wählt.

Wird ein Shop-Event gewählt, öffnet sich das Shop-Modal **einmal** für dieses Event. Es ist **togglebar** (Tab) solange aktiv, schließt sich aber nach Bestätigung oder beim Übergang zum nächsten Event-Slot. Während Kämpfen (PVE_ROUND, PVP_ROUND) ist kein Shop erreichbar.

---

## Shop-Varianten

| Variante | EventData-Vorlage | Filter | Spezial |
|---|---|---|---|
| **Standard** | `shop_standard` | keiner | Default. Rolls gemäß `SHOP_ODDS[level]`. |
| **Keyword-Shop** | `shop_keyword` | Ein Keyword (z.B. DAMAGE, SHIELD) | Alle 6 Slots nur Units mit diesem Keyword. Welches Keyword wird beim Event-Roll bestimmt und im Card-Titel angezeigt. |
| **Theme-Shop** | `shop_theme` | Ein Theme-Tag (z.B. "yokai") | Analog Keyword, nur Units mit diesem Theme-Tag. Theme-agnostisch — beliebige Tags. |
| **Ultra-Focus** | `shop_ultra_focus` | Rarity-Boost | Standard-Pool aber `+payload.boost` (z.B. +40%) Wahrscheinlichkeit auf Ultra. Rest skaliert proportional runter. |
| **Legendary-Focus** | `shop_legendary_focus` | Rarity-Boost | Analog mit Legendary. |

### Fallback bei leerem Filter-Pool

Wenn nach Filter < 6 Slots befüllbar sind (z.B. Theme hat nur 4 Units mit Rarity ≤ Common bei Level 1): die übrigen Slots fallen auf **Standard-Pool** zurück. Die UI markiert diese Fallback-Slots dezent (z.B. graue statt farbige Border).

**Theme-Filter mit Cross-Theme:** Wenn eine Unit Cross-Tags hat (z.B. `themes: ["yokai", "memes"]`), zählt sie für *beide* Theme-Shops. Damit bleibt die Effekt-Cardinalität konsistent egal wie viele Themes existieren.

---

## Shop-Struktur (alle Varianten)

- **6 Slots** — gezogen aus dem jeweiligen Filter-Pool, gewichtet nach `SHOP_ODDS[player_level]`
- **2 paid Rerolls pro Shop** — kostet jeweils **2 Gold**, dritter Reroll nicht möglich (Button disabled)
- **Kein Freeze** — beim Öffnen wird immer neu gezogen; das Schließen + erneutes Öffnen *desselben* Shops (Tab-Toggle) zählt nicht als Reroll
- **Kauf:** Unit-Kosten = Rarity-Kosten (1–5 Gold, → [units.md](units.md))
- **Roster eindeutig:** Spieler kann jede Unit nur einmal gleichzeitig besitzen (Duplikate → XP-Boost siehe unten)

### Reroll-Cap im Detail

| Reroll-Nr. | Verhalten |
|---|---|
| 0 (initial) | Slots werden beim Shop-Open gerollt — kein Kostenpunkt |
| 1 (Spieler-Reroll) | 2 Gold → alle 6 Slots neu |
| 2 (Spieler-Reroll) | 2 Gold → alle 6 Slots neu |
| 3+ | Button disabled, Tooltip *"Maximal 2 Rerolls pro Shop"* |

Warum Cap: aktuell rerollt der Spieler ungebremst was den Shop-Spannungsbogen flach macht. 2 Rerolls = 4 Gold + Initial-Roll = ein klares Budget.

---

## Duplikat-Käufe

Wenn eine im Shop erscheinende Unit bereits im Roster des Spielers ist (Bench oder Board), läuft der Kauf anders ab:

- **Gold wird trotzdem abgezogen** (volle Rarity-Kosten)
- **Statt einer neuen Roster-Unit:** die existierende Instanz erhält **+10 XP** (`UnitXpManager.XP_PER_DUPLICATE_BUY`, entspricht einer Runde Einsatz auf dem Board, → [unit_levels.md](unit_levels.md))
- Der Slot zeigt visuell, dass es ein Duplikat-Kauf ist: Button-Text `X Gold · +10 XP`
- Die Card im Slot rendert das aktuelle Unit-Level der besessenen Instanz

**Verkaufte Units** werden aus dem Roster entfernt — beim nächsten Erscheinen im Shop sind sie wieder „neu" und starten beim Kauf bei Level 1.

**Reroll-Verhalten:** keine Bevorzugung — Duplikate werden mit derselben Wahrscheinlichkeit gerollt wie Neukäufe.

---

## Gold & XP

Gold-Income, Zinsen, Streak-Boni und Spieler-XP sind in [economy.md](economy.md) definiert.

Der separate **XP-Kauf-Button** (4 Gold → +4 XP) bleibt im Shop-Modal sichtbar — er ist eine wiederkehrende Option in *jedem* geöffneten Shop und nicht an die Event-Variante gebunden. Wenn der Spieler keinen Shop-Event wählt, hat er auch keinen XP-Kauf in dieser Pre-Runde (Trade-off).

---

## Shop-Wahrscheinlichkeiten pro Level

Die Base-Odds bleiben unverändert:

| Level | Common | Uncommon | Rare | Ultra | Legendary |
|---|---|---|---|---|---|
| 1 | 100% | 0% | 0% | 0% | 0% |
| 2 | 80% | 20% | 0% | 0% | 0% |
| 3 | 65% | 30% | 5% | 0% | 0% |
| 4 | 50% | 35% | 15% | 0% | 0% |
| 5 | 40% | 35% | 22% | 3% | 0% |
| 6 | 20% | 30% | 39% | 8% | 3% |
| 7 | 10% | 20% | 50% | 14% | 6% |
| 8 | 5% | 10% | 25% | 35% | 25% |

*Alle Prozentwerte sind Tuning-Konstanten.*

### Modifikation durch Shop-Variante

- **Standard / Keyword / Theme:** unverändert.
- **Ultra-Focus:** `effective_ultra = SHOP_ODDS[level][ULTRA] + payload.boost`; alle anderen Rarities werden proportional auf `1 - effective_ultra` skaliert. Wenn `SHOP_ODDS[level][ULTRA] == 0` (Level 1–4): trotzdem ist die Variante per `min_level=5` gegated, also nicht erreichbar.
- **Legendary-Focus:** analog mit LEGENDARY.

---

## Verkauf von Units

Units können per Drag & Drop auf die **Sell-Zone** (unterhalb der Bench) verkauft werden.

- Verkaufspreis = `unit_data.cost` (volle Rarity-Kosten, 1:1 Rückerstattung)
- Nur sichtbar/aktiv in Pre-Round-Phasen (PRE_ROUND, PRE_ROUND_SPECIAL, EVENT_SELECTION, während eines geöffneten Shop-Events)
- Sell-Zone rotfärbt sich beim Drüberziehen einer Unit
- Nach dem Verkauf: Visual wird freigegeben, Unit-XP-Tracking entfernt, Gold gutgeschrieben

**Implementierung unverändert:**
- `scripts/board/sell_zone.gd` (Schicht 3, Drop-Target)
- `scenes/sell_zone.tscn`
- Verdrahtung in `main_screen.gd` via `_on_unit_sold` / `_on_phase_started`
- `UnitXpManager.unregister_unit(iid)` für Cleanup

---

## Nicht in Scope

- Zinsystem (Interest)
- Win/Loss-Streak Boni
- Shop-Freeze
- Spieler-getriggertes Re-Theme eines aktiven Shops

---

## Implementierungsanweisungen

**Schicht 2:** `autoloads/gold_manager.gd`, `autoloads/level_manager.gd` (beide unverändert; → [economy.md](economy.md))

**Schicht 3:**
- `scripts/shop/shop_controller.gd` — wird **Event-driven**:
  - Neue Public-API: `open_for_event(rolled: RolledEvent) -> void`
  - Liest `event_data.filter_mode` + `filter_pool` + `payload`
  - Internes `_apply_filter()` baut den effektiven Unit-Pool
  - Internes `_apply_rarity_boost()` modifiziert Odds bevor gerollt wird
  - Signal: `unit_purchased(unit: UnitData)` (unverändert)
  - Neu: Signal `shop_closed` (das `EventController` braucht das, um zum nächsten Event-Slot zu wechseln)
  - Reroll-Counter: `_rerolls_used: int`, Reset beim `open_for_event`
- `scripts/shop/shop_slot.gd` — unverändert; rendert Filter-Marker (kleiner Theme/Keyword-Tag oder „Fallback"-Indikator) falls vom Controller gesetzt

**Szene:**
- `scenes/shop_modal.tscn` — Header bekommt einen **Variant-Title-Bereich** (z.B. *"Keyword-Shop: DAMAGE"* oder *"Ultra-Focus +40%"*), unverändert sonst

**Tests** (`scripts/tests/test_shop.gd` ggf. erweitern):
- Standard-Shop rollt gemäß `SHOP_ODDS[level]`
- Keyword-Filter: 100% der Slots haben das Keyword (oder explizit als Fallback markiert)
- Theme-Filter analog
- Rarity-Boost: über viele Rolls liegt der Anteil der geboosteten Rarity bei `base + boost ± Toleranz`
- Reroll-Cap: nach 2 Rerolls return-early
- Duplikat-Kauf gibt +10 XP statt Unit (unverändert)

---

## Migrations-Hinweis (für die Implementierung)

Aktueller `ShopController.roll_shop()` zieht aus `LevelManager.SHOP_ODDS` blind. Neue Signatur: `roll_shop(filter: ShopFilter) -> Array[UnitData]`. Existierende Aufrufer (Tests, alte UI) werden auf den Event-Pfad migriert — der „alte" automatische Pre-Round-Shop verschwindet komplett.
