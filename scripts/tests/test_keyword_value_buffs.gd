# Run: godot --headless --script res://scripts/tests/test_keyword_value_buffs.gd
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
const ActiveModifier := preload("res://scripts/battle/active_modifier.gd")


func _init() -> void:
	print("\n=== M25 Keyword-Value Buff Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["STAT_BONUS damage +50% for 5s reverts after",      _test_damage_pct_buff],
		["STAT_BONUS shield-value +30% for 5s reverts",      _test_shield_pct_buff],
		["STAT_BONUS crit_chance +20 for 5s reverts",        _test_crit_chance_buff],
		["STAT_BONUS crit_damage_pct +50 for 5s reverts",    _test_crit_damage_pct_buff],
		["STAT_BONUS action_targets +1 for 5s reverts",      _test_action_targets_buff],
		["STAT_BONUS attack_range +1 for 5s reverts",        _test_attack_range_buff],
		["multi-target: each ally gets own modifier",        _test_multi_target_independent],
		["stack + refresh: re-fire extends duration",        _test_stack_refresh],
		["tick_scale doubles duration",                      _test_tick_scale_duration],
		["crit_chance buff affects crit rolls during window",_test_crit_buff_affects_rolls],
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

func _make_target() -> SimChampion:
	var c := SimChampion.new()
	c.id = "t"
	c.max_hp = 100
	c.hp = 100
	return c


func _temp_buff(stat: String, value: int, dur: float, pct: bool = false) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.STAT_BONUS
	e.target = AbilityEffectData.Target.SELF
	e.stat = stat
	e.value = value
	e.duration_seconds = dur
	e.stat_is_percent = pct
	return e


# Tick down all modifiers on a unit by N ticks via repeated tick_modifiers.
func _tick_n(handler: AbilityHandler, unit: SimChampion, n: int) -> void:
	for i in range(n):
		handler.tick_modifiers(unit, i + 1)


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_damage_pct_buff() -> String:
	var c := _make_target()
	c.keyword_values = {KeywordType.DAMAGE: 100}
	var eff := _temp_buff("damage", 50, 1.0, true)   # +50% of 100 = +50
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.keyword_values.get(KeywordType.DAMAGE, 0) != 150:
		return "during buff: expected 150, got %d" % c.keyword_values.get(KeywordType.DAMAGE, 0)
	# 1s = 20 ticks; advance more to expire
	_tick_n(h, c, 25)
	if c.keyword_values.get(KeywordType.DAMAGE, 0) != 100:
		return "after expiry: expected 100, got %d" % c.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_shield_pct_buff() -> String:
	var c := _make_target()
	c.keyword_values = {KeywordType.SHIELD: 40}
	var eff := _temp_buff("shield", 30, 1.0, true)   # +30% of 40 = +12
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.keyword_values.get(KeywordType.SHIELD, 0) != 52:
		return "expected 52, got %d" % c.keyword_values.get(KeywordType.SHIELD, 0)
	_tick_n(h, c, 25)
	if c.keyword_values.get(KeywordType.SHIELD, 0) != 40:
		return "after expiry: 40 expected, got %d" % c.keyword_values.get(KeywordType.SHIELD, 0)
	return ""


func _test_crit_chance_buff() -> String:
	var c := _make_target()
	c.crit_chance = 5
	var eff := _temp_buff("crit_chance", 20, 1.0)
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.crit_chance != 25:
		return "expected 25, got %d" % c.crit_chance
	_tick_n(h, c, 25)
	if c.crit_chance != 5:
		return "after expiry: 5 expected, got %d" % c.crit_chance
	return ""


func _test_crit_damage_pct_buff() -> String:
	var c := _make_target()
	c.crit_damage_pct = 200
	var eff := _temp_buff("crit_damage_pct", 50, 1.0)
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.crit_damage_pct != 250:
		return "expected 250, got %d" % c.crit_damage_pct
	_tick_n(h, c, 25)
	if c.crit_damage_pct != 200:
		return "after expiry: 200 expected, got %d" % c.crit_damage_pct
	return ""


func _test_action_targets_buff() -> String:
	var c := _make_target()
	c.action_targets = 1
	var eff := _temp_buff("action_targets", 1, 1.0)
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.action_targets != 2:
		return "expected 2, got %d" % c.action_targets
	_tick_n(h, c, 25)
	if c.action_targets != 1:
		return "after expiry: 1 expected, got %d" % c.action_targets
	return ""


func _test_attack_range_buff() -> String:
	var c := _make_target()
	c.attack_range = 1
	var eff := _temp_buff("attack_range", 1, 1.0)
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.attack_range != 2:
		return "during buff: 2 expected, got %d" % c.attack_range
	_tick_n(h, c, 25)
	if c.attack_range != 1:
		return "after expiry: 1 expected, got %d" % c.attack_range
	return ""


func _test_multi_target_independent() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var a1 := _make_target(); a1.id = "a1"; a1.keyword_values = {KeywordType.DAMAGE: 50}
	var a2 := _make_target(); a2.id = "a2"; a2.keyword_values = {KeywordType.DAMAGE: 80}
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.ALL_ALLIES
	eff.stat = "damage"
	eff.value = 10   # flat +10
	eff.duration_seconds = 1.0
	var h := AbilityHandler.new()
	h.fire([eff], "ab", caster, [caster, a1, a2], [], 0, null)
	if a1.keyword_values.get(KeywordType.DAMAGE, 0) != 60:
		return "a1 expected 60, got %d" % a1.keyword_values.get(KeywordType.DAMAGE, 0)
	if a2.keyword_values.get(KeywordType.DAMAGE, 0) != 90:
		return "a2 expected 90, got %d" % a2.keyword_values.get(KeywordType.DAMAGE, 0)
	# Tick a1 only by 25 → a1 should expire, a2 still buffed
	_tick_n(h, a1, 25)
	if a1.keyword_values.get(KeywordType.DAMAGE, 0) != 50:
		return "a1 after expiry: 50 expected, got %d" % a1.keyword_values.get(KeywordType.DAMAGE, 0)
	if a2.keyword_values.get(KeywordType.DAMAGE, 0) != 90:
		return "a2 (untouched) expected still 90, got %d" % a2.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_stack_refresh() -> String:
	var c := _make_target()
	c.crit_chance = 0
	var eff := _temp_buff("crit_chance", 5, 1.0)   # 20 ticks
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.crit_chance != 5: return "first fire: 5 expected, got %d" % c.crit_chance
	# Tick 10 — half through
	_tick_n(h, c, 10)
	if c.crit_chance != 5: return "mid: still 5 expected, got %d" % c.crit_chance
	# Re-fire same ability_id → stacks (5+5=10) and refreshes duration
	h.fire([eff], "ab", c, [c], [], 0, null)
	if c.crit_chance != 10: return "stacked: 10 expected, got %d" % c.crit_chance
	# Tick 15 more — orig would have expired (10+15=25>20), but refresh extended.
	_tick_n(h, c, 15)
	if c.crit_chance != 10: return "after refresh tick 15: 10 still expected, got %d" % c.crit_chance
	# Tick 10 more (total 25 from refresh) → expires
	_tick_n(h, c, 10)
	if c.crit_chance != 0: return "after total expiry: 0 expected, got %d" % c.crit_chance
	return ""


func _test_tick_scale_duration() -> String:
	var c := _make_target()
	c.tick_scale = 2
	c.crit_chance = 0
	var eff := _temp_buff("crit_chance", 10, 1.0)   # 20 ticks × 2 = 40 ticks
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	# Tick 25 — would expire without scale, should still hold with scale.
	_tick_n(h, c, 25)
	if c.crit_chance != 10:
		return "with tick_scale=2, expected still buffed at 25 ticks; got crit %d" % c.crit_chance
	# Tick 20 more (total 45) → expired.
	_tick_n(h, c, 20)
	if c.crit_chance != 0:
		return "after 45 ticks: expired expected; got %d" % c.crit_chance
	return ""


func _test_crit_buff_affects_rolls() -> String:
	var c := _make_target()
	c.crit_chance = 0
	c._current_tick = 1
	var eff := _temp_buff("crit_chance", 100, 1.0)
	var h := AbilityHandler.new()
	h.fire([eff], "ab", c, [c], [], 0, null)
	# After buff, crit_chance = 100; rolls during window should always crit
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 99999; t.hp = 99999
	c._current_tick = 1; c._crit_roll_counter = 0
	var r: Dictionary = c.apply_keyword(KeywordType.DAMAGE, 10, t)
	if not r.get("is_crit", false):
		return "expected crit during 100% buff window"
	# Expire and re-roll
	_tick_n(h, c, 25)
	c._current_tick = 50; c._crit_roll_counter = 0
	var r2: Dictionary = c.apply_keyword(KeywordType.DAMAGE, 10, t)
	if r2.get("is_crit", false):
		return "expected no crit after buff expired"
	return ""
