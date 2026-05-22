# Run: godot --headless --script res://scripts/tests/test_theme_counters.gd
#
# M41b — Generic counter fields on SimChampion + condition_self_counter
# (read via _read_caster_dynamic_stat). Counters needed for theme-system
# threshold triggers (KMR Awakening, Xianxia BATTLE_END buffs).
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")


func _init() -> void:
	print("\n=== M41b Generic-Counter Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Field-existence
		["SimChampion has crit_count",                       _test_crit_count_field],
		["SimChampion has slow_applied_count",               _test_slow_applied_count_field],
		["SimChampion has stun_applied_count",               _test_stun_applied_count_field],
		["SimChampion has burn_dealt_count",                 _test_burn_dealt_count_field],
		["SimChampion has poison_dealt_count",               _test_poison_dealt_count_field],
		["SimChampion has ally_death_count",                 _test_ally_death_count_field],
		["SimChampion has dot_stacks_applied_count",         _test_dot_stacks_field],
		["SimChampion has heal_action_count",                _test_heal_action_count_field],
		# Counter increments via apply_keyword
		["BURN application increments burn_dealt_count",     _test_burn_dealt_increments],
		["POISON application increments poison_dealt_count", _test_poison_dealt_increments],
		["SLOW application increments slow_applied_count",   _test_slow_applied_increments],
		["STUN application increments stun_applied_count",   _test_stun_applied_increments],
		["HEALING application increments heal_action_count", _test_heal_action_increments],
		["dot_stacks_applied = burn_dealt + poison_dealt",   _test_dot_stacks_sum],
		# Counter increments via _roll_crit
		["successful crit increments crit_count",            _test_crit_count_increments],
		["non-crit damage does not increment crit_count",    _test_crit_count_no_increment],
		# AbilityEffectData condition_self_counter
		["AbilityEffectData has condition_self_counter",     _test_effectdata_counter_field],
		["condition_self_counter gates effect when below",   _test_counter_condition_blocks],
		["condition_self_counter passes when met",           _test_counter_condition_passes],
		# Reset per fight
		["counters reset to 0 in BattleSimulation.run()",    _test_counters_reset_per_fight],
		# Stat-read via _read_caster_dynamic_stat
		["_read_caster_dynamic_stat returns crit_count",     _test_read_crit_count_stat],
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


# ── Helpers ────────────────────────────────────────────────────────────────

func _make_unit(id: String) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.unit_id = id
	c.hp = 100
	c.max_hp = 100
	return c


# ── Field-existence tests ──────────────────────────────────────────────────

func _test_crit_count_field() -> String:
	var c := SimChampion.new()
	if not ("crit_count" in c):
		return "missing crit_count"
	if c.crit_count != 0:
		return "default crit_count = %d, expected 0" % c.crit_count
	return ""


func _test_slow_applied_count_field() -> String:
	var c := SimChampion.new()
	if not ("slow_applied_count" in c):
		return "missing slow_applied_count"
	return ""


func _test_stun_applied_count_field() -> String:
	var c := SimChampion.new()
	if not ("stun_applied_count" in c):
		return "missing stun_applied_count"
	return ""


func _test_burn_dealt_count_field() -> String:
	var c := SimChampion.new()
	if not ("burn_dealt_count" in c):
		return "missing burn_dealt_count"
	return ""


func _test_poison_dealt_count_field() -> String:
	var c := SimChampion.new()
	if not ("poison_dealt_count" in c):
		return "missing poison_dealt_count"
	return ""


func _test_ally_death_count_field() -> String:
	var c := SimChampion.new()
	if not ("ally_death_count" in c):
		return "missing ally_death_count"
	return ""


func _test_dot_stacks_field() -> String:
	var c := SimChampion.new()
	if not ("dot_stacks_applied_count" in c):
		return "missing dot_stacks_applied_count"
	return ""


func _test_heal_action_count_field() -> String:
	var c := SimChampion.new()
	if not ("heal_action_count" in c):
		return "missing heal_action_count"
	return ""


# ── Counter-increment tests via apply_keyword ──────────────────────────────

func _test_burn_dealt_increments() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.apply_keyword(KeywordType.BURN, 5, tgt)
	if src.burn_dealt_count != 1:
		return "expected 1 burn-application, got %d" % src.burn_dealt_count
	src.apply_keyword(KeywordType.BURN, 3, tgt)
	if src.burn_dealt_count != 2:
		return "expected 2 burn-applications, got %d" % src.burn_dealt_count
	return ""


func _test_poison_dealt_increments() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.apply_keyword(KeywordType.POISON, 5, tgt)
	if src.poison_dealt_count != 1:
		return "expected 1 poison-application, got %d" % src.poison_dealt_count
	return ""


func _test_slow_applied_increments() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.apply_keyword(KeywordType.SLOW, 30, tgt)
	if src.slow_applied_count != 1:
		return "expected 1 slow-application, got %d" % src.slow_applied_count
	return ""


func _test_stun_applied_increments() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.apply_keyword(KeywordType.STUN, 30, tgt)
	if src.stun_applied_count != 1:
		return "expected 1 stun-application, got %d" % src.stun_applied_count
	return ""


func _test_heal_action_increments() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	tgt.hp = 50  # allow heal to actually happen
	src.apply_keyword(KeywordType.HEALING, 20, tgt)
	if src.heal_action_count != 1:
		return "expected 1 heal-action, got %d" % src.heal_action_count
	return ""


func _test_dot_stacks_sum() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.apply_keyword(KeywordType.BURN, 5, tgt)
	src.apply_keyword(KeywordType.POISON, 3, tgt)
	src.apply_keyword(KeywordType.BURN, 2, tgt)
	# dot_stacks_applied_count = burn_dealt_count + poison_dealt_count = 2 + 1 = 3
	if src.dot_stacks_applied_count != 3:
		return "expected 3 dot-stacks, got %d" % src.dot_stacks_applied_count
	return ""


# ── Crit-count tests ───────────────────────────────────────────────────────

func _test_crit_count_increments() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.crit_guaranteed_charges = 2
	src.apply_keyword(KeywordType.DAMAGE, 10, tgt)
	if src.crit_count != 1:
		return "expected 1 crit after guaranteed roll, got %d" % src.crit_count
	src.apply_keyword(KeywordType.DAMAGE, 10, tgt)
	if src.crit_count != 2:
		return "expected 2 crits, got %d" % src.crit_count
	return ""


func _test_crit_count_no_increment() -> String:
	var src := _make_unit("src")
	var tgt := _make_unit("tgt")
	src.crit_chance = 0  # impossible crit
	src.apply_keyword(KeywordType.DAMAGE, 10, tgt)
	if src.crit_count != 0:
		return "expected 0 crits with 0% chance, got %d" % src.crit_count
	return ""


# ── AbilityEffectData condition_self_counter ──────────────────────────────

func _test_effectdata_counter_field() -> String:
	var ed := AbilityEffectData.new()
	if not ("condition_self_counter" in ed):
		return "missing condition_self_counter"
	if ed.condition_self_counter != "":
		return "default condition_self_counter = '%s', expected ''" % ed.condition_self_counter
	if ed.condition_self_counter_min != 0:
		return "default condition_self_counter_min = %d, expected 0" % ed.condition_self_counter_min
	return ""


func _test_counter_condition_blocks() -> String:
	# Set counter min = 3, caster's crit_count = 0 → effect blocked.
	var caster := _make_unit("caster")
	caster.crit_count = 0  # below threshold
	var ally := _make_unit("ally")

	var ed := AbilityEffectData.new()
	ed.effect = AbilityEffectData.Effect.STAT_BONUS
	ed.target = AbilityEffectData.Target.SELF
	ed.stat = "hp"
	ed.value = 50
	ed.condition_self_counter = "crit_count"
	ed.condition_self_counter_min = 3

	var handler := AbilityHandler.new()
	handler.fire([ed], "test_ab", caster, [caster], [ally], 1)

	# Expected: no max_hp change because counter check failed.
	if caster.max_hp != 100:
		return "max_hp = %d, expected 100 (condition should block)" % caster.max_hp
	return ""


func _test_counter_condition_passes() -> String:
	var caster := _make_unit("caster")
	caster.crit_count = 5  # above threshold
	var ally := _make_unit("ally")

	var ed := AbilityEffectData.new()
	ed.effect = AbilityEffectData.Effect.STAT_BONUS
	ed.target = AbilityEffectData.Target.SELF
	ed.stat = "hp"
	ed.value = 50
	ed.condition_self_counter = "crit_count"
	ed.condition_self_counter_min = 3

	var handler := AbilityHandler.new()
	handler.fire([ed], "test_ab", caster, [caster], [ally], 1)

	if caster.max_hp != 150:
		return "max_hp = %d, expected 150 (condition should pass)" % caster.max_hp
	return ""


# ── Reset per fight ────────────────────────────────────────────────────────

func _test_counters_reset_per_fight() -> String:
	# Make a unit with non-zero counters, run a fight, check that they reset.
	var p := _make_unit("p")
	p.col = 0
	p.row = 0
	p.team = 0
	p.crit_count = 999
	p.slow_applied_count = 999
	p.burn_dealt_count = 999
	p.ally_death_count = 999

	var e := _make_unit("e")
	e.col = 1
	e.row = 0
	e.team = 1
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 100}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# After run() invocation, counters must be reset to 0 at fight start.
	# (Some may increment within the fight — we just need them to not be 999.)
	if p.crit_count == 999:
		return "crit_count = 999, expected reset"
	if p.slow_applied_count == 999:
		return "slow_applied_count = 999, expected reset"
	if p.burn_dealt_count == 999:
		return "burn_dealt_count = 999, expected reset"
	if p.ally_death_count == 999:
		return "ally_death_count = 999, expected reset"
	return ""


# ── _read_caster_dynamic_stat ──────────────────────────────────────────────

func _test_read_crit_count_stat() -> String:
	var caster := _make_unit("caster")
	caster.crit_count = 7
	var handler := AbilityHandler.new()
	# Use KEYWORD_APPLY with value_from_caster_stat to indirectly verify the read.
	# Build effect: value = round(crit_count × 100/100) = 7 → apply BURN 7 to target.
	var ed := AbilityEffectData.new()
	ed.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ed.target = AbilityEffectData.Target.ALL_ENEMIES
	ed.keyword = KeywordType.BURN
	ed.value = 0
	ed.value_from_caster_stat = "crit_count"
	ed.value_scale_percent = 100
	var enemy := _make_unit("enemy")
	handler.fire([ed], "test_ab", caster, [caster], [enemy], 1)
	if enemy.kw_burn_stacks != 7:
		return "expected 7 burn stacks (= crit_count × 100%), got %d" % enemy.kw_burn_stacks
	return ""
