# Run: godot --headless --script res://scripts/tests/test_active_self_cooldown.gd
# Regression: Active-Ability mit HASTE/CDR auf SELF muss den cooldown für die
# nächste Action reduzieren. Vor dem Fix feuerte die Active VOR der Action — zu
# diesem Zeitpunkt war current_cooldown bereits 0 und wurde direkt danach auf
# action_cooldown_ticks zurückgesetzt, was den Effekt no-op machte.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")


func _init() -> void:
	print("\n=== Active self-cooldown regression ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["HASTE on SELF in active shortens next action cooldown", _test_haste_self],
		["CDR_APPLY on SELF in active shortens next cooldown",     _test_cdr_self],
		["Active fires AFTER action damage (cadence preserved)",   _test_cadence],
		["CDR on SELF emits STAT_BONUS event",                     _test_cdr_event],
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


func _make_unit(id: String, team: int, col: int, row: int, hp: int,
		cd: int, dmg: int, range_: int = 3) -> SimChampion:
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
	c.keywords = [KeywordType.DAMAGE]
	c.keyword_values = {KeywordType.DAMAGE: dmg}
	return c


func _haste_self(value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	e.target = AbilityEffectData.Target.SELF
	e.keyword = KeywordType.HASTE
	e.value = value
	return e


func _cdr_self(value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.CDR_APPLY
	e.target = AbilityEffectData.Target.SELF
	e.value = value
	return e


# ──────────────────────────────────────────────────────────────────────────────

func _test_haste_self() -> String:
	# BattleSimulation.run() resets mana_current to 0 on init. So action 1 fires
	# without active (mana=0). Action 1 grants +10 mana. Action 2 (60 ticks later)
	# has mana=10 → active fires → HASTE 40 reduces fresh cooldown 60 → 20.
	# Action 3 should therefore come 20 ticks after action 2.
	var caster := _make_unit("c", 0, 0, 0, 9999, 60, 10)
	caster.mana_cost = 10
	caster.active_effects = [_haste_self(40)]

	var dummy := _make_unit("d", 1, 0, 1, 9999, 999, 0)

	var sim := BattleSimulation.new()
	sim.run([caster] as Array[SimChampion], [dummy] as Array[SimChampion])

	var events: Array = sim.get_events()
	var action_ticks: Array = []
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "c":
			action_ticks.append(ev.tick)
	if action_ticks.size() < 3:
		return "expected ≥3 caster actions, got %d" % action_ticks.size()
	if action_ticks[0] != 60 or action_ticks[1] != 120:
		return "expected actions 1,2 at T60,T120; got T%d,T%d" \
				% [action_ticks[0], action_ticks[1]]
	# After action 2 (active fired), HASTE 40 on reset cd=60 → 20. So gap to action 3 = 20.
	var gap: int = action_ticks[2] - action_ticks[1]
	if gap != 20:
		return "expected 20-tick gap after active fires (HASTE 40 on cd=60); got %d" % gap
	return ""


func _test_cdr_self() -> String:
	var caster := _make_unit("c", 0, 0, 0, 9999, 60, 10)
	caster.mana_cost = 10
	caster.active_effects = [_cdr_self(30)]

	var dummy := _make_unit("d", 1, 0, 1, 9999, 999, 0)

	var sim := BattleSimulation.new()
	sim.run([caster] as Array[SimChampion], [dummy] as Array[SimChampion])

	var events: Array = sim.get_events()
	var action_ticks: Array = []
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "c":
			action_ticks.append(ev.tick)
	if action_ticks.size() < 3:
		return "expected ≥3 caster actions, got %d" % action_ticks.size()
	if action_ticks[1] != 120:
		return "second action expected at T120 (no mana yet), got T%d" % action_ticks[1]
	# After action 2, CDR 30 reduces fresh cd=60 to 30 (subject to MIN_ACTION_COOLDOWN floor).
	var gap: int = action_ticks[2] - action_ticks[1]
	if gap >= 60:
		return "expected gap < 60 after CDR active fires; got %d (CDR was no-op)" % gap
	return ""


func _test_cadence() -> String:
	# Without active: cadence should be untouched. Caster acts every 60 ticks.
	var caster := _make_unit("c", 0, 0, 0, 9999, 60, 10)
	# No active.
	var dummy := _make_unit("d", 1, 0, 1, 9999, 999, 0)

	var sim := BattleSimulation.new()
	sim.run([caster] as Array[SimChampion], [dummy] as Array[SimChampion])

	var events: Array = sim.get_events()
	var action_ticks: Array = []
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "c":
			action_ticks.append(ev.tick)
	if action_ticks.size() < 3:
		return "expected ≥3 actions, got %d" % action_ticks.size()
	for i in range(1, action_ticks.size()):
		var diff: int = action_ticks[i] - action_ticks[i - 1]
		if diff != 60:
			return "expected 60-tick cadence, got %d between T%d and T%d" \
					% [diff, action_ticks[i - 1], action_ticks[i]]
	return ""


func _test_cdr_event() -> String:
	# CDR on SELF must emit the STAT_BONUS(current_cooldown) event now that it
	# actually reduces the cooldown.
	var caster := _make_unit("c", 0, 0, 0, 9999, 60, 10)
	caster.mana_cost = 10
	caster.active_effects = [_cdr_self(30)]

	var dummy := _make_unit("d", 1, 0, 1, 9999, 999, 0)

	var sim := BattleSimulation.new()
	sim.run([caster] as Array[SimChampion], [dummy] as Array[SimChampion])

	var events: Array = sim.get_events()
	for ev in events:
		if ev.type == BattleEvent.Type.STAT_BONUS \
				and ev.target_id == "c" \
				and ev.stat == "current_cooldown" \
				and ev.damage < 0:
			return ""
	return "no CDR STAT_BONUS event emitted on caster (active was likely no-op)"
