# Run: godot --headless --script res://scripts/tests/test_battle.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

func _init() -> void:
	print("\n=== M1 Battle Simulation Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["grid constants 7x8, max_ticks 900",          _test_grid_constants],
		["sim_champion defaults",                       _test_sim_champion_defaults],
		["chebyshev distance",                          _test_chebyshev],
		["threat formula",                              _test_threat_formula],
		["take_damage absorbs shield first",            _test_take_damage_shield],
		["take_damage ignore_shield bypasses shield",   _test_take_damage_ignore_shield],
		["grant_mana caps at mana_cost",                _test_grant_mana_caps],
		["grant_mana noop when mana_cost=0",            _test_grant_mana_noop],
		["initial cooldown = action_cooldown_ticks",    _test_initial_cooldown],
		["death event fires when hp=0 at start",        _test_death_event_at_start],
		["battle ends when team1 wiped, winner=0",      _test_team1_wipe_winner_zero],
		["battle ends when team0 wiped, winner=1",      _test_team0_wipe_winner_one],
		["draw on timeout (winner=-1, ticks=900)",      _test_draw_on_timeout],
		["sim_index assigned in stable order",          _test_sim_index_order],
		["ACTION event when in range",                  _test_action_in_range],
		["MOVE event when out of range",                _test_move_out_of_range],
		["movement: ideal step direction",              _test_movement_ideal_step],
		["movement: collision avoidance via 8-neighbor", _test_movement_collision],
		["movement: stand still when surrounded",       _test_movement_stand_still],
		["movement: world-order tiebreaker N/E/S/W",    _test_movement_world_order],
		["targeting HIGHEST_THREAT",                    _test_targeting_highest_threat],
		["targeting LOWEST_THREAT",                     _test_targeting_lowest_threat],
		["targeting LOWEST_HP",                         _test_targeting_lowest_hp],
		["targeting NEAREST",                           _test_targeting_nearest],
		["movement target works with LOWEST_MAX_HP",    _test_move_target_lowest_max_hp],
		["movement target works with RANDOM",           _test_move_target_random],
		["movement target works with HIGHEST_DAMAGE",   _test_move_target_highest_damage],
		["DEBUG_IDLE fires when surrounded + out of range", _test_debug_idle_when_stuck],
		["DEBUG_IDLE does not fire for normal acting units", _test_debug_idle_quiet_for_healthy],
		["mana gain on action",                         _test_mana_gain_on_action],
		["mana gain on ally death",                     _test_mana_gain_ally_death],
		["BATTLE_END always emitted",                   _test_battle_end_always],
		["only one BATTLE_END emitted",                 _test_battle_end_unique],
		["dead units excluded from targeting",          _test_dead_units_not_targeted],
		["KeywordType: is_offensive / is_supportive",   _test_keyword_type_categories],
		["BattleResult survivor counts",                _test_survivor_counts],
		["action does not fire while stunned",          _test_stun_blocks_action],
		["no diagonal attack (Manhattan range)",         _test_no_diagonal_attack],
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

func _make_unit(id: String, team: int, col: int, row: int,
		hp: int = 100, cd: int = 1, range_: int = 1,
		tmode: int = TargetMode.HIGHEST_THREAT,
		base_threat: int = 6) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.team = team
	c.col = col
	c.row = row
	c.max_hp = hp
	c.hp = hp
	c.action_cooldown_ticks = cd
	c.attack_range = range_
	c.target_mode = tmode
	c.base_threat = base_threat
	return c

func _run_sim(t0: Array[SimChampion], t1: Array[SimChampion]) -> Array:
	var sim := BattleSimulation.new()
	sim.tick_scale = 1
	var result: BattleResult = sim.run(t0, t1)
	var events: Array[BattleEvent] = sim.get_events()
	return [sim, result, events]

func _first_action(events: Array, actor_id: String) -> BattleEvent:
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == actor_id:
			return ev
	return null


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_grid_constants() -> String:
	if BattleSimulation.GRID_COLS != 7:
		return "GRID_COLS expected 7, got %d" % BattleSimulation.GRID_COLS
	if BattleSimulation.GRID_ROWS != 6:
		return "GRID_ROWS expected 6, got %d" % BattleSimulation.GRID_ROWS
	if BattleSimulation.MAX_TICKS != 2400:
		return "MAX_TICKS expected 2400, got %d" % BattleSimulation.MAX_TICKS
	return ""

func _test_sim_champion_defaults() -> String:
	var c := SimChampion.new()
	if c.hp != 1: return "hp default != 1, got %d" % c.hp
	if c.shield != 0: return "shield default != 0"
	if c.mana_current != 0: return "mana_current default != 0"
	if c.mana_cost != 0: return "mana_cost default != 0"
	if c.target_mode != TargetMode.HIGHEST_THREAT:
		return "default target_mode != HIGHEST_THREAT"
	if c.stun_remaining != 0: return "stun_remaining default != 0"
	if not c.keywords.is_empty(): return "keywords default not empty"
	return ""

func _test_chebyshev() -> String:
	var c := SimChampion.new()
	c.col = 2; c.row = 3
	if c.chebyshev_dist(2, 3) != 0: return "self dist != 0"
	if c.chebyshev_dist(5, 3) != 3: return "horizontal dist != 3"
	if c.chebyshev_dist(2, 7) != 4: return "vertical dist != 4"
	if c.chebyshev_dist(5, 7) != 4: return "diagonal dist max != 4"
	if c.chebyshev_dist(0, 0) != 3: return "back-corner dist != 3"
	return ""

func _test_threat_formula() -> String:
	# threat = base_threat + 8/dist + 2*(hp/max_hp) + (2 if shield > 0)
	var c := SimChampion.new()
	c.max_hp = 100; c.hp = 100; c.shield = 0
	c.base_threat = 6
	c.col = 0; c.row = 0
	# dist=1 (adjacent): 6 + 8/1 + 2*(100/100) + 0 = 16
	var t := c.get_threat(1, 0)
	if absf(t - 16.0) > 0.001: return "expected 16.0, got %f" % t
	# dist=4: 6 + 8/4 + 2 + 0 = 10
	t = c.get_threat(4, 0)
	if absf(t - 10.0) > 0.001: return "expected 10.0, got %f" % t
	# with shield: +2
	c.shield = 1
	t = c.get_threat(1, 0)
	if absf(t - 18.0) > 0.001: return "expected 18.0 with shield, got %f" % t
	# half hp: 2*(50/100) = 1, so threat = 6 + 8 + 1 + 0 = 15
	c.shield = 0; c.hp = 50
	t = c.get_threat(1, 0)
	if absf(t - 15.0) > 0.001: return "expected 15.0 with half hp, got %f" % t
	# dist=0 → clamped to 1: 6 + 8 + 1 + 0 = 15
	t = c.get_threat(0, 0)
	if absf(t - 15.0) > 0.001: return "expected 15.0 dist=0 clamp, got %f" % t
	return ""

func _test_take_damage_shield() -> String:
	var c := SimChampion.new()
	c.max_hp = 100; c.hp = 100; c.shield = 30
	c.take_damage(20)
	if c.hp != 100: return "hp expected 100, got %d" % c.hp
	if c.shield != 10: return "shield expected 10, got %d" % c.shield
	c.take_damage(20)  # 10 absorbed by shield, 10 to hp
	if c.hp != 90: return "hp expected 90, got %d" % c.hp
	if c.shield != 0: return "shield expected 0, got %d" % c.shield
	return ""

func _test_take_damage_ignore_shield() -> String:
	var c := SimChampion.new()
	c.max_hp = 100; c.hp = 100; c.shield = 30
	c.take_damage(20, true)
	if c.shield != 30: return "shield should be untouched, got %d" % c.shield
	if c.hp != 80: return "hp expected 80, got %d" % c.hp
	return ""

func _test_grant_mana_caps() -> String:
	var c := SimChampion.new()
	c.mana_cost = 50
	c.grant_mana(30)
	if c.mana_current != 30: return "expected 30, got %d" % c.mana_current
	c.grant_mana(30)  # would be 60, caps at 50
	if c.mana_current != 50: return "expected cap 50, got %d" % c.mana_current
	return ""

func _test_grant_mana_noop() -> String:
	var c := SimChampion.new()
	c.mana_cost = 0
	c.grant_mana(30)
	if c.mana_current != 0:
		return "no-ability unit should not gain mana, got %d" % c.mana_current
	return ""

func _test_initial_cooldown() -> String:
	# action_cooldown_ticks=20 → first action exactly on tick 20.
	var p := _make_unit("p", 0, 3, 4, 100, 20, 99)
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION event for p"
	if ev.tick != 20: return "first action expected on tick 20, got %d" % ev.tick
	return ""

func _test_death_event_at_start() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 999, 1)
	var e := _make_unit("e", 1, 3, 3, 100, 999, 1)
	e.hp = 0
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var events: Array = data[2]
	for ev in events:
		if ev.type == BattleEvent.Type.DEATH and ev.actor_id == "e":
			if ev.tick != 1: return "death tick expected 1, got %d" % ev.tick
			return ""
	return "no DEATH event for 'e'"

func _test_team1_wipe_winner_zero() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 999, 999)
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	e.hp = 0
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var r: BattleResult = data[1]
	if r.winner_team != 0: return "expected winner=0, got %d" % r.winner_team
	return ""

func _test_team0_wipe_winner_one() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 999, 999)
	p.hp = 0
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var r: BattleResult = data[1]
	if r.winner_team != 1: return "expected winner=1, got %d" % r.winner_team
	return ""

func _test_draw_on_timeout() -> String:
	# Both teams take identical storm damage simultaneously → draw on storm-kill.
	var p := _make_unit("p", 0, 3, 4, 10000, 999, 999)
	var e := _make_unit("e", 1, 3, 3, 10000, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var r: BattleResult = data[1]
	if r.winner_team != -1: return "expected draw -1, got %d" % r.winner_team
	# Storm starts at tick 700 and scales — both units die in the same tick.
	if r.ticks_elapsed <= 700:
		return "expected ticks > 700 (post-storm), got %d" % r.ticks_elapsed
	return ""

func _test_sim_index_order() -> String:
	var p1 := _make_unit("p1", 0, 0, 4, 100, 999, 999)
	var p2 := _make_unit("p2", 0, 1, 4, 100, 999, 999)
	var e1 := _make_unit("e1", 1, 0, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p1, p2]
	var t1: Array[SimChampion] = [e1]
	var sim := BattleSimulation.new()
	sim.run(t0, t1)
	if p1.sim_index != 0: return "p1 sim_index expected 0, got %d" % p1.sim_index
	if p2.sim_index != 1: return "p2 sim_index expected 1, got %d" % p2.sim_index
	if e1.sim_index != 2: return "e1 sim_index expected 2, got %d" % e1.sim_index
	return ""

func _test_action_in_range() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION event for p"
	if ev.tick != 1: return "expected first action on tick 1, got %d" % ev.tick
	if ev.target_enemy_id != "e":
		return "target_enemy_id != 'e', got '%s'" % ev.target_enemy_id
	return ""

func _test_move_out_of_range() -> String:
	var p := _make_unit("p", 0, 0, 5, 100, 1, 1)
	var e := _make_unit("e", 1, 6, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			return ""
	return "no MOVE event for p"

func _test_movement_ideal_step() -> String:
	# p at (0,0), target at (6,7). Best step is SE → (1,1).
	var p := _make_unit("p", 0, 0, 0, 100, 1, 1)
	var e := _make_unit("e", 1, 6, 7, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			if ev.tick != 1: return "first move tick expected 1, got %d" % ev.tick
			if ev.to_col != 1 or ev.to_row != 1:
				return "expected (1,1), got (%d,%d)" % [ev.to_col, ev.to_row]
			return ""
	return "no MOVE event for p"

func _test_movement_collision() -> String:
	# Ally blocks ideal SE (1,1). E (1,0) and S (0,1) both reduce Manhattan dist by 1;
	# E closes column → E wins col-tiebreaker.
	var p := _make_unit("p", 0, 0, 0, 100, 1, 1)
	var blocker := _make_unit("b", 0, 1, 1, 100, 999, 999)
	var e := _make_unit("e", 1, 6, 7, 100, 999, 999)
	var t0: Array[SimChampion] = [p, blocker]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			if ev.to_col != 1 or ev.to_row != 0:
				return "expected E (1,0), got (%d,%d)" % [ev.to_col, ev.to_row]
			return ""
	return "no MOVE for p"

func _test_movement_stand_still() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	var allies: Array[SimChampion] = [p]
	var offsets: Array = [
		Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
		Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1),
	]
	var i: int = 0
	for off in offsets:
		var a := _make_unit("a%d" % i, 0, 3 + off.x, 4 + off.y, 100, 999, 999)
		allies.append(a)
		i += 1
	var e := _make_unit("e", 1, 6, 7, 100, 999, 999)
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(allies, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			return "p should not move when surrounded; moved to (%d,%d)" \
				% [ev.to_col, ev.to_row]
	return ""

func _test_movement_world_order() -> String:
	# p at (3,3), enemy at (3,3) impossible. Use enemy at (3,0) directly above:
	# distance = 3, ideal step is N (0,-1). Other reducing steps: NE, NW.
	# All three reduce dist. closes_col tiebreaker:
	#   N (col=3): |3-3|=0 < |3-3|=0 ? false → not closing.
	#   NE (col=4): |4-3|=1 > 0 → not closing.
	#   NW (col=2): |2-3|=1 > 0 → not closing.
	# All have closes_col=false → tiebreak by world order [N=0, ...].
	# N has lowest world index → N wins.
	var p := _make_unit("p", 0, 3, 3, 100, 1, 1)
	var e := _make_unit("e", 1, 3, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			if ev.to_col != 3 or ev.to_row != 2:
				return "expected N (3,2), got (%d,%d)" % [ev.to_col, ev.to_row]
			return ""
	return "no MOVE for p"

func _test_targeting_highest_threat() -> String:
	# p at (3,7), enemies at (3,0), (3,2), (3,5).
	# Threats (base=6, hp full, no shield):
	#   far  dist 7 → 6 + 8/7 + 2 = 9.14
	#   mid  dist 5 → 6 + 8/5 + 2 = 9.60
	#   near dist 2 → 6 + 8/2 + 2 = 12.00
	var p := _make_unit("p", 0, 3, 7, 100, 1, 999, TargetMode.HIGHEST_THREAT)
	var e_far := _make_unit("e_far", 1, 3, 0, 100, 999, 999)
	var e_mid := _make_unit("e_mid", 1, 3, 2, 100, 999, 999)
	var e_near := _make_unit("e_near", 1, 3, 5, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e_far, e_mid, e_near]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION for p"
	if ev.target_enemy_id != "e_near":
		return "expected e_near, got %s" % ev.target_enemy_id
	return ""

func _test_targeting_lowest_threat() -> String:
	var p := _make_unit("p", 0, 3, 7, 100, 1, 999, TargetMode.LOWEST_THREAT)
	var e_far := _make_unit("e_far", 1, 3, 0, 100, 999, 999)
	var e_near := _make_unit("e_near", 1, 3, 5, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e_far, e_near]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION for p"
	if ev.target_enemy_id != "e_far":
		return "expected e_far, got %s" % ev.target_enemy_id
	return ""

func _test_targeting_lowest_hp() -> String:
	var p := _make_unit("p", 0, 3, 7, 100, 1, 999, TargetMode.LOWEST_HP)
	var e_high := _make_unit("e_high", 1, 3, 0, 100, 999, 999)
	var e_low := _make_unit("e_low", 1, 3, 1, 50, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e_high, e_low]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION for p"
	if ev.target_enemy_id != "e_low":
		return "expected e_low, got %s" % ev.target_enemy_id
	return ""

func _test_targeting_nearest() -> String:
	var p := _make_unit("p", 0, 3, 7, 100, 1, 999, TargetMode.NEAREST)
	var e_far := _make_unit("e_far", 1, 0, 0, 100, 999, 999)
	var e_near := _make_unit("e_near", 1, 3, 5, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e_far, e_near]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION for p"
	if ev.target_enemy_id != "e_near":
		return "expected e_near, got %s" % ev.target_enemy_id
	return ""

func _test_move_target_lowest_max_hp() -> String:
	# Regression: _find_target returned null for any mode it didn't explicitly
	# match (LOWEST_MAX_HP / RANDOM / HIGHEST_DAMAGE / LOWEST_HP_PCT / SELF),
	# so units with these modes stood still forever when no enemy was in range.
	# Bloodtracker hits this in production after its ON_KILL TARGET_MODE_SET.
	var p := _make_unit("p", 0, 3, 5, 100, 1, 1, TargetMode.LOWEST_MAX_HP)
	var e := _make_unit("e", 1, 3, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			return ""
	return "no MOVE event for p — LOWEST_MAX_HP unit stood still"


func _test_move_target_random() -> String:
	var p := _make_unit("p", 0, 3, 5, 100, 1, 1, TargetMode.RANDOM)
	var e := _make_unit("e", 1, 3, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			return ""
	return "no MOVE event for p — RANDOM unit stood still"


func _test_move_target_highest_damage() -> String:
	var p := _make_unit("p", 0, 3, 5, 100, 1, 1, TargetMode.HIGHEST_DAMAGE)
	var e := _make_unit("e", 1, 3, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.MOVE and ev.actor_id == "p":
			return ""
	return "no MOVE event for p — HIGHEST_DAMAGE unit stood still"


func _test_debug_idle_when_stuck() -> String:
	# p surrounded by allies on all 8 sides; enemy far away → unit can't move,
	# can't reach attack range → idle ready forever. Sim should emit one
	# DEBUG_IDLE event after the threshold elapses.
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	var allies: Array[SimChampion] = [p]
	var offsets: Array = [
		Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
		Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1),
	]
	var i: int = 0
	for off in offsets:
		var a := _make_unit("a%d" % i, 0, 3 + off.x, 4 + off.y, 100, 999, 999)
		allies.append(a)
		i += 1
	var e := _make_unit("e", 1, 6, 0, 100000, 999, 999)
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(allies, t1)
	var found: int = 0
	for ev in data[2]:
		if ev.type == BattleEvent.Type.DEBUG_IDLE and ev.actor_id == "p":
			found += 1
			if not ev.debug_reason.contains("blockiert"):
				return "DEBUG_IDLE fired but reason isn't 'blockiert': %s" % ev.debug_reason
	if found == 0:
		return "expected DEBUG_IDLE for surrounded unit, got none"
	if found > 1:
		return "expected exactly 1 DEBUG_IDLE per idle streak, got %d" % found
	return ""


func _test_debug_idle_quiet_for_healthy() -> String:
	# Two units adjacent → fight normally, neither stalls → no DEBUG_IDLE.
	var p := _make_unit("p", 0, 3, 4, 100, 20, 1)
	var e := _make_unit("e", 1, 3, 3, 100, 20, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.DEBUG_IDLE:
			return "unexpected DEBUG_IDLE: actor=%s reason=%s" % [
				ev.actor_id, ev.debug_reason]
	return ""


func _test_mana_gain_on_action() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	p.mana_cost = 100
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var sim := BattleSimulation.new()
	sim.run(t0, t1)
	# action_cooldown_ticks=1 → action every tick → 900 actions × 10 mana, capped at 100.
	if p.mana_current != 100:
		return "expected mana 100 (capped), got %d" % p.mana_current
	return ""

func _test_mana_gain_ally_death() -> String:
	var p1 := _make_unit("p1", 0, 0, 4, 100, 999, 999)
	p1.mana_cost = 100
	var p2 := _make_unit("p2", 0, 1, 4, 100, 999, 999)
	p2.hp = 0
	var e := _make_unit("e", 1, 0, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p1, p2]
	var t1: Array[SimChampion] = [e]
	var sim := BattleSimulation.new()
	sim.run(t0, t1)
	if p1.mana_current != 15:
		return "expected p1 mana 15 from ally death, got %d" % p1.mana_current
	return ""

func _test_battle_end_always() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 999, 999)
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.BATTLE_END:
			return ""
	return "no BATTLE_END event"

func _test_battle_end_unique() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 999, 999)
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	e.hp = 0
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var count: int = 0
	for ev in data[2]:
		if ev.type == BattleEvent.Type.BATTLE_END:
			count += 1
	if count != 1: return "expected 1 BATTLE_END, got %d" % count
	return ""

func _test_dead_units_not_targeted() -> String:
	var p := _make_unit("p", 0, 3, 7, 100, 1, 999, TargetMode.LOWEST_HP)
	var e_dead := _make_unit("e_dead", 1, 3, 5, 1, 999, 999)
	e_dead.hp = 0
	var e_alive := _make_unit("e_alive", 1, 3, 0, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e_dead, e_alive]
	var data := _run_sim(t0, t1)
	var ev: BattleEvent = _first_action(data[2], "p")
	if ev == null: return "no ACTION for p"
	if ev.target_enemy_id != "e_alive":
		return "expected e_alive, got %s" % ev.target_enemy_id
	return ""

func _test_keyword_type_categories() -> String:
	for kw in [KeywordType.DAMAGE, KeywordType.BURN, KeywordType.POISON,
			KeywordType.STUN, KeywordType.SLOW]:
		if not KeywordType.is_offensive(kw):
			return "kw %d expected offensive" % kw
		if KeywordType.is_supportive(kw):
			return "kw %d should not be supportive" % kw
	for kw in [KeywordType.HEALING, KeywordType.HASTE, KeywordType.SHIELD]:
		if not KeywordType.is_supportive(kw):
			return "kw %d expected supportive" % kw
		if KeywordType.is_offensive(kw):
			return "kw %d should not be offensive" % kw
	return ""

func _test_survivor_counts() -> String:
	var p1 := _make_unit("p1", 0, 0, 4, 100, 999, 999)
	var p2 := _make_unit("p2", 0, 1, 4, 100, 999, 999)
	var e1 := _make_unit("e1", 1, 0, 3, 100, 999, 999)
	var e2 := _make_unit("e2", 1, 1, 3, 100, 999, 999)
	e1.hp = 0
	e2.hp = 0
	var t0: Array[SimChampion] = [p1, p2]
	var t1: Array[SimChampion] = [e1, e2]
	var data := _run_sim(t0, t1)
	var r: BattleResult = data[1]
	if r.player_survivors != 2: return "p_survivors expected 2, got %d" % r.player_survivors
	if r.enemy_survivors != 0: return "e_survivors expected 0, got %d" % r.enemy_survivors
	if r.winner_team != 0: return "winner expected 0, got %d" % r.winner_team
	return ""

func _test_stun_blocks_action() -> String:
	# Stunned unit must not fire ACTION while stun_remaining > 0.
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	p.stun_remaining = 5
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	# p has cd=1 so without stun would fire on tick 1. With stun=5, first
	# action must be at tick >= 5 (after countdown each tick: 5,4,3,2,1,0).
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			if ev.tick < 5:
				return "p acted while stunned at tick %d" % ev.tick
			return ""
	return "no ACTION for p"


func _test_no_diagonal_attack() -> String:
	# p at (2,4), e at (3,3): Chebyshev=1 but Manhattan=2.
	# p must move to orthogonal adjacency before attacking.
	var p := _make_unit("p", 0, 2, 4, 100, 1, 1)
	var e := _make_unit("e", 1, 3, 3, 1000, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p" and ev.tick == 1:
			return "p attacked diagonally on tick 1"
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			return ""
	return "p never attacked"
