# Run: godot --headless --script res://scripts/tests/test_ghost_pool.gd
extends SceneTree

const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostGenerator := preload("res://scripts/battle/ghost_generator.gd")
const GhostPoolManager := preload("res://autoloads/ghost_pool_manager.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const TEST_BASE := "user://ghosts_test/"

func _init() -> void:
	print("\n=== M7 Ghost Pool Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Resources
		["GhostUnit defaults",                            _test_ghost_unit_defaults],
		["GhostSnapshot defaults",                        _test_ghost_snapshot_defaults],
		# GhostGenerator
		["generate determinism: same seed = same board",  _test_gen_determinism],
		["generate marks run_id as -1 (synthetic)",       _test_gen_run_id_marker],
		["generate uses provided round number",           _test_gen_round_field],
		["generate unit count matches expected player level", _test_gen_unit_count_matches_level],
		["generate unit count grows with round",          _test_gen_unit_count_grows],
		["generate no Ultra/Legendary in early rounds",   _test_gen_no_high_rarity_early],
		["generate respects roster uniqueness",           _test_gen_no_duplicate_unit_ids],
		["generate places units within enemy rows 0-2",   _test_gen_placement_rows],
		["generate within col bounds",                    _test_gen_placement_cols],
		["generate has no duplicate positions",           _test_gen_no_duplicates],
		["generate caps board at 7 units",                _test_gen_max_units],
		["generate produces non-empty board for round 3+",_test_gen_non_empty],
		["generate level 1 in early rounds",              _test_gen_early_level_1],
		["generate levels scale up in late rounds",       _test_gen_late_level_higher],
		["generate tanks placed in frontline row 2",      _test_gen_tanks_frontline],
		["generate supports placed in backline row 0",    _test_gen_supports_backline],
		# GhostPoolManager
		["save_snapshot rejects empty board",             _test_save_rejects_empty],
		["save_snapshot writes correct path",             _test_save_writes_path],
		["_load_pool returns saved snapshots",            _test_load_pool_returns],
		["_load_pool excludes own run_id",                _test_load_excludes_self],
		["get_ghost_for_round falls back when pool small", _test_get_fallback_small_pool],
		["get_ghost_for_round draws from full pool",      _test_get_uses_pool],
		["get_ghost_for_round force_generator bypasses",  _test_get_force_generator],
		["MIN_POOL_SIZE = 5",                             _test_min_pool_size],
	]

	# Clean test directory before running
	_clear_test_dir()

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

	# Cleanup at end
	_clear_test_dir()

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make_pool() -> Array:
	# Compact, deterministic pool covering all rarities and costs 1-5.
	var pool: Array = []
	for r in range(5):  # COMMON..LEGENDARY
		for i in range(3):
			var u := UnitData.new()
			u.unit_id = "r%d_%d" % [r, i]
			u.rarity = r
			u.cost = r + 1
			pool.append(u)
	return pool

func _test_pool_manager() -> GhostPoolManager:
	var m := GhostPoolManager.new()
	m.base_path = TEST_BASE
	return m

func _make_snapshot(run_id: int, round_num: int, units: int = 2) -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = run_id
	s.round = round_num
	s.player_level = 1
	s.gold_remaining = 0
	for i in range(units):
		var gu := GhostUnit.new()
		gu.unit_id = "u%d" % i
		gu.board_pos = Vector2i(i, 0)
		s.board.append(gu)
	return s

func _clear_test_dir() -> void:
	_remove_recursive(TEST_BASE)

func _remove_recursive(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if d.current_is_dir():
			_remove_recursive(dir_path + name + "/")
		else:
			DirAccess.remove_absolute(dir_path + name)
		name = d.get_next()
	DirAccess.remove_absolute(dir_path)


# ── Resources ────────────────────────────────────────────────────────────────

func _test_ghost_unit_defaults() -> String:
	var u := GhostUnit.new()
	if u.unit_id != "": return "unit_id default"
	if u.instance_id != 0: return "instance_id default"
	if u.unit_level != 1: return "unit_level default"
	if u.board_pos != Vector2i.ZERO: return "board_pos default"
	return ""

func _test_ghost_snapshot_defaults() -> String:
	var s := GhostSnapshot.new()
	if s.run_id != 0: return "run_id default"
	if s.round != 1: return "round default"
	if s.player_level != 1: return "player_level default"
	if s.gold_remaining != 0: return "gold_remaining default"
	if not s.board.is_empty(): return "board default"
	return ""


# ── GhostGenerator ───────────────────────────────────────────────────────────

func _test_gen_determinism() -> String:
	var pool := _make_pool()
	var a: GhostSnapshot = GhostGenerator.generate(5, 12345, pool)
	var b: GhostSnapshot = GhostGenerator.generate(5, 12345, pool)
	if a.board.size() != b.board.size():
		return "size mismatch: %d vs %d" % [a.board.size(), b.board.size()]
	for i in range(a.board.size()):
		var ua: GhostUnit = a.board[i]
		var ub: GhostUnit = b.board[i]
		if ua.unit_id != ub.unit_id: return "unit %d id differs" % i
		if ua.board_pos != ub.board_pos: return "unit %d position differs" % i
	return ""

func _test_gen_run_id_marker() -> String:
	var pool := _make_pool()
	var s: GhostSnapshot = GhostGenerator.generate(3, 1, pool)
	if s.run_id != -1: return "expected run_id=-1, got %d" % s.run_id
	return ""

func _test_gen_round_field() -> String:
	var pool := _make_pool()
	var s: GhostSnapshot = GhostGenerator.generate(7, 2, pool)
	if s.round != 7: return "expected round 7, got %d" % s.round
	return ""

func _test_gen_unit_count_matches_level() -> String:
	# Unit count must mirror the expected player board size = expected level.
	# expected_level(round) = clamp(1 + round/2, 2, 8).
	var pool := _make_pool()
	var expected: Dictionary = {
		3: 2, 4: 3, 5: 3, 6: 4, 7: 4, 8: 5, 10: 6, 12: 7, 14: 8, 20: 7,
	}
	for round_num in expected.keys():
		var want: int = mini(expected[round_num], 7)
		for seed_val in range(5):
			var s: GhostSnapshot = GhostGenerator.generate(round_num, seed_val, pool)
			if s.board.size() != want:
				return "round %d seed %d: board size %d, expected %d" \
					% [round_num, seed_val, s.board.size(), want]
	return ""

func _test_gen_unit_count_grows() -> String:
	var pool := _make_pool()
	var s3: GhostSnapshot = GhostGenerator.generate(3, 1, pool)
	var s10: GhostSnapshot = GhostGenerator.generate(10, 1, pool)
	if s10.board.size() <= s3.board.size():
		return "round 10 (%d units) should exceed round 3 (%d units)" \
			% [s10.board.size(), s3.board.size()]
	return ""

func _test_gen_no_high_rarity_early() -> String:
	# At expected_level=2 (round 3), shop odds permit only COMMON/UNCOMMON.
	# At expected_level=3 (rounds 4-5), max rarity allowed is RARE.
	# No ULTRA/LEGENDARY may appear until round 6+ (expected_level >= 4).
	var pool := _make_pool()
	var by_id: Dictionary = {}
	for u in pool:
		by_id[u.unit_id] = u
	for round_num in [3, 4, 5]:
		var max_rarity_allowed: int = 1 if round_num == 3 else 2  # UNCOMMON / RARE
		for seed_val in range(40):
			var s: GhostSnapshot = GhostGenerator.generate(round_num, seed_val, pool)
			for gu in s.board:
				var u = by_id[gu.unit_id]
				if u.rarity > max_rarity_allowed:
					return "round %d seed %d: rarity %d exceeds cap %d" \
						% [round_num, seed_val, u.rarity, max_rarity_allowed]
	return ""

func _test_gen_no_duplicate_unit_ids() -> String:
	var pool := _make_pool()
	for seed_val in range(20):
		var s: GhostSnapshot = GhostGenerator.generate(12, seed_val, pool)
		var seen: Dictionary = {}
		for gu in s.board:
			if seen.has(gu.unit_id):
				return "duplicate unit_id %s at seed %d" % [gu.unit_id, seed_val]
			seen[gu.unit_id] = true
	return ""

func _test_gen_placement_rows() -> String:
	var pool := _make_pool()
	var s: GhostSnapshot = GhostGenerator.generate(8, 999, pool)
	for gu in s.board:
		if gu.board_pos.y < 0 or gu.board_pos.y > 2:
			return "unit row %d outside enemy rows 0-2" % gu.board_pos.y
	return ""

func _test_gen_placement_cols() -> String:
	var pool := _make_pool()
	var s: GhostSnapshot = GhostGenerator.generate(8, 999, pool)
	for gu in s.board:
		if gu.board_pos.x < 0 or gu.board_pos.x > 6:
			return "unit col %d outside grid 0-6" % gu.board_pos.x
	return ""

func _test_gen_no_duplicates() -> String:
	var pool := _make_pool()
	# Run many seeds — never see duplicate cells in any output.
	for seed_val in range(20):
		var s: GhostSnapshot = GhostGenerator.generate(8, seed_val, pool)
		var seen: Dictionary = {}
		for gu in s.board:
			var key: Vector2i = gu.board_pos
			if seen.has(key):
				return "duplicate cell (%d,%d) at seed %d" % [gu.board_pos.x, gu.board_pos.y, seed_val]
			seen[key] = true
	return ""

func _test_gen_max_units() -> String:
	var pool := _make_pool()
	# Very late round: budget plenty, but board still capped at 7.
	var s: GhostSnapshot = GhostGenerator.generate(50, 0, pool)
	if s.board.size() > 7: return "board size %d > 7" % s.board.size()
	return ""

func _test_gen_non_empty() -> String:
	var pool := _make_pool()
	for round_num in [3, 4, 5, 6, 10]:
		var s: GhostSnapshot = GhostGenerator.generate(round_num, 1, pool)
		if s.board.is_empty():
			return "round %d produced empty board" % round_num
	return ""

func _test_gen_early_level_1() -> String:
	var pool := _make_pool()
	# Rounds ≤ 7: unit_level cap is 1 — all units must be level 1.
	for round_num in [3, 4, 5, 6, 7]:
		for seed_val in range(10):
			var s: GhostSnapshot = GhostGenerator.generate(round_num, seed_val, pool)
			for gu in s.board:
				if gu.unit_level != 1:
					return "round %d seed %d: unit level %d (expected 1)" \
						% [round_num, seed_val, gu.unit_level]
	return ""

func _test_gen_late_level_higher() -> String:
	var pool := _make_pool()
	# Rounds 8-12: cap 2. Across many seeds at least one unit > level 1.
	for seed_val in range(20):
		var s: GhostSnapshot = GhostGenerator.generate(10, seed_val, pool)
		for gu in s.board:
			if gu.unit_level > 1:
				return ""
	return "round 10: no unit exceeded level 1 across 20 seeds"

func _test_gen_tanks_frontline() -> String:
	# Pool of only TANKs — all should land in row 2 (frontline).
	var pool: Array = []
	for i in range(5):
		var u := UnitData.new()
		u.unit_id = "tank_%d" % i
		u.role = RoleType.TANK
		u.cost = 1
		pool.append(u)
	for seed_val in range(5):
		var s: GhostSnapshot = GhostGenerator.generate(5, seed_val, pool)
		for gu in s.board:
			if gu.board_pos.y != 2:
				return "TANK at row %d (expected 2), seed %d" % [gu.board_pos.y, seed_val]
	return ""

func _test_gen_supports_backline() -> String:
	# Pool of only SUPPORTs — all should land in row 0 (backline).
	var pool: Array = []
	for i in range(5):
		var u := UnitData.new()
		u.unit_id = "sup_%d" % i
		u.role = RoleType.SUPPORT
		u.cost = 1
		pool.append(u)
	for seed_val in range(5):
		var s: GhostSnapshot = GhostGenerator.generate(5, seed_val, pool)
		for gu in s.board:
			if gu.board_pos.y != 0:
				return "SUPPORT at row %d (expected 0), seed %d" % [gu.board_pos.y, seed_val]
	return ""


# ── GhostPoolManager ────────────────────────────────────────────────────────

func _test_save_rejects_empty() -> String:
	var m := _test_pool_manager()
	var s := GhostSnapshot.new()
	s.run_id = 1
	s.round = 3
	# board is empty
	m.save_snapshot(s)
	# Verify nothing was written
	var dir := DirAccess.open(TEST_BASE + "round_3/")
	if dir == null:
		return ""  # directory doesn't even exist — perfect
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.ends_with(".tres") and name.contains("run_1"):
			return "empty snapshot was saved"
		name = dir.get_next()
	return ""

func _test_save_writes_path() -> String:
	var m := _test_pool_manager()
	var s := _make_snapshot(7, 3, 2)
	m.save_snapshot(s)
	var path := TEST_BASE + "round_3/run_7.tres"
	if not FileAccess.file_exists(path):
		return "expected file at %s" % path
	# Cleanup
	DirAccess.remove_absolute(path)
	return ""

func _test_load_pool_returns() -> String:
	_clear_test_dir()
	var m := _test_pool_manager()
	for run_id in [1, 2, 3]:
		m.save_snapshot(_make_snapshot(run_id, 4, 2))
	var pool: Array = m._load_pool(4, -1)  # don't exclude any
	if pool.size() != 3:
		return "expected 3 snapshots, got %d" % pool.size()
	return ""

func _test_load_excludes_self() -> String:
	_clear_test_dir()
	var m := _test_pool_manager()
	for run_id in [1, 2, 3]:
		m.save_snapshot(_make_snapshot(run_id, 5, 2))
	var pool: Array = m._load_pool(5, 2)  # exclude run 2
	if pool.size() != 2:
		return "expected 2 (excluded run 2), got %d" % pool.size()
	for s in pool:
		if s.run_id == 2: return "run 2 should be excluded"
	return ""

func _test_get_fallback_small_pool() -> String:
	_clear_test_dir()
	var m := _test_pool_manager()
	# Save 3 snapshots — below MIN_POOL_SIZE=5
	for run_id in [10, 11, 12]:
		m.save_snapshot(_make_snapshot(run_id, 6, 2))
	var ghost: GhostSnapshot = m.get_ghost_for_round(6, 99)
	if ghost.run_id != -1:
		return "expected fallback (run_id=-1), got %d" % ghost.run_id
	return ""

func _test_get_uses_pool() -> String:
	_clear_test_dir()
	var m := _test_pool_manager()
	# Save 5 snapshots — meets MIN_POOL_SIZE
	for run_id in [20, 21, 22, 23, 24]:
		m.save_snapshot(_make_snapshot(run_id, 7, 2))
	var ghost: GhostSnapshot = m.get_ghost_for_round(7, 99)
	# Should be one of the saved ones (run_id != -1)
	if ghost.run_id == -1:
		return "expected pool draw, got fallback"
	if not (ghost.run_id in [20, 21, 22, 23, 24]):
		return "drew unknown run_id %d" % ghost.run_id
	return ""

func _test_get_force_generator() -> String:
	_clear_test_dir()
	var m := _test_pool_manager()
	# Save 10 snapshots
	for run_id in range(30, 40):
		m.save_snapshot(_make_snapshot(run_id, 8, 2))
	var ghost: GhostSnapshot = m.get_ghost_for_round(8, 99, true)
	if ghost.run_id != -1:
		return "force_generator should yield synthetic, got run_id %d" % ghost.run_id
	return ""

func _test_min_pool_size() -> String:
	if GhostPoolManager.MIN_POOL_SIZE != 5:
		return "MIN_POOL_SIZE != 5, got %d" % GhostPoolManager.MIN_POOL_SIZE
	return ""
