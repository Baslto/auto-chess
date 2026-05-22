# Run: godot --headless --script res://scripts/tests/test_saved_run_state_serialization.gd
extends SceneTree

const SavedRunState := preload("res://scripts/data/saved_run_state.gd")


func _init() -> void:
	print("\n=== M40 SavedRunState Serialization Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Version constants
		["SCHEMA_VERSION constant present and positive", _test_schema_version_const],
		["GAME_VERSION constant present and non-empty",  _test_game_version_const],

		# Shape
		["to_dict has all top-level keys",               _test_to_dict_shape],
		["to_dict embeds schema + game versions",        _test_to_dict_versions],

		# Scalar fields
		["to_dict preserves manager scalars",            _test_scalars_preserved],

		# Collections
		["to_dict serializes units as Array of dicts",   _test_units_array],
		["to_dict serializes bench/board",               _test_placements_array],
		["to_dict serializes shop_slots",                _test_shop_slots],
		["to_dict serializes modifiers dict",            _test_modifiers_dict],

		# from_dict
		["from_dict reconstructs full state",            _test_from_dict_full],
		["from_dict tolerates missing keys",             _test_from_dict_missing],

		# Round-trip
		["roundtrip full state",                         _test_roundtrip_full],
		["roundtrip empty state (defaults)",             _test_roundtrip_empty],
		["JSON.stringify → parse → from_dict",           _test_json_roundtrip],

		# is_compatible
		["is_compatible accepts current versions",       _test_compat_current],
		["is_compatible rejects future schema",          _test_compat_future_schema],
		["is_compatible rejects different game_version", _test_compat_wrong_game_version],
		["is_compatible rejects malformed dict",         _test_compat_malformed],
	]

	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + test_name)
		else:
			failed += 1
			print("  ✗ " + test_name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func _make_state() -> SavedRunState:
	var s := SavedRunState.new()
	s.run_id = 42
	s.current_round = 12
	s.current_phase = 1
	s.wins = 5
	s.gold = 23
	s.player_level = 6
	s.player_xp = 17
	s.prestige = 11
	s.current_streak = 2
	s.next_instance_id = 8
	s.units = [
		{"iid": 0, "unit_id": "vitalfist", "xp": 12, "level": 3},
		{"iid": 1, "unit_id": "aegisborn", "xp": 4,  "level": 2},
	]
	s.modifiers = {
		"0": {"hp": 240, "damage": 12},
		"1": {"hp": 100},
	}
	s.bench = [
		{"iid": 1, "slot_index": 0},
	]
	s.board = [
		{"iid": 0, "col": 3, "row": 2},
	]
	s.shop_slots = ["ignis", "mirewraith", "", "scorchguard", "ashstoke"]
	s.shop_first_active = false
	return s


# ── Version constants ────────────────────────────────────────────────────────

func _test_schema_version_const() -> String:
	if not (SavedRunState.SCHEMA_VERSION is int):
		return "SCHEMA_VERSION not int"
	if SavedRunState.SCHEMA_VERSION < 1:
		return "SCHEMA_VERSION must be >= 1"
	return ""

func _test_game_version_const() -> String:
	if not (SavedRunState.GAME_VERSION is String):
		return "GAME_VERSION not String"
	if SavedRunState.GAME_VERSION == "":
		return "GAME_VERSION must be non-empty"
	return ""


# ── to_dict ──────────────────────────────────────────────────────────────────

func _test_to_dict_shape() -> String:
	var d: Dictionary = _make_state().to_dict()
	var required := [
		"schema_version", "game_version",
		"run_id", "current_round", "current_phase", "wins",
		"gold", "player_level", "player_xp", "prestige", "current_streak",
		"next_instance_id",
		"units", "modifiers", "bench", "board",
		"shop_slots", "shop_first_active",
	]
	for key in required:
		if not d.has(key):
			return "missing key: %s" % key
	return ""

func _test_to_dict_versions() -> String:
	var d: Dictionary = _make_state().to_dict()
	if d["schema_version"] != SavedRunState.SCHEMA_VERSION: return "schema_version mismatch"
	if d["game_version"] != SavedRunState.GAME_VERSION: return "game_version mismatch"
	return ""

func _test_scalars_preserved() -> String:
	var d: Dictionary = _make_state().to_dict()
	if d["run_id"] != 42: return "run_id"
	if d["current_round"] != 12: return "current_round"
	if d["current_phase"] != 1: return "current_phase"
	if d["wins"] != 5: return "wins"
	if d["gold"] != 23: return "gold"
	if d["player_level"] != 6: return "player_level"
	if d["player_xp"] != 17: return "player_xp"
	if d["prestige"] != 11: return "prestige"
	if d["current_streak"] != 2: return "current_streak"
	if d["next_instance_id"] != 8: return "next_instance_id"
	return ""

func _test_units_array() -> String:
	var d: Dictionary = _make_state().to_dict()
	var u = d["units"]
	if not (u is Array): return "units not Array"
	if u.size() != 2: return "units size %d, expected 2" % u.size()
	if u[0]["unit_id"] != "vitalfist": return "units[0].unit_id"
	if u[0]["level"] != 3: return "units[0].level"
	return ""

func _test_placements_array() -> String:
	var d: Dictionary = _make_state().to_dict()
	if not (d["bench"] is Array): return "bench not Array"
	if not (d["board"] is Array): return "board not Array"
	if d["bench"].size() != 1: return "bench size"
	if d["board"].size() != 1: return "board size"
	if d["board"][0]["col"] != 3: return "board[0].col"
	if d["board"][0]["row"] != 2: return "board[0].row"
	return ""

func _test_shop_slots() -> String:
	var d: Dictionary = _make_state().to_dict()
	var s = d["shop_slots"]
	if not (s is Array): return "shop_slots not Array"
	if s.size() != 5: return "shop_slots size %d, expected 5" % s.size()
	if s[0] != "ignis": return "shop_slots[0]"
	if s[2] != "": return "shop_slots[2] empty"
	return ""

func _test_modifiers_dict() -> String:
	var d: Dictionary = _make_state().to_dict()
	var m = d["modifiers"]
	if not (m is Dictionary): return "modifiers not Dictionary"
	if not m.has("0"): return "modifiers missing iid 0 key"
	if int(m["0"]["hp"]) != 240: return "modifiers[0].hp"
	if int(m["0"]["damage"]) != 12: return "modifiers[0].damage"
	return ""


# ── from_dict ────────────────────────────────────────────────────────────────

func _test_from_dict_full() -> String:
	var d := {
		"schema_version": SavedRunState.SCHEMA_VERSION,
		"game_version":   SavedRunState.GAME_VERSION,
		"run_id": 7,
		"current_round": 4,
		"current_phase": 2,
		"wins": 1,
		"gold": 30,
		"player_level": 3,
		"player_xp": 8,
		"prestige": 14,
		"current_streak": 1,
		"next_instance_id": 3,
		"units": [{"iid": 0, "unit_id": "x", "xp": 0, "level": 1}],
		"modifiers": {"0": {"hp": 50}},
		"bench": [{"iid": 0, "slot_index": 0}],
		"board": [],
		"shop_slots": ["a", "b", "c", "d", "e"],
		"shop_first_active": true,
	}
	var s: SavedRunState = SavedRunState.from_dict(d)
	if s == null: return "from_dict returned null"
	if s.run_id != 7: return "run_id"
	if s.current_round != 4: return "current_round"
	if s.player_level != 3: return "player_level"
	if s.units.size() != 1: return "units size"
	if s.bench.size() != 1: return "bench size"
	if s.shop_slots.size() != 5: return "shop_slots size"
	if not s.shop_first_active: return "shop_first_active"
	return ""

func _test_from_dict_missing() -> String:
	var s: SavedRunState = SavedRunState.from_dict({})
	if s == null: return "from_dict({}) null"
	if s.current_round != 1: return "current_round default"
	if not s.units.is_empty(): return "units default empty"
	if not s.modifiers.is_empty(): return "modifiers default empty"
	return ""


# ── Round-trip ───────────────────────────────────────────────────────────────

func _test_roundtrip_full() -> String:
	var original := _make_state()
	var copy: SavedRunState = SavedRunState.from_dict(original.to_dict())
	if copy == null: return "null"
	if copy.run_id != original.run_id: return "run_id"
	if copy.current_round != original.current_round: return "current_round"
	if copy.units.size() != original.units.size(): return "units size"
	if copy.modifiers.size() != original.modifiers.size(): return "modifiers size"
	if int(copy.modifiers["0"]["hp"]) != 240: return "modifiers preserved"
	if copy.bench.size() != original.bench.size(): return "bench size"
	if copy.board.size() != original.board.size(): return "board size"
	if copy.shop_slots[0] != "ignis": return "shop_slots[0]"
	return ""

func _test_roundtrip_empty() -> String:
	var s := SavedRunState.new()
	var copy: SavedRunState = SavedRunState.from_dict(s.to_dict())
	if copy == null: return "null"
	if copy.run_id != 0: return "run_id default"
	if not copy.units.is_empty(): return "units default empty"
	return ""

func _test_json_roundtrip() -> String:
	var original := _make_state()
	var as_json: String = JSON.stringify(original.to_dict())
	var parsed = JSON.parse_string(as_json)
	if parsed == null: return "JSON.parse_string null"
	if not (parsed is Dictionary): return "parsed not Dictionary"
	var copy: SavedRunState = SavedRunState.from_dict(parsed)
	if copy == null: return "from_dict(parsed) null"
	if copy.run_id != original.run_id: return "run_id lost"
	if copy.units.size() != 2: return "units lost"
	if int(copy.modifiers["0"]["hp"]) != 240: return "modifier lost through JSON"
	return ""


# ── is_compatible ────────────────────────────────────────────────────────────

func _test_compat_current() -> String:
	if not SavedRunState.is_compatible(_make_state().to_dict()):
		return "current rejected"
	return ""

func _test_compat_future_schema() -> String:
	var d := _make_state().to_dict()
	d["schema_version"] = SavedRunState.SCHEMA_VERSION + 1
	if SavedRunState.is_compatible(d): return "future accepted"
	return ""

func _test_compat_wrong_game_version() -> String:
	var d := _make_state().to_dict()
	d["game_version"] = "9.9.9"
	if SavedRunState.is_compatible(d): return "wrong version accepted"
	return ""

func _test_compat_malformed() -> String:
	if SavedRunState.is_compatible({}): return "empty accepted"
	if SavedRunState.is_compatible({"schema_version": 1}): return "no game_version accepted"
	return ""
