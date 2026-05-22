# Run: godot --headless --script res://scripts/tests/test_fight_trackers.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")


func _init() -> void:
	print("\n=== M17a Per-Fight Tracker Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["DAMAGE adds to total_damage_dealt",                _test_dmg_increments_total],
		["BURN apply does NOT add to total_damage_dealt",    _test_burn_does_not_count],
		["HEALING does NOT add to total_damage_dealt",       _test_heal_does_not_count],
		["dealt only counts if shield+hp absorbed",          _test_dealt_zero_no_count],
		["sim: action increments total_actions_taken",       _test_sim_actions_counter],
		["sim: ON_KILL increments kill_count on killer",     _test_sim_kill_count],
		["sim: kill_damage_total = sum of dead unit DAMAGE", _test_sim_kill_damage_total],
		["sim: DoT-kill does NOT increment kill_count",      _test_sim_dot_kill_no_count],
		["sim: trackers reset between fights",               _test_sim_trackers_reset],
		["caster_stat total_damage_dealt scales ability",    _test_caster_stat_total_damage],
		["caster_stat kill_count scales ability",            _test_caster_stat_kill_count],
		["caster_stat kill_damage_total scales ability",     _test_caster_stat_kill_damage_total],
		["caster_stat total_actions_taken scales ability",   _test_caster_stat_total_actions],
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


# ── Direct apply_keyword ──────────────────────────────────────────────────────

func _test_dmg_increments_total() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src.apply_keyword(KeywordType.DAMAGE, 30, t)
	if src.total_damage_dealt != 30:
		return "expected 30, got %d" % src.total_damage_dealt
	src.apply_keyword(KeywordType.DAMAGE, 20, t)
	if src.total_damage_dealt != 50:
		return "expected 50 cumulative, got %d" % src.total_damage_dealt
	return ""


func _test_burn_does_not_count() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src.apply_keyword(KeywordType.BURN, 5, t)
	if src.total_damage_dealt != 0:
		return "BURN apply increased total_damage_dealt to %d" % src.total_damage_dealt
	return ""


func _test_heal_does_not_count() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 50
	src.apply_keyword(KeywordType.HEALING, 30, t)
	if src.total_damage_dealt != 0:
		return "HEALING increased total_damage_dealt to %d" % src.total_damage_dealt
	return ""


func _test_dealt_zero_no_count() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src.apply_keyword(KeywordType.DAMAGE, 0, t)
	if src.total_damage_dealt != 0:
		return "0-dmg apply increased counter to %d" % src.total_damage_dealt
	return ""


# ── Sim integration ──────────────────────────────────────────────────────────

func _test_sim_actions_counter() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 1}
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var actions: int = 0
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			actions += 1
	if p.total_actions_taken != actions:
		return "counter %d != ACTION events %d" % [p.total_actions_taken, actions]
	if actions == 0:
		return "no actions in sim"
	return ""


func _test_sim_kill_count() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	var e1 := _make_unit("e1", 1, 0, 3, 50, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 50, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	_run_sim(t0, t1)
	if p.kill_count != 2:
		return "expected 2 kills, got %d" % p.kill_count
	return ""


func _test_sim_kill_damage_total() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 200}
	var e1 := _make_unit("e1", 1, 0, 3, 50, 999, 1)
	e1.keyword_values = {KeywordType.DAMAGE: 25}
	var e2 := _make_unit("e2", 1, 1, 3, 50, 999, 1)
	e2.keyword_values = {KeywordType.DAMAGE: 40}
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	_run_sim(t0, t1)
	if p.kill_damage_total != 65:
		return "expected 65 (25+40), got %d" % p.kill_damage_total
	return ""


func _test_sim_dot_kill_no_count() -> String:
	# BURN-killed enemy must not increment kill_count (per abilities.md design).
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.BURN]
	p.keyword_values = {KeywordType.BURN: 10}
	var e := _make_unit("e", 1, 0, 3, 30, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	_run_sim(t0, t1)
	if p.kill_count != 0:
		return "DoT kill counted: kill_count=%d" % p.kill_count
	return ""


func _test_sim_trackers_reset() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	var e := _make_unit("e", 1, 0, 3, 50, 999, 1)
	# First fight
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	_run_sim(t0, t1)
	if p.kill_count == 0:
		return "first fight didn't register kill"
	# Reset HP for second fight; sim.run() should reset trackers.
	p.hp = p.max_hp
	var e2 := _make_unit("e2", 1, 0, 3, 50, 999, 1)
	var t1b: Array[SimChampion] = [e2]
	_run_sim(t0, t1b)
	if p.kill_count != 1:
		return "trackers not reset between fights: kill_count=%d (expected 1)" % p.kill_count
	return ""


# ── caster_stat scaling ──────────────────────────────────────────────────────

func _test_caster_stat_total_damage() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.total_damage_dealt = 200
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.keyword = KeywordType.DAMAGE
	eff.value_from_caster_stat = "total_damage_dealt"
	eff.value_scale_percent = 20
	var handler := AbilityHandler.new()
	handler.fire([eff], "test", caster, [caster], [t], 0, t)
	# 200 × 20% = 40 damage
	if t.hp != 9959:
		return "expected hp 9959 (40 dmg), got %d" % t.hp
	return ""


func _test_caster_stat_kill_count() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.kill_count = 5
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 100
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.keyword = KeywordType.BURN
	eff.value_from_caster_stat = "kill_count"
	eff.value_scale_percent = 100
	var handler := AbilityHandler.new()
	handler.fire([eff], "test", caster, [caster], [t], 0, t)
	if t.kw_burn_stacks != 5:
		return "expected 5 burn stacks, got %d" % t.kw_burn_stacks
	return ""


func _test_caster_stat_kill_damage_total() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.kill_damage_total = 80
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.keyword = KeywordType.DAMAGE
	eff.value_from_caster_stat = "kill_damage_total"
	eff.value_scale_percent = 100
	var handler := AbilityHandler.new()
	handler.fire([eff], "test", caster, [caster], [t], 0, t)
	if t.hp != 9919:
		return "expected hp 9919 (80 dmg), got %d" % t.hp
	return ""


func _test_caster_stat_total_actions() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.total_actions_taken = 12
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.keyword = KeywordType.DAMAGE
	eff.value_from_caster_stat = "total_actions_taken"
	eff.value_scale_percent = 800   # Tempest active: × 8
	var handler := AbilityHandler.new()
	handler.fire([eff], "test", caster, [caster], [t], 0, t)
	# 12 × 800% = 96 damage
	if t.hp != 9903:
		return "expected hp 9903 (96 dmg), got %d" % t.hp
	return ""
