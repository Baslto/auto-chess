class_name SavedRunState
extends Resource

# Vollständiger Mid-Run-Snapshot zum Wiederaufnehmen. Wird beim PRE_ROUND-
# Phasenstart gespeichert und beim Continue-Klick im Hauptmenü geladen.
#
# Single-save pro Spieler (PB-Collection saved_runs hat unique-Constraint).
# Spezifikation siehe design/run_save.md.

const SCHEMA_VERSION: int = 1
const GAME_VERSION: String = "0.1.0"


# ── Manager-State ───────────────────────────────────────────────────────────

@export var run_id: int = 0
@export var current_round: int = 1
@export var current_phase: int = 0          # RoundPhase enum value
@export var wins: int = 0
@export var gold: int = 0
@export var player_level: int = 1
@export var player_xp: int = 0
@export var prestige: int = 0
@export var current_streak: int = 0
@export var next_instance_id: int = 0


# ── Per-Unit-State ──────────────────────────────────────────────────────────

# Array von {iid: int, unit_id: String, xp: int, level: int}.
@export var units: Array = []

# Dictionary{iid_as_string: Dictionary{stat: int}}.
# JSON-Keys sind immer Strings, deshalb speichern wir iid als String —
# Resume konvertiert beim Restore wieder zu int.
@export var modifiers: Dictionary = {}


# ── Placement-State ─────────────────────────────────────────────────────────

# Bench: Array von {iid: int, slot_index: int}.
@export var bench: Array = []

# Grid: Array von {iid: int, col: int, row: int}.
@export var board: Array = []


# ── Shop-State ──────────────────────────────────────────────────────────────

# Array von unit_id (5 Slots). Leerer Slot = "".
@export var shop_slots: Array = []
# Ob der First-Shop-Modus noch aktiv ist (vor Round 1 Buy).
@export var shop_first_active: bool = false


# ── Server-Metadaten (read-only, nicht in to_dict) ──────────────────────────

@export var pb_id: String = ""


func to_dict() -> Dictionary:
	return {
		"schema_version":    SCHEMA_VERSION,
		"game_version":      GAME_VERSION,
		"run_id":             run_id,
		"current_round":      current_round,
		"current_phase":      current_phase,
		"wins":               wins,
		"gold":               gold,
		"player_level":       player_level,
		"player_xp":          player_xp,
		"prestige":           prestige,
		"current_streak":     current_streak,
		"next_instance_id":   next_instance_id,
		"units":              units.duplicate(true),
		"modifiers":          modifiers.duplicate(true),
		"bench":              bench.duplicate(true),
		"board":              board.duplicate(true),
		"shop_slots":         shop_slots.duplicate(),
		"shop_first_active":  shop_first_active,
	}


static func from_dict(d: Dictionary) -> SavedRunState:
	var s := SavedRunState.new()
	s.run_id = int(d.get("run_id", 0))
	s.current_round = int(d.get("current_round", 1))
	s.current_phase = int(d.get("current_phase", 0))
	s.wins = int(d.get("wins", 0))
	s.gold = int(d.get("gold", 0))
	s.player_level = int(d.get("player_level", 1))
	s.player_xp = int(d.get("player_xp", 0))
	s.prestige = int(d.get("prestige", 0))
	s.current_streak = int(d.get("current_streak", 0))
	s.next_instance_id = int(d.get("next_instance_id", 0))

	var u = d.get("units", [])
	if u is Array:
		# duplicate(true) — JSON-parsed entries sind owned by caller, wir kopieren
		# damit unsere Resource unabhängig vom Input bleibt.
		s.units = (u as Array).duplicate(true)

	var m = d.get("modifiers", {})
	if m is Dictionary:
		s.modifiers = (m as Dictionary).duplicate(true)

	var b = d.get("bench", [])
	if b is Array:
		s.bench = (b as Array).duplicate(true)

	var bo = d.get("board", [])
	if bo is Array:
		s.board = (bo as Array).duplicate(true)

	var ss = d.get("shop_slots", [])
	if ss is Array:
		s.shop_slots = (ss as Array).duplicate()

	s.shop_first_active = bool(d.get("shop_first_active", false))

	# Server-Metadaten — leer bei Client-erzeugten States.
	s.pb_id = String(d.get("id", ""))
	return s


static func is_compatible(d: Dictionary) -> bool:
	if not d.has("schema_version") or not d.has("game_version"):
		return false
	if int(d["schema_version"]) != SCHEMA_VERSION:
		return false
	if String(d["game_version"]) != GAME_VERSION:
		return false
	return true
