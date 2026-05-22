# Run: godot --headless --script res://scripts/tests/test_hasted_state.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")


func _init() -> void:
	print("\n=== Hasted/Conditional-Crit Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["HASTE apply sets hasted_remaining",                 _test_haste_sets_state],
		["higher HASTE overrides remaining (no stack)",       _test_haste_max_not_stack],
		["hasted_remaining decrements per tick",              _test_hasted_decrements],
		["hasted_remaining resets between fights",            _test_hasted_resets],
		["condition_self_hasted gates STAT_BONUS (true)",     _test_cond_hasted_true],
		["condition_self_hasted gates STAT_BONUS (-1=false)", _test_cond_hasted_false],
		["ACTION_DAMAGE_MULT condition_self_hasted active",   _test_admm_hasted_active],
		["ACTION_DAMAGE_MULT condition_self_hasted inactive", _test_admm_hasted_inactive],
		["crit_chance_while_hasted adds when hasted",         _test_crit_while_hasted],
		["crit_chance_while_hasted noop when not hasted",     _test_crit_while_hasted_noop],
		["crit_chance_while_shielded adds when shield>0",     _test_crit_while_shielded],
		["crit_chance_while_shielded noop when shield=0",     _test_crit_while_shielded_noop],
		["STAT_BONUS stat=crit_chance_while_hasted",          _test_stat_bonus_chwh],
		["level reward STAT_BONUS crit_chance_while_shielded",_test_lvl_chws],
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
			print("  ✗ %s\n      → %s" % [test_name, err])

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make(id: String, team: int, col: int, row: int,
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


# ── Hasted state ──────────────────────────────────────────────────────────────

func _test_haste_sets_state() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 100; t.hp = 100
	src.apply_keyword(KeywordType.HASTE, 40, t)
	if t.hasted_remaining != 40:
		return "expected 40, got %d" % t.hasted_remaining
	return ""


func _test_haste_max_not_stack() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 100; t.hp = 100
	src.apply_keyword(KeywordType.HASTE, 40, t)
	src.apply_keyword(KeywordType.HASTE, 30, t)   # lower, ignored
	if t.hasted_remaining != 40: return "lower should not stack/replace; got %d" % t.hasted_remaining
	src.apply_keyword(KeywordType.HASTE, 80, t)   # higher, replaces
	if t.hasted_remaining != 80: return "higher should override; got %d" % t.hasted_remaining
	return ""


func _test_hasted_decrements() -> String:
	# Run a sim with a hasted unit and verify the counter goes down.
	var p := _make("p", 0, 0, 4, 100, 999, 3)
	p.hasted_remaining = 50
	var enemy := _make("enemy", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	# Run 20 ticks-ish: defer doesn't fully control duration, but post-sim we expect
	# p.hasted_remaining decreased from 50.
	sim.run([p] as Array[SimChampion], [enemy] as Array[SimChampion])
	if p.hasted_remaining >= 50:
		return "hasted_remaining didn't decrement (still %d)" % p.hasted_remaining
	return ""


func _test_hasted_resets() -> String:
	var p := _make("p", 0, 0, 4, 100, 999, 3)
	p.hasted_remaining = 100
	var enemy := _make("enemy", 1, 0, 3, 50, 999, 1)
	var sim1 := BattleSimulation.new()
	sim1.run([p] as Array[SimChampion], [enemy] as Array[SimChampion])
	# Reset state for second fight
	p.hp = p.max_hp
	p.hasted_remaining = 25
	var enemy2 := _make("enemy2", 1, 0, 3, 50, 999, 1)
	var sim2 := BattleSimulation.new()
	sim2.run([p] as Array[SimChampion], [enemy2] as Array[SimChampion])
	# After fight, hasted_remaining should be < 25 (decremented from reset value 25)
	# AND must not have started from old fight's value.
	if p.hasted_remaining >= 25:
		return "second fight hasted_remaining never decremented"
	return ""


# ── condition_self_hasted on STAT_BONUS ───────────────────────────────────────

func _test_cond_hasted_true() -> String:
	var hasted := SimChampion.new(); hasted.id = "h"; hasted.hasted_remaining = 20
	var not_hasted := SimChampion.new(); not_hasted.id = "nh"
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 10
	eff.duration_seconds = 0.0
	eff.condition_self_hasted = 1
	var h := AbilityHandler.new()
	h.fire([eff], "t", hasted, [hasted], [], 0, null)
	h.fire([eff], "t", not_hasted, [not_hasted], [], 0, null)
	if hasted.keyword_values.get(KeywordType.DAMAGE, 0) != 10:
		return "hasted: expected 10"
	if not_hasted.keyword_values.get(KeywordType.DAMAGE, 0) != 0:
		return "not-hasted: should be 0 (effect gated)"
	return ""


func _test_cond_hasted_false() -> String:
	var hasted := SimChampion.new(); hasted.id = "h"; hasted.hasted_remaining = 20
	var not_hasted := SimChampion.new(); not_hasted.id = "nh"
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 10
	eff.duration_seconds = 0.0
	eff.condition_self_hasted = -1   # require NOT hasted
	var h := AbilityHandler.new()
	h.fire([eff], "t", hasted, [hasted], [], 0, null)
	h.fire([eff], "t", not_hasted, [not_hasted], [], 0, null)
	if hasted.keyword_values.get(KeywordType.DAMAGE, 0) != 0:
		return "hasted should be gated (0)"
	if not_hasted.keyword_values.get(KeywordType.DAMAGE, 0) != 10:
		return "not-hasted: expected 10"
	return ""


# ── ACTION_DAMAGE_MULT condition_self_hasted ────────────────────────────────

func _test_admm_hasted_active() -> String:
	var p := _make("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	p.hasted_remaining = 1000   # stay hasted entire sim
	var mod := AbilityEffectData.new()
	mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	mod.value = 100
	mod.condition_self_hasted = 1
	p.action_damage_mods = [mod]
	var e := _make("e", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	sim.run([p] as Array[SimChampion], [e] as Array[SimChampion])
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE \
				and ev.actor_id == "p":
			if ev.damage != 40:
				return "expected 40 (20×2 while hasted), got %d" % ev.damage
			return ""
	return "no DAMAGE event"


func _test_admm_hasted_inactive() -> String:
	var p := _make("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	# hasted_remaining = 0 by default
	var mod := AbilityEffectData.new()
	mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	mod.value = 100
	mod.condition_self_hasted = 1
	p.action_damage_mods = [mod]
	var e := _make("e", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	sim.run([p] as Array[SimChampion], [e] as Array[SimChampion])
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE \
				and ev.actor_id == "p":
			if ev.damage != 20:
				return "expected 20 (no haste, no mult), got %d" % ev.damage
			return ""
	return "no DAMAGE event"


# ── crit_chance_while_X ─────────────────────────────────────────────────────

func _test_crit_while_hasted() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_chance_while_hasted = 100   # guaranteed crit while hasted
	src.hasted_remaining = 100
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src._current_tick = 1; src._crit_roll_counter = 0
	var r = src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if not r.get("is_crit", false):
		return "expected crit (while hasted, +100)"
	return ""


func _test_crit_while_hasted_noop() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_chance_while_hasted = 100
	# hasted_remaining = 0
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src._current_tick = 1; src._crit_roll_counter = 0
	var r = src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if r.get("is_crit", false):
		return "should not crit when not hasted"
	return ""


func _test_crit_while_shielded() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_chance_while_shielded = 100
	src.shield = 50
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src._current_tick = 1; src._crit_roll_counter = 0
	var r = src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if not r.get("is_crit", false):
		return "expected crit (shielded, +100)"
	return ""


func _test_crit_while_shielded_noop() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_chance_while_shielded = 100
	# shield = 0
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src._current_tick = 1; src._crit_roll_counter = 0
	var r = src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if r.get("is_crit", false):
		return "should not crit without shield"
	return ""


# ── Stat support ────────────────────────────────────────────────────────────

func _test_stat_bonus_chwh() -> String:
	var c := SimChampion.new()
	c.crit_chance_while_hasted = 0
	var h := AbilityHandler.new()
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "crit_chance_while_hasted"
	eff.value = 30
	eff.duration_seconds = 0.0
	h.fire([eff], "x", c, [c], [], 0, null)
	if c.crit_chance_while_hasted != 30:
		return "expected 30, got %d" % c.crit_chance_while_hasted
	return ""


func _test_lvl_chws() -> String:
	var c := SimChampion.new()
	c.crit_chance_while_shielded = 0
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "crit_chance_while_shielded"
	r.value = 15
	UnitLevelHandler.apply_reward(r, c)
	if c.crit_chance_while_shielded != 15:
		return "expected 15, got %d" % c.crit_chance_while_shielded
	return ""
