# Profile Page

**Abhängigkeiten:** [run_history.md](run_history.md) · [multiplayer.md](multiplayer.md)
**Referenziert von:** —

---

## Was es ist

Eine eigene Scene, erreichbar vom Hauptmenü via Button „Profil". Zeigt:

- **Header:** Avatar (Initial + farbiger Kreis), Display-Name, Aggregat-Stats (Games / Wins / Defeats)
- **Match-History:** Liste der letzten Runs in einem ScrollContainer, jede Karte mit Result-Farbcode, Final-Board als kleine UnitCards, Stats und Datum

Lehnt sich visuell an League-of-Legends-Match-History an: vertikal scrollende Liste, farbiger Result-Strip links, Units in einer Reihe wie Items.

---

## Datenquelle

PocketBase-Collection `runs` (Aufbau siehe [run_history.md](run_history.md)).

**Eine API-Anfrage** beim Öffnen der Page:
```
GET /api/collections/runs/records
?filter=player_id="<own_record_id>"
&sort=-created
&perPage=500
```

`perPage=500` ist das PB-Maximum. Client zieht alle Records (bis 500), aggregiert clientseitig:

- `games = items.size()`
- `wins = items.count(r → r.result == "victory")`
- `defeats = items.count(r → r.result == "defeat")`

Display-Liste zeigt die ersten 20 (sortiert -created), Rest scrollbar darunter via Lazy-Render im ScrollContainer.

**Limitierung:** Spieler mit >500 Runs sehen leicht untergewichtete Stats. Für v1 akzeptiert — bei Bedarf später dedizierter Count-Endpoint (z.B. PB-View-Collection mit GROUP BY).

---

## Avatar

Deterministischer Hash aus `display_name` → eine von 8 vordefinierten Farben. Erster Buchstabe (Uppercase) als Label zentral auf einem Circle (TextureRect mit Radial-Mask oder StyleBox mit `corner_radius = halbe Höhe`).

```gdscript
const _AVATAR_COLORS: Array[Color] = [
    Color("#e74c3c"), Color("#3498db"), Color("#2ecc71"), Color("#f39c12"),
    Color("#9b59b6"), Color("#1abc9c"), Color("#e67e22"), Color("#34495e"),
]
static func color_for_name(name: String) -> Color:
    var h: int = name.hash() & 0x7fffffff
    return _AVATAR_COLORS[h % _AVATAR_COLORS.size()]
```

Größe: 96×96 px im Header, 48×48 falls je in Karten gebraucht (jetzt nicht — Karten haben nur eigene Avatare für gegnerische Profile, die kommen aber erst später).

---

## Architektur

```
┌─────────────────────────┐
│ Schicht 1               │
│ RunRecord                │
│ PbRequestBuilder.fetch_runs │
└──────▲──────────────────┘
       │
┌──────┴──────────────────┐
│ Schicht 2               │
│ NetworkClient            │
│  + fetch_runs()          │
│  + signal runs_fetched   │
└──────▲──────────────────┘
       │
┌──────┴──────────────────┐
│ Schicht 3               │
│ ProfilePage              │
│  - fetcht beim _ready    │
│  - baut MatchHistoryCard │
│    je Record             │
└─────────────────────────┘
```

Strikte Schichten-Trennung wie überall — Profil-UI darf keine HTTP-Calls direkt machen.

---

## Scene-Hierarchie

### scenes/profile_page_v2.tscn

```
ProfilePageV2 (Control, fullscreen)
├── Background (TextureRect — wiederverwendet main-menu-bg)
├── Dim (ColorRect, alpha=0.4)
├── BackButton (Button, oben links, "← Zurück")
├── ContentArea (MarginContainer, center, max-width ≈ 1100)
│   └── VBox
│       ├── Header (HBoxContainer)
│       │   ├── AvatarWidget
│       │   ├── HeaderText (VBox)
│       │   │   ├── DisplayName (Label, h1)
│       │   │   └── StatsRow (HBox: Games / Wins / Defeats)
│       │   └── (Spacer)
│       ├── HSeparator
│       └── MatchScroll (ScrollContainer)
│           └── MatchList (VBoxContainer)
│               ├── (MatchHistoryCardV2-Instanzen)
│               └── ...
```

### scenes/match_history_card_v2.tscn

```
MatchHistoryCardV2 (PanelContainer, custom_minimum_size = (0, 90))
└── HBox
    ├── ResultStrip (ColorRect, 6px width, voller Höhe)
    ├── LeftBlock (VBox, fixed width ≈ 100)
    │   ├── ResultLabel (Label, "VICTORY" / "DEFEAT", farbcodiert)
    │   └── RoundLabel (Label, "Runde 30")
    ├── BoardRow (HBoxContainer, Center-aligned)
    │   └── (bis zu 7 SmallUnitCardV2-Instanzen, scale 0.7)
    ├── StatsBlock (VBox, fixed width ≈ 120)
    │   ├── KdaLabel ("Wins / Round / Prestige")
    │   └── EconLabel ("Lvl 7 · 23 Gold")
    └── DateBlock (VBox, right-aligned, fixed width ≈ 100)
        ├── ModeLabel ("Arena")
        └── DateLabel (formatiertes Datum)
```

**Farbcodierung:**
- Victory: blau `#3498db` (ResultStrip + ResultLabel)
- Defeat: rot `#e74c3c`

**SmallUnitCardV2-Scaling:**
- Original 100×100, im History-Context auf `scale = Vector2(0.7, 0.7)` → effektiv 70×70
- Drag/Hover-Tooltips bleiben aktiviert (User darf wissen welcher Unit das war)
- HP/MP/CD-Bars nicht relevant in History — entweder hide() oder gar nicht initialisieren

---

## Schicht-1-Änderungen

### PbRequestBuilder.fetch_runs

```gdscript
static func fetch_runs(base_url: String, auth_token: String,
        player_record_id: String, per_page: int = 500) -> Dictionary:
    var filter_expr: String = 'player_id="%s"' % player_record_id
    var query: String = "filter=" + filter_expr.uri_encode() \
            + "&sort=" + "-created".uri_encode() \
            + "&perPage=" + str(per_page)
    return {
        "url":     base_url + "/api/collections/runs/records?" + query,
        "body":    "",
        "headers": _auth_headers(auth_token),
    }
```

---

## Schicht-2-Änderungen — NetworkClient

```gdscript
signal runs_fetched(records: Array, error_msg: String)

enum {
    ...,
    OP_FETCH_RUNS,
}

func fetch_runs() -> void
```

Pattern wie `fetch_opponent` — fresh HTTPRequest, JSON parsen, items.map(RunRecord.from_dict).

**Filter:** Server-Rule erlaubt allen Authed Read-Access (für späteres Leaderboard). Client filtert via `player_id`-Filter aufs eigene Profil. Andere Spieler-Profile wären trivial nachzurüsten (anderer player_id im Filter).

---

## Trigger / Routing

`main_menu_v2.gd` bekommt einen neuen `ProfileButton` (zwischen Continue und Settings im Stack). Klick → `get_tree().change_scene_to_file("res://scenes/profile_page_v2.tscn")`.

`profile_page_v2.gd` `_ready()`:
1. Bei nicht-authentifiziert: `_open_back_to_main_menu()` (sollte nicht passieren — MainMenu erzwingt Login).
2. Avatar + Display-Name aus `PlayerIdentity` setzen.
3. `NetworkClient.fetch_runs()` triggern; UI zeigt Spinner.
4. Auf `runs_fetched`-Signal warten, dann Stats + Liste rendern.
5. Fehler → einfache Toast/Label „Konnte History nicht laden". Stats bleiben „—".

Back-Button → `change_scene_to_file(main_menu_v2.tscn)`.

---

## Empty-State

Wenn `runs_fetched` `[]` zurückgibt:
- Stats: `0 / 0 / 0`
- MatchList: zentrale Placeholder-Label „Noch keine Runs gespielt. Spiel deinen ersten Run!"

---

## Nicht in Scope (M39)

- Profile anderer Spieler ansehen (z.B. via Click auf Gegner im PvP-Result)
- Detail-View pro Match (Klick auf Karte → Combat-Replay öffnen)
- Filter/Sortierung der History (z.B. „nur Victories", „nach Prestige sortieren")
- Custom-Avatar-Upload
- Achievements / Badges
- Leaderboard (Top-Players global) — wird eigener Mini-Meilenstein wenn fetch_runs erstmal stabil läuft

---

## Implementierungs-Phasen

### Phase 1 — Schicht 1/2

1. `PbRequestBuilder.fetch_runs()` + Tests
2. `NetworkClient.fetch_runs()` + Signal

### Phase 2 — UI-Bausteine

3. `AvatarWidget` (Schicht 3, kleine Control-Klasse + Scene)
4. `MatchHistoryCardV2` (Scene + Script, `setup(record: RunRecord)`)

### Phase 3 — Profil-Page

5. `ProfilePageV2` (Scene + Script)
6. Main Menu erweitern um ProfileButton + Routing

### Phase 4 — Verifikation

7. Tests grün
8. Manueller Smoke-Test: Game starten, mehrere Runs spielen, Profil öffnen, prüfen ob alles da ist

---

## Implementierungsanweisungen

**Schicht 1:**
- `scripts/network/pb_request_builder.gd` — `fetch_runs` ergänzen

**Schicht 2:**
- `autoloads/network_client.gd` — `OP_FETCH_RUNS`, `signal runs_fetched`, Handler

**Schicht 3 (neu):**
- `scripts/ui/avatar_widget.gd`
- `scripts/ui/match_history_card_v2.gd`
- `scripts/ui/profile_page_v2.gd`
- `scenes/avatar_widget.tscn` (via Godot MCP)
- `scenes/match_history_card_v2.tscn` (via Godot MCP)
- `scenes/profile_page_v2.tscn` (via Godot MCP)

**Schicht 3 (Erweiterung):**
- `scripts/ui/main_menu_v2.gd` + `scenes/main_menu_v2.tscn` — ProfileButton

**Tests:**
- `scripts/tests/test_pb_request_builder.gd` — fetch_runs Builder-Tests
