# Run: godot --headless --script res://scripts/tests/test_e2e_run.gd
#
# Full end-to-end smoke test: simulates 15 rounds of the run loop without
# UI / signal-based RunController. Exercises shop rolling, unit buying,
# player-lineup building, monster-board building, BattleSimulation,
# XP/Gold/Level progression, and run-permanent grants. Validates the full
# engine pipeline against the 92-unit roster + 25-monster bestiary.
extends SceneTree

const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const ShopRoller := preload("res://scripts/shop/shop_roller.gd")
const BoardBuilder := preload("res://scripts/battle/board_builder.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const RoundType := preload("res://scripts/data/round_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const StarterPicker := preload("res://scripts/run/starter_picker.gd")
const LevelManager := preload("res://autoloads/level_manager.gd")
const GoldManager := preload("res://autoloads/gold_manager.gd")
const UnitXpManager := preload("res://autoloads/unit_xp_manager.gd")
const GameManager := preload("res://autoloads/game_manager.gd")
const PrestigeManager := preload("res://autoloads/prestige_manager.gd")
const StreakManager := preload("res://autoloads/streak_manager.gd")
const RunModifierManager := preload("res://autoloads/run_modifier_manager.gd")


# Monsters by tier — used to build PvE opponents. Picked from current
# data/monsters/ roster (post-M65 Monster-Rework). These IDs are stable
# representatives across the 75-monster pool.
const _MONSTERS_T1 := ["ash_imp", "carrion_crow", "alpha_wolf",
		"bramble_sprite", "cogworker", "dire_wolf"]
const _MONSTERS_T2 := ["blood_cultist", "bone_devourer", "ember_witch",
		"clank_drone", "armored_servitor", "ancient_dryad"]
const _MONSTERS_T3 := ["abyssal_warlord", "demon_lord", "eldritch_seer",
		"corrupted_dryad", "crypt_guardian", "dread_whisperer"]

const _ROUNDS: int = 15
const _RNG_SEED: int = 31337


func _init() -> void:
	print("\n=== M38 E2E Full-Run Smoke Test ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["15-round run completes without errors",      _test_run_15_rounds],
		["all units survive sim setup",                _test_all_units_simmable],
		["all 25 monsters survive sim setup",          _test_all_monsters_simmable],
		["XP progression: leveled units gain HP",      _test_xp_levels_up_unit],
		["RunModifierManager: grants persist",         _test_run_perm_persists],
		["mixed-team large fight terminates",          _test_mixed_team_terminates],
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
			print("  ✗ %s\n      → %s" % [name, err])

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── E2E run ──────────────────────────────────────────────────────────────────

func _test_run_15_rounds() -> String:
	# Set up fresh manager instances.
	var gold := GoldManager.new()
	var lvl := LevelManager.new()
	var xp := UnitXpManager.new()
	var mods := RunModifierManager.new()
	gold.reset_for_new_run()
	lvl.reset_for_new_run()
	xp.reset_for_new_run()
	mods.reset_for_new_run()

	var pool: Array = UnitPool.load_all()
	var rng := RandomNumberGenerator.new()
	rng.seed = _RNG_SEED

	# Pick starter (Common/Uncommon/Rare).
	var starter: UnitData = StarterPicker.pick(pool, rng)
	if starter == null:
		return "starter pick failed"
	var starter_iid: int = xp.register_unit(starter.unit_id, starter)
	var owned_iids: Array = [starter_iid]
	var owned_data: Dictionary = {starter_iid: starter}

	# Simulate 15 rounds.
	var wins: int = 0
	var losses: int = 0
	for round_num in range(1, _ROUNDS + 1):
		# Pre-round: roll shop.
		var odds: Array = lvl.current_odds()
		var picks: Array = ShopRoller.roll(odds, pool, 6, rng)
		# Buy as many as gold permits, up to 7 owned.
		for pick in picks:
			if owned_iids.size() >= 7:
				break
			if gold.gold < pick.cost:
				continue
			if xp.has_unit(pick.unit_id):
				# Duplicate buy = +XP to existing instance.
				gold.spend(pick.cost)
				xp.add_xp(xp.get_instance_for_unit(pick.unit_id),
						UnitXpManager.XP_PER_DUPLICATE_BUY)
				continue
			gold.spend(pick.cost)
			var iid: int = xp.register_unit(pick.unit_id, pick)
			owned_iids.append(iid)
			owned_data[iid] = pick

		# Build player lineup — place all owned on grid.
		var placements: Array = []
		for i in range(owned_iids.size()):
			var col: int = i % 7
			var row: int = 4 + (i / 7)   # rows 4-5
			placements.append({
				"unit_data": owned_data[owned_iids[i]],
				"instance_id": owned_iids[i],
				"col": col,
				"row": row,
			})
		var team0: Array[SimChampion] = BoardBuilder.build_player_lineup(placements, xp)
		# Apply any run-perm modifiers
		for sc in team0:
			mods.apply_to_champion(sc.instance_id, sc)

		# Build opponent: PvE rounds 1, 2, 6, 9, 12, 15 = monsters; rest = mix of units.
		var rt: int = RoundType.for_round(round_num)
		var team1: Array[SimChampion] = []
		if rt == RoundType.PVE:
			team1 = _build_pve_board(round_num, rng)
		else:
			team1 = _build_ghost_team(pool, rng)
		if team1.is_empty():
			return "round %d: empty opponent" % round_num

		# Run the battle.
		var sim := BattleSimulation.new()
		var result: BattleResult = sim.run(team0, team1)
		var won: bool = (result.winner_team == 0)
		if won: wins += 1
		else: losses += 1

		# Apply run-perm grants from result.
		for g in result.permanent_grants:
			mods.add_modifier(g["instance_id"], g["stat"], g["value"])

		# Award per-unit XP to deployed.
		for iid in owned_iids:
			xp.add_xp(iid, UnitXpManager.XP_PER_ROUND)

		# Award gold income via the real manager API.
		gold.award_round_income(won and rt == RoundType.PVP, 0)

		# Player XP for shop level.
		lvl.add_xp(LevelManager.XP_PER_ROUND)

	if wins + losses != _ROUNDS:
		return "expected %d fights, got %d" % [_ROUNDS, wins + losses]
	if owned_iids.size() < 2:
		return "expected to acquire >= 2 units, got %d" % owned_iids.size()
	# Some progression should have happened
	if lvl.current_level < 2:
		return "expected shop level >= 2 by round 15, got %d" % lvl.current_level
	print("    [info] %d wins / %d losses, %d units owned, shop lvl %d, gold %d" \
			% [wins, losses, owned_iids.size(), lvl.current_level, gold.gold])
	return ""


# ── Coverage tests ───────────────────────────────────────────────────────────

func _test_all_units_simmable() -> String:
	# Every unit can be loaded and put into a 1v1 sim against a dummy without crashing.
	var pool: Array = UnitPool.load_all()
	for u in pool:
		var p: SimChampion = u.to_sim_champion()
		p.col = 0; p.row = 4
		var dummy := SimChampion.new()
		dummy.id = "d"; dummy.team = 1; dummy.col = 0; dummy.row = 3
		dummy.max_hp = 1000; dummy.hp = 1000
		dummy.action_cooldown_ticks = 999999
		var sim := BattleSimulation.new()
		var t0: Array[SimChampion] = [p]
		var t1: Array[SimChampion] = [dummy]
		var r: BattleResult = sim.run(t0, t1)
		# Just verify termination (any winner including -1 for storm-draw)
		if r.ticks_elapsed <= 0:
			return "%s: sim returned %d ticks" % [u.unit_id, r.ticks_elapsed]
	return ""


func _test_all_monsters_simmable() -> String:
	var ids: Array = _MONSTERS_T1 + _MONSTERS_T2 + _MONSTERS_T3
	for mid in ids:
		var u: UnitData = BoardBuilder.load_unit_data(mid)
		if u == null:
			return "%s: load failed" % mid
		var m: SimChampion = u.to_sim_champion()
		m.col = 0; m.row = 3
		m.team = 1
		var p := SimChampion.new()
		p.id = "p"; p.team = 0; p.col = 0; p.row = 4
		p.max_hp = 1000; p.hp = 1000
		p.action_cooldown_ticks = 999999
		var sim := BattleSimulation.new()
		var t0: Array[SimChampion] = [p]
		var t1: Array[SimChampion] = [m]
		var r: BattleResult = sim.run(t0, t1)
		if r.ticks_elapsed <= 0:
			return "%s: sim returned %d ticks" % [mid, r.ticks_elapsed]
	return ""


func _test_xp_levels_up_unit() -> String:
	var xp := UnitXpManager.new()
	xp.reset_for_new_run()
	# Use a Phase-5 theme unit with level-up potential (Tie Yi T1 Xianxia).
	var u: UnitData = BoardBuilder.load_unit_data("tie_yi")
	var iid: int = xp.register_unit("tie_yi", u)
	# Add enough XP to reach level 5 (cumulative threshold)
	xp.add_xp(iid, 200)
	if xp.get_level(iid) < 5:
		return "expected level >= 5, got %d" % xp.get_level(iid)
	# Build at this level — HP should exceed base via base_hp_per_level + rewards.
	var sc: SimChampion = BoardBuilder.build_player_lineup([{
		"unit_data": u, "instance_id": iid, "col": 0, "row": 4
	}], xp)[0]
	if sc.max_hp <= u.max_hp:
		return "leveled unit should have higher HP than base; base=%d got=%d" \
				% [u.max_hp, sc.max_hp]
	return ""


func _test_run_perm_persists() -> String:
	# Simulate a fight that grants run-perm damage, then verify next fight has it.
	# Uses Su Yi (Phase-5 Xianxia) — fast 2s CD, easy to set up kill scenario.
	var mods := RunModifierManager.new()
	mods.reset_for_new_run()
	var u: UnitData = BoardBuilder.load_unit_data("su_yi")
	var bt: SimChampion = u.to_sim_champion()
	bt.col = 0; bt.row = 4
	bt.instance_id = 99    # need iid >= 0 for grants
	bt.passive_trigger = 6   # ON_KILL  (from ability_trigger.gd)
	# Inject a run-permanent ON_KILL passive directly (engine-feature test):
	var ef := preload("res://scripts/data/ability_effect_data.gd").new()
	ef.effect = 0   # STAT_BONUS
	ef.target = 0   # SELF
	ef.stat = "damage"
	ef.value = 6
	ef.is_run_permanent = true
	bt.passive_effects = [ef]
	var dummy := SimChampion.new()
	dummy.id = "dummy"; dummy.team = 1; dummy.col = 0; dummy.row = 3
	dummy.max_hp = 1; dummy.hp = 1   # dies on first hit
	dummy.action_cooldown_ticks = 999999
	var sim := BattleSimulation.new()
	var result: BattleResult = sim.run([bt] as Array[SimChampion],
			[dummy] as Array[SimChampion])
	if result.permanent_grants.is_empty():
		return "no run-perm grants emitted"
	for g in result.permanent_grants:
		mods.add_modifier(g["instance_id"], g["stat"], g["value"])
	# Build a new champion at the same iid and apply mods.
	var bt2: SimChampion = u.to_sim_champion()
	mods.apply_to_champion(99, bt2)
	# bt2 should have +6 damage compared to base.
	var base_dmg: int = u.keyword_values.get(0, 0)    # KeywordType.DAMAGE = 0
	if bt2.keyword_values.get(0, 0) <= base_dmg:
		return "run-perm damage not applied; base=%d got=%d" \
				% [base_dmg, bt2.keyword_values.get(0, 0)]
	return ""


func _test_mixed_team_terminates() -> String:
	# 7v7 fight with a wild mix — must terminate within MAX_TICKS, no crash.
	var pool: Array = UnitPool.load_all()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9999
	# Build 7 random units on each team.
	var team0: Array[SimChampion] = []
	var team1: Array[SimChampion] = []
	for i in range(7):
		var u: UnitData = pool[rng.randi() % pool.size()]
		var sc: SimChampion = u.to_sim_champion()
		sc.col = i; sc.row = 4
		sc.id = "p%d" % i
		team0.append(sc)
	for i in range(7):
		var u: UnitData = pool[rng.randi() % pool.size()]
		var sc: SimChampion = u.to_sim_champion()
		sc.col = i; sc.row = 2
		sc.id = "e%d" % i
		team1.append(sc)
	var sim := BattleSimulation.new()
	var r: BattleResult = sim.run(team0, team1)
	if r.ticks_elapsed <= 0:
		return "sim didn't run"
	if r.ticks_elapsed > 2400:
		return "sim exceeded MAX_TICKS"
	return ""


# ── PvE / PvP opponent builders ──────────────────────────────────────────────

func _build_pve_board(round_num: int, rng: RandomNumberGenerator) -> Array[SimChampion]:
	var ids: Array = _MONSTERS_T1
	if round_num >= 9:
		ids = _MONSTERS_T3
	elif round_num >= 6:
		ids = _MONSTERS_T2
	# 3-5 monsters
	var count: int = 3 + (rng.randi() % 3)
	var ghosts: Array = []
	var used_positions: Dictionary = {}
	for i in range(count):
		var col: int = i % 7
		var row: int = i / 7
		var key: String = "%d,%d" % [col, row]
		if used_positions.has(key):
			continue
		used_positions[key] = true
		var mid: String = ids[rng.randi() % ids.size()]
		var gu := GhostUnit.new()
		gu.unit_id = mid
		gu.board_pos = Vector2i(col, row)
		gu.unit_level = 1 + (round_num / 4)
		ghosts.append(gu)
	return BoardBuilder.build(ghosts, 1)


func _build_ghost_team(pool: Array, rng: RandomNumberGenerator) -> Array[SimChampion]:
	# Mirror player tier: just pick 5 random units.
	var team: Array[SimChampion] = []
	for i in range(5):
		var u: UnitData = pool[rng.randi() % pool.size()]
		var sc: SimChampion = u.to_sim_champion()
		sc.col = i % 7
		sc.row = i / 7
		sc.team = 1
		sc.id = "ghost_%d" % i
		team.append(sc)
	return team
