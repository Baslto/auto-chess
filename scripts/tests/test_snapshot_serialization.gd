# Run: godot --headless --script res://scripts/tests/test_snapshot_serialization.gd
extends SceneTree

const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")


func _init() -> void:
	print("\n=== M36 Snapshot Serialization Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Version constants
		["SCHEMA_VERSION constant present and positive", _test_schema_version_const],
		["GAME_VERSION constant present and non-empty",  _test_game_version_const],

		# GhostUnit
		["GhostUnit.to_dict shape",                      _test_unit_to_dict_shape],
		["GhostUnit.to_dict preserves all fields",       _test_unit_to_dict_values],
		["GhostUnit.from_dict reconstructs full unit",   _test_unit_from_dict],
		["GhostUnit roundtrip (to_dict → from_dict)",    _test_unit_roundtrip],
		["GhostUnit.from_dict tolerates missing keys",   _test_unit_from_dict_missing_keys],

		# GhostSnapshot
		["GhostSnapshot.to_dict shape",                  _test_snap_to_dict_shape],
		["GhostSnapshot.to_dict preserves all fields",   _test_snap_to_dict_values],
		["GhostSnapshot.to_dict embeds version fields",  _test_snap_to_dict_versions],
		["GhostSnapshot.to_dict embeds board",           _test_snap_to_dict_board],
		["GhostSnapshot.from_dict reconstructs",         _test_snap_from_dict],
		["GhostSnapshot.from_dict typed board array",    _test_snap_from_dict_board_typed],
		["GhostSnapshot roundtrip (full)",               _test_snap_roundtrip_full],
		["GhostSnapshot roundtrip with empty board",     _test_snap_roundtrip_empty_board],
		["GhostSnapshot roundtrip with player_id",       _test_snap_roundtrip_player_id],

		# Version compatibility
		["is_compatible accepts current versions",       _test_compat_current],
		["is_compatible rejects future schema",          _test_compat_future_schema],
		["is_compatible rejects old schema",             _test_compat_old_schema],
		["is_compatible rejects different game_version", _test_compat_wrong_game_version],
		["is_compatible rejects malformed dict",         _test_compat_malformed],

		# JSON safety — Dictionary must round-trip cleanly through JSON.stringify/parse
		["to_dict → JSON.stringify → parse → from_dict", _test_json_roundtrip],

		# Modifier aggregation (Schema v4)
		["GhostUnit.modifiers serializes as Dictionary",       _test_modifiers_dict_shape],
		["GhostUnit.to_dict preserves modifier values",        _test_modifiers_to_dict_values],
		["GhostUnit.from_dict reconstructs modifier dict",     _test_modifiers_from_dict],
		["GhostUnit.from_dict empty modifiers → empty dict",   _test_modifiers_empty],
		["GhostUnit.from_dict missing modifiers key → empty",  _test_modifiers_missing_key],
		["SCHEMA_VERSION is 4 (Dict aggregation)",             _test_schema_version_is_4],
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

func _make_unit() -> GhostUnit:
	var u := GhostUnit.new()
	u.unit_id = "ironhide"
	u.instance_id = 42
	u.unit_level = 3
	u.board_pos = Vector2i(4, 2)
	u.modifiers = {"hp": 25, "damage": 5}
	return u

func _make_snapshot() -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = 17
	s.round = 9
	s.player_level = 5
	s.gold_remaining = 23
	s.player_id = "abc-123"
	var u1 := GhostUnit.new()
	u1.unit_id = "vaultfist"
	u1.instance_id = 100
	u1.unit_level = 2
	u1.board_pos = Vector2i(0, 0)
	var u2 := GhostUnit.new()
	u2.unit_id = "rushcaller"
	u2.instance_id = 101
	u2.unit_level = 1
	u2.board_pos = Vector2i(6, 2)
	s.board.append(u1)
	s.board.append(u2)
	return s


# ── Version constants ────────────────────────────────────────────────────────

func _test_schema_version_const() -> String:
	if not (GhostSnapshot.SCHEMA_VERSION is int):
		return "SCHEMA_VERSION not int"
	if GhostSnapshot.SCHEMA_VERSION < 1:
		return "SCHEMA_VERSION must be >= 1, got %d" % GhostSnapshot.SCHEMA_VERSION
	return ""

func _test_game_version_const() -> String:
	if not (GhostSnapshot.GAME_VERSION is String):
		return "GAME_VERSION not String"
	if GhostSnapshot.GAME_VERSION == "":
		return "GAME_VERSION must be non-empty"
	return ""


# ── GhostUnit ────────────────────────────────────────────────────────────────

func _test_unit_to_dict_shape() -> String:
	var d: Dictionary = _make_unit().to_dict()
	for key in ["unit_id", "instance_id", "unit_level", "col", "row"]:
		if not d.has(key):
			return "missing key: %s" % key
	return ""

func _test_unit_to_dict_values() -> String:
	var d: Dictionary = _make_unit().to_dict()
	if d["unit_id"] != "ironhide": return "unit_id wrong"
	if d["instance_id"] != 42: return "instance_id wrong"
	if d["unit_level"] != 3: return "unit_level wrong"
	if d["col"] != 4: return "col wrong: %s" % str(d["col"])
	if d["row"] != 2: return "row wrong: %s" % str(d["row"])
	return ""

func _test_unit_from_dict() -> String:
	var d := {
		"unit_id": "warlord",
		"instance_id": 7,
		"unit_level": 2,
		"col": 5,
		"row": 1,
	}
	var u: GhostUnit = GhostUnit.from_dict(d)
	if u == null: return "from_dict returned null"
	if u.unit_id != "warlord": return "unit_id"
	if u.instance_id != 7: return "instance_id"
	if u.unit_level != 2: return "unit_level"
	if u.board_pos != Vector2i(5, 1): return "board_pos %s" % str(u.board_pos)
	return ""

func _test_unit_roundtrip() -> String:
	var original := _make_unit()
	var copy: GhostUnit = GhostUnit.from_dict(original.to_dict())
	if copy.unit_id != original.unit_id: return "unit_id"
	if copy.instance_id != original.instance_id: return "instance_id"
	if copy.unit_level != original.unit_level: return "unit_level"
	if copy.board_pos != original.board_pos: return "board_pos"
	if not (copy.modifiers is Dictionary):
		return "modifiers not Dictionary, is %s" % typeof(copy.modifiers)
	if copy.modifiers.size() != original.modifiers.size():
		return "modifiers size: %d vs %d" % [copy.modifiers.size(), original.modifiers.size()]
	for stat in original.modifiers.keys():
		if not copy.modifiers.has(stat):
			return "modifiers missing stat %s" % stat
		if int(copy.modifiers[stat]) != int(original.modifiers[stat]):
			return "modifiers[%s] value: %d vs %d" % [
					stat, int(copy.modifiers[stat]), int(original.modifiers[stat])]
	return ""

func _test_unit_from_dict_missing_keys() -> String:
	# Missing keys should fall back to defaults — never crash.
	var u: GhostUnit = GhostUnit.from_dict({"unit_id": "x"})
	if u == null: return "from_dict({}) returned null"
	if u.unit_id != "x": return "unit_id not preserved"
	if u.instance_id != 0: return "instance_id default"
	if u.unit_level != 1: return "unit_level default"
	if u.board_pos != Vector2i.ZERO: return "board_pos default"
	return ""


# ── GhostSnapshot ────────────────────────────────────────────────────────────

func _test_snap_to_dict_shape() -> String:
	var d: Dictionary = _make_snapshot().to_dict()
	var required: Array = [
		"schema_version", "game_version", "run_id", "round",
		"player_level", "gold_remaining", "player_id", "board",
	]
	for key in required:
		if not d.has(key):
			return "missing key: %s" % key
	return ""

func _test_snap_to_dict_values() -> String:
	var d: Dictionary = _make_snapshot().to_dict()
	if d["run_id"] != 17: return "run_id"
	if d["round"] != 9: return "round"
	if d["player_level"] != 5: return "player_level"
	if d["gold_remaining"] != 23: return "gold_remaining"
	if d["player_id"] != "abc-123": return "player_id"
	return ""

func _test_snap_to_dict_versions() -> String:
	var d: Dictionary = _make_snapshot().to_dict()
	if d["schema_version"] != GhostSnapshot.SCHEMA_VERSION:
		return "schema_version mismatch in dict"
	if d["game_version"] != GhostSnapshot.GAME_VERSION:
		return "game_version mismatch in dict"
	return ""

func _test_snap_to_dict_board() -> String:
	var d: Dictionary = _make_snapshot().to_dict()
	var board = d["board"]
	if not (board is Array):
		return "board not Array, is %s" % typeof(board)
	if board.size() != 2:
		return "board size %d, expected 2" % board.size()
	var first = board[0]
	if not (first is Dictionary):
		return "board[0] not Dictionary"
	if first["unit_id"] != "vaultfist": return "board[0].unit_id"
	if first["col"] != 0 or first["row"] != 0: return "board[0] pos"
	return ""

func _test_snap_from_dict() -> String:
	var d := {
		"schema_version": GhostSnapshot.SCHEMA_VERSION,
		"game_version":   GhostSnapshot.GAME_VERSION,
		"run_id":         88,
		"round":          12,
		"player_level":   7,
		"gold_remaining": 5,
		"player_id":      "xyz",
		"board": [
			{"unit_id": "a", "instance_id": 1, "unit_level": 1, "col": 1, "row": 0},
		],
	}
	var s: GhostSnapshot = GhostSnapshot.from_dict(d)
	if s == null: return "from_dict returned null"
	if s.run_id != 88: return "run_id"
	if s.round != 12: return "round"
	if s.player_level != 7: return "player_level"
	if s.gold_remaining != 5: return "gold_remaining"
	if s.player_id != "xyz": return "player_id"
	if s.board.size() != 1: return "board size"
	var gu: GhostUnit = s.board[0]
	if gu.unit_id != "a": return "board[0].unit_id"
	return ""

func _test_snap_from_dict_board_typed() -> String:
	# Board must contain GhostUnit instances, not raw Dictionaries — otherwise
	# downstream code (BattleSimulation, board_builder) will choke.
	var s: GhostSnapshot = GhostSnapshot.from_dict(_make_snapshot().to_dict())
	if s == null: return "from_dict null"
	for entry in s.board:
		if not (entry is GhostUnit):
			return "board entry not GhostUnit"
	return ""

func _test_snap_roundtrip_full() -> String:
	var original := _make_snapshot()
	var copy: GhostSnapshot = GhostSnapshot.from_dict(original.to_dict())
	if copy == null: return "null"
	if copy.run_id != original.run_id: return "run_id"
	if copy.round != original.round: return "round"
	if copy.player_level != original.player_level: return "player_level"
	if copy.gold_remaining != original.gold_remaining: return "gold_remaining"
	if copy.player_id != original.player_id: return "player_id"
	if copy.board.size() != original.board.size(): return "board size"
	for i in range(original.board.size()):
		var orig_gu: GhostUnit = original.board[i]
		var copy_gu: GhostUnit = copy.board[i]
		if orig_gu.unit_id != copy_gu.unit_id: return "board[%d].unit_id" % i
		if orig_gu.instance_id != copy_gu.instance_id: return "board[%d].instance_id" % i
		if orig_gu.unit_level != copy_gu.unit_level: return "board[%d].unit_level" % i
		if orig_gu.board_pos != copy_gu.board_pos: return "board[%d].board_pos" % i
	return ""

func _test_snap_roundtrip_empty_board() -> String:
	var s := GhostSnapshot.new()
	s.run_id = 1
	s.round = 3
	var copy: GhostSnapshot = GhostSnapshot.from_dict(s.to_dict())
	if copy == null: return "null"
	if not copy.board.is_empty(): return "board not empty"
	return ""

func _test_snap_roundtrip_player_id() -> String:
	var s := GhostSnapshot.new()
	s.player_id = "550e8400-e29b-41d4-a716-446655440000"
	var copy: GhostSnapshot = GhostSnapshot.from_dict(s.to_dict())
	if copy.player_id != s.player_id: return "player_id lost"
	return ""


# ── Version compatibility ────────────────────────────────────────────────────

func _test_compat_current() -> String:
	var d := _make_snapshot().to_dict()
	if not GhostSnapshot.is_compatible(d):
		return "current schema rejected"
	return ""

func _test_compat_future_schema() -> String:
	var d := _make_snapshot().to_dict()
	d["schema_version"] = GhostSnapshot.SCHEMA_VERSION + 1
	if GhostSnapshot.is_compatible(d):
		return "future schema accepted"
	return ""

func _test_compat_old_schema() -> String:
	var d := _make_snapshot().to_dict()
	d["schema_version"] = 0
	if GhostSnapshot.is_compatible(d):
		return "old schema accepted"
	return ""

func _test_compat_wrong_game_version() -> String:
	var d := _make_snapshot().to_dict()
	d["game_version"] = "9.9.9"
	if GhostSnapshot.is_compatible(d):
		return "wrong game_version accepted"
	return ""

func _test_compat_malformed() -> String:
	if GhostSnapshot.is_compatible({}): return "empty dict accepted"
	if GhostSnapshot.is_compatible({"schema_version": 1}): return "missing game_version accepted"
	return ""


# ── JSON safety ──────────────────────────────────────────────────────────────

# ── Modifier aggregation (Schema v4) ─────────────────────────────────────────

func _test_modifiers_dict_shape() -> String:
	var d: Dictionary = _make_unit().to_dict()
	if not d.has("modifiers"):
		return "missing modifiers key"
	if not (d["modifiers"] is Dictionary):
		return "modifiers not Dictionary, is %s" % typeof(d["modifiers"])
	return ""

func _test_modifiers_to_dict_values() -> String:
	var d: Dictionary = _make_unit().to_dict()
	var m: Dictionary = d["modifiers"]
	if int(m.get("hp", 0)) != 25: return "hp expected 25, got %d" % int(m.get("hp", 0))
	if int(m.get("damage", 0)) != 5: return "damage expected 5, got %d" % int(m.get("damage", 0))
	return ""

func _test_modifiers_from_dict() -> String:
	var d := {
		"unit_id": "x", "instance_id": 1, "unit_level": 1, "col": 0, "row": 0,
		"modifiers": {"hp": 100, "crit_chance": 5},
	}
	var u: GhostUnit = GhostUnit.from_dict(d)
	if not (u.modifiers is Dictionary): return "modifiers not Dictionary"
	if int(u.modifiers.get("hp", 0)) != 100: return "hp lost"
	if int(u.modifiers.get("crit_chance", 0)) != 5: return "crit_chance lost"
	return ""

func _test_modifiers_empty() -> String:
	var d := {
		"unit_id": "x", "instance_id": 1, "unit_level": 1, "col": 0, "row": 0,
		"modifiers": {},
	}
	var u: GhostUnit = GhostUnit.from_dict(d)
	if not (u.modifiers is Dictionary): return "modifiers not Dictionary"
	if not u.modifiers.is_empty(): return "expected empty"
	return ""

func _test_modifiers_missing_key() -> String:
	var d := {"unit_id": "x", "instance_id": 1, "unit_level": 1, "col": 0, "row": 0}
	var u: GhostUnit = GhostUnit.from_dict(d)
	if not (u.modifiers is Dictionary): return "modifiers not Dictionary"
	if not u.modifiers.is_empty(): return "expected empty for missing key"
	return ""

func _test_schema_version_is_4() -> String:
	if GhostSnapshot.SCHEMA_VERSION != 4:
		return "expected SCHEMA_VERSION = 4, got %d" % GhostSnapshot.SCHEMA_VERSION
	return ""


func _test_json_roundtrip() -> String:
	# Snapshots travel over the wire as JSON via Nakama Storage. The dict must
	# survive stringify→parse without losing structure or types.
	var original := _make_snapshot()
	var as_json: String = JSON.stringify(original.to_dict())
	var parsed = JSON.parse_string(as_json)
	if parsed == null: return "JSON.parse_string returned null"
	if not (parsed is Dictionary): return "parsed not Dictionary"
	var copy: GhostSnapshot = GhostSnapshot.from_dict(parsed)
	if copy == null: return "from_dict(parsed) null"
	if copy.run_id != original.run_id: return "run_id lost across JSON"
	if copy.board.size() != original.board.size(): return "board size lost"
	var orig_gu: GhostUnit = original.board[0]
	var copy_gu: GhostUnit = copy.board[0]
	if orig_gu.board_pos != copy_gu.board_pos: return "board_pos lost across JSON"
	return ""
