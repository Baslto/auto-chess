# Run: godot --headless --script res://scripts/tests/test_abilities.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const ActiveModifier := preload("res://scripts/battle/active_modifier.gd")

const T := AbilityEffectData.Target

func _init() -> void:
	print("\n=== M3 Ability Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Targets
		["target SELF",                                    _test_target_self],
		["target ALL_ALLIES",                              _test_target_all_allies],
		["target ALL_ENEMIES",                             _test_target_all_enemies],
		["target TARGET_CONTEXT (ctx_target)",              _test_target_target_enemy],
		["target TARGET_ALLY (lowest hp)",                 _test_target_target_ally],
		["target NEAREST_N",                               _test_target_nearest_n],
		["target ENEMIES_IN_RANGE",                        _test_target_enemies_in_range],
		["target ALLIES_IN_RANGE",                         _test_target_allies_in_range],
		# Effects
		["STAT_BONUS hp permanent",                        _test_stat_bonus_hp_permanent],
		["STAT_BONUS damage temporary creates modifier",   _test_stat_bonus_damage_temp],
		["STAT_BONUS percent",                             _test_stat_bonus_percent],
		["STAT_BONUS action_cooldown_ticks (min 20 = 1s)", _test_stat_bonus_cd_min1],
		["KEYWORD_APPLY effect applies keyword",           _test_keyword_apply_effect],
		# Events
		["STAT_BONUS emits STAT_BONUS event with correct fields",  _test_stat_bonus_event],
		["STAT_BONUS delta=0 emits no event",                      _test_stat_bonus_zero_no_event],
		["STAT_BONUS TARGET_CONTEXT null emits no event",          _test_stat_bonus_null_ctx_no_event],
		["ABILITY event has ability_id, actor, targets",   _test_ability_event],
		# Modifiers
		["modifier expires and reverts",                   _test_modifier_expires],
		["modifier stack + refresh",                       _test_modifier_stack_refresh],
		# Triggers
		["COMBAT_START fires once",                        _test_trigger_combat_start],
		["MANA_FULL fires active when mana >= cost",       _test_trigger_mana_full],
		["ON_ACTION fires after each action",              _test_trigger_on_action],
		["ON_HIT_RECEIVED fires when damaged",             _test_trigger_on_hit_received],
		["ON_HEAL_RECEIVED fires when healed",             _test_trigger_on_heal_received],
		["ON_KILL fires on the killer",                    _test_trigger_on_kill],
		["ON_ALLY_DEATH fires on surviving allies",        _test_trigger_on_ally_death],
		["ON_DEATH fires on the dying unit",               _test_trigger_on_death],
		["EVERY_N_TICKS fires periodically",               _test_trigger_every_n_ticks],
		# Multi-effect / condition / ON_ALLY_HEALED (M3 extensions for M4)
		["compound: ability with 2 effects fires both",     _test_compound_two_effects],
		["condition: target filter by keyword stacks",      _test_condition_filter],
		["ON_ALLY_HEALED fires on healer per heal-keyword", _test_trigger_on_ally_healed],
		# Extended STAT_BONUS stats (M4 extensions)
		["STAT_BONUS burn-value modifies keyword_values",   _test_stat_bonus_burn_value],
		["STAT_BONUS healing-value modifies keyword_values", _test_stat_bonus_healing_value],
		["STAT_BONUS keyword temp modifier reverts",        _test_stat_bonus_keyword_temp_reverts],
		# Caster-derived values
		["value_from_caster_stat shield_current scales",    _test_value_from_shield],
		["value_from_caster_stat empty falls back to value", _test_value_from_empty_static],
		# ON_SHIELD_RECEIVED trigger
		["ON_SHIELD_RECEIVED fires on shielded unit",       _test_trigger_on_shield_received],
		# New shield targets
		["target TARGET_ALLY_HIGHEST_HP",                   _test_target_ally_highest_hp],
		["target TARGET_ALLY_MOST_TARGETED (manual count)", _test_target_ally_most_targeted],
		["targeting_count updated by sim: shield → most targeted", _test_targeting_count_sim],
		# Invariants
		["existing M1/M2 sim runs without abilities (baseline)", _test_baseline_no_ability],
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
			print("  ✗ " + name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make_unit(id: String, team: int, col: int, row: int,
		hp: int = 100, cd: int = 1, range_: int = 1) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.unit_id = id
	c.team = team
	c.col = col
	c.row = row
	c.max_hp = hp
	c.hp = hp
	c.action_cooldown_ticks = cd
	c.attack_range = range_
	return c

func _ef_stat(target: int, stat: String, value: int, duration: float = 0.0,
		pct: bool = false) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	ef.duration_seconds = duration
	ef.stat_is_percent = pct
	return ef

func _ef_kw(target: int, kw: int, value: int, target_param: int = 0,
		condition_kw: int = -1, condition_min: int = 0) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = target
	ef.keyword = kw
	ef.value = value
	ef.target_param = target_param
	ef.condition_keyword = condition_kw
	ef.condition_value_min = condition_min
	return ef


# ── Targets ──────────────────────────────────────────────────────────────────

func _test_target_self() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keyword_values = {KeywordType.DAMAGE: 5}
	var h := AbilityHandler.new()
	var evs: Array = h.fire([_ef_stat(T.SELF, "damage", 10)], "self", c, [c], [], 0)
	if c.keyword_values[KeywordType.DAMAGE] != 15: return "expected 15, got %d" % c.keyword_values[KeywordType.DAMAGE]
	if evs.is_empty() or evs[evs.size() - 1].type != BattleEvent.Type.ABILITY:
		return "expected trailing ABILITY event"
	return ""

func _test_target_all_allies() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var a := _make_unit("a", 0, 1, 0)
	var e := _make_unit("e", 1, 0, 1)
	c.keyword_values = {KeywordType.DAMAGE: 10}
	a.keyword_values = {KeywordType.DAMAGE: 10}
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.ALL_ALLIES, "damage", 5)], "rally", c, [c, a], [e], 0)
	if c.keyword_values[KeywordType.DAMAGE] != 15: return "caster"
	if a.keyword_values[KeywordType.DAMAGE] != 15: return "ally"
	if e.keyword_values.get(KeywordType.DAMAGE, 0) != 0: return "enemy must be untouched"
	return ""

func _test_target_all_enemies() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var e1 := _make_unit("e1", 1, 1, 0)
	var e2 := _make_unit("e2", 1, 2, 0)
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.ALL_ENEMIES, KeywordType.BURN, 3)], "aoe", c, [c], [e1, e2], 0)
	if e1.kw_burn_stacks != 3: return "e1"
	if e2.kw_burn_stacks != 3: return "e2"
	return ""

func _test_target_target_enemy() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var e1 := _make_unit("e1", 1, 1, 0)
	var e2 := _make_unit("e2", 1, 2, 0)
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.TARGET_CONTEXT, KeywordType.BURN, 3)], "focus", c, [c], [e1, e2], 0, e2)
	if e1.kw_burn_stacks != 0: return "e1 must be untouched"
	if e2.kw_burn_stacks != 3: return "e2 should be hit, got %d" % e2.kw_burn_stacks
	return ""

func _test_target_target_ally() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var a1 := _make_unit("a1", 0, 1, 0, 100)
	var a2 := _make_unit("a2", 0, 2, 0, 100)
	a2.hp = 30  # lowest
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.TARGET_ALLY, "hp", 10)], "focus_heal", c, [c, a1, a2], [], 0)
	if a2.max_hp != 110: return "expected a2 max_hp 110, got %d" % a2.max_hp
	if a1.max_hp != 100: return "a1 must be untouched"
	return ""

func _test_target_nearest_n() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var e1 := _make_unit("e1", 1, 1, 0)  # dist 1
	var e2 := _make_unit("e2", 1, 3, 0)  # dist 3
	var e3 := _make_unit("e3", 1, 5, 0)  # dist 5
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.NEAREST_N, KeywordType.STUN, 10, 2)], "strike2", c, [c], [e1, e2, e3], 0)
	if e1.stun_remaining != 10: return "e1"
	if e2.stun_remaining != 10: return "e2"
	if e3.stun_remaining != 0: return "e3 must NOT be hit"
	return ""

func _test_target_enemies_in_range() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var e1 := _make_unit("e1", 1, 1, 0)  # dist 1
	var e2 := _make_unit("e2", 1, 2, 0)  # dist 2
	var e3 := _make_unit("e3", 1, 3, 0)  # dist 3
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.ENEMIES_IN_RANGE, KeywordType.BURN, 3, 2)], "aoe2", c, [c], [e1, e2, e3], 0)
	if e1.kw_burn_stacks != 3: return "e1"
	if e2.kw_burn_stacks != 3: return "e2"
	if e3.kw_burn_stacks != 0: return "e3 out of range, got %d" % e3.kw_burn_stacks
	return ""

func _test_target_allies_in_range() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var a1 := _make_unit("a1", 0, 1, 0, 100)
	var a2 := _make_unit("a2", 0, 4, 0, 100)
	var ef := _ef_stat(T.ALLIES_IN_RANGE, "hp", 10)
	ef.target_param = 2  # range 2
	var h := AbilityHandler.new()
	h.fire([ef], "aura", c, [c, a1, a2], [], 0)
	# c (dist 0) and a1 (dist 1) are in range; a2 (dist 4) is not
	if c.max_hp != 110: return "c should be in range"
	if a1.max_hp != 110: return "a1 should be in range"
	if a2.max_hp != 100: return "a2 should be out of range, got %d" % a2.max_hp
	return ""


# ── Effects ──────────────────────────────────────────────────────────────────

func _test_stat_bonus_hp_permanent() -> String:
	var c := _make_unit("c", 0, 0, 0, 100)
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "hp", 50)], "buff", c, [c], [], 0)
	if c.max_hp != 150: return "max_hp expected 150, got %d" % c.max_hp
	if c.hp != 150: return "hp expected 150, got %d" % c.hp
	if not c.active_modifiers.is_empty():
		return "permanent buffs must not create a modifier"
	return ""

func _test_stat_bonus_damage_temp() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keyword_values = {KeywordType.DAMAGE: 10}
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "damage", 5, 5.0)], "buff", c, [c], [], 0)
	if c.keyword_values[KeywordType.DAMAGE] != 15: return "expected 15"
	if c.active_modifiers.size() != 1: return "expected 1 modifier"
	if c.active_modifiers[0].remaining_ticks != 100: return "expected 100 ticks"
	if c.active_modifiers[0].value != 5: return "expected modifier value 5"
	return ""

func _test_stat_bonus_percent() -> String:
	var c := _make_unit("c", 0, 0, 0, 100)
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "hp", 20, 0.0, true)], "pct", c, [c], [], 0)
	# +20% of 100 = 20
	if c.max_hp != 120: return "expected max_hp 120, got %d" % c.max_hp
	if c.hp != 120: return "expected hp 120, got %d" % c.hp
	return ""

func _test_stat_bonus_cd_min1() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.action_cooldown_ticks = 40
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "action_cooldown_ticks", -100)], "freeze", c, [c], [], 0)
	if c.action_cooldown_ticks != SimChampion.MIN_ACTION_COOLDOWN_TICKS:
		return "cd should clamp to %d, got %d" % [
				SimChampion.MIN_ACTION_COOLDOWN_TICKS, c.action_cooldown_ticks]
	return ""

func _test_keyword_apply_effect() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var e := _make_unit("e", 1, 1, 0)
	var h := AbilityHandler.new()
	var evs: Array = h.fire([_ef_kw(T.ALL_ENEMIES, KeywordType.BURN, 4)], "ignite", c, [c], [e], 0)
	if e.kw_burn_stacks != 4: return "expected burn 4, got %d" % e.kw_burn_stacks
	var has_kw_apply: bool = false
	var has_ability: bool = false
	for ev in evs:
		if ev.type == BattleEvent.Type.KEYWORD_APPLY: has_kw_apply = true
		elif ev.type == BattleEvent.Type.ABILITY: has_ability = true
	if not has_kw_apply: return "missing KEYWORD_APPLY event"
	if not has_ability: return "missing ABILITY event"
	return ""


# ── Modifiers ────────────────────────────────────────────────────────────────

func _test_modifier_expires() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keyword_values = {KeywordType.DAMAGE: 10}
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "damage", 5, 2.5)], "buff", c, [c], [], 0)
	if c.keyword_values[KeywordType.DAMAGE] != 15: return "applied"
	for i in range(50):
		h.tick_modifiers(c, 0)
	if not c.active_modifiers.is_empty(): return "modifier should be expired"
	if c.keyword_values[KeywordType.DAMAGE] != 10: return "should revert to 10"
	return ""

func _test_modifier_stack_refresh() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keyword_values = {KeywordType.DAMAGE: 10}
	var ef := _ef_stat(T.SELF, "damage", 5, 5.0)
	var h := AbilityHandler.new()

	h.fire([ef], "buff", c, [c], [], 0)
	if c.keyword_values[KeywordType.DAMAGE] != 15: return "first apply"
	if c.active_modifiers[0].remaining_ticks != 100: return "first 100"
	if c.active_modifiers[0].value != 5: return "first value 5"

	for i in range(50):
		h.tick_modifiers(c, 0)
	if c.active_modifiers[0].remaining_ticks != 50: return "after 50 ticks expected 50"

	h.fire([ef], "buff", c, [c], [], 50)
	if c.keyword_values[KeywordType.DAMAGE] != 20: return "second apply expected 20"
	if c.active_modifiers[0].value != 10: return "stacked value 10"
	if c.active_modifiers[0].remaining_ticks != 100: return "refresh to 100"
	if c.active_modifiers.size() != 1: return "still single modifier (same source)"

	for i in range(100):
		h.tick_modifiers(c, 0)
	if not c.active_modifiers.is_empty(): return "expired after 100 more ticks"
	if c.keyword_values[KeywordType.DAMAGE] != 10: return "reverted to 10"
	return ""


# ── Events ──────────────────────────────────────────────────────────────────

func _test_stat_bonus_event() -> String:
	var c := _make_unit("c", 0, 0, 0, 100)
	var h := AbilityHandler.new()
	var evs: Array = h.fire([_ef_stat(T.SELF, "hp", 25)], "buff", c, [c], [], 7)
	var found: BattleEvent = null
	for ev in evs:
		if ev.type == BattleEvent.Type.STAT_BONUS:
			found = ev
			break
	if found == null: return "no STAT_BONUS event emitted"
	if found.tick != 7: return "tick mismatch: %d" % found.tick
	if found.actor_id != "c": return "actor_id mismatch: %s" % found.actor_id
	if found.target_id != "c": return "target_id mismatch: %s" % found.target_id
	if found.ability_id != "buff": return "ability_id mismatch: %s" % found.ability_id
	if found.stat != "hp": return "stat mismatch: %s" % found.stat
	if found.damage != 25: return "delta mismatch: %d" % found.damage
	return ""


func _test_stat_bonus_zero_no_event() -> String:
	var c := _make_unit("c", 0, 0, 0, 100)
	var h := AbilityHandler.new()
	var evs: Array = h.fire([_ef_stat(T.SELF, "hp", 0)], "zero", c, [c], [], 0)
	for ev in evs:
		if ev.type == BattleEvent.Type.STAT_BONUS:
			return "should not emit STAT_BONUS event for delta=0"
	return ""


func _test_stat_bonus_null_ctx_no_event() -> String:
	var c := _make_unit("c", 0, 0, 0, 100)
	var h := AbilityHandler.new()
	var evs: Array = h.fire([_ef_stat(T.TARGET_CONTEXT, "hp", 10)], "ctx_buff", c, [c], [], 0)
	for ev in evs:
		if ev.type == BattleEvent.Type.STAT_BONUS:
			return "should not emit STAT_BONUS event when ctx_target is null"
	if c.max_hp != 100: return "stat must not be modified without valid target"
	return ""


func _test_ability_event() -> String:
	var c := _make_unit("c", 0, 0, 0)
	var a1 := _make_unit("a1", 0, 1, 0)
	var a2 := _make_unit("a2", 0, 2, 0)
	c.keyword_values = {KeywordType.DAMAGE: 10}
	a1.keyword_values = {KeywordType.DAMAGE: 10}
	a2.keyword_values = {KeywordType.DAMAGE: 10}
	var h := AbilityHandler.new()
	var evs: Array = h.fire([_ef_stat(T.ALL_ALLIES, "damage", 1)], "rally", c, [c, a1, a2], [], 5)
	var found: BattleEvent = null
	for ev in evs:
		if ev.type == BattleEvent.Type.ABILITY:
			found = ev
			break
	if found == null: return "no ABILITY event"
	if found.ability_id != "rally": return "ability_id mismatch: %s" % found.ability_id
	if found.actor_id != "c": return "actor_id mismatch"
	if found.tick != 5: return "tick mismatch"
	if found.targets.size() != 3:
		return "expected 3 target_ids, got %d" % found.targets.size()
	return ""


# ── Trigger integration ─────────────────────────────────────────────────────

func _test_trigger_combat_start() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 999, 999)
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.passive_trigger = AbilityTrigger.COMBAT_START
	p.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if p.keyword_values[KeywordType.DAMAGE] != 15:
		return "expected 15 after COMBAT_START, got %d" % p.keyword_values[KeywordType.DAMAGE]
	return ""

func _test_trigger_mana_full() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.mana_cost = 30
	p.active_effects = [_ef_stat(T.SELF, "damage", 50)]
	var e := _make_unit("e", 1, 3, 3, 9999, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if p.keyword_values[KeywordType.DAMAGE] < 60:
		return "expected damage ≥ 60 after active fire, got %d" % p.keyword_values[KeywordType.DAMAGE]
	var found: bool = false
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.ABILITY and ev.ability_id == "p_active":
			found = true
			break
	if not found: return "no ABILITY event for active (expected ability_id 'p_active')"
	return ""

func _test_trigger_on_action() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.passive_trigger = AbilityTrigger.ON_ACTION
	p.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	var e := _make_unit("e", 1, 3, 3, 9999, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if p.keyword_values[KeywordType.DAMAGE] < 11:
		return "expected damage > 10, got %d" % p.keyword_values[KeywordType.DAMAGE]
	return ""

func _test_trigger_on_hit_received() -> String:
	var attacker := _make_unit("a", 0, 3, 4, 100, 5, 1)
	attacker.keywords = [KeywordType.DAMAGE]
	attacker.keyword_values = {KeywordType.DAMAGE: 5}
	var defender := _make_unit("d", 1, 3, 3, 9999, 999, 999)
	defender.keyword_values = {KeywordType.DAMAGE: 0}
	defender.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	defender.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [attacker]
	var t1: Array[SimChampion] = [defender]
	sim.run(t0, t1)
	if defender.keyword_values[KeywordType.DAMAGE] < 1:
		return "expected damage ≥ 1, got %d" % defender.keyword_values[KeywordType.DAMAGE]
	return ""

func _test_trigger_on_heal_received() -> String:
	var healer := _make_unit("h", 0, 0, 4, 100, 5, 1)
	healer.keywords = [KeywordType.HEALING]
	healer.keyword_values = {KeywordType.HEALING: 30}
	var ally := _make_unit("a", 0, 1, 4, 100, 999, 999)
	ally.hp = 50
	ally.keyword_values = {KeywordType.DAMAGE: 0}
	ally.passive_trigger = AbilityTrigger.ON_HEAL_RECEIVED
	ally.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	var e := _make_unit("e", 1, 0, 3, 100, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [healer, ally]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if ally.keyword_values[KeywordType.DAMAGE] < 5:
		return "expected damage ≥ 5, got %d" % ally.keyword_values[KeywordType.DAMAGE]
	return ""

func _test_trigger_on_kill() -> String:
	var attacker := _make_unit("a", 0, 3, 4, 100, 5, 1)
	attacker.keywords = [KeywordType.DAMAGE]
	attacker.keyword_values = {KeywordType.DAMAGE: 200}
	attacker.passive_trigger = AbilityTrigger.ON_KILL
	attacker.passive_effects = [_ef_stat(T.SELF, "hp", 50)]
	var e := _make_unit("e", 1, 3, 3, 50, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [attacker]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if attacker.max_hp != 150:
		return "expected max_hp 150 after kill, got %d" % attacker.max_hp
	return ""

func _test_trigger_on_ally_death() -> String:
	var p1 := _make_unit("p1", 0, 0, 4, 100, 999, 999)
	p1.keyword_values = {KeywordType.DAMAGE: 0}
	p1.passive_trigger = AbilityTrigger.ON_ALLY_DEATH
	p1.passive_effects = [_ef_stat(T.SELF, "damage", 20)]
	var p2 := _make_unit("p2", 0, 1, 4, 100, 999, 999)
	p2.hp = 0
	var e := _make_unit("e", 1, 0, 0, 100, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p1, p2]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if p1.keyword_values[KeywordType.DAMAGE] != 20:
		return "expected damage 20, got %d" % p1.keyword_values[KeywordType.DAMAGE]
	return ""

func _test_trigger_on_death() -> String:
	var p1 := _make_unit("p1", 0, 0, 4, 100, 999, 999)
	p1.hp = 0
	p1.passive_trigger = AbilityTrigger.ON_DEATH
	p1.passive_effects = [_ef_kw(T.ALL_ENEMIES, KeywordType.BURN, 5)]
	var e := _make_unit("e", 1, 0, 0, 200, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p1]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if e.kw_burn_stacks < 5:
		return "expected e burn ≥ 5, got %d" % e.kw_burn_stacks
	return ""

func _test_trigger_every_n_ticks() -> String:
	# HP=3500: storm kills both units at tick 940 (cumulative storm dmg reaches 3500).
	# EVERY_N_TICKS with interval=2.5s (50 ticks) fires at 50,100,...,900 → 18 fires.
	var p := _make_unit("p", 0, 3, 4, 3500, 999, 999)
	p.keyword_values = {KeywordType.DAMAGE: 0}
	p.passive_trigger = AbilityTrigger.EVERY_N_TICKS
	p.passive_trigger_param = 2.5
	p.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	var e := _make_unit("e", 1, 3, 3, 3500, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if p.keyword_values[KeywordType.DAMAGE] != 18:
		return "expected 18, got %d" % p.keyword_values[KeywordType.DAMAGE]
	return ""


# ── Baseline ────────────────────────────────────────────────────────────────

func _test_compound_two_effects() -> String:
	var caster := _make_unit("c", 0, 0, 0)
	var ally := _make_unit("a", 0, 1, 0)
	var e := _make_unit("e", 1, 0, 1)
	var ef1 := _ef_kw(T.ALL_ENEMIES, KeywordType.BURN, 5)
	var ef2 := _ef_kw(T.ALL_ALLIES, KeywordType.SHIELD, 20)
	var h := AbilityHandler.new()
	h.fire([ef1, ef2], "compound", caster, [caster, ally], [e], 0)
	if e.kw_burn_stacks != 5: return "expected enemy burn 5, got %d" % e.kw_burn_stacks
	if caster.shield != 20: return "expected caster shield 20, got %d" % caster.shield
	if ally.shield != 20: return "expected ally shield 20, got %d" % ally.shield
	return ""

func _test_condition_filter() -> String:
	var caster := _make_unit("c", 0, 0, 0)
	var burning := _make_unit("burning", 1, 1, 0)
	burning.kw_burn_stacks = 2
	var clean := _make_unit("clean", 1, 2, 0)
	var ef := _ef_kw(T.ALL_ENEMIES, KeywordType.POISON, 2, 0, KeywordType.BURN, 1)
	var h := AbilityHandler.new()
	h.fire([ef], "conditional", caster, [caster], [burning, clean], 0)
	if burning.kw_poison_stacks != 2:
		return "burning (had BURN) should be poisoned, got %d" % burning.kw_poison_stacks
	if clean.kw_poison_stacks != 0:
		return "clean (no BURN) should be skipped, got %d" % clean.kw_poison_stacks
	return ""

func _test_trigger_on_ally_healed() -> String:
	var healer := _make_unit("h", 0, 0, 4, 100, 5, 1)
	healer.keywords = [KeywordType.HEALING]
	healer.keyword_values = {KeywordType.HEALING: 30}
	healer.passive_trigger = AbilityTrigger.ON_ALLY_HEALED
	healer.passive_effects = [_ef_stat(T.TARGET_CONTEXT, "damage", 5)]
	var ally := _make_unit("a", 0, 1, 4, 100, 999, 999)
	ally.hp = 50
	ally.keyword_values = {KeywordType.DAMAGE: 0}
	var e := _make_unit("e", 1, 0, 3, 100, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [healer, ally]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if ally.keyword_values[KeywordType.DAMAGE] < 5:
		return "expected ally damage ≥ 5 after heal-imprint, got %d" % ally.keyword_values[KeywordType.DAMAGE]
	return ""


# ── Extended STAT_BONUS stats ────────────────────────────────────────────────

func _test_stat_bonus_burn_value() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keywords = [KeywordType.BURN]
	c.keyword_values = {KeywordType.BURN: 2}
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "burn", 3)], "burnup", c, [c], [], 0)
	if c.keyword_values[KeywordType.BURN] != 5:
		return "expected burn-value 5, got %d" % c.keyword_values[KeywordType.BURN]
	return ""

func _test_stat_bonus_healing_value() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keywords = [KeywordType.HEALING]
	c.keyword_values = {KeywordType.HEALING: 20}
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "healing", 5)], "healup", c, [c], [], 0)
	if c.keyword_values[KeywordType.HEALING] != 25:
		return "expected healing-value 25, got %d" % c.keyword_values[KeywordType.HEALING]
	return ""

func _test_stat_bonus_keyword_temp_reverts() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.keyword_values = {KeywordType.SLOW: 5}
	var h := AbilityHandler.new()
	h.fire([_ef_stat(T.SELF, "slow", 3, 2.5)], "slowup", c, [c], [], 0)
	if c.keyword_values[KeywordType.SLOW] != 8: return "applied"
	if c.active_modifiers.size() != 1: return "expected 1 modifier"
	for i in range(50):
		h.tick_modifiers(c, 0)
	if not c.active_modifiers.is_empty(): return "should have expired"
	if c.keyword_values[KeywordType.SLOW] != 5: return "should revert to 5"
	return ""


# ── Caster-derived values ────────────────────────────────────────────────────

func _test_value_from_shield() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.shield = 80
	var e := _make_unit("e", 1, 1, 0, 1000)
	var ef := _ef_kw(T.TARGET_CONTEXT, KeywordType.DAMAGE, 0)
	ef.value_from_caster_stat = "shield_current"
	ef.value_scale_percent = 10
	var h := AbilityHandler.new()
	h.fire([ef], "burst", c, [c], [e], 0, e)
	# 10% of 80 = 8 damage to e
	if e.hp != 992:
		return "expected e hp 992 (1000 - 8), got %d" % e.hp
	return ""

func _test_value_from_empty_static() -> String:
	var c := _make_unit("c", 0, 0, 0)
	c.shield = 999  # would be huge if caster-scaled by mistake
	var e := _make_unit("e", 1, 1, 0, 1000)
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.TARGET_CONTEXT, KeywordType.DAMAGE, 5)], "plain", c, [c], [e], 0, e)
	if e.hp != 995:
		return "expected static damage 5 → hp 995, got %d" % e.hp
	return ""


# ── ON_SHIELD_RECEIVED ───────────────────────────────────────────────────────

func _test_trigger_on_shield_received() -> String:
	var shielder := _make_unit("s", 0, 0, 4, 100, 5, 1)
	shielder.keywords = [KeywordType.SHIELD]
	shielder.keyword_values = {KeywordType.SHIELD: 25}
	var ally := _make_unit("a", 0, 1, 4, 100, 999, 999)
	ally.hp = 50  # lowest-HP, so SHIELD targets ally
	ally.keyword_values = {KeywordType.DAMAGE: 0}
	ally.passive_trigger = AbilityTrigger.ON_SHIELD_RECEIVED
	ally.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	var e := _make_unit("e", 1, 0, 3, 100, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [shielder, ally]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)
	if ally.keyword_values[KeywordType.DAMAGE] < 5:
		return "expected ally damage ≥ 5 after shield trigger, got %d" % ally.keyword_values[KeywordType.DAMAGE]
	return ""


func _test_target_ally_highest_hp() -> String:
	var c := _make_unit("c", 0, 0, 0, 10)
	var a1 := _make_unit("a1", 0, 1, 0, 100)
	var a2 := _make_unit("a2", 0, 2, 0, 100)
	var a3 := _make_unit("a3", 0, 3, 0, 100)
	c.sim_index = 0
	a1.sim_index = 1
	a2.sim_index = 2
	a3.sim_index = 3
	a1.hp = 30
	a2.hp = 80  # highest
	a3.hp = 50
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.TARGET_ALLY_HIGHEST_HP, KeywordType.SHIELD, 20)], "fortify", c, [c, a1, a2, a3], [], 0)
	if a2.shield != 20: return "expected a2 (hp 80) shield 20, got %d" % a2.shield
	if a1.shield != 0:  return "a1 (hp 30) should not be shielded"
	if a3.shield != 0:  return "a3 (hp 50) should not be shielded"
	return ""


func _test_target_ally_most_targeted() -> String:
	var c  := _make_unit("c",  0, 0, 0)
	var a1 := _make_unit("a1", 0, 1, 0, 100)
	var a2 := _make_unit("a2", 0, 2, 0, 100)
	c.sim_index  = 0
	a1.sim_index = 1
	a2.sim_index = 2
	a1.targeting_count = 3
	a2.targeting_count = 1
	var h := AbilityHandler.new()
	h.fire([_ef_kw(T.TARGET_ALLY_MOST_TARGETED, KeywordType.SHIELD, 25)], "protect", c, [c, a1, a2], [], 0)
	if a1.shield != 25: return "expected a1 (count 3) shield 25, got %d" % a1.shield
	if a2.shield != 0:  return "a2 (count 1) should not be shielded, got %d" % a2.shield
	return ""


func _test_targeting_count_sim() -> String:
	var a1 := _make_unit("a1", 0, 3, 2, 1000, 1, 1)
	a1.base_threat = 20
	a1.keywords = [KeywordType.DAMAGE]
	a1.keyword_values = {KeywordType.DAMAGE: 200}

	var a2 := _make_unit("a2", 0, 0, 5, 100, 1, 1)
	a2.base_threat = 1

	var shielder := _make_unit("shielder", 0, 0, 3, 10000, 1, 10)
	shielder.base_threat = 1
	shielder.passive_trigger = AbilityTrigger.ON_ACTION
	shielder.passive_effects = [_ef_kw(T.TARGET_ALLY_MOST_TARGETED, KeywordType.SHIELD, 50)]

	var e1 := _make_unit("e1", 1, 3, 1, 100, 1, 1)
	e1.keywords = [KeywordType.DAMAGE]
	e1.keyword_values = {KeywordType.DAMAGE: 1}

	var e2 := _make_unit("e2", 1, 4, 1, 100, 1, 2)
	e2.keywords = [KeywordType.DAMAGE]
	e2.keyword_values = {KeywordType.DAMAGE: 1}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [a1, a2, shielder]
	var t1: Array[SimChampion] = [e1, e2]
	sim.run(t0, t1)

	if a2.shield != 0:
		return "a2 (low threat) should never be shielded, got %d" % a2.shield
	if a1.shield == 0:
		return "a1 (most targeted) should have received shield, got 0"
	return ""


func _test_baseline_no_ability() -> String:
	# Both units outlast each other (cd=999, no dmg keywords) → storm ends the fight.
	var p := _make_unit("p", 0, 3, 4, 10000, 999, 999)
	var e := _make_unit("e", 1, 3, 3, 10000, 999, 999)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var r: BattleResult = sim.run(t0, t1)
	if r.winner_team != -1: return "expected draw (storm kills both), got %d" % r.winner_team
	return ""
