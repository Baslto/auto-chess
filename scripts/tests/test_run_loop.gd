# Run: godot --headless --script res://scripts/tests/test_run_loop.gd
extends SceneTree

const RoundType := preload("res://scripts/data/round_type.gd")
const RoundPhase := preload("res://scripts/data/round_phase.gd")
const StarterPicker := preload("res://scripts/run/starter_picker.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const GameManager := preload("res://autoloads/game_manager.gd")
const PrestigeManager := preload("res://autoloads/prestige_manager.gd")

# RunController integration tests were attempted but the SceneTree main loop
# isn't running in --script mode: add_child(rc) does not actually put rc in
# the tree, @onready vars stay null, and "/root/X" paths don't resolve. The
# wiring inside report_battle_result is small (~30 lines) and reviewed
# manually; the per-manager tests below cover all underlying logic.

func _init() -> void:
	print("\n=== M6 Run Loop Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Schicht 1: RoundType
		["RoundType: round 1, 2 are PvE",                  _test_round_type_pve_start],
		["RoundType: rounds 3, 4, 5 are PvP",              _test_round_type_pvp_345],
		["RoundType: round 6, 9, 12 are PvE",              _test_round_type_pve_six_nine],
		["RoundType: rounds 7, 8, 10, 11 are PvP",         _test_round_type_pvp_in_between],
		# Schicht 1: StarterPicker
		["StarterPicker filters to rarity ≤ RARE",         _test_starter_filters_rarity],
		["StarterPicker deterministic with seed",          _test_starter_deterministic],
		["StarterPicker returns null on empty pool",       _test_starter_empty_pool],
		# real-pool smoke skipped while roster rebuilds (M26+); reinstate in M27+
		# Schicht 2: GameManager
		["GameManager initial state",                      _test_gm_initial_state],
		["GameManager.get_round_type proxies RoundType",   _test_gm_get_round_type],
		["GameManager.advance_round increments + emits",   _test_gm_advance_round],
		["GameManager.record_win increments wins",         _test_gm_record_win],
		["GameManager.record_win emits wins_changed",      _test_gm_wins_changed_signal],
		["GameManager.is_run_won at MAX_WINS",             _test_gm_is_run_won],
		["GameManager.enter_phase emits start + end",      _test_gm_enter_phase_signals],
		["GameManager.enter_phase same phase = no emit",   _test_gm_enter_same_phase],
		["GameManager.enter_phase force=true re-emits started", _test_gm_enter_force],
		["GameManager.reset_for_new_run",                  _test_gm_reset],
		# Schicht 2: PrestigeManager
		["PrestigeManager constants",                      _test_pm_constants],
		["PrestigeManager initial state = 15",             _test_pm_initial],
		["PrestigeManager.lose_prestige subtracts round",  _test_pm_lose],
		["PrestigeManager.is_run_lost when ≤ 0",           _test_pm_is_lost],
		["PrestigeManager fires run_lost when crossing 0", _test_pm_run_lost_signal],
		["PrestigeManager scenario: design example",       _test_pm_scenario],
		["PrestigeManager.reset_for_new_run",              _test_pm_reset],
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

func _rng(seed_: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return rng


# ── RoundType ────────────────────────────────────────────────────────────────

func _test_round_type_pve_start() -> String:
	if RoundType.for_round(1) != RoundType.PVE: return "round 1 should be PvE"
	if RoundType.for_round(2) != RoundType.PVE: return "round 2 should be PvE"
	return ""

func _test_round_type_pvp_345() -> String:
	for r in [3, 4, 5]:
		if RoundType.for_round(r) != RoundType.PVP:
			return "round %d expected PvP" % r
	return ""

func _test_round_type_pve_six_nine() -> String:
	for r in [6, 9, 12, 15, 18]:
		if RoundType.for_round(r) != RoundType.PVE:
			return "round %d expected PvE" % r
	return ""

func _test_round_type_pvp_in_between() -> String:
	for r in [7, 8, 10, 11, 13, 14]:
		if RoundType.for_round(r) != RoundType.PVP:
			return "round %d expected PvP" % r
	return ""


# ── StarterPicker ────────────────────────────────────────────────────────────

func _test_starter_filters_rarity() -> String:
	var pool: Array = [
		_make_unit("c", RarityType.COMMON),
		_make_unit("u", RarityType.UNCOMMON),
		_make_unit("r", RarityType.RARE),
		_make_unit("ul", RarityType.ULTRA),
		_make_unit("le", RarityType.LEGENDARY),
	]
	# Run many trials — none should ever return Ultra/Legendary.
	for i in range(50):
		var pick: UnitData = StarterPicker.pick(pool, _rng(i))
		if pick == null:
			return "got null pick"
		if pick.rarity > RarityType.RARE:
			return "trial %d: picked rarity %d (should be ≤ RARE)" % [i, pick.rarity]
	return ""

func _test_starter_deterministic() -> String:
	var pool: Array = [
		_make_unit("c1", RarityType.COMMON),
		_make_unit("c2", RarityType.COMMON),
		_make_unit("u1", RarityType.UNCOMMON),
		_make_unit("r1", RarityType.RARE),
	]
	var a: UnitData = StarterPicker.pick(pool, _rng(42))
	var b: UnitData = StarterPicker.pick(pool, _rng(42))
	if a.unit_id != b.unit_id: return "non-deterministic"
	return ""

func _test_starter_empty_pool() -> String:
	var pick: UnitData = StarterPicker.pick([], _rng(0))
	if pick != null: return "expected null on empty pool"
	# Pool with only Ultra/Legendary → no eligible
	var pool: Array = [_make_unit("ul", RarityType.ULTRA), _make_unit("le", RarityType.LEGENDARY)]
	pick = StarterPicker.pick(pool, _rng(0))
	if pick != null: return "expected null when no rarity ≤ RARE in pool"
	return ""

# ── GameManager ──────────────────────────────────────────────────────────────

func _test_gm_initial_state() -> String:
	var gm := GameManager.new()
	if gm.current_round != 1: return "current_round != 1"
	if gm.wins != 0: return "wins != 0"
	if gm.current_phase != RoundPhase.PRE_ROUND_SPECIAL:
		return "initial phase != PRE_ROUND_SPECIAL"
	if GameManager.MAX_WINS != 10: return "MAX_WINS != 10"
	return ""

func _test_gm_get_round_type() -> String:
	var gm := GameManager.new()
	if gm.get_round_type(1) != RoundType.PVE: return "round 1 wrong"
	if gm.get_round_type(6) != RoundType.PVE: return "round 6 wrong"
	if gm.get_round_type(7) != RoundType.PVP: return "round 7 wrong"
	return ""

func _test_gm_advance_round() -> String:
	var gm := GameManager.new()
	# GDScript lambdas capture primitives by value — use a Dictionary so the
	# outer scope sees the mutation.
	var captured: Dictionary = {"round": -1, "type": -1}
	gm.round_started.connect(func(r, t):
		captured["round"] = r
		captured["type"] = t)
	gm.advance_round()
	if gm.current_round != 2: return "current_round != 2 after advance"
	if captured["round"] != 2: return "round_started signal didn't fire with round=2"
	if captured["type"] != RoundType.PVE: return "round_started type incorrect"
	return ""

func _test_gm_record_win() -> String:
	var gm := GameManager.new()
	gm.record_win()
	gm.record_win()
	if gm.wins != 2: return "wins expected 2, got %d" % gm.wins
	return ""

func _test_gm_wins_changed_signal() -> String:
	var gm := GameManager.new()
	var captured: Dictionary = {"value": -1}
	gm.wins_changed.connect(func(v): captured["value"] = v)
	gm.record_win()
	if captured["value"] != 1: return "expected wins_changed(1), got %d" % captured["value"]
	gm.record_win()
	if captured["value"] != 2: return "expected wins_changed(2), got %d" % captured["value"]
	return ""

func _test_gm_is_run_won() -> String:
	var gm := GameManager.new()
	if gm.is_run_won(): return "should not be won at start"
	gm.wins = 9
	if gm.is_run_won(): return "9 wins != won"
	gm.wins = 10
	if not gm.is_run_won(): return "10 wins should be won"
	return ""

func _test_gm_enter_phase_signals() -> String:
	var gm := GameManager.new()
	var captured: Dictionary = {"ended": -1, "started": -1}
	gm.phase_ended.connect(func(p): captured["ended"] = p)
	gm.phase_started.connect(func(p): captured["started"] = p)
	gm.enter_phase(RoundPhase.PRE_ROUND)
	if captured["ended"] != RoundPhase.PRE_ROUND_SPECIAL:
		return "phase_ended expected PRE_ROUND_SPECIAL, got %d" % captured["ended"]
	if captured["started"] != RoundPhase.PRE_ROUND:
		return "phase_started expected PRE_ROUND, got %d" % captured["started"]
	if gm.current_phase != RoundPhase.PRE_ROUND:
		return "current_phase didn't update"
	return ""

func _test_gm_enter_same_phase() -> String:
	var gm := GameManager.new()
	var captured: Dictionary = {"fired": false}
	gm.phase_started.connect(func(_p): captured["fired"] = true)
	gm.phase_ended.connect(func(_p): captured["fired"] = true)
	gm.enter_phase(gm.current_phase)
	if captured["fired"]: return "no signal expected when entering same phase"
	return ""

func _test_gm_enter_force() -> String:
	# force=true re-emits phase_started even when entering the same phase, but
	# does NOT emit phase_ended (since the phase didn't actually end).
	var gm := GameManager.new()
	var captured: Dictionary = {"started": 0, "ended": 0}
	gm.phase_started.connect(func(_p): captured["started"] += 1)
	gm.phase_ended.connect(func(_p): captured["ended"] += 1)
	gm.enter_phase(gm.current_phase, true)
	if captured["started"] != 1:
		return "expected 1 started emit with force, got %d" % captured["started"]
	if captured["ended"] != 0:
		return "expected 0 ended emits, got %d" % captured["ended"]
	return ""


func _test_gm_reset() -> String:
	var gm := GameManager.new()
	gm.current_round = 7
	gm.wins = 5
	gm.current_phase = RoundPhase.PVP_ROUND
	var run_id_before: int = gm.current_run_id
	gm.reset_for_new_run()
	if gm.current_round != 1: return "round not reset"
	if gm.wins != 0: return "wins not reset"
	if gm.current_phase != RoundPhase.PRE_ROUND_SPECIAL: return "phase not reset"
	if gm.current_run_id != run_id_before + 1: return "run_id should increment"
	return ""


# ── PrestigeManager ──────────────────────────────────────────────────────────

func _test_pm_constants() -> String:
	if PrestigeManager.START_PRESTIGE != 15: return "START_PRESTIGE != 15"
	if PrestigeManager.MAX_PRESTIGE != 15: return "MAX_PRESTIGE != 15"
	return ""

func _test_pm_initial() -> String:
	var pm := PrestigeManager.new()
	if pm.prestige != 15: return "initial prestige != 15"
	if pm.is_run_lost(): return "run should not be lost initially"
	return ""

func _test_pm_lose() -> String:
	# Loss = 1 + max(0, round - 2). R3 → 2, R4 → 3.
	var pm := PrestigeManager.new()
	pm.lose_prestige(3)
	if pm.prestige != 13: return "expected 13, got %d" % pm.prestige
	pm.lose_prestige(4)
	if pm.prestige != 10: return "expected 10, got %d" % pm.prestige
	return ""

func _test_pm_is_lost() -> String:
	var pm := PrestigeManager.new()
	pm.prestige = 1
	if pm.is_run_lost(): return "1 prestige is not lost"
	pm.prestige = 0
	if not pm.is_run_lost(): return "0 prestige should be lost"
	pm.prestige = -3
	if not pm.is_run_lost(): return "-3 should be lost"
	return ""

func _test_pm_run_lost_signal() -> String:
	# R10 loss = 9. Start 15 → 6 (not lost). Second R10 → -3 (lost).
	var pm := PrestigeManager.new()
	var captured: Dictionary = {"fired": false}
	pm.run_lost.connect(func(): captured["fired"] = true)
	pm.lose_prestige(10)
	if captured["fired"]: return "run_lost should not fire at prestige > 0"
	pm.lose_prestige(10)
	if not captured["fired"]: return "run_lost should fire when crossing 0"
	return ""

func _test_pm_scenario() -> String:
	# Design example: starts 15, loses R3 (-2), R4 (-3), R5 (-4), R7 (-6).
	var pm := PrestigeManager.new()
	pm.lose_prestige(3); if pm.prestige != 13: return "after r3: %d" % pm.prestige
	pm.lose_prestige(4); if pm.prestige != 10: return "after r4: %d" % pm.prestige
	pm.lose_prestige(5); if pm.prestige != 6:  return "after r5: %d" % pm.prestige
	# round 6 PvE — no prestige loss (caller simply doesn't call lose_prestige)
	pm.lose_prestige(7); if pm.prestige != 0:  return "after r7: %d" % pm.prestige
	if not pm.is_run_lost(): return "should be lost at 0"
	return ""

func _test_pm_reset() -> String:
	var pm := PrestigeManager.new()
	pm.prestige = -5
	pm.reset_for_new_run()
	if pm.prestige != 15: return "expected 15 after reset, got %d" % pm.prestige
	return ""

