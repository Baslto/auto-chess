# Run: godot --headless --script res://scripts/tests/test_conditional_effects.gd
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
const UnitData := preload("res://scripts/data/unit_data.gd")


func _init() -> void:
	print("\n=== M20 Conditional-Effect Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# ACTION_DAMAGE_MULT
		["ACTION_DAMAGE_MULT below 50% HP scales damage",       _test_admm_hp_threshold_active],
		["ACTION_DAMAGE_MULT above 50% HP no scale",            _test_admm_hp_threshold_inactive],
		["ACTION_DAMAGE_MULT target stunned",                   _test_admm_target_stunned],
		["ACTION_DAMAGE_MULT target slowed",                    _test_admm_target_slowed],
		["ACTION_DAMAGE_MULT condition_keyword burn",           _test_admm_target_burning],
		["multiple ACTION_DAMAGE_MULT compound",                _test_admm_compound],
		["ACTION_DAMAGE_MULT × crit combine correctly",         _test_admm_crit_combo],
		["UnitData preserves action_damage_mods",               _test_unit_data_preserves],

		# self-conditions on STAT_BONUS / KEYWORD_APPLY abilities
		["self_has_shield=1 gates effect",                      _test_self_has_shield_true],
		["self_has_shield=-1 gates effect",                     _test_self_has_shield_false],
		["self_hp_pct_below gates effect",                      _test_self_hp_pct_below],

		# target-condition extensions in ability_handler filter
		["condition_target_stunned filters targets",            _test_filter_target_stunned],
		["condition_target_slowed filters targets",             _test_filter_target_slowed],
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


func _first_dmg_event(events: Array, actor: String) -> BattleEvent:
	var first_tick: int = -1
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == actor:
			first_tick = ev.tick
			break
	for ev in events:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.actor_id == actor \
				and ev.keyword == KeywordType.DAMAGE:
			return ev
	return null


func _admm(value_pct: int) -> AbilityEffectData:
	# Convenience: ACTION_DAMAGE_MULT with given value (no conditions yet).
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	e.value = value_pct
	return e


# ── ACTION_DAMAGE_MULT ───────────────────────────────────────────────────────

func _test_admm_hp_threshold_active() -> String:
	# Lastblood-style: below 50% HP → +50% Damage
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.hp = 30   # 30% < 50%
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	var eff := _admm(50)
	eff.condition_self_hp_pct_below = 50
	p.action_damage_mods = [eff]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 20 × 1.5 = 30
	if ev.damage != 30:
		return "expected 30 (20×1.5), got %d" % ev.damage
	return ""


func _test_admm_hp_threshold_inactive() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.hp = 80   # 80% >= 50%
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	var eff := _admm(50)
	eff.condition_self_hp_pct_below = 50
	p.action_damage_mods = [eff]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	if ev.damage != 20:
		return "expected 20 (no scale), got %d" % ev.damage
	return ""


func _test_admm_target_stunned() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	var eff := _admm(65)
	eff.condition_target_stunned = 1
	p.action_damage_mods = [eff]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	e.stun_remaining = 99999  # remains stunned the whole sim
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 20 × 1.65 = 33
	if ev.damage != 33:
		return "expected 33 (20×1.65), got %d" % ev.damage
	return ""


func _test_admm_target_slowed() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	var eff := _admm(40)
	eff.condition_target_slowed = 1
	p.action_damage_mods = [eff]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	e.slow_active_value = 30
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 20 × 1.4 = 28
	if ev.damage != 28:
		return "expected 28 (20×1.4), got %d" % ev.damage
	return ""


func _test_admm_target_burning() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	var eff := _admm(35)
	eff.condition_keyword = KeywordType.BURN
	eff.condition_value_min = 1
	p.action_damage_mods = [eff]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	e.kw_burn_stacks = 3
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 20 × 1.35 = 27
	if ev.damage != 27:
		return "expected 27 (20×1.35), got %d" % ev.damage
	return ""


func _test_admm_compound() -> String:
	# Two mods: +50% (hp threshold) and +35% (burning) both active → 1.5 × 1.35 = 2.025
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.hp = 30
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	var eff1 := _admm(50)
	eff1.condition_self_hp_pct_below = 50
	var eff2 := _admm(35)
	eff2.condition_keyword = KeywordType.BURN
	eff2.condition_value_min = 1
	p.action_damage_mods = [eff1, eff2]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	e.kw_burn_stacks = 1
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 100 × 1.5 × 1.35 = 202.5 → 203
	if ev.damage != 203:
		return "expected 203 (100×1.5×1.35), got %d" % ev.damage
	return ""


func _test_admm_crit_combo() -> String:
	# Crit applies on top of mult: 100 × 1.5 (mult) × 2 (crit) = 300
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.hp = 30
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	p.crit_chance = 100
	p.crit_damage_pct = 200
	var eff := _admm(50)
	eff.condition_self_hp_pct_below = 50
	p.action_damage_mods = [eff]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	if ev.damage != 300:
		return "expected 300 (100×1.5×2), got %d" % ev.damage
	return ""


func _test_unit_data_preserves() -> String:
	var ud := UnitData.new()
	ud.unit_id = "x"
	var eff := _admm(40)
	eff.condition_target_stunned = 1
	ud.action_damage_mods = [eff]
	var sim: SimChampion = ud.to_sim_champion()
	if sim.action_damage_mods.size() != 1:
		return "expected 1 mod, got %d" % sim.action_damage_mods.size()
	return ""


# ── self-conditions on STAT_BONUS ────────────────────────────────────────────

func _test_self_has_shield_true() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.shield = 30
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "hp"
	eff.value = 10
	eff.duration_seconds = 0.0
	eff.condition_self_has_shield = 1   # require shield
	var handler := AbilityHandler.new()
	handler.fire([eff], "test", caster, [caster], [], 0, null)
	if caster.max_hp != 11:   # SimChampion default max_hp=1; +10 → 11
		return "expected 11, got %d" % caster.max_hp

	# Same effect on a unit WITHOUT shield → effect must be skipped
	var c2 := SimChampion.new()
	c2.id = "c2"
	c2.shield = 0
	handler.fire([eff], "test", c2, [c2], [], 0, null)
	if c2.max_hp != 1:
		return "expected unchanged max_hp 1, got %d" % c2.max_hp
	return ""


func _test_self_has_shield_false() -> String:
	var c1 := SimChampion.new(); c1.id = "c1"; c1.shield = 0
	var c2 := SimChampion.new(); c2.id = "c2"; c2.shield = 30
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "hp"
	eff.value = 10
	eff.duration_seconds = 0.0
	eff.condition_self_has_shield = -1   # require NO shield
	var handler := AbilityHandler.new()
	handler.fire([eff], "test", c1, [c1], [], 0, null)
	handler.fire([eff], "test", c2, [c2], [], 0, null)
	if c1.max_hp != 11: return "c1 (no shield) expected 11, got %d" % c1.max_hp
	if c2.max_hp != 1:  return "c2 (shielded) expected unchanged 1, got %d" % c2.max_hp
	return ""


func _test_self_hp_pct_below() -> String:
	var low := SimChampion.new(); low.id = "low"; low.max_hp = 100; low.hp = 30
	var high := SimChampion.new(); high.id = "high"; high.max_hp = 100; high.hp = 80
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 10
	eff.duration_seconds = 0.0
	eff.condition_self_hp_pct_below = 50
	var handler := AbilityHandler.new()
	handler.fire([eff], "t", low, [low], [], 0, null)
	handler.fire([eff], "t", high, [high], [], 0, null)
	if low.keyword_values.get(KeywordType.DAMAGE, 0) != 10:
		return "low-hp: expected damage 10"
	if high.keyword_values.get(KeywordType.DAMAGE, 0) != 0:
		return "high-hp: expected damage 0 (effect skipped)"
	return ""


# ── target conditions on ability filter ─────────────────────────────────────

func _test_filter_target_stunned() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var stunned := SimChampion.new(); stunned.id = "stunned"; stunned.max_hp = 100; stunned.hp = 100
	stunned.stun_remaining = 50
	var clean := SimChampion.new(); clean.id = "clean"; clean.max_hp = 100; clean.hp = 100
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.stat = "hp"
	eff.value = -10
	eff.duration_seconds = 0.0
	eff.condition_target_stunned = 1
	var handler := AbilityHandler.new()
	handler.fire([eff], "t", caster, [caster], [stunned, clean], 0, null)
	if stunned.max_hp != 90: return "stunned: expected 90, got %d" % stunned.max_hp
	if clean.max_hp != 100: return "clean: expected unchanged 100, got %d" % clean.max_hp
	return ""


func _test_filter_target_slowed() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var slow := SimChampion.new(); slow.id = "slow"; slow.max_hp = 100; slow.hp = 100
	slow.slow_active_value = 30
	var clean := SimChampion.new(); clean.id = "clean"; clean.max_hp = 100; clean.hp = 100
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.stat = "hp"
	eff.value = -10
	eff.duration_seconds = 0.0
	eff.condition_target_slowed = 1
	var handler := AbilityHandler.new()
	handler.fire([eff], "t", caster, [caster], [slow, clean], 0, null)
	if slow.max_hp != 90: return "slow: expected 90, got %d" % slow.max_hp
	if clean.max_hp != 100: return "clean: expected unchanged 100, got %d" % clean.max_hp
	return ""
