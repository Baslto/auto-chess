# Run: godot --headless --script res://scripts/tests/test_economy.gd
extends SceneTree

const GoldManager := preload("res://autoloads/gold_manager.gd")
const LevelManager := preload("res://autoloads/level_manager.gd")
const StreakManager := preload("res://autoloads/streak_manager.gd")

func _init() -> void:
	print("\n=== M9 Economy Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# StreakManager basics
		["StreakManager initial streak = 0",                  _test_streak_initial],
		["StreakManager.record_pvp_result(true) increments",  _test_streak_win],
		["StreakManager.record_pvp_result(false) resets",     _test_streak_loss],
		["StreakManager streak survives consecutive wins",    _test_streak_consecutive],
		["StreakManager.streak_changed signal fires",         _test_streak_signal],
		["StreakManager.reset_for_new_run",                   _test_streak_reset],
		# Streak bonus formula
		["bonus_for_streak: 0..1 → 0",                        _test_bonus_low],
		["bonus_for_streak: 2 → +1",                          _test_bonus_two],
		["bonus_for_streak: 3..4 → +2",                       _test_bonus_three_four],
		["bonus_for_streak: 5+ → +3 (cap)",                   _test_bonus_five_plus],
		# GoldManager round-income (re-tested at integration level)
		["award_round_income: order interest → base → win → streak", _test_income_order],
		["award_round_income: PvE win adds base only (no win/streak from PvE)", _test_income_pve],
		["award_round_income: PvP loss adds base only",       _test_income_loss],
		["award_round_income: streak 5+ adds +3",             _test_income_streak_cap],
		["award_round_income: interest cap respected",        _test_income_interest_cap],
		# Multi-round scenario
		["scenario: 3 rounds, hold gold, see compounding",    _test_scenario_compounding],
		["scenario: 5-win streak income > 0-win loss income", _test_scenario_streak_dominates],
		# XP economy (cross-check with M5)
		["XP buy: 4 gold → +4 xp",                            _test_xp_buy],
		["XP table cumulative thresholds",                    _test_xp_thresholds],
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


# ── StreakManager ───────────────────────────────────────────────────────────

func _test_streak_initial() -> String:
	var sm := StreakManager.new()
	if sm.current_streak != 0: return "expected 0, got %d" % sm.current_streak
	return ""

func _test_streak_win() -> String:
	var sm := StreakManager.new()
	sm.record_pvp_result(true)
	if sm.current_streak != 1: return "after 1 win expected 1"
	sm.record_pvp_result(true)
	if sm.current_streak != 2: return "after 2 wins expected 2"
	return ""

func _test_streak_loss() -> String:
	var sm := StreakManager.new()
	sm.record_pvp_result(true)
	sm.record_pvp_result(true)
	sm.record_pvp_result(true)
	sm.record_pvp_result(false)
	if sm.current_streak != 0: return "loss must reset to 0, got %d" % sm.current_streak
	return ""

func _test_streak_consecutive() -> String:
	var sm := StreakManager.new()
	for i in range(8):
		sm.record_pvp_result(true)
	if sm.current_streak != 8: return "expected 8 after 8 wins, got %d" % sm.current_streak
	return ""

func _test_streak_signal() -> String:
	var sm := StreakManager.new()
	var captured: Dictionary = {"value": -1}
	sm.streak_changed.connect(func(v): captured["value"] = v)
	sm.record_pvp_result(true)
	if captured["value"] != 1: return "expected signal with 1"
	sm.record_pvp_result(false)
	if captured["value"] != 0: return "expected signal with 0 after loss"
	return ""

func _test_streak_reset() -> String:
	var sm := StreakManager.new()
	sm.current_streak = 5
	sm.reset_for_new_run()
	if sm.current_streak != 0: return "expected 0 after reset"
	return ""


# ── Bonus formula ───────────────────────────────────────────────────────────

func _test_bonus_low() -> String:
	if StreakManager.bonus_for_streak(0) != 0: return "0 → 0"
	if StreakManager.bonus_for_streak(1) != 0: return "1 → 0"
	return ""

func _test_bonus_two() -> String:
	if StreakManager.bonus_for_streak(2) != 1: return "2 → 1"
	return ""

func _test_bonus_three_four() -> String:
	if StreakManager.bonus_for_streak(3) != 2: return "3 → 2"
	if StreakManager.bonus_for_streak(4) != 2: return "4 → 2"
	return ""

func _test_bonus_five_plus() -> String:
	for s in [5, 6, 10, 100]:
		if StreakManager.bonus_for_streak(s) != 3:
			return "%d → expected 3" % s
	return ""


# ── GoldManager round income ────────────────────────────────────────────────

func _test_income_order() -> String:
	var gm := GoldManager.new()
	gm.gold = 30
	# Interest = 3 (10% of 30); base = 4; win = 1; streak_bonus(2) = 1
	# Final = 30 + 3 + 4 + 1 + 1 = 39
	gm.award_round_income(true, StreakManager.bonus_for_streak(2))
	if gm.gold != 39:
		return "expected 39, got %d" % gm.gold
	return ""

func _test_income_pve() -> String:
	# PvE: caller passes won=false (no PvP win) and streak_bonus=0 (PvE doesn't
	# touch streak per economy.md).
	var gm := GoldManager.new()
	gm.gold = 10
	gm.award_round_income(false, 0)
	# interest=1, base=4, no win, no streak → 10+1+4 = 15
	if gm.gold != 15:
		return "expected 15, got %d" % gm.gold
	return ""

func _test_income_loss() -> String:
	var gm := GoldManager.new()
	gm.gold = 5
	# Lost PvP: streak resets at caller side → bonus=0.
	gm.award_round_income(false, 0)
	# interest=0 (5*0.1=0.5 → floor 0), base=4
	if gm.gold != 9:
		return "expected 9, got %d" % gm.gold
	return ""

func _test_income_streak_cap() -> String:
	var gm := GoldManager.new()
	gm.gold = 0
	gm.award_round_income(true, StreakManager.bonus_for_streak(7))
	# 0 + 0 + 4 + 1 + 3 = 8
	if gm.gold != 8:
		return "expected 8 with streak 7, got %d" % gm.gold
	return ""

func _test_income_interest_cap() -> String:
	var gm := GoldManager.new()
	gm.gold = 80
	gm.award_round_income(false, 0)
	# interest = min(80*0.1, 5) = 5; base = 4; total = 89
	if gm.gold != 89:
		return "expected 89 (interest capped at 5), got %d" % gm.gold
	return ""


# ── Scenarios ───────────────────────────────────────────────────────────────

func _test_scenario_compounding() -> String:
	# Start with 20 gold, no spend, win 3 PvP rounds with growing streak.
	var gm := GoldManager.new()
	var sm := StreakManager.new()
	gm.gold = 20
	# Round 1 win: streak 1 → bonus 0
	sm.record_pvp_result(true)
	gm.award_round_income(true, StreakManager.bonus_for_streak(sm.current_streak))
	# 20 + 2 (interest) + 4 (base) + 1 (win) + 0 = 27
	if gm.gold != 27: return "after round 1: %d" % gm.gold
	# Round 2 win: streak 2 → bonus 1
	sm.record_pvp_result(true)
	gm.award_round_income(true, StreakManager.bonus_for_streak(sm.current_streak))
	# 27 + 2 + 4 + 1 + 1 = 35
	if gm.gold != 35: return "after round 2: %d" % gm.gold
	# Round 3 win: streak 3 → bonus 2
	sm.record_pvp_result(true)
	gm.award_round_income(true, StreakManager.bonus_for_streak(sm.current_streak))
	# 35 + 3 + 4 + 1 + 2 = 45
	if gm.gold != 45: return "after round 3: %d" % gm.gold
	return ""

func _test_scenario_streak_dominates() -> String:
	# Player A: 5-win streak, starts at 0 gold
	var a := GoldManager.new()
	a.gold = 0
	for i in range(5):
		# streak after this win: i+1
		a.award_round_income(true, StreakManager.bonus_for_streak(i + 1))
	# Player B: 5 losses, starts at 0 gold
	var b := GoldManager.new()
	b.gold = 0
	for i in range(5):
		b.award_round_income(false, 0)
	if a.gold <= b.gold:
		return "winner gold (%d) must exceed loser (%d)" % [a.gold, b.gold]
	return ""


# ── XP cross-check ──────────────────────────────────────────────────────────

func _test_xp_buy() -> String:
	if GoldManager.XP_BUY_COST != 4: return "XP_BUY_COST != 4"
	if LevelManager.XP_BUY_AMOUNT != 4: return "XP_BUY_AMOUNT != 4"
	return ""

func _test_xp_thresholds() -> String:
	# Cumulative thresholds per economy.md table.
	var expected: Array[int] = [0, 2, 6, 14, 28, 52, 92, 152]
	for i in range(expected.size()):
		if LevelManager.XP_TABLE[i] != expected[i]:
			return "XP_TABLE[%d] = %d, expected %d" \
				% [i, LevelManager.XP_TABLE[i], expected[i]]
	return ""
