# Run: godot --headless --script res://scripts/tests/test_run_permanent_growth.gd
#
# Verifies that run-permanent buffs grow gradually DURING a fight, and that
# the accumulated value persists to the next fight as the unit's starting HP.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const RunModifierManager := preload("res://autoloads/run_modifier_manager.gd")


func _init() -> void:
	print("\n=== Run-Permanent Growth Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["fight 1: max_hp grows gradually via ON_ACTION passive", _test_growth_in_fight],
		["fight 2 starts at accumulated value (no re-application jump)", _test_starts_at_persisted_value],
		["fight 2 also grows during fight (passive still fires)", _test_continues_to_grow],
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


func _make_attacker_with_hp_passive(team: int, col: int, row: int, iid: int) -> SimChampion:
	# Unit that gains +50 max_hp run-permanent on every action.
	var c := SimChampion.new()
	c.id = "atk%d" % iid
	c.unit_id = "atk"
	c.team = team
	c.col = col; c.row = row
	c.max_hp = 1000; c.hp = 1000
	c.attack_range = 3
	c.action_cooldown_ticks = 20
	c.instance_id = iid
	c.keywords = [KeywordType.DAMAGE]
	c.keyword_values = {KeywordType.DAMAGE: 50}
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "hp"
	eff.value = 50
	eff.duration_seconds = 0.0
	eff.is_run_permanent = true
	c.passive_trigger = AbilityTrigger.ON_ACTION
	c.passive_effects = [eff]
	return c


func _make_punching_bag(team: int, col: int, row: int) -> SimChampion:
	var c := SimChampion.new()
	c.id = "bag"
	c.team = team
	c.col = col; c.row = row
	c.max_hp = 100000; c.hp = 100000  # tanks forever so fight doesn't end too fast
	c.attack_range = 1
	c.action_cooldown_ticks = 99999
	return c


# Verifies that during a single fight, the attacker's max_hp grows over time
# via STAT_BONUS events (one per action), not all at once at the start.
func _test_growth_in_fight() -> String:
	var atk := _make_attacker_with_hp_passive(0, 0, 4, 42)
	var bag := _make_punching_bag(1, 0, 3)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [atk]
	var t1: Array[SimChampion] = [bag]
	sim.run(t0, t1)
	# Collect STAT_BONUS hp events on the attacker.
	var hp_events_by_tick: Dictionary = {}
	for ev in sim.get_events():
		if ev.type != BattleEvent.Type.STAT_BONUS:
			continue
		if ev.stat != "hp" or ev.target_id != atk.id:
			continue
		hp_events_by_tick[ev.tick] = int(hp_events_by_tick.get(ev.tick, 0)) + 1
	if hp_events_by_tick.size() < 3:
		return "expected ≥3 distinct ticks with hp events, got %d (events: %s)" % [
				hp_events_by_tick.size(), str(hp_events_by_tick)]
	return ""


# Two-fight scenario: after fight 1, RunModifierManager has accumulated grants.
# Fight 2 SimChampion is built fresh and apply_to_champion adds those grants.
# We verify that the SimChampion's max_hp at fight 2 start equals fight 1's
# ending max_hp (so there's no "re-doubled" or "missing" persistence).
func _test_starts_at_persisted_value() -> String:
	var iid: int = 99
	var atk1 := _make_attacker_with_hp_passive(0, 0, 4, iid)
	var bag1 := _make_punching_bag(1, 0, 3)
	var sim1 := BattleSimulation.new()
	var t0a: Array[SimChampion] = [atk1]
	var t1a: Array[SimChampion] = [bag1]
	var res1: BattleResult = sim1.run(t0a, t1a)
	var fight1_end_max_hp: int = atk1.max_hp

	# Commit grants like RunController would.
	var mgr := RunModifierManager.new()
	for g in res1.permanent_grants:
		mgr.add_modifier(int(g["instance_id"]), String(g["stat"]), int(g["value"]))

	# Build fight-2 SimChampion fresh (base) then apply stored modifiers.
	var atk2 := _make_attacker_with_hp_passive(0, 0, 4, iid)
	var fight2_pre_apply: int = atk2.max_hp  # should be 1000 (base)
	mgr.apply_to_champion(iid, atk2)
	var fight2_start_max_hp: int = atk2.max_hp

	if fight2_pre_apply != 1000:
		return "fight 2 pre-apply expected base 1000, got %d" % fight2_pre_apply
	if fight2_start_max_hp != fight1_end_max_hp:
		return "fight 2 start (%d) != fight 1 end (%d) — persistence mismatch" % [
				fight2_start_max_hp, fight1_end_max_hp]
	return ""


# In fight 2 (after applied stored modifiers), the passive should STILL fire
# and grow the unit further. Verifies "Buffs erscheinen während des Kampfes."
func _test_continues_to_grow() -> String:
	var iid: int = 77
	var atk1 := _make_attacker_with_hp_passive(0, 0, 4, iid)
	var bag1 := _make_punching_bag(1, 0, 3)
	var sim1 := BattleSimulation.new()
	var res1: BattleResult = sim1.run([atk1] as Array[SimChampion],
			[bag1] as Array[SimChampion])
	var mgr := RunModifierManager.new()
	for g in res1.permanent_grants:
		mgr.add_modifier(int(g["instance_id"]), String(g["stat"]), int(g["value"]))

	var atk2 := _make_attacker_with_hp_passive(0, 0, 4, iid)
	var bag2 := _make_punching_bag(1, 0, 3)
	mgr.apply_to_champion(iid, atk2)
	var fight2_start_max_hp: int = atk2.max_hp
	var sim2 := BattleSimulation.new()
	sim2.run([atk2] as Array[SimChampion], [bag2] as Array[SimChampion])
	var fight2_end_max_hp: int = atk2.max_hp

	if fight2_end_max_hp <= fight2_start_max_hp:
		return "fight 2 didn't grow: started %d, ended %d" % [
				fight2_start_max_hp, fight2_end_max_hp]
	return ""
