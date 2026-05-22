# Run: godot --headless --script res://scripts/tests/test_pve.gd
#
# M64 + M66 (Bazaar Phase 6): 5 difficulty tiers, reward curve 2/4/6/8/10
# with min_level gating, boards reference the new 75-monster roster.
extends SceneTree

const PveBoard := preload("res://scripts/data/pve_board.gd")
const PveRewardData := preload("res://scripts/data/pve_reward_data.gd")
const PveManager := preload("res://autoloads/pve_manager.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const GoldManager := preload("res://autoloads/gold_manager.gd")
const LevelManager := preload("res://autoloads/level_manager.gd")

const PVE_ROUNDS: Array[int] = [1, 2, 6, 9, 12, 15, 18, 21, 24, 27]
const DIFFICULTIES: Array[int] = [1, 2, 3, 4, 5]
const BOARDS_PER_SLOT: int = 2

const MONSTER_DIR := "res://data/monsters/"

func _init() -> void:
	print("\n=== M8 PvE Tests (Bazaar Phase 6) ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Resources
		["PveRewardData defaults",                          _test_reward_defaults],
		["PveBoard defaults",                               _test_board_defaults],
		# Reward files
		["all 5 reward .tres files load",                   _test_rewards_load],
		["reward Stufe 1 = +2 Gold / +2 XP / L≥1",          _test_reward_d1],
		["reward Stufe 2 = +4 Gold / +4 XP / L≥2",          _test_reward_d2],
		["reward Stufe 3 = +6 Gold / +6 XP / L≥4",          _test_reward_d3],
		["reward Stufe 4 = +8 Gold / +8 XP / L≥6",          _test_reward_d4],
		["reward Stufe 5 = +10 Gold / +10 XP / L≥8",        _test_reward_d5],
		["rewards monoton steigend",                        _test_rewards_monotonic],
		["min_levels monoton steigend (1/2/4/6/8)",         _test_min_levels_monotonic],
		# Board files
		["all 100 board .tres files load (10 rounds × 5 × 2)", _test_all_boards_load],
		["each board has at least 1 unit",                  _test_boards_non_empty],
		["unit positions within enemy rows 0-3",            _test_boards_positions],
		["unit ids are non-empty and exist in data/monsters/", _test_boards_unit_ids],
		["board's round/difficulty fields match path",      _test_boards_metadata],
		["board unit_level ≥ 1",                            _test_boards_levels],
		# PveManager
		["get_rewards returns PveRewardData",               _test_get_rewards],
		["get_rewards returns null for invalid diff",       _test_get_rewards_invalid],
		["get_board determinism (same seed → same board)",  _test_get_board_determinism],
		["get_board returns matching round/difficulty",     _test_get_board_metadata],
		["get_board different seeds may differ",            _test_get_board_seed_variation],
		["award_rewards adds gold + xp via injected mgrs",  _test_award_rewards],
		["award_rewards on invalid difficulty no-op",       _test_award_invalid_noop],
		# Spot checks
		["spot: round 1 d1 b0 has dire_wolf",               _test_spot_r1d1b0],
		["spot: round 1 d5 has T4 boss (bone_devourer / demon_lord)", _test_spot_r1d5],
		["spot: round 15 d4 has 5 units",                   _test_spot_r15d4],
		["spot: round 21 d5 contains T5 monster",           _test_spot_r21d5],
		["spot: round 27 d5 has ≥ 7 units (Endgame)",       _test_spot_r27d5],
	]

	for entry in tests:
		total += 1
		var name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + name)
		else:
			failed += 1
			print("  ✗ " + name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _board_path(round_num: int, diff: int, idx: int) -> String:
	return "res://data/pve/round_%d/difficulty_%d/board_%d.tres" \
		% [round_num, diff, idx]

func _reward_path(diff: int) -> String:
	return "res://data/pve/rewards/difficulty_%d.tres" % diff

func _load_board(round_num: int, diff: int, idx: int) -> PveBoard:
	return ResourceLoader.load(_board_path(round_num, diff, idx))

func _load_reward(diff: int) -> PveRewardData:
	return ResourceLoader.load(_reward_path(diff))

func _new_manager() -> PveManager:
	return PveManager.new()

# Set of valid monster IDs (any .tres in data/monsters/).
var _known_monsters: Dictionary = {}

func _all_monster_ids() -> Dictionary:
	if _known_monsters.is_empty():
		var dir := DirAccess.open(MONSTER_DIR)
		if dir != null:
			dir.list_dir_begin()
			var fname := dir.get_next()
			while fname != "":
				if not dir.current_is_dir() and fname.ends_with(".tres"):
					_known_monsters[fname.substr(0, fname.length() - 5)] = true
				fname = dir.get_next()
			dir.list_dir_end()
	return _known_monsters


# ── Resources ────────────────────────────────────────────────────────────────

func _test_reward_defaults() -> String:
	var r := PveRewardData.new()
	if r.difficulty != 0: return "difficulty default"
	if r.gold != 0: return "gold default"
	if r.player_xp != 0: return "player_xp default"
	if r.min_level != 1: return "min_level default should be 1, got %d" % r.min_level
	return ""

func _test_board_defaults() -> String:
	var b := PveBoard.new()
	if b.round != 1: return "round default"
	if b.difficulty != 1: return "difficulty default"
	if not b.units.is_empty(): return "units default"
	return ""


# ── Rewards ──────────────────────────────────────────────────────────────────

func _test_rewards_load() -> String:
	for d in DIFFICULTIES:
		var r := _load_reward(d)
		if r == null: return "difficulty %d failed to load" % d
	return ""

func _test_reward_d1() -> String:
	var r := _load_reward(1)
	if r.difficulty != 1: return "difficulty != 1"
	if r.gold != 2: return "gold expected 2, got %d" % r.gold
	if r.player_xp != 2: return "xp expected 2, got %d" % r.player_xp
	if r.min_level != 1: return "min_level expected 1, got %d" % r.min_level
	return ""

func _test_reward_d2() -> String:
	var r := _load_reward(2)
	if r.gold != 4: return "gold != 4"
	if r.player_xp != 4: return "xp != 4"
	if r.min_level != 2: return "min_level expected 2, got %d" % r.min_level
	return ""

func _test_reward_d3() -> String:
	var r := _load_reward(3)
	if r.gold != 6: return "gold != 6"
	if r.player_xp != 6: return "xp != 6"
	if r.min_level != 4: return "min_level expected 4, got %d" % r.min_level
	return ""

func _test_reward_d4() -> String:
	var r := _load_reward(4)
	if r.gold != 8: return "gold != 8"
	if r.player_xp != 8: return "xp != 8"
	if r.min_level != 6: return "min_level expected 6, got %d" % r.min_level
	return ""

func _test_reward_d5() -> String:
	var r := _load_reward(5)
	if r.gold != 10: return "gold != 10"
	if r.player_xp != 10: return "xp != 10"
	if r.min_level != 8: return "min_level expected 8, got %d" % r.min_level
	return ""

func _test_rewards_monotonic() -> String:
	var prev_gold: int = -1
	var prev_xp: int = -1
	for d in DIFFICULTIES:
		var r := _load_reward(d)
		if r.gold <= prev_gold: return "gold not monotonic at d%d" % d
		if r.player_xp <= prev_xp: return "xp not monotonic at d%d" % d
		prev_gold = r.gold
		prev_xp = r.player_xp
	return ""

func _test_min_levels_monotonic() -> String:
	var prev: int = -1
	for d in DIFFICULTIES:
		var r := _load_reward(d)
		if r.min_level <= prev: return "min_level not monotonic at d%d" % d
		prev = r.min_level
	return ""


# ── Boards ───────────────────────────────────────────────────────────────────

func _test_all_boards_load() -> String:
	var loaded: int = 0
	for r in PVE_ROUNDS:
		for d in DIFFICULTIES:
			for i in range(BOARDS_PER_SLOT):
				var b := _load_board(r, d, i)
				if b == null:
					return "board r%d d%d b%d failed" % [r, d, i]
				loaded += 1
	var expected: int = PVE_ROUNDS.size() * DIFFICULTIES.size() * BOARDS_PER_SLOT
	if loaded != expected:
		return "loaded %d boards, expected %d" % [loaded, expected]
	return ""

func _test_boards_non_empty() -> String:
	for r in PVE_ROUNDS:
		for d in DIFFICULTIES:
			for i in range(BOARDS_PER_SLOT):
				var b := _load_board(r, d, i)
				if b.units.is_empty():
					return "r%d d%d b%d is empty" % [r, d, i]
	return ""

func _test_boards_positions() -> String:
	for r in PVE_ROUNDS:
		for d in DIFFICULTIES:
			for i in range(BOARDS_PER_SLOT):
				var b := _load_board(r, d, i)
				for unit in b.units:
					if unit.board_pos.y < 0 or unit.board_pos.y > 3:
						return "r%d d%d b%d: row %d outside [0,3]" % [r, d, i, unit.board_pos.y]
					if unit.board_pos.x < 0 or unit.board_pos.x > 6:
						return "r%d d%d b%d: col %d outside [0,6]" % [r, d, i, unit.board_pos.x]
	return ""

func _test_boards_unit_ids() -> String:
	var monsters: Dictionary = _all_monster_ids()
	for r in PVE_ROUNDS:
		for d in DIFFICULTIES:
			for i in range(BOARDS_PER_SLOT):
				var b := _load_board(r, d, i)
				for unit in b.units:
					if unit.unit_id.is_empty():
						return "r%d d%d b%d: empty unit_id" % [r, d, i]
					if not monsters.has(unit.unit_id):
						return "r%d d%d b%d: unknown monster '%s'" \
							% [r, d, i, unit.unit_id]
	return ""

func _test_boards_metadata() -> String:
	for r in PVE_ROUNDS:
		for d in DIFFICULTIES:
			for i in range(BOARDS_PER_SLOT):
				var b := _load_board(r, d, i)
				if b.round != r: return "r%d d%d b%d: round=%d" % [r, d, i, b.round]
				if b.difficulty != d: return "r%d d%d b%d: difficulty=%d" % [r, d, i, b.difficulty]
	return ""

func _test_boards_levels() -> String:
	for r in PVE_ROUNDS:
		for d in DIFFICULTIES:
			for i in range(BOARDS_PER_SLOT):
				var b := _load_board(r, d, i)
				for unit in b.units:
					if unit.unit_level < 1:
						return "r%d d%d b%d: level %d < 1" % [r, d, i, unit.unit_level]
	return ""


# ── PveManager ──────────────────────────────────────────────────────────────

func _test_get_rewards() -> String:
	var m := _new_manager()
	var r := m.get_rewards(2)
	if r == null: return "got null"
	if r.gold != 4: return "wrong reward returned"
	return ""

func _test_get_rewards_invalid() -> String:
	var m := _new_manager()
	if m.get_rewards(0) != null: return "expected null for d=0"
	if m.get_rewards(99) != null: return "expected null for d=99"
	return ""

func _test_get_board_determinism() -> String:
	var m := _new_manager()
	var a := m.get_board(1, 1, 5)
	var b := m.get_board(1, 1, 5)
	if a == null or b == null: return "got null"
	if a.units.size() != b.units.size():
		return "size mismatch"
	for i in range(a.units.size()):
		if a.units[i].unit_id != b.units[i].unit_id:
			return "unit %d differs" % i
	return ""

func _test_get_board_metadata() -> String:
	var m := _new_manager()
	var b := m.get_board(6, 3, 0)
	if b.round != 6: return "round != 6"
	if b.difficulty != 3: return "difficulty != 3"
	return ""

func _test_get_board_seed_variation() -> String:
	# At least one pair of seeds must produce different boards across the
	# 2-board pool. r1d1 board_0=dire_wolf, board_1=thornhide_boar.
	var m := _new_manager()
	var saw_b0: bool = false
	var saw_b1: bool = false
	for run_id in range(20):
		var b := m.get_board(1, 1, run_id)
		var first_id: String = b.units[0].unit_id
		if first_id == "dire_wolf": saw_b0 = true
		elif first_id == "thornhide_boar": saw_b1 = true
		if saw_b0 and saw_b1:
			return ""
	return "expected to see both board_0 (dire_wolf) and board_1 (thornhide_boar) across seeds"

func _test_award_rewards() -> String:
	var m := _new_manager()
	var gm := GoldManager.new()
	var lm := LevelManager.new()
	gm.gold = 0
	lm.current_xp = 0
	lm.current_level = 1
	m.award_rewards(2, gm, lm)
	if gm.gold != 4: return "gold expected 4, got %d" % gm.gold
	if lm.current_xp != 4: return "xp expected 4, got %d" % lm.current_xp
	return ""

func _test_award_invalid_noop() -> String:
	var m := _new_manager()
	var gm := GoldManager.new()
	var lm := LevelManager.new()
	gm.gold = 100
	lm.current_xp = 50
	m.award_rewards(99, gm, lm)
	if gm.gold != 100: return "gold should not change"
	if lm.current_xp != 50: return "xp should not change"
	return ""


# ── Spot checks ─────────────────────────────────────────────────────────────

func _test_spot_r1d1b0() -> String:
	var b := _load_board(1, 1, 0)
	if b.units.size() != 1: return "expected 1 unit (T1 Common), got %d" % b.units.size()
	if b.units[0].unit_id != "dire_wolf":
		return "expected dire_wolf, got '%s'" % b.units[0].unit_id
	return ""

func _test_spot_r1d5() -> String:
	# Round 1 Legendary should include a T4 boss as apex
	var t4_apex_ids := ["bone_devourer", "forest_warden", "demon_lord", "soul_render"]
	var found_apex: bool = false
	for i in range(BOARDS_PER_SLOT):
		var b := _load_board(1, 5, i)
		if b == null: return "r1 d5 b%d failed to load" % i
		for u in b.units:
			if u.unit_id in t4_apex_ids:
				found_apex = true
				break
	if not found_apex:
		return "r1 d5 should contain a T4 boss (bone_devourer/forest_warden/demon_lord/soul_render)"
	return ""

func _test_spot_r15d4() -> String:
	for i in range(BOARDS_PER_SLOT):
		var b := _load_board(15, 4, i)
		if b.units.size() != 5:
			return "r15 d4 b%d: expected 5 units, got %d" % [i, b.units.size()]
	return ""

func _test_spot_r21d5() -> String:
	# Round 21 Legendary should reference at least one T5 boss
	var t5_ids := ["primal_titan", "doom_archon", "abyssal_warlord", "cinder_seraph",
		"nightmare_oni", "titan_engine", "apocalypse_engine",
		"nameless_horror", "abyssal_overmind", "lich_overlord", "death_warden",
		"storm_archon", "rimebound_jotun", "eternal_winter", "frostfang_dragon"]
	var found_t5: bool = false
	for i in range(BOARDS_PER_SLOT):
		var b := _load_board(21, 5, i)
		if b == null: return "r21 d5 b%d failed" % i
		for u in b.units:
			if u.unit_id in t5_ids:
				found_t5 = true
				break
	if not found_t5:
		return "r21 d5 should contain a T5 boss"
	return ""

func _test_spot_r27d5() -> String:
	for i in range(BOARDS_PER_SLOT):
		var b := _load_board(27, 5, i)
		if b == null: return "r27 d5 b%d failed" % i
		if b.units.size() < 7:
			return "r27 d5 b%d: expected ≥ 7 units (Endgame), got %d" \
				% [i, b.units.size()]
	return ""
