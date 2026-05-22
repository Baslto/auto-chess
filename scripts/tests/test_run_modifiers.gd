# Run: godot --headless --script res://scripts/tests/test_run_modifiers.gd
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
const RunModifierManager := preload("res://autoloads/run_modifier_manager.gd")


func _init() -> void:
	print("\n=== M17b RunModifierManager Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# RunModifierManager API
		["add_modifier stores entry",                        _test_add_modifier],
		["multiple add_modifier accumulate",                 _test_multiple_modifiers],
		["apply_to_champion: hp",                            _test_apply_hp],
		["apply_to_champion: damage (keyword_value)",        _test_apply_damage],
		["apply_to_champion: crit_chance",                   _test_apply_crit_chance],
		["apply_to_champion: action_cooldown_ticks floors at MIN", _test_apply_cd_floor],
		["unregister_unit removes modifiers",                _test_unregister],
		["reset_for_new_run clears all",                     _test_reset],
		["get_modifiers returns copy",                       _test_get_modifiers_copy],
		["unknown iid → empty list, no error",               _test_unknown_iid],

		# Wiring: ability → SimChampion.pending_permanent_grants
		["is_run_permanent: target queues grant",            _test_grant_queued],
		["instance_id == -1: no grant queued",               _test_no_grant_without_iid],
		["non-permanent (duration > 0): no grant",           _test_no_grant_temp_buff],

		# Wiring: BattleResult.permanent_grants
		["BattleResult collects grants per instance_id",     _test_result_collects_grants],

		# Event flag
		["STAT_BONUS event carries is_run_permanent flag",   _test_event_flag],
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


func _new_manager() -> Node:
	# Instantiate the autoload script directly for isolated testing
	# (the autoload itself extends Node).
	return RunModifierManager.new()


# ── Manager API ──────────────────────────────────────────────────────────────

func _test_add_modifier() -> String:
	var m := _new_manager()
	m.add_modifier(0, "damage", 6)
	var mods: Dictionary = m.get_modifiers(0)
	if mods.size() != 1:
		return "expected 1, got %d" % mods.size()
	if int(mods.get("damage", 0)) != 6:
		return "wrong contents: %s" % str(mods)
	return ""


func _test_multiple_modifiers() -> String:
	# Same stat aggregates (6 + 4 = 10), different stats separate.
	var m := _new_manager()
	m.add_modifier(0, "damage", 6)
	m.add_modifier(0, "damage", 4)
	m.add_modifier(0, "hp", 30)
	var mods: Dictionary = m.get_modifiers(0)
	if mods.size() != 2:
		return "expected 2 stat keys, got %d" % mods.size()
	if int(mods.get("damage", 0)) != 10:
		return "damage expected 10, got %d" % int(mods.get("damage", 0))
	if int(mods.get("hp", 0)) != 30:
		return "hp expected 30, got %d" % int(mods.get("hp", 0))
	return ""


func _test_apply_hp() -> String:
	var m := _new_manager()
	m.add_modifier(7, "hp", 50)
	var c := SimChampion.new()
	c.max_hp = 100; c.hp = 100
	m.apply_to_champion(7, c)
	if c.max_hp != 150 or c.hp != 150:
		return "expected 150/150, got %d/%d" % [c.max_hp, c.hp]
	return ""


func _test_apply_damage() -> String:
	var m := _new_manager()
	m.add_modifier(7, "damage", 6)
	var c := SimChampion.new()
	c.keyword_values = {KeywordType.DAMAGE: 20}
	m.apply_to_champion(7, c)
	if c.keyword_values.get(KeywordType.DAMAGE, 0) != 26:
		return "expected 26, got %d" % c.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_apply_crit_chance() -> String:
	var m := _new_manager()
	m.add_modifier(7, "crit_chance", 5)
	m.add_modifier(7, "crit_chance", 10)
	var c := SimChampion.new()
	c.crit_chance = 0
	m.apply_to_champion(7, c)
	if c.crit_chance != 15:
		return "expected 15, got %d" % c.crit_chance
	return ""


func _test_apply_cd_floor() -> String:
	# Run-permanent grants must respect MIN_ACTION_COOLDOWN_TICKS — otherwise
	# Swiftborn-style "CD-reduce on action" passives can stack across runs
	# until the unit spawns with sub-1s cooldown.
	var m := _new_manager()
	m.add_modifier(7, "action_cooldown_ticks", -10)
	m.add_modifier(7, "action_cooldown_ticks", -10)
	m.add_modifier(7, "action_cooldown_ticks", -10)
	m.add_modifier(7, "action_cooldown_ticks", -10)
	m.add_modifier(7, "action_cooldown_ticks", -10)
	var c := SimChampion.new()
	c.action_cooldown_ticks = 50
	m.apply_to_champion(7, c)
	if c.action_cooldown_ticks != SimChampion.MIN_ACTION_COOLDOWN_TICKS:
		return "expected floor at %d, got %d" % [
				SimChampion.MIN_ACTION_COOLDOWN_TICKS, c.action_cooldown_ticks]
	return ""


func _test_unregister() -> String:
	var m := _new_manager()
	m.add_modifier(7, "damage", 6)
	m.unregister_unit(7)
	var mods: Dictionary = m.get_modifiers(7)
	if not mods.is_empty():
		return "expected empty, got %d" % mods.size()
	return ""


func _test_reset() -> String:
	var m := _new_manager()
	m.add_modifier(0, "damage", 6)
	m.add_modifier(1, "hp", 30)
	m.reset_for_new_run()
	if not m.get_modifiers(0).is_empty():
		return "iid 0 not cleared"
	if not m.get_modifiers(1).is_empty():
		return "iid 1 not cleared"
	return ""


func _test_get_modifiers_copy() -> String:
	var m := _new_manager()
	m.add_modifier(0, "damage", 6)
	var view: Dictionary = m.get_modifiers(0)
	view["hp"] = 999  # mutate the returned copy
	var fresh: Dictionary = m.get_modifiers(0)
	if fresh.has("hp"):
		return "internal storage mutated through returned dict"
	if fresh.size() != 1:
		return "expected 1 entry, got %d" % fresh.size()
	return ""


func _test_unknown_iid() -> String:
	var m := _new_manager()
	var mods: Dictionary = m.get_modifiers(999)
	if not mods.is_empty():
		return "expected empty for unknown iid, got %s" % str(mods)
	return ""


# ── Wiring: pending_permanent_grants ────────────────────────────────────────

func _test_grant_queued() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.instance_id = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 6
	eff.duration_seconds = 0.0
	eff.is_run_permanent = true
	var handler := AbilityHandler.new()
	handler.fire([eff], "perm", caster, [caster], [], 0, null)
	if caster.pending_permanent_grants.size() != 1:
		return "expected 1 pending grant, got %d" % caster.pending_permanent_grants.size()
	var g: Dictionary = caster.pending_permanent_grants[0]
	if g["stat"] != "damage" or g["value"] != 6:
		return "wrong grant: %s" % str(g)
	return ""


func _test_no_grant_without_iid() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	# instance_id default = -1
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 6
	eff.duration_seconds = 0.0
	eff.is_run_permanent = true
	var handler := AbilityHandler.new()
	handler.fire([eff], "perm", caster, [caster], [], 0, null)
	if not caster.pending_permanent_grants.is_empty():
		return "grant queued despite instance_id=-1"
	return ""


func _test_no_grant_temp_buff() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.instance_id = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 6
	eff.duration_seconds = 5.0   # temp
	eff.is_run_permanent = true   # nonsensical but should NOT queue (temp ≠ permanent)
	var handler := AbilityHandler.new()
	handler.fire([eff], "perm", caster, [caster], [], 0, null)
	if not caster.pending_permanent_grants.is_empty():
		return "temp buff queued grant"
	return ""


func _test_result_collects_grants() -> String:
	# Run a tiny sim where attacker has ON_KILL → +6 damage permanent.
	var atk := _make_unit("atk", 0, 0, 4, 100, 5, 3)
	atk.unit_id = "atk"
	atk.instance_id = 42
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 100}
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 6
	eff.duration_seconds = 0.0
	eff.is_run_permanent = true
	atk.passive_trigger = AbilityTrigger.ON_KILL
	atk.passive_effects = [eff]

	var def := _make_unit("def", 1, 0, 3, 50, 999, 1)
	var t0: Array[SimChampion] = [atk]
	var t1: Array[SimChampion] = [def]
	var sim := BattleSimulation.new()
	var res: BattleResult = sim.run(t0, t1)

	if res.permanent_grants.is_empty():
		return "no grants collected"
	var g: Dictionary = res.permanent_grants[0]
	if g["instance_id"] != 42:
		return "expected instance_id 42, got %d" % g["instance_id"]
	if g["stat"] != "damage":
		return "expected damage, got %s" % g["stat"]
	if g["value"] != 6:
		return "expected 6, got %d" % g["value"]
	return ""


func _test_event_flag() -> String:
	var caster := SimChampion.new()
	caster.id = "c"
	caster.instance_id = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "damage"
	eff.value = 6
	eff.duration_seconds = 0.0
	eff.is_run_permanent = true
	var handler := AbilityHandler.new()
	var evs: Array = handler.fire([eff], "perm", caster, [caster], [], 0, null)
	for ev in evs:
		if ev.type == BattleEvent.Type.STAT_BONUS:
			if not ev.is_run_permanent:
				return "STAT_BONUS event missing is_run_permanent flag"
			return ""
	return "no STAT_BONUS event"
