# Run: godot --headless --script res://scripts/tests/test_run_record_serialization.gd
extends SceneTree

const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const RunRecord := preload("res://scripts/data/run_record.gd")


func _init() -> void:
	print("\n=== M38 RunRecord Serialization Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Version constants
		["SCHEMA_VERSION constant present and positive", _test_schema_version_const],
		["GAME_VERSION constant present and non-empty",  _test_game_version_const],

		# to_dict / from_dict shape + values
		["to_dict shape (all top-level keys present)",   _test_to_dict_shape],
		["to_dict preserves scalar fields",              _test_to_dict_scalars],
		["to_dict embeds schema + game versions",        _test_to_dict_versions],
		["to_dict serializes final_board as Array",      _test_to_dict_board_array],
		["from_dict reconstructs RunRecord",             _test_from_dict_full],
		["from_dict tolerates missing optional keys",    _test_from_dict_missing_keys],
		["from_dict yields typed GhostUnit board",       _test_from_dict_board_typed],

		# Round-trips
		["roundtrip full (victory + populated board)",   _test_roundtrip_victory],
		["roundtrip defeat with empty board",            _test_roundtrip_defeat_empty],
		["JSON.stringify → parse → from_dict",           _test_json_roundtrip],

		# is_compatible
		["is_compatible accepts current versions",       _test_compat_current],
		["is_compatible rejects future schema",          _test_compat_future_schema],
		["is_compatible rejects old schema",             _test_compat_old_schema],
		["is_compatible rejects different game_version", _test_compat_wrong_game_version],
		["is_compatible rejects malformed dict",         _test_compat_malformed],

		# Result-field constraints (data-class level; server-rule double-checks)
		["result accepts 'victory'",                     _test_result_victory_round_trip],
		["result accepts 'defeat'",                      _test_result_defeat_round_trip],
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

func _make_record() -> RunRecord:
	var r := RunRecord.new()
	r.player_id = "rec_abc123"
	r.run_id = 17
	r.final_round = 30
	r.result = "victory"
	r.wins = 8
	r.player_level = 7
	r.gold_remaining = 23
	r.prestige = 11
	var u1 := GhostUnit.new()
	u1.unit_id = "vitalfist"
	u1.instance_id = 5
	u1.unit_level = 3
	u1.board_pos = Vector2i(3, 2)
	u1.modifiers = {"hp": 1230, "damage": 240}
	var u2 := GhostUnit.new()
	u2.unit_id = "aegisborn"
	u2.instance_id = 13
	u2.unit_level = 1
	u2.board_pos = Vector2i(4, 2)
	r.final_board.append(u1)
	r.final_board.append(u2)
	return r


# ── Version constants ────────────────────────────────────────────────────────

func _test_schema_version_const() -> String:
	if not (RunRecord.SCHEMA_VERSION is int):
		return "SCHEMA_VERSION not int"
	if RunRecord.SCHEMA_VERSION < 1:
		return "SCHEMA_VERSION must be >= 1, got %d" % RunRecord.SCHEMA_VERSION
	return ""

func _test_game_version_const() -> String:
	if not (RunRecord.GAME_VERSION is String):
		return "GAME_VERSION not String"
	if RunRecord.GAME_VERSION == "":
		return "GAME_VERSION must be non-empty"
	return ""


# ── to_dict ──────────────────────────────────────────────────────────────────

func _test_to_dict_shape() -> String:
	var d: Dictionary = _make_record().to_dict()
	var required: Array = [
		"schema_version", "game_version", "player_id", "run_id",
		"final_round", "result", "wins", "player_level",
		"gold_remaining", "prestige", "final_board",
	]
	for key in required:
		if not d.has(key):
			return "missing key: %s" % key
	return ""

func _test_to_dict_scalars() -> String:
	var d: Dictionary = _make_record().to_dict()
	if d["player_id"] != "rec_abc123": return "player_id"
	if d["run_id"] != 17: return "run_id"
	if d["final_round"] != 30: return "final_round"
	if d["result"] != "victory": return "result"
	if d["wins"] != 8: return "wins"
	if d["player_level"] != 7: return "player_level"
	if d["gold_remaining"] != 23: return "gold_remaining"
	if d["prestige"] != 11: return "prestige"
	return ""

func _test_to_dict_versions() -> String:
	var d: Dictionary = _make_record().to_dict()
	if d["schema_version"] != RunRecord.SCHEMA_VERSION: return "schema_version mismatch"
	if d["game_version"] != RunRecord.GAME_VERSION: return "game_version mismatch"
	return ""

func _test_to_dict_board_array() -> String:
	var d: Dictionary = _make_record().to_dict()
	var board = d["final_board"]
	if not (board is Array): return "final_board not Array, is %s" % typeof(board)
	if board.size() != 2: return "final_board size %d, expected 2" % board.size()
	var first = board[0]
	if not (first is Dictionary): return "final_board[0] not Dictionary"
	if first["unit_id"] != "vitalfist": return "final_board[0].unit_id"
	if not (first["modifiers"] is Dictionary): return "modifiers not Dict in serialized board"
	if int(first["modifiers"].get("hp", 0)) != 1230: return "modifiers.hp lost"
	return ""


# ── from_dict ────────────────────────────────────────────────────────────────

func _test_from_dict_full() -> String:
	var d := {
		"schema_version": RunRecord.SCHEMA_VERSION,
		"game_version":   RunRecord.GAME_VERSION,
		"player_id":      "pid",
		"run_id":         3,
		"final_round":    12,
		"result":         "defeat",
		"wins":           4,
		"player_level":   5,
		"gold_remaining": 7,
		"prestige":       0,
		"final_board": [
			{"unit_id": "x", "instance_id": 1, "unit_level": 1, "col": 1, "row": 0},
		],
	}
	var r: RunRecord = RunRecord.from_dict(d)
	if r == null: return "from_dict returned null"
	if r.player_id != "pid": return "player_id"
	if r.run_id != 3: return "run_id"
	if r.final_round != 12: return "final_round"
	if r.result != "defeat": return "result"
	if r.wins != 4: return "wins"
	if r.player_level != 5: return "player_level"
	if r.gold_remaining != 7: return "gold_remaining"
	if r.prestige != 0: return "prestige"
	if r.final_board.size() != 1: return "final_board size"
	return ""

func _test_from_dict_missing_keys() -> String:
	# Missing keys fall back to defaults — never crash.
	var r: RunRecord = RunRecord.from_dict({"player_id": "x"})
	if r == null: return "from_dict({}) returned null"
	if r.player_id != "x": return "player_id not preserved"
	if r.run_id != 0: return "run_id default"
	if r.final_round != 0: return "final_round default"
	if r.result != "": return "result default empty"
	if not r.final_board.is_empty(): return "final_board default empty"
	return ""

func _test_from_dict_board_typed() -> String:
	# Each board entry must be GhostUnit, not raw Dictionary.
	var r: RunRecord = RunRecord.from_dict(_make_record().to_dict())
	if r == null: return "from_dict null"
	for entry in r.final_board:
		if not (entry is GhostUnit):
			return "final_board entry not GhostUnit"
	return ""


# ── Round-trips ──────────────────────────────────────────────────────────────

func _test_roundtrip_victory() -> String:
	var original := _make_record()
	var copy: RunRecord = RunRecord.from_dict(original.to_dict())
	if copy == null: return "null"
	if copy.player_id != original.player_id: return "player_id"
	if copy.run_id != original.run_id: return "run_id"
	if copy.final_round != original.final_round: return "final_round"
	if copy.result != original.result: return "result"
	if copy.wins != original.wins: return "wins"
	if copy.player_level != original.player_level: return "player_level"
	if copy.gold_remaining != original.gold_remaining: return "gold_remaining"
	if copy.prestige != original.prestige: return "prestige"
	if copy.final_board.size() != original.final_board.size(): return "board size"
	var orig_gu: GhostUnit = original.final_board[0]
	var copy_gu: GhostUnit = copy.final_board[0]
	if orig_gu.unit_id != copy_gu.unit_id: return "board[0].unit_id"
	if orig_gu.board_pos != copy_gu.board_pos: return "board[0].pos"
	if int(copy_gu.modifiers.get("hp", 0)) != 1230: return "board[0].modifiers.hp lost"
	return ""

func _test_roundtrip_defeat_empty() -> String:
	var r := RunRecord.new()
	r.player_id = "p"
	r.run_id = 9
	r.final_round = 6
	r.result = "defeat"
	r.wins = 2
	r.player_level = 4
	r.gold_remaining = 0
	r.prestige = 0
	var copy: RunRecord = RunRecord.from_dict(r.to_dict())
	if copy.result != "defeat": return "result"
	if not copy.final_board.is_empty(): return "board not empty"
	return ""

func _test_json_roundtrip() -> String:
	var original := _make_record()
	var as_json: String = JSON.stringify(original.to_dict())
	var parsed = JSON.parse_string(as_json)
	if parsed == null: return "JSON.parse_string returned null"
	if not (parsed is Dictionary): return "parsed not Dictionary"
	var copy: RunRecord = RunRecord.from_dict(parsed)
	if copy == null: return "from_dict(parsed) null"
	if copy.run_id != original.run_id: return "run_id lost"
	if copy.final_board.size() != original.final_board.size(): return "board size lost"
	var copy_gu: GhostUnit = copy.final_board[0]
	if int(copy_gu.modifiers.get("hp", 0)) != 1230: return "modifier.hp lost across JSON"
	return ""


# ── is_compatible ────────────────────────────────────────────────────────────

func _test_compat_current() -> String:
	var d := _make_record().to_dict()
	if not RunRecord.is_compatible(d): return "current schema rejected"
	return ""

func _test_compat_future_schema() -> String:
	var d := _make_record().to_dict()
	d["schema_version"] = RunRecord.SCHEMA_VERSION + 1
	if RunRecord.is_compatible(d): return "future schema accepted"
	return ""

func _test_compat_old_schema() -> String:
	var d := _make_record().to_dict()
	d["schema_version"] = 0
	if RunRecord.is_compatible(d): return "old schema accepted"
	return ""

func _test_compat_wrong_game_version() -> String:
	var d := _make_record().to_dict()
	d["game_version"] = "9.9.9"
	if RunRecord.is_compatible(d): return "wrong game_version accepted"
	return ""

func _test_compat_malformed() -> String:
	if RunRecord.is_compatible({}): return "empty dict accepted"
	if RunRecord.is_compatible({"schema_version": 1}): return "missing game_version accepted"
	return ""


# ── result field ─────────────────────────────────────────────────────────────

func _test_result_victory_round_trip() -> String:
	var r := _make_record()
	r.result = "victory"
	var copy: RunRecord = RunRecord.from_dict(r.to_dict())
	if copy.result != "victory": return "result not preserved"
	return ""

func _test_result_defeat_round_trip() -> String:
	var r := _make_record()
	r.result = "defeat"
	var copy: RunRecord = RunRecord.from_dict(r.to_dict())
	if copy.result != "defeat": return "result not preserved"
	return ""
