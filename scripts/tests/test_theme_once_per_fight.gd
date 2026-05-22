# Run: godot --headless --script res://scripts/tests/test_theme_once_per_fight.gd
#
# M41c — once_per_fight passive gating + ON_ALLY_ONCE_PER_FIGHT_FIRED cascade
# trigger. Powers theme-system "Awakening" / "Rebirth" / "Transformation"
# threshold mechanics. Generic, theme-agnostic.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const PassiveData := preload("res://scripts/data/passive_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")


func _init() -> void:
	print("\n=== M41c once_per_fight Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Field existence
		["PassiveData has once_per_fight",                 _test_passivedata_once_per_fight_field],
		["UnitData has passive_once_per_fight",            _test_unitdata_passive_once_per_fight],
		["SimChampion has fired_once_per_fight_ability_ids", _test_simchamp_fired_set],
		["AbilityTrigger has ON_ALLY_ONCE_PER_FIGHT_FIRED",  _test_trigger_constant],
		# Mirror in to_sim_champion()
		["to_sim_champion() copies passive_once_per_fight",  _test_to_sim_copies_passive_flag],
		# Primary-passive gating
		["once_per_fight primary fires once only",         _test_primary_fires_once],
		["non-once_per_fight primary fires unrestricted",  _test_primary_fires_multiple],
		# Extra-passive gating
		["once_per_fight extra-passive fires once only",   _test_extra_fires_once],
		# Reset per fight
		["fired_set resets on new battle",                 _test_fired_set_resets],
		# Cascade trigger
		["once_per_fight fire dispatches to allies",       _test_cascade_to_allies],
		["once_per_fight fire skips source-self",          _test_cascade_skips_source],
		["once_per_fight fire skips enemies",              _test_cascade_skips_enemies],
		["chained cascade fires once per ally",            _test_chained_cascade],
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


# ── Field-existence tests ──────────────────────────────────────────────────

func _test_passivedata_once_per_fight_field() -> String:
	var pd := PassiveData.new()
	if not ("once_per_fight" in pd):
		return "PassiveData missing 'once_per_fight'"
	if pd.once_per_fight != false:
		return "default once_per_fight = %s, expected false" % pd.once_per_fight
	return ""


func _test_unitdata_passive_once_per_fight() -> String:
	var u := UnitData.new()
	if not ("passive_once_per_fight" in u):
		return "UnitData missing 'passive_once_per_fight'"
	if u.passive_once_per_fight != false:
		return "default = %s, expected false" % u.passive_once_per_fight
	return ""


func _test_simchamp_fired_set() -> String:
	var c := SimChampion.new()
	if not ("fired_once_per_fight_ability_ids" in c):
		return "SimChampion missing 'fired_once_per_fight_ability_ids'"
	if typeof(c.fired_once_per_fight_ability_ids) != TYPE_DICTIONARY:
		return "fired_once_per_fight_ability_ids is type %d, expected Dictionary" % typeof(c.fired_once_per_fight_ability_ids)
	if not c.fired_once_per_fight_ability_ids.is_empty():
		return "default fired_set not empty"
	return ""


func _test_trigger_constant() -> String:
	# Cannot use `"name" in Class` for class-level constants — access directly.
	# Compilation would already fail if the constant was missing (parse error),
	# so this test really only validates the assigned value is a non-negative int.
	var val: int = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	if val < 0:
		return "ON_ALLY_ONCE_PER_FIGHT_FIRED = %d, expected ≥ 0" % val
	return ""


func _test_to_sim_copies_passive_flag() -> String:
	var u := UnitData.new()
	u.unit_id = "tu"
	u.passive_once_per_fight = true
	var c: SimChampion = u.to_sim_champion()
	if c.passive_once_per_fight != true:
		return "passive_once_per_fight not copied (= %s)" % c.passive_once_per_fight
	return ""


# ── Primary-passive gating ─────────────────────────────────────────────────

func _test_primary_fires_once() -> String:
	# Setup: a unit p with once_per_fight ON_ACTION primary passive that grants
	# itself +1 damage. After multiple actions, damage should be increased by 1
	# total (not N).
	var p := _make_unit("p", 0, 0, 0, 1500)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.passive_trigger = AbilityTrigger.ON_ACTION
	p.passive_once_per_fight = true
	p.passive_effects = [_stat_bonus_effect("damage", 5)]

	var e := _make_unit("e", 1, 0, 1, 5000)
	e.attack_range = 1
	e.action_cooldown_ticks = 200

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# +5 once → 15 damage in p.keyword_values, not 15+5*N.
	var final_dmg: int = p.keyword_values.get(KeywordType.DAMAGE, 0)
	if final_dmg != 15:
		return "expected damage = 15 (10 + 5 once), got %d" % final_dmg
	# fired_set should now contain the primary ability_id.
	var key: String = "p_passive"
	if not p.fired_once_per_fight_ability_ids.has(key):
		return "fired_set missing key '%s'" % key
	return ""


func _test_primary_fires_multiple() -> String:
	# Same setup but without once_per_fight → damage grows linearly per action.
	var p := _make_unit("p", 0, 0, 0, 1500)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.passive_trigger = AbilityTrigger.ON_ACTION
	p.passive_once_per_fight = false   # explicitly off
	p.passive_effects = [_stat_bonus_effect("damage", 5)]

	var e := _make_unit("e", 1, 0, 1, 5000)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	var final_dmg: int = p.keyword_values.get(KeywordType.DAMAGE, 0)
	if final_dmg <= 15:
		return "expected damage > 15 (linear stacking), got %d" % final_dmg
	return ""


func _test_extra_fires_once() -> String:
	# Extra-passive variant of the above test.
	var p := _make_unit("p", 0, 0, 0, 1500)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}

	var pd := PassiveData.new()
	pd.trigger = AbilityTrigger.ON_ACTION
	pd.once_per_fight = true
	pd.effects = [_stat_bonus_effect("damage", 5)]
	p.extra_passives = [pd]

	var e := _make_unit("e", 1, 0, 1, 5000)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	var final_dmg: int = p.keyword_values.get(KeywordType.DAMAGE, 0)
	if final_dmg != 15:
		return "expected damage = 15 (once_per_fight extra), got %d" % final_dmg
	return ""


# ── Reset per fight ────────────────────────────────────────────────────────

func _test_fired_set_resets() -> String:
	# Pre-populate fired_set then run a fight → must be cleared.
	var p := _make_unit("p", 0, 0, 0, 1500)
	p.fired_once_per_fight_ability_ids["leftover"] = true
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}

	var e := _make_unit("e", 1, 0, 1, 5000)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if p.fired_once_per_fight_ability_ids.has("leftover"):
		return "stale fired_set entry survived run() reset"
	return ""


# ── Cascade trigger ───────────────────────────────────────────────────────

func _test_cascade_to_allies() -> String:
	# p1 fires once_per_fight passive; p2 has a passive on ON_ALLY_ONCE_PER_FIGHT_FIRED
	# that grants self +50 damage. After p1's ability fires, p2.damage must be +50.
	var p1 := _make_unit("p1", 0, 0, 0, 1500)
	p1.keywords = [KeywordType.DAMAGE]
	p1.keyword_values = {KeywordType.DAMAGE: 10}
	p1.passive_trigger = AbilityTrigger.ON_ACTION
	p1.passive_once_per_fight = true
	p1.passive_effects = [_stat_bonus_effect("damage", 1)]   # arbitrary self-buff

	var p2 := _make_unit("p2", 0, 1, 0, 1500)
	p2.keywords = [KeywordType.DAMAGE]
	p2.keyword_values = {KeywordType.DAMAGE: 5}
	p2.passive_trigger = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	p2.passive_effects = [_stat_bonus_effect("damage", 50)]

	var e := _make_unit("e", 1, 0, 1, 5000)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p1, p2]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if p2.keyword_values.get(KeywordType.DAMAGE, 0) < 55:
		return "p2.damage = %d, expected ≥ 55 (cascade buff missed)" \
				% p2.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_cascade_skips_source() -> String:
	# p1 fires once_per_fight passive. p1 also has a (separate) passive on
	# ON_ALLY_ONCE_PER_FIGHT_FIRED → +damage. Source must NOT receive its own
	# cascade-trigger (would cause feedback loops in design).
	var p1 := _make_unit("p1", 0, 0, 0, 1500)
	p1.keywords = [KeywordType.DAMAGE]
	p1.keyword_values = {KeywordType.DAMAGE: 10}
	p1.passive_trigger = AbilityTrigger.ON_ACTION
	p1.passive_once_per_fight = true
	p1.passive_effects = [_stat_bonus_effect("damage", 1)]

	var self_cascade_pd := PassiveData.new()
	self_cascade_pd.trigger = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	self_cascade_pd.effects = [_stat_bonus_effect("damage", 100)]
	p1.extra_passives = [self_cascade_pd]

	var e := _make_unit("e", 1, 0, 1, 5000)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p1]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# p1 fired the cascade-source — must not have received +100 from its own
	# extra passive. Expected damage: 10 + 1 (primary once_per_fight) = 11.
	# If self-cascade fired, would be 10 + 1 + 100 = 111.
	var final_dmg: int = p1.keyword_values.get(KeywordType.DAMAGE, 0)
	if final_dmg >= 111:
		return "self-cascade fired (damage = %d, expected ~11)" % final_dmg
	return ""


func _test_cascade_skips_enemies() -> String:
	# p1 (team 0) fires once_per_fight passive. Enemy e (team 1) has a passive on
	# ON_ALLY_ONCE_PER_FIGHT_FIRED → +damage. e must NOT receive the trigger.
	var p1 := _make_unit("p1", 0, 0, 0, 1500)
	p1.keywords = [KeywordType.DAMAGE]
	p1.keyword_values = {KeywordType.DAMAGE: 10}
	p1.passive_trigger = AbilityTrigger.ON_ACTION
	p1.passive_once_per_fight = true
	p1.passive_effects = [_stat_bonus_effect("damage", 1)]

	var e := _make_unit("e", 1, 0, 1, 5000)
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 5}
	e.passive_trigger = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	e.passive_effects = [_stat_bonus_effect("damage", 100)]

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p1]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# e must not gain +100 from p1's cascade (different teams).
	var e_dmg: int = e.keyword_values.get(KeywordType.DAMAGE, 0)
	if e_dmg >= 105:
		return "enemy received cascade (damage = %d, expected ≤ 5)" % e_dmg
	return ""


func _test_chained_cascade() -> String:
	# 3 allies on team 0: p1 fires once_per_fight first → cascade to p2 + p3.
	# p2 + p3 both have ON_ALLY_ONCE_PER_FIGHT_FIRED once_per_fight passives
	# → both fire when p1 triggers. Each adds itself to the fired_set.
	# Total: 3 entries in any of their fired_sets (each ally's own ID).
	var p1 := _make_unit("p1", 0, 0, 0, 1500)
	p1.keywords = [KeywordType.DAMAGE]
	p1.keyword_values = {KeywordType.DAMAGE: 10}
	p1.passive_trigger = AbilityTrigger.ON_ACTION
	p1.passive_once_per_fight = true
	p1.passive_effects = [_stat_bonus_effect("damage", 1)]

	var p2 := _make_unit("p2", 0, 1, 0, 1500)
	p2.keywords = [KeywordType.DAMAGE]
	p2.keyword_values = {KeywordType.DAMAGE: 5}
	p2.passive_trigger = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	p2.passive_once_per_fight = true
	p2.passive_effects = [_stat_bonus_effect("damage", 50)]

	var p3 := _make_unit("p3", 0, 2, 0, 1500)
	p3.keywords = [KeywordType.DAMAGE]
	p3.keyword_values = {KeywordType.DAMAGE: 5}
	p3.passive_trigger = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	p3.passive_once_per_fight = true
	p3.passive_effects = [_stat_bonus_effect("damage", 50)]

	var e := _make_unit("e", 1, 0, 1, 5000)
	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p1, p2, p3]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# Each of p1, p2, p3 should have their own passive in fired_set.
	if not p1.fired_once_per_fight_ability_ids.has("p1_passive"):
		return "p1 missing fired entry"
	if not p2.fired_once_per_fight_ability_ids.has("p2_passive"):
		return "p2 missing fired entry"
	if not p3.fired_once_per_fight_ability_ids.has("p3_passive"):
		return "p3 missing fired entry"
	# Verify p2 and p3 fired only once (each got +50, not +100).
	# p2 + p3's damage = 5 + 50 = 55 each.
	if p2.keyword_values.get(KeywordType.DAMAGE, 0) != 55:
		return "p2.damage = %d, expected 55 (fired exactly once)" \
				% p2.keyword_values.get(KeywordType.DAMAGE, 0)
	if p3.keyword_values.get(KeywordType.DAMAGE, 0) != 55:
		return "p3.damage = %d, expected 55 (fired exactly once)" \
				% p3.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""
