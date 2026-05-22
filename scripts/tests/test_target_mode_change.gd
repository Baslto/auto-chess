# Run: godot --headless --script res://scripts/tests/test_target_mode_change.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")


func _init() -> void:
	print("\n=== M22 Target-Mode-Change & attack_range Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# TARGET_MODE_SET ability effect
		["TARGET_MODE_SET on SELF changes target_mode",        _test_set_self],
		["TARGET_MODE_SET on TARGET_CONTEXT works",            _test_set_ctx],
		["sim: ON_KILL → TARGET_MODE_SET retargets",           _test_sim_retarget_on_kill],

		# attack_range as STAT_BONUS via ability_handler
		["ability STAT_BONUS attack_range +1",                 _test_ability_range_plus],
		["ability STAT_BONUS attack_range clamps min 1",       _test_ability_range_min_clamp],

		# attack_range etc. in unit_level_handler
		["level reward STAT_BONUS attack_range +1",            _test_level_range_plus],
		["level reward STAT_BONUS crit_chance",                _test_level_crit_chance],
		["level reward STAT_BONUS crit_damage_pct",            _test_level_crit_damage_pct],
		["level reward STAT_BONUS action_targets",             _test_level_action_targets],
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


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make_unit(id: String, team: int, col: int, row: int,
		hp: int = 100, cd: int = 1, range_: int = 3) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.team = team
	c.col = col
	c.row = row
	c.max_hp = hp
	c.hp = hp
	c.action_cooldown_ticks = cd
	c.attack_range = range_
	return c


func _run_sim(t0: Array[SimChampion], t1: Array[SimChampion]) -> Array:
	var sim := BattleSimulation.new()
	var result: BattleResult = sim.run(t0, t1)
	return [sim, result, sim.get_events()]


# ── TARGET_MODE_SET ───────────────────────────────────────────────────────────

func _test_set_self() -> String:
	var c := SimChampion.new()
	c.target_mode = TargetMode.HIGHEST_THREAT
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.TARGET_MODE_SET
	eff.target = AbilityEffectData.Target.SELF
	eff.value = TargetMode.LOWEST_MAX_HP
	var h := AbilityHandler.new()
	h.fire([eff], "x", c, [c], [], 0, null)
	if c.target_mode != TargetMode.LOWEST_MAX_HP:
		return "expected LOWEST_MAX_HP, got %d" % c.target_mode
	return ""


func _test_set_ctx() -> String:
	var c := SimChampion.new(); c.id = "c"
	var ctx := SimChampion.new(); ctx.id = "ctx"
	ctx.target_mode = TargetMode.NEAREST
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.TARGET_MODE_SET
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = TargetMode.LOWEST_HP
	var h := AbilityHandler.new()
	h.fire([eff], "x", c, [c], [ctx], 0, ctx)
	if ctx.target_mode != TargetMode.LOWEST_HP:
		return "expected LOWEST_HP on ctx, got %d" % ctx.target_mode
	return ""


func _test_sim_retarget_on_kill() -> String:
	# Bloodtracker-style: ON_KILL → switch to LOWEST_MAX_HP.
	# Three enemies: e1 (highest threat), e2 (mid), e3 (lowest max_hp).
	# Attacker first kills e1 (initial HIGHEST_THREAT mode), then ON_KILL fires
	# and switches mode to LOWEST_MAX_HP — next target should be e3 over e2.
	var atk := _make_unit("atk", 0, 0, 4, 100, 5, 3)
	atk.unit_id = "atk"
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 100}
	atk.target_mode = TargetMode.HIGHEST_THREAT

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.TARGET_MODE_SET
	eff.target = AbilityEffectData.Target.SELF
	eff.value = TargetMode.LOWEST_MAX_HP
	atk.passive_trigger = AbilityTrigger.ON_KILL
	atk.passive_effects = [eff]

	var e1 := _make_unit("e1", 1, 0, 3, 50, 999, 1)   # high base_threat
	e1.base_threat = 50
	e1.max_hp = 200; e1.hp = 50
	var e2 := _make_unit("e2", 1, 1, 3, 200, 999, 1)
	e2.base_threat = 6
	var e3 := _make_unit("e3", 1, 2, 3, 100, 999, 1)
	e3.base_threat = 6
	e3.max_hp = 80   # lowest max_hp

	var t0: Array[SimChampion] = [atk]
	var t1: Array[SimChampion] = [e1, e2, e3]
	var data: Array = _run_sim(t0, t1)
	# Find first ACTION after e1 dies
	var e1_death_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.DEATH and ev.actor_id == "e1":
			e1_death_tick = ev.tick
			break
	if e1_death_tick < 0:
		return "e1 never died"
	var next_target: String = ""
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION \
				and ev.actor_id == "atk" \
				and ev.tick > e1_death_tick:
			next_target = ev.target_enemy_id
			break
	if next_target != "e3":
		return "expected next target e3 (lowest max_hp), got '%s'" % next_target
	return ""


# ── attack_range as STAT_BONUS via ability_handler ──────────────────────────

func _test_ability_range_plus() -> String:
	var c := SimChampion.new()
	c.attack_range = 1
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "attack_range"
	eff.value = 2
	eff.duration_seconds = 0.0
	var h := AbilityHandler.new()
	h.fire([eff], "x", c, [c], [], 0, null)
	if c.attack_range != 3:
		return "expected 3, got %d" % c.attack_range
	return ""


func _test_ability_range_min_clamp() -> String:
	var c := SimChampion.new()
	c.attack_range = 1
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "attack_range"
	eff.value = -10
	eff.duration_seconds = 0.0
	var h := AbilityHandler.new()
	h.fire([eff], "x", c, [c], [], 0, null)
	if c.attack_range != 1:
		return "expected min 1 clamp, got %d" % c.attack_range
	return ""


# ── unit_level_handler stat coverage ─────────────────────────────────────────

func _test_level_range_plus() -> String:
	var c := SimChampion.new()
	c.attack_range = 3
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "attack_range"
	r.value = 1
	UnitLevelHandler.apply_reward(r, c)
	if c.attack_range != 4:
		return "expected 4, got %d" % c.attack_range
	return ""


func _test_level_crit_chance() -> String:
	var c := SimChampion.new()
	c.crit_chance = 5
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "crit_chance"
	r.value = 10
	UnitLevelHandler.apply_reward(r, c)
	if c.crit_chance != 15:
		return "expected 15, got %d" % c.crit_chance
	return ""


func _test_level_crit_damage_pct() -> String:
	var c := SimChampion.new()
	c.crit_damage_pct = 200
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "crit_damage_pct"
	r.value = 50
	UnitLevelHandler.apply_reward(r, c)
	if c.crit_damage_pct != 250:
		return "expected 250, got %d" % c.crit_damage_pct
	return ""


func _test_level_action_targets() -> String:
	var c := SimChampion.new()
	c.action_targets = 1
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "action_targets"
	r.value = 1
	UnitLevelHandler.apply_reward(r, c)
	if c.action_targets != 2:
		return "expected 2, got %d" % c.action_targets
	return ""
