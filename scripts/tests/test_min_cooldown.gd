# Run: godot --headless --script res://scripts/tests/test_min_cooldown.gd
#
# Min-Cooldown: 20 Ticks (= 1 Sekunde @ 20 ticks/s). Skaliert mit tick_scale.
# Greift in: ability_handler._modify_stat (action_cooldown_ticks-Modifier),
# unit_level_handler._apply_stat (Level-Boni), ability_handler CDR_APPLY
# (cycle-floor via last_action_tick), und als Audit ueber alle UnitData .tres.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const UnitPool := preload("res://scripts/shop/unit_pool.gd")

const T := AbilityEffectData.Target


func _init() -> void:
	print("\n=== Min-Cooldown Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["MIN_ACTION_COOLDOWN_TICKS constant is 20",          _test_const],
		["modify_stat action_cooldown_ticks floors at 20",    _test_modify_stat_floor],
		["modify_stat scales floor with tick_scale",          _test_modify_stat_tick_scale],
		["modify_stat positive delta unaffected",             _test_modify_stat_positive],
		["level_handler action_cooldown_ticks floors at 20",  _test_level_floor],
		["CDR_APPLY before first action is unrestricted",     _test_cdr_before_first_action],
		["CDR_APPLY after action respects 1s-since-action",   _test_cdr_after_action_floor],
		["CDR_APPLY tick_scale scales floor",                 _test_cdr_floor_tick_scale],
		["Audit: every UnitData has action_cooldown_ticks >= 20", _test_audit_units],
	]
	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  OK  " + test_name)
		else:
			failed += 1
			print("  FAIL  " + test_name + "\n      -> " + err)
	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _ef_stat(target: int, stat: String, value: int,
		duration: float = 0.0, is_percent: bool = false) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.STAT_BONUS
	e.target = target
	e.stat = stat
	e.value = value
	e.duration_seconds = duration
	e.stat_is_percent = is_percent
	return e


func _ef_cdr(target: int, value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.CDR_APPLY
	e.target = target
	e.value = value
	return e


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_const() -> String:
	if SimChampion.MIN_ACTION_COOLDOWN_TICKS != 20:
		return "expected 20, got %d" % SimChampion.MIN_ACTION_COOLDOWN_TICKS
	return ""


func _test_modify_stat_floor() -> String:
	var c := SimChampion.new(); c.id = "c"
	c.action_cooldown_ticks = 40
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "action_cooldown_ticks", -999)], "x", c, [c], [], 0)
	if c.action_cooldown_ticks != 20:
		return "expected 20 (floored), got %d" % c.action_cooldown_ticks
	return ""


func _test_modify_stat_tick_scale() -> String:
	var c := SimChampion.new(); c.id = "c"
	c.tick_scale = 2
	c.action_cooldown_ticks = 80
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "action_cooldown_ticks", -999)], "x", c, [c], [], 0)
	if c.action_cooldown_ticks != 40:
		return "expected 40 (20 * tick_scale 2), got %d" % c.action_cooldown_ticks
	return ""


func _test_modify_stat_positive() -> String:
	var c := SimChampion.new(); c.id = "c"
	c.action_cooldown_ticks = 30
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "action_cooldown_ticks", 20)], "x", c, [c], [], 0)
	if c.action_cooldown_ticks != 50:
		return "expected 50, got %d" % c.action_cooldown_ticks
	return ""


func _test_level_floor() -> String:
	var c := SimChampion.new()
	c.action_cooldown_ticks = 30
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "action_cooldown_ticks"
	r.value = -999
	UnitLevelHandler.apply_reward(r, c)
	if c.action_cooldown_ticks != 20:
		return "expected 20 (floored), got %d" % c.action_cooldown_ticks
	return ""


func _test_cdr_before_first_action() -> String:
	# Cycle-floor uses last_action_tick. Default -100000 → floor=0 → full reduction.
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.current_cooldown = 50
	t.action_cooldown_ticks = 50
	var h := AbilityHandler.new()
	h.fire([_ef_cdr(T.TARGET_CONTEXT, 30)], "x", caster, [caster], [t], 0, t)
	if t.current_cooldown != 20:
		return "expected 20 (50-30, no floor yet), got %d" % t.current_cooldown
	return ""


func _test_cdr_after_action_floor() -> String:
	# Target acted at tick 5, action_cooldown_ticks=40, current_cooldown reset to 40.
	# At tick 10 (5 ticks elapsed): floor = 5 + 20 - 10 = 15.
	# CDR by 30 would reduce 40 → 10, but floor forces 15.
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.action_cooldown_ticks = 40
	t.current_cooldown = 40
	t.last_action_tick = 5
	var h := AbilityHandler.new()
	h.fire([_ef_cdr(T.TARGET_CONTEXT, 30)], "x", caster, [caster], [t], 10, t)
	if t.current_cooldown != 15:
		return "expected 15 (floored), got %d" % t.current_cooldown
	return ""


func _test_cdr_floor_tick_scale() -> String:
	# target.tick_scale=2 → floor uses 20*2 = 40 ticks since last action.
	# last_action_tick=10, tick=20: floor = 10 + 40 - 20 = 30.
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.tick_scale = 2
	t.action_cooldown_ticks = 80
	t.current_cooldown = 70   # 10 elapsed since reset
	t.last_action_tick = 10
	var h := AbilityHandler.new()
	h.fire([_ef_cdr(T.TARGET_CONTEXT, 999)], "x", caster, [caster], [t], 20, t)
	if t.current_cooldown != 30:
		return "expected 30 (floored at 1s-since-action), got %d" % t.current_cooldown
	return ""


func _test_audit_units() -> String:
	var units: Array = UnitPool.load_all()
	var violations: Array[String] = []
	for u in units:
		if u.action_cooldown_ticks < 20:
			violations.append("%s=%d" % [u.unit_id, u.action_cooldown_ticks])
	if not violations.is_empty():
		return "Units violating min cooldown 20: " + ", ".join(violations)
	return ""
