# Run: godot --headless --script res://scripts/tests/test_theme_battle_end.gd
#
# M41d — BATTLE_END as a passive trigger (not just an event). Fires on all
# surviving units at fight-end. Powers run-permanent buffs like "BATTLE_END
# if won → +1 permanent X to all allies" (Bai Mei, Yao Shi etc).
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")


func _init() -> void:
	print("\n=== M41d BATTLE_END Trigger Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["AbilityTrigger has BATTLE_END constant",        _test_battle_end_constant_exists],
		["BATTLE_END passive fires on surviving units",   _test_battle_end_fires_on_survivors],
		["BATTLE_END passive does NOT fire on dead",      _test_battle_end_skips_dead],
		["BATTLE_END fires exactly once per fight",       _test_battle_end_fires_once],
		["BATTLE_END coexists with the BATTLE_END event", _test_event_still_emitted],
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

func _make_unit(id: String, col: int, row: int, team: int = 0,
		hp: int = 200) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.unit_id = id
	c.col = col
	c.row = row
	c.team = team
	c.hp = hp
	c.max_hp = hp
	c.attack_range = 1
	c.action_cooldown_ticks = 200
	return c


func _stat_bonus_effect(stat: String, value: int) -> AbilityEffectData:
	var ed := AbilityEffectData.new()
	ed.effect = AbilityEffectData.Effect.STAT_BONUS
	ed.target = AbilityEffectData.Target.SELF
	ed.stat = stat
	ed.value = value
	return ed


# ── Tests ──────────────────────────────────────────────────────────────────

func _test_battle_end_constant_exists() -> String:
	var val: int = AbilityTrigger.BATTLE_END
	if val < 0:
		return "BATTLE_END = %d, expected ≥ 0" % val
	return ""


func _test_battle_end_fires_on_survivors() -> String:
	# p has BATTLE_END passive → +50 damage. p survives → damage = 60.
	var p := _make_unit("p", 0, 0, 0, 5000)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.passive_trigger = AbilityTrigger.BATTLE_END
	p.passive_effects = [_stat_bonus_effect("damage", 50)]

	var e := _make_unit("e", 1, 0, 1, 100)
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 5}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if not p.is_alive():
		return "p died unexpectedly (run setup issue)"
	if p.keyword_values.get(KeywordType.DAMAGE, 0) != 60:
		return "p.damage = %d, expected 60 (10 + 50)" \
				% p.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_battle_end_skips_dead() -> String:
	# p has BATTLE_END passive but dies → passive must NOT fire.
	var p := _make_unit("p", 0, 0, 0, 50)   # very low HP, dies fast
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}   # weak attacker
	p.passive_trigger = AbilityTrigger.BATTLE_END
	p.passive_effects = [_stat_bonus_effect("damage", 99)]   # large bonus if fires

	var e := _make_unit("e", 1, 0, 1, 5000)
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 100}   # one-shot

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if p.is_alive():
		return "p survived (test setup issue, expected death)"
	# Damage = 5 (base). If BATTLE_END fired on a dead unit, would be 104.
	if p.keyword_values.get(KeywordType.DAMAGE, 0) >= 100:
		return "BATTLE_END fired on dead unit (damage = %d)" \
				% p.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_battle_end_fires_once() -> String:
	# Single survivor with BATTLE_END passive. Damage gets +10 once,
	# not +10 per tick post-end. Total = 10 + 10 = 20.
	var p := _make_unit("p", 0, 0, 0, 5000)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.passive_trigger = AbilityTrigger.BATTLE_END
	p.passive_effects = [_stat_bonus_effect("damage", 10)]

	var e := _make_unit("e", 1, 0, 1, 100)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if p.keyword_values.get(KeywordType.DAMAGE, 0) != 20:
		return "p.damage = %d, expected exactly 20" \
				% p.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_event_still_emitted() -> String:
	# Existing BATTLE_END event must still appear in the event stream
	# (M41d should not break existing test_battle's expectations).
	const BattleEvent := preload("res://scripts/battle/battle_event.gd")
	var p := _make_unit("p", 0, 0, 0, 5000)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	var e := _make_unit("e", 1, 0, 1, 50)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var result = sim.run(t0, t1)
	var found: bool = false
	for ev in result.events:
		if ev.type == BattleEvent.Type.BATTLE_END:
			found = true
			break
	if not found:
		return "BATTLE_END event missing from event stream"
	return ""
