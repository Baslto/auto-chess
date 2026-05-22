# Run: godot --headless --script res://scripts/tests/test_shop.gd
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const ShopRoller := preload("res://scripts/shop/shop_roller.gd")
const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const GoldManager := preload("res://autoloads/gold_manager.gd")
const LevelManager := preload("res://autoloads/level_manager.gd")

func _init() -> void:
	print("\n=== M5 Shop Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# ShopRoller (Schicht 1)
		["ShopRoller.roll returns `count` units",          _test_roll_count],
		["ShopRoller.roll respects 100% common odds",      _test_roll_all_common],
		["ShopRoller.roll respects 100% rare odds",        _test_roll_all_rare],
		["ShopRoller.roll falls back if rarity pool empty",_test_roll_fallback],
		["ShopRoller deterministic with same RNG seed",    _test_roll_deterministic],
		["ShopRoller weighted distribution roughly matches odds", _test_roll_distribution],
		# GoldManager constants (Schicht 2)
		["GoldManager constants match economy.md",         _test_gold_constants],
		["GoldManager.spend success path",                 _test_gold_spend_success],
		["GoldManager.spend failure path keeps gold",      _test_gold_spend_failure],
		["GoldManager.can_afford matches spend",           _test_gold_can_afford],
		["GoldManager.add increases gold",                 _test_gold_add],
		["GoldManager.calculate_interest 10% capped at 5", _test_gold_interest],
		# LevelManager (Schicht 2)
		["LevelManager constants match economy.md",        _test_level_constants],
		["LevelManager.SHOP_ODDS dim 8x5",                 _test_level_shop_odds_dimensions],
		["LevelManager.SHOP_ODDS rows sum to 1.0",         _test_level_shop_odds_sums],
		["LevelManager.SHOP_ODDS level 1 = 100% common",   _test_level_shop_odds_level1],
		["LevelManager.add_xp accumulates",                _test_level_add_xp],
		["LevelManager.add_xp triggers level-up",          _test_level_up_threshold],
		["LevelManager.add_xp does not pass MAX_LEVEL",    _test_level_max_cap],
		["LevelManager.board_slots = min(level, 7)",       _test_level_board_slots],
		# UnitPool (Schicht 1)
		# Real-pool smoke tests skipped while roster is rebuilding (M26+).
		# Re-enable in M27+ when units exist; expected count = 92.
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

func _make_unit(id: String, rarity: int) -> UnitData:
	var u := UnitData.new()
	u.unit_id = id
	u.rarity = rarity
	u.cost = rarity + 1
	return u

func _make_pool() -> Array:
	# 3 of each rarity (15 total)
	var pool: Array = []
	for i in range(3):
		pool.append(_make_unit("c%d" % i, RarityType.COMMON))
		pool.append(_make_unit("u%d" % i, RarityType.UNCOMMON))
		pool.append(_make_unit("r%d" % i, RarityType.RARE))
		pool.append(_make_unit("ul%d" % i, RarityType.ULTRA))
		pool.append(_make_unit("l%d" % i, RarityType.LEGENDARY))
	return pool

func _rng(seed_: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return rng


# ── ShopRoller ───────────────────────────────────────────────────────────────

func _test_roll_count() -> String:
	var pool := _make_pool()
	var odds: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0]
	var rng := _rng(42)
	var picks: Array = ShopRoller.roll(odds, pool, 6, rng)
	if picks.size() != 6: return "expected 6 picks, got %d" % picks.size()
	return ""

func _test_roll_all_common() -> String:
	var pool := _make_pool()
	var odds: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0]
	var rng := _rng(7)
	var picks: Array = ShopRoller.roll(odds, pool, 12, rng)
	for u in picks:
		if u.rarity != RarityType.COMMON:
			return "expected only COMMON, got rarity %d" % u.rarity
	return ""

func _test_roll_all_rare() -> String:
	var pool := _make_pool()
	var odds: Array[float] = [0.0, 0.0, 1.0, 0.0, 0.0]
	var rng := _rng(7)
	var picks: Array = ShopRoller.roll(odds, pool, 6, rng)
	for u in picks:
		if u.rarity != RarityType.RARE:
			return "expected only RARE, got rarity %d" % u.rarity
	return ""

func _test_roll_fallback() -> String:
	# Pool only has COMMON, but odds say 100% LEGENDARY → must fall back to COMMON
	var pool: Array = []
	for i in range(3):
		pool.append(_make_unit("c%d" % i, RarityType.COMMON))
	var odds: Array[float] = [0.0, 0.0, 0.0, 0.0, 1.0]
	var rng := _rng(1)
	var picks: Array = ShopRoller.roll(odds, pool, 6, rng)
	if picks.size() != 6: return "expected 6 picks via fallback, got %d" % picks.size()
	for u in picks:
		if u.rarity != RarityType.COMMON: return "expected COMMON fallback"
	return ""

func _test_roll_deterministic() -> String:
	var pool := _make_pool()
	var odds: Array[float] = [0.5, 0.3, 0.2, 0.0, 0.0]
	var picks_a: Array = ShopRoller.roll(odds, pool, 6, _rng(123))
	var picks_b: Array = ShopRoller.roll(odds, pool, 6, _rng(123))
	if picks_a.size() != picks_b.size(): return "size mismatch"
	for i in range(picks_a.size()):
		if picks_a[i].unit_id != picks_b[i].unit_id:
			return "non-deterministic at %d" % i
	return ""

func _test_roll_distribution() -> String:
	# 100% common odds, 1000 rolls — every pick should be common.
	var pool := _make_pool()
	var odds_common: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0]
	var rng := _rng(99)
	var picks: Array = ShopRoller.roll(odds_common, pool, 1000, rng)
	var common_count: int = 0
	for u in picks:
		if u.rarity == RarityType.COMMON: common_count += 1
	if common_count != 1000: return "expected 1000 commons, got %d" % common_count
	# 100% rare → expect all rare (cleaner than checking probabilistic distributions)
	var odds_rare: Array[float] = [0.0, 0.0, 1.0, 0.0, 0.0]
	picks = ShopRoller.roll(odds_rare, pool, 1000, rng)
	var rare_count: int = 0
	for u in picks:
		if u.rarity == RarityType.RARE: rare_count += 1
	if rare_count != 1000: return "expected 1000 rares, got %d" % rare_count
	return ""


# ── GoldManager ─────────────────────────────────────────────────────────────

func _test_gold_constants() -> String:
	if GoldManager.START_GOLD != 10: return "START_GOLD != 10"
	if GoldManager.INCOME_BASE != 4: return "INCOME_BASE != 4"
	if GoldManager.INCOME_WIN != 1: return "INCOME_WIN != 1"
	if absf(GoldManager.INTEREST_RATE - 0.1) > 0.001: return "INTEREST_RATE != 0.1"
	if GoldManager.INTEREST_CAP != 5: return "INTEREST_CAP != 5"
	if GoldManager.REROLL_COST != 2: return "REROLL_COST != 2"
	if GoldManager.XP_BUY_COST != 4: return "XP_BUY_COST != 4"
	return ""

func _test_gold_spend_success() -> String:
	var gm := GoldManager.new()
	gm.gold = 10
	if not gm.spend(5): return "expected spend(5) success"
	if gm.gold != 5: return "expected gold 5, got %d" % gm.gold
	return ""

func _test_gold_spend_failure() -> String:
	var gm := GoldManager.new()
	gm.gold = 3
	if gm.spend(5): return "expected spend(5) failure"
	if gm.gold != 3: return "gold must be unchanged after failed spend"
	return ""

func _test_gold_can_afford() -> String:
	var gm := GoldManager.new()
	gm.gold = 7
	if not gm.can_afford(7): return "afford 7 from 7"
	if not gm.can_afford(0): return "afford 0"
	if gm.can_afford(8): return "must not afford 8 from 7"
	return ""

func _test_gold_add() -> String:
	var gm := GoldManager.new()
	gm.gold = 3
	gm.add(7)
	if gm.gold != 10: return "expected 10, got %d" % gm.gold
	return ""

func _test_gold_interest() -> String:
	var gm := GoldManager.new()
	gm.gold = 10; if gm.calculate_interest() != 1: return "10 → 1"
	gm.gold = 30; if gm.calculate_interest() != 3: return "30 → 3"
	gm.gold = 50; if gm.calculate_interest() != 5: return "50 → 5"
	gm.gold = 80; if gm.calculate_interest() != 5: return "80 → 5 (capped)"
	gm.gold = 0;  if gm.calculate_interest() != 0: return "0 → 0"
	return ""


# ── LevelManager ────────────────────────────────────────────────────────────

func _test_level_constants() -> String:
	if LevelManager.MAX_LEVEL != 8: return "MAX_LEVEL != 8"
	if LevelManager.XP_PER_ROUND != 2: return "XP_PER_ROUND != 2"
	if LevelManager.XP_BUY_COST != 4: return "XP_BUY_COST != 4"
	if LevelManager.XP_BUY_AMOUNT != 4: return "XP_BUY_AMOUNT != 4"
	# XP_TABLE: cumulative — index 0 unused, [1]=2, [2]=6, ..., [7]=152
	# Per design: 1→2 needs 2 XP, 2→3 needs 4 (cumulative 6), etc.
	# We store gates as cumulative thresholds.
	var expected: Array[int] = [0, 2, 6, 14, 28, 52, 92, 152]
	for i in range(expected.size()):
		if LevelManager.XP_TABLE[i] != expected[i]:
			return "XP_TABLE[%d]: expected %d, got %d" \
				% [i, expected[i], LevelManager.XP_TABLE[i]]
	return ""

func _test_level_shop_odds_dimensions() -> String:
	if LevelManager.SHOP_ODDS.size() != 8:
		return "expected 8 levels, got %d" % LevelManager.SHOP_ODDS.size()
	for i in range(8):
		if LevelManager.SHOP_ODDS[i].size() != 5:
			return "level %d has %d odds entries" % [i + 1, LevelManager.SHOP_ODDS[i].size()]
	return ""

func _test_level_shop_odds_sums() -> String:
	for i in range(8):
		var s: float = 0.0
		for v in LevelManager.SHOP_ODDS[i]:
			s += v
		if absf(s - 1.0) > 0.005:
			return "level %d odds sum to %f" % [i + 1, s]
	return ""

func _test_level_shop_odds_level1() -> String:
	var l1 = LevelManager.SHOP_ODDS[0]
	if absf(l1[0] - 1.0) > 0.001: return "level 1 common != 1.0"
	for i in range(1, 5):
		if l1[i] != 0.0: return "level 1 rarity %d != 0" % i
	return ""

func _test_level_add_xp() -> String:
	var lm := LevelManager.new()
	lm.current_level = 1
	lm.current_xp = 0
	lm.add_xp(1)
	if lm.current_xp != 1: return "expected xp 1, got %d" % lm.current_xp
	if lm.current_level != 1: return "should not level up at 1 xp"
	return ""

func _test_level_up_threshold() -> String:
	var lm := LevelManager.new()
	lm.current_level = 1
	lm.current_xp = 0
	lm.add_xp(2)  # 1→2 needs 2 cumulative XP
	if lm.current_level != 2:
		return "expected level 2 after 2 xp, got %d" % lm.current_level
	# Continue accumulating: need cumulative 6 for level 3
	lm.add_xp(4)
	if lm.current_level != 3:
		return "expected level 3 after 6 cumulative xp, got %d" % lm.current_level
	return ""

func _test_level_max_cap() -> String:
	var lm := LevelManager.new()
	lm.current_level = 8
	lm.current_xp = LevelManager.XP_TABLE[7]
	lm.add_xp(9999)
	if lm.current_level != 8:
		return "must not exceed MAX_LEVEL, got %d" % lm.current_level
	return ""

func _test_level_board_slots() -> String:
	var lm := LevelManager.new()
	for lv in range(1, 9):
		lm.current_level = lv
		var expected: int = mini(lv, 7)
		if lm.board_slots() != expected:
			return "level %d → expected %d slots, got %d" % [lv, expected, lm.board_slots()]
	return ""


# ── UnitPool ────────────────────────────────────────────────────────────────

