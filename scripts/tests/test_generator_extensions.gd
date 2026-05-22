# Run: godot --headless --script res://scripts/tests/test_generator_extensions.gd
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
const PassiveData := preload("res://scripts/data/passive_data.gd")


func _init() -> void:
	print("\n=== M27-extra Engine Extension Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# A — kill_multiplier_pct as level-reward stat
		["A: level reward STAT_BONUS kill_multiplier_pct",   _test_kmp_level_reward],
		["A: ability STAT_BONUS kill_multiplier_pct",        _test_kmp_ability],
		# B — HIGHEST_N_THREAT ability target
		["B: HIGHEST_N_THREAT picks top-N by threat",        _test_highest_n_threat],
		# C — value_from_ctx_target_stat
		["C: ctx-target scaling on KEYWORD_APPLY",           _test_ctx_kw_scaling],
		["C: ctx-target scaling on STAT_BONUS",              _test_ctx_stat_scaling],
		["C: takes precedence over caster-stat",             _test_ctx_overrides_caster],
		# D — CRIT_GUARANTEED_CHARGES_ADD
		["D: ability grants crit_guaranteed_charges",        _test_crit_charges_add],
		["D: guaranteed charge survives until used",         _test_crit_charges_used],
		# F — ACTION_DAMAGE_MOD_ADD/REPLACE rewards
		["F: ACTION_DAMAGE_MOD_ADD appends a mod",           _test_admm_add],
		["F: ACTION_DAMAGE_MOD_REPLACE replaces at index",   _test_admm_replace],
		# G — ON_DAMAGE_THRESHOLD
		["G: ON_DAMAGE_THRESHOLD fires every N damage",      _test_damage_threshold],
		["G: counter resets between fights",                 _test_damage_threshold_reset],
		# E — extra_passives
		["E: extra_passive fires alongside main",            _test_extra_passive_fires],
		["E: extra_passive supports EVERY_N_TICKS",          _test_extra_every_n],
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


func _stat_self(stat: String, value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.STAT_BONUS
	e.target = AbilityEffectData.Target.SELF
	e.stat = stat
	e.value = value
	e.duration_seconds = 0.0
	return e


# ── A ─────────────────────────────────────────────────────────────────────────

func _test_kmp_level_reward() -> String:
	var c := SimChampion.new()
	c.kill_multiplier_pct = 100
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = "kill_multiplier_pct"
	r.value = 50
	UnitLevelHandler.apply_reward(r, c)
	if c.kill_multiplier_pct != 150:
		return "expected 150, got %d" % c.kill_multiplier_pct
	return ""


func _test_kmp_ability() -> String:
	var c := SimChampion.new()
	c.kill_multiplier_pct = 100
	var eff := _stat_self("kill_multiplier_pct", 50)
	var h := AbilityHandler.new()
	h.fire([eff], "x", c, [c], [], 0, null)
	if c.kill_multiplier_pct != 150:
		return "expected 150, got %d" % c.kill_multiplier_pct
	return ""


# ── B ─────────────────────────────────────────────────────────────────────────

func _test_highest_n_threat() -> String:
	var caster := _make("c", 0, 0, 4)
	var hi := _make("hi", 1, 0, 3); hi.base_threat = 50
	var mid := _make("mid", 1, 1, 3); mid.base_threat = 20
	var lo := _make("lo", 1, 2, 3); lo.base_threat = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.HIGHEST_N_THREAT
	eff.target_param = 2
	eff.stat = "hp"
	eff.value = -10
	eff.duration_seconds = 0.0
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [hi, mid, lo], 0, null)
	if hi.max_hp != 90: return "hi expected 90, got %d" % hi.max_hp
	if mid.max_hp != 90: return "mid expected 90, got %d" % mid.max_hp
	if lo.max_hp != 100: return "lo should be unchanged, got %d" % lo.max_hp
	return ""


# ── C ─────────────────────────────────────────────────────────────────────────

func _test_ctx_kw_scaling() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var ctx := SimChampion.new(); ctx.id = "ctx"
	ctx.max_hp = 1000; ctx.hp = 1000
	ctx.keyword_values = {KeywordType.DAMAGE: 40}
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.keyword = KeywordType.DAMAGE
	eff.value_from_ctx_target_stat = "damage"
	eff.value_scale_percent = 100   # × 1.0
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [ctx], 0, ctx)
	# ctx is the target. 40 × 100% = 40 damage to ctx.
	if ctx.hp != 960:
		return "ctx should take 40 damage; hp=%d" % ctx.hp
	return ""


func _test_ctx_stat_scaling() -> String:
	# Warlord-style passive: STAT_BONUS damage to SELF, value derived from
	# killed ctx_target's damage.
	var caster := SimChampion.new(); caster.id = "c"
	caster.keyword_values = {KeywordType.DAMAGE: 100}
	var dead := SimChampion.new(); dead.id = "dead"
	dead.keyword_values = {KeywordType.DAMAGE: 30}
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.duration_seconds = 0.0
	eff.value_from_ctx_target_stat = "damage"
	eff.value_scale_percent = 100
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [], 0, dead)
	if caster.keyword_values.get(KeywordType.DAMAGE, 0) != 130:
		return "expected 130 (100+30), got %d" % caster.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_ctx_overrides_caster() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	caster.keyword_values = {KeywordType.DAMAGE: 100}
	var ctx := SimChampion.new(); ctx.id = "ctx"
	ctx.keyword_values = {KeywordType.DAMAGE: 30}
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.duration_seconds = 0.0
	eff.value_from_caster_stat = "damage"        # should be overridden
	eff.value_from_ctx_target_stat = "damage"
	eff.value_scale_percent = 100
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [], 0, ctx)
	# Should use ctx (30), not caster (100). Result: 100 + 30 = 130.
	if caster.keyword_values.get(KeywordType.DAMAGE, 0) != 130:
		return "ctx must take precedence; got %d" % caster.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


# ── D ─────────────────────────────────────────────────────────────────────────

func _test_crit_charges_add() -> String:
	var c := SimChampion.new()
	c.crit_guaranteed_charges = 0
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.CRIT_GUARANTEED_CHARGES_ADD
	eff.target = AbilityEffectData.Target.SELF
	eff.value = 3
	var h := AbilityHandler.new()
	h.fire([eff], "x", c, [c], [], 0, null)
	if c.crit_guaranteed_charges != 3:
		return "expected 3, got %d" % c.crit_guaranteed_charges
	return ""


func _test_crit_charges_used() -> String:
	var c := SimChampion.new()
	c.crit_guaranteed_charges = 1
	c.crit_chance = 0
	var t := SimChampion.new(); t.id = "t"; t.max_hp = 9999; t.hp = 9999
	var r1 = c.apply_keyword(KeywordType.DAMAGE, 10, t)
	if not r1.get("is_crit", false): return "first damage should crit (charge)"
	var r2 = c.apply_keyword(KeywordType.DAMAGE, 10, t)
	if r2.get("is_crit", false): return "second damage should not crit (charge consumed)"
	return ""


# ── F ─────────────────────────────────────────────────────────────────────────

func _test_admm_add() -> String:
	var c := SimChampion.new()
	c.action_damage_mods = []
	var mod := AbilityEffectData.new()
	mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	mod.value = 100
	mod.condition_target_stunned = 1
	var r := LevelReward.new()
	r.type = "ACTION_DAMAGE_MOD_ADD"
	var typed: Array[Resource] = []
	typed.assign([mod])
	r.ability_effects = typed
	UnitLevelHandler.apply_reward(r, c)
	if c.action_damage_mods.size() != 1:
		return "expected 1 mod, got %d" % c.action_damage_mods.size()
	if c.action_damage_mods[0].value != 100:
		return "wrong mod value"
	return ""


func _test_admm_replace() -> String:
	var c := SimChampion.new()
	var old_mod := AbilityEffectData.new()
	old_mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	old_mod.value = 50
	old_mod.condition_self_hp_pct_below = 50
	c.action_damage_mods = [old_mod]
	var new_mod := AbilityEffectData.new()
	new_mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	new_mod.value = 50
	new_mod.condition_self_hp_pct_below = 65   # raised threshold
	var r := LevelReward.new()
	r.type = "ACTION_DAMAGE_MOD_REPLACE"
	r.value = 0   # index to replace
	var typed2: Array[Resource] = []
	typed2.assign([new_mod])
	r.ability_effects = typed2
	UnitLevelHandler.apply_reward(r, c)
	if c.action_damage_mods.size() != 1:
		return "size changed unexpectedly"
	if c.action_damage_mods[0].condition_self_hp_pct_below != 65:
		return "threshold not updated"
	return ""


# ── G ─────────────────────────────────────────────────────────────────────────

func _test_damage_threshold() -> String:
	# Caster does 100 damage per action; threshold 300 → fire on 3rd action.
	var p := _make("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	p.unit_id = "p"
	p.passive_trigger = AbilityTrigger.ON_DAMAGE_THRESHOLD
	p.passive_trigger_param = 300.0
	p.passive_effects = [_stat_self("hp", 1)]
	var e := _make("e", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	sim.run([p] as Array[SimChampion], [e] as Array[SimChampion])
	# Count STAT_BONUS events from passive
	var fires: int = 0
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.STAT_BONUS and ev.target_id == "p" and ev.stat == "hp":
			fires += 1
	# Each fire crosses one 300-step.
	# Threshold fires depend on total damage dealt before storm kills both.
	# We just check fires > 0 (verifying it triggers at all).
	if fires == 0:
		return "ON_DAMAGE_THRESHOLD never fired"
	# Verify counter matches damage thresholds passed
	var expected_fires: int = p.total_damage_dealt / 300
	if p.damage_threshold_fires != expected_fires:
		return "fires counter %d != %d" % [p.damage_threshold_fires, expected_fires]
	return ""


func _test_damage_threshold_reset() -> String:
	var p := _make("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	p.unit_id = "p"
	p.passive_trigger = AbilityTrigger.ON_DAMAGE_THRESHOLD
	p.passive_trigger_param = 300.0
	p.passive_effects = [_stat_self("hp", 1)]
	var e := _make("e", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	sim.run([p] as Array[SimChampion], [e] as Array[SimChampion])
	if p.damage_threshold_fires == 0:
		return "precondition: first fight didn't trigger"
	# Reset HP for second fight; sim should reset damage_threshold_fires.
	p.hp = p.max_hp
	var e2 := _make("e2", 1, 0, 3, 9999, 999, 1)
	var sim2 := BattleSimulation.new()
	sim2.run([p] as Array[SimChampion], [e2] as Array[SimChampion])
	# damage_threshold_fires should match total_damage_dealt / 300 in fight 2,
	# not accumulate over both fights.
	var expected: int = p.total_damage_dealt / 300
	if p.damage_threshold_fires != expected:
		return "fires not reset; %d != %d" % [p.damage_threshold_fires, expected]
	return ""


# ── E ─────────────────────────────────────────────────────────────────────────

func _test_extra_passive_fires() -> String:
	# Unit with main passive ON_ACTION and an extra passive ON_DAMAGE.
	# Both should fire when an action that deals damage occurs.
	var p := _make("p", 0, 0, 4, 100, 1, 3)
	p.unit_id = "p"
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	# Main passive: ON_ACTION → +hp
	p.passive_trigger = AbilityTrigger.ON_ACTION
	p.passive_effects = [_stat_self("hp", 1)]
	# Extra passive: ON_DAMAGE → +damage
	var pd := PassiveData.new()
	pd.trigger = AbilityTrigger.ON_DAMAGE
	var typed: Array[Resource] = []
	typed.assign([_stat_self("damage", 1)])
	pd.effects = typed
	p.extra_passives = [pd]
	var e := _make("e", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	sim.run([p] as Array[SimChampion], [e] as Array[SimChampion])
	var hp_fires: int = 0
	var dmg_fires: int = 0
	for ev in sim.get_events():
		if ev.type != BattleEvent.Type.STAT_BONUS:
			continue
		if ev.target_id != "p":
			continue
		if ev.stat == "hp":
			hp_fires += 1
		elif ev.stat == "damage":
			dmg_fires += 1
	if hp_fires == 0:
		return "main passive did not fire"
	if dmg_fires == 0:
		return "extra passive did not fire"
	return ""


func _test_extra_every_n() -> String:
	# Extra passive with EVERY_N_TICKS trigger.
	var p := _make("p", 0, 0, 4, 100, 999, 3)   # no actions
	p.unit_id = "p"
	var pd := PassiveData.new()
	pd.trigger = AbilityTrigger.EVERY_N_TICKS
	pd.trigger_param = 1.0    # every 20 ticks
	var typed: Array[Resource] = []
	typed.assign([_stat_self("hp", 1)])
	pd.effects = typed
	p.extra_passives = [pd]
	var e := _make("e", 1, 0, 3, 9999, 999, 1)
	var sim := BattleSimulation.new()
	sim.run([p] as Array[SimChampion], [e] as Array[SimChampion])
	var fires: int = 0
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.STAT_BONUS and ev.target_id == "p" and ev.stat == "hp":
			fires += 1
	if fires < 5:
		return "expected several EVERY_N_TICKS fires, got %d" % fires
	return ""
