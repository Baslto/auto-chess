# Run: godot --headless --script res://scripts/tests/test_cdr.gd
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


func _init() -> void:
	print("\n=== M23 CDR Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["CDR_APPLY reduces target current_cooldown",        _test_cdr_reduces],
		["CDR_APPLY clamps at 0 (over-reduction)",           _test_cdr_clamp_zero],
		["CDR_APPLY value 0 → noop",                         _test_cdr_zero_noop],
		["CDR_APPLY ALL_ALLIES affects every ally",          _test_cdr_all_allies],
		["CDR_APPLY does NOT fire ON_ALLY_HASTED",           _test_cdr_no_haste_trigger],
		["HASTE keyword still fires ON_ALLY_HASTED (regress)", _test_haste_still_triggers],
		["CDR_APPLY emits STAT_BONUS event (stat=current_cooldown)", _test_cdr_event],
		["CDR_APPLY tick_scale scaling",                     _test_cdr_tick_scale],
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


func _stat_self(stat: String, value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.STAT_BONUS
	e.target = AbilityEffectData.Target.SELF
	e.stat = stat
	e.value = value
	e.duration_seconds = 0.0
	return e


func _attach_passive(c: SimChampion, trigger: int, eff: AbilityEffectData) -> void:
	c.unit_id = c.id
	c.passive_trigger = trigger
	c.passive_effects = [eff]


func _run_sim(t0: Array[SimChampion], t1: Array[SimChampion]) -> Array:
	var sim := BattleSimulation.new()
	var result: BattleResult = sim.run(t0, t1)
	return [sim, result, sim.get_events()]


func _count_passive_fires(events: Array, target_id: String, stat: String) -> int:
	var n: int = 0
	for ev in events:
		if ev.type == BattleEvent.Type.STAT_BONUS \
				and ev.target_id == target_id \
				and ev.stat == stat:
			n += 1
	return n


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_cdr_reduces() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.current_cooldown = 50
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CDR_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 20
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	if t.current_cooldown != 30:
		return "expected 30, got %d" % t.current_cooldown
	return ""


func _test_cdr_clamp_zero() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.current_cooldown = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CDR_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 50
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	if t.current_cooldown != 0:
		return "expected 0, got %d" % t.current_cooldown
	return ""


func _test_cdr_zero_noop() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.current_cooldown = 50
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CDR_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 0
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	if t.current_cooldown != 50:
		return "expected unchanged 50, got %d" % t.current_cooldown
	return ""


func _test_cdr_all_allies() -> String:
	var caster := SimChampion.new(); caster.id = "c"; caster.current_cooldown = 40
	var a1 := SimChampion.new(); a1.id = "a1"; a1.current_cooldown = 30
	var a2 := SimChampion.new(); a2.id = "a2"; a2.current_cooldown = 25
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CDR_APPLY
	eff.target = AbilityEffectData.Target.ALL_ALLIES
	eff.value = 10
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster, a1, a2], [], 0, null)
	if caster.current_cooldown != 30: return "caster: 30 expected, got %d" % caster.current_cooldown
	if a1.current_cooldown != 20: return "a1: 20 expected, got %d" % a1.current_cooldown
	if a2.current_cooldown != 15: return "a2: 15 expected, got %d" % a2.current_cooldown
	return ""


func _test_cdr_no_haste_trigger() -> String:
	# Caster has CDR_APPLY ability that targets an ally; ally has ON_ALLY_HASTED passive.
	# The passive must NOT fire from CDR.
	var caster := _make_unit("c", 0, 0, 4, 100, 5, 3)
	caster.unit_id = "c"
	caster.keywords = [KeywordType.DAMAGE]   # need an offensive keyword to act
	caster.keyword_values = {KeywordType.DAMAGE: 1}
	caster.mana_cost = 10
	caster.mana_current = 10
	# Active: CDR 5 to ALL_ALLIES
	var ae := AbilityEffectData.new()
	ae.effect = AbilityEffectData.Effect.CDR_APPLY
	ae.target = AbilityEffectData.Target.ALL_ALLIES
	ae.value = 5
	caster.active_effects = [ae]

	var watcher := _make_unit("watcher", 0, 1, 4, 100, 999, 1)
	_attach_passive(watcher, AbilityTrigger.ON_ALLY_HASTED, _stat_self("hp", 1))

	var enemy := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[caster, watcher] as Array[SimChampion],
			[enemy] as Array[SimChampion])
	if _count_passive_fires(data[2], "watcher", "hp") != 0:
		return "ON_ALLY_HASTED fired from CDR (should not)"
	return ""


func _test_haste_still_triggers() -> String:
	# Regression: HASTE keyword still fires ON_ALLY_HASTED.
	var haster := _make_unit("h", 0, 0, 4, 100, 5, 3)
	haster.keywords = [KeywordType.HASTE]
	haster.keyword_values = {KeywordType.HASTE: 5}
	var hasted := _make_unit("hasted", 0, 1, 4, 100, 999, 1); hasted.hp = 30
	var watcher := _make_unit("watcher", 0, 2, 4, 100, 999, 1)
	_attach_passive(watcher, AbilityTrigger.ON_ALLY_HASTED, _stat_self("hp", 1))
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[haster, hasted, watcher] as Array[SimChampion],
			[e] as Array[SimChampion])
	if _count_passive_fires(data[2], "watcher", "hp") == 0:
		return "HASTE keyword should still trigger ON_ALLY_HASTED"
	return ""


func _test_cdr_event() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var t := SimChampion.new(); t.id = "t"
	t.current_cooldown = 30
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CDR_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 10
	var h := AbilityHandler.new()
	var evs: Array = h.fire([eff], "ability_x", caster, [caster], [t], 5, t)
	for ev in evs:
		if ev.type == BattleEvent.Type.STAT_BONUS \
				and ev.target_id == "t" \
				and ev.stat == "current_cooldown":
			if ev.damage != -10:
				return "expected damage -10 (reduction), got %d" % ev.damage
			if ev.ability_id != "ability_x":
				return "expected ability_id 'ability_x', got '%s'" % ev.ability_id
			return ""
	return "no CDR event emitted"


func _test_cdr_tick_scale() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	caster.tick_scale = 2
	var t := SimChampion.new(); t.id = "t"
	t.current_cooldown = 100
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CDR_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 10   # × tick_scale 2 = 20
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	if t.current_cooldown != 80:
		return "expected 80 (100-20), got %d" % t.current_cooldown
	return ""
