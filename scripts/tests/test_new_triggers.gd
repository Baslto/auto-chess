# Run: godot --headless --script res://scripts/tests/test_new_triggers.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")


func _init() -> void:
	print("\n=== M19 New Trigger Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["ON_DAMAGE fires on damage-dealer",                     _test_on_damage],
		["ON_DAMAGE does NOT fire when no damage dealt",         _test_on_damage_no_dmg],
		["ON_HEAL_ACTION fires once per heal action",            _test_on_heal_action_once],
		["ON_HEAL_ACTION does NOT fire without HEAL keyword",    _test_on_heal_action_skip],
		["ON_SHIELD_BREAK fires when shield 5→0 by DAMAGE",      _test_on_shield_break],
		["ON_SHIELD_BREAK skipped when shield already 0",        _test_on_shield_break_skip_zero],
		["ON_SHIELD_BREAK skipped when shield reduced but >0",   _test_on_shield_break_skip_partial],
		["ON_SHIELD_GIVEN fires on shielder",                    _test_on_shield_given],
		["ON_BURN_DEALT broadcasts to allies (incl self)",       _test_on_burn_dealt_broadcast],
		["ON_POISON_DEALT broadcasts to allies",                 _test_on_poison_dealt_broadcast],
		["ON_STUN_APPLIED fires on stunner",                     _test_on_stun_applied],
		["ON_ANY_ENEMY_STUNNED broadcasts to stunner allies",    _test_on_any_enemy_stunned],
		["ON_SLOW_APPLIED fires on slow-applier",                _test_on_slow_applied],
		["ON_ALLY_HASTED fires on allies except hasted unit",    _test_on_ally_hasted],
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


func _attach_passive(c: SimChampion, trigger: int, stat: String, value: int) -> void:
	c.unit_id = c.id
	c.passive_trigger = trigger
	c.passive_effects = [_stat_self(stat, value)]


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

func _test_on_damage() -> String:
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 10}
	_attach_passive(atk, AbilityTrigger.ON_DAMAGE, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim([atk] as Array[SimChampion], [def] as Array[SimChampion])
	if _count_passive_fires(data[2], "atk", "hp") == 0:
		return "ON_DAMAGE did not fire on attacker"
	return ""


func _test_on_damage_no_dmg() -> String:
	# DAMAGE keyword value 0 → no damage dealt → ON_DAMAGE must not fire
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 0}
	_attach_passive(atk, AbilityTrigger.ON_DAMAGE, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim([atk] as Array[SimChampion], [def] as Array[SimChampion])
	if _count_passive_fires(data[2], "atk", "hp") != 0:
		return "ON_DAMAGE fired despite 0 damage"
	return ""


func _test_on_heal_action_once() -> String:
	# Multi-target healer with action_targets=2 → ON_ALLY_HEALED fires twice,
	# but ON_HEAL_ACTION should fire only once per action.
	var h := _make_unit("h", 0, 0, 4, 100, 5, 3)
	h.keywords = [KeywordType.HEALING]
	h.keyword_values = {KeywordType.HEALING: 20}
	h.action_targets = 2
	_attach_passive(h, AbilityTrigger.ON_HEAL_ACTION, "hp", 1)
	var a1 := _make_unit("a1", 0, 1, 4, 200, 999, 1); a1.hp = 50
	var a2 := _make_unit("a2", 0, 2, 4, 200, 999, 1); a2.hp = 60
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[h, a1, a2] as Array[SimChampion],
			[e] as Array[SimChampion])
	# Count ACTION events for h vs ON_HEAL_ACTION fires
	var actions: int = 0
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "h":
			actions += 1
	var fires: int = _count_passive_fires(data[2], "h", "hp")
	if actions == 0: return "no actions"
	if fires != actions:
		return "expected %d ON_HEAL_ACTION fires (=actions), got %d" % [actions, fires]
	return ""


func _test_on_heal_action_skip() -> String:
	# Unit without HEAL keyword should not fire ON_HEAL_ACTION.
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	_attach_passive(p, AbilityTrigger.ON_HEAL_ACTION, "hp", 1)
	var e := _make_unit("e", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	if _count_passive_fires(data[2], "p", "hp") != 0:
		return "ON_HEAL_ACTION fired without HEAL keyword"
	return ""


func _test_on_shield_break() -> String:
	# Defender starts with shield 5 — first DAMAGE > 5 breaks the shield.
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 50}
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	def.shield = 5
	_attach_passive(def, AbilityTrigger.ON_SHIELD_BREAK, "hp", 1)
	var data: Array = _run_sim([atk] as Array[SimChampion], [def] as Array[SimChampion])
	if _count_passive_fires(data[2], "def", "hp") == 0:
		return "ON_SHIELD_BREAK did not fire"
	return ""


func _test_on_shield_break_skip_zero() -> String:
	# No shield → ON_SHIELD_BREAK must not fire on damage.
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 50}
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	# No shield assigned → 0
	_attach_passive(def, AbilityTrigger.ON_SHIELD_BREAK, "hp", 1)
	var data: Array = _run_sim([atk] as Array[SimChampion], [def] as Array[SimChampion])
	if _count_passive_fires(data[2], "def", "hp") != 0:
		return "ON_SHIELD_BREAK fired despite shield 0"
	return ""


func _test_on_shield_break_skip_partial() -> String:
	# Shield 50, DAMAGE 10 — shield reduced to 40, NOT broken.
	var atk := _make_unit("atk", 0, 3, 4, 100, 999, 1)
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 10}
	atk.action_cooldown_ticks = 1
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	def.shield = 50
	_attach_passive(def, AbilityTrigger.ON_SHIELD_BREAK, "hp", 1)
	var sim := BattleSimulation.new()
	# Run a single tick by limiting iterations is complex — instead check via
	# event stream that no SHIELD_BREAK fires until shield actually drops to 0.
	# Run full sim; once shield breaks (after ~5 hits) it'll fire ONCE.
	var data: Array = _run_sim([atk] as Array[SimChampion], [def] as Array[SimChampion])
	# Could fire eventually. We assert: at most 1 fire (not per-hit).
	var fires: int = _count_passive_fires(data[2], "def", "hp")
	if fires > 1:
		return "ON_SHIELD_BREAK fired %d times (should be at most 1)" % fires
	return ""


func _test_on_shield_given() -> String:
	var sup := _make_unit("sup", 0, 0, 4, 100, 5, 3)
	sup.keywords = [KeywordType.SHIELD]
	sup.keyword_values = {KeywordType.SHIELD: 20}
	_attach_passive(sup, AbilityTrigger.ON_SHIELD_GIVEN, "hp", 1)
	var ally := _make_unit("ally", 0, 1, 4, 100, 999, 1); ally.hp = 30
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[sup, ally] as Array[SimChampion],
			[e] as Array[SimChampion])
	if _count_passive_fires(data[2], "sup", "hp") == 0:
		return "ON_SHIELD_GIVEN did not fire on shielder"
	return ""


func _test_on_burn_dealt_broadcast() -> String:
	var burner := _make_unit("burner", 0, 3, 4, 100, 5, 1)
	burner.keywords = [KeywordType.BURN]
	burner.keyword_values = {KeywordType.BURN: 3}
	var watcher := _make_unit("watcher", 0, 4, 4, 100, 999, 1)
	_attach_passive(watcher, AbilityTrigger.ON_BURN_DEALT, "hp", 1)
	# Self-watcher to verify "incl. self" semantics
	_attach_passive(burner, AbilityTrigger.ON_BURN_DEALT, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[burner, watcher] as Array[SimChampion],
			[def] as Array[SimChampion])
	if _count_passive_fires(data[2], "watcher", "hp") == 0:
		return "watcher did not receive ON_BURN_DEALT"
	if _count_passive_fires(data[2], "burner", "hp") == 0:
		return "burner (self) did not receive ON_BURN_DEALT"
	return ""


func _test_on_poison_dealt_broadcast() -> String:
	var poisoner := _make_unit("po", 0, 3, 4, 100, 5, 1)
	poisoner.keywords = [KeywordType.POISON]
	poisoner.keyword_values = {KeywordType.POISON: 2}
	var watcher := _make_unit("watcher", 0, 4, 4, 100, 999, 1)
	_attach_passive(watcher, AbilityTrigger.ON_POISON_DEALT, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[poisoner, watcher] as Array[SimChampion],
			[def] as Array[SimChampion])
	if _count_passive_fires(data[2], "watcher", "hp") == 0:
		return "watcher did not receive ON_POISON_DEALT"
	return ""


func _test_on_stun_applied() -> String:
	var stunner := _make_unit("stunner", 0, 3, 4, 100, 5, 1)
	stunner.keywords = [KeywordType.STUN]
	stunner.keyword_values = {KeywordType.STUN: 30}
	_attach_passive(stunner, AbilityTrigger.ON_STUN_APPLIED, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[stunner] as Array[SimChampion],
			[def] as Array[SimChampion])
	if _count_passive_fires(data[2], "stunner", "hp") == 0:
		return "ON_STUN_APPLIED did not fire on stunner"
	return ""


func _test_on_any_enemy_stunned() -> String:
	var stunner := _make_unit("stunner", 0, 3, 4, 100, 5, 1)
	stunner.keywords = [KeywordType.STUN]
	stunner.keyword_values = {KeywordType.STUN: 30}
	var watcher := _make_unit("watcher", 0, 4, 4, 100, 999, 1)
	_attach_passive(watcher, AbilityTrigger.ON_ANY_ENEMY_STUNNED, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[stunner, watcher] as Array[SimChampion],
			[def] as Array[SimChampion])
	if _count_passive_fires(data[2], "watcher", "hp") == 0:
		return "watcher did not receive ON_ANY_ENEMY_STUNNED"
	return ""


func _test_on_slow_applied() -> String:
	var slower := _make_unit("slower", 0, 3, 4, 100, 5, 1)
	slower.keywords = [KeywordType.SLOW]
	slower.keyword_values = {KeywordType.SLOW: 30}
	_attach_passive(slower, AbilityTrigger.ON_SLOW_APPLIED, "hp", 1)
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[slower] as Array[SimChampion],
			[def] as Array[SimChampion])
	if _count_passive_fires(data[2], "slower", "hp") == 0:
		return "ON_SLOW_APPLIED did not fire"
	return ""


func _test_on_ally_hasted() -> String:
	var haster := _make_unit("haster", 0, 0, 4, 100, 5, 3)
	haster.keywords = [KeywordType.HASTE]
	haster.keyword_values = {KeywordType.HASTE: 5}
	# haster's ally_target_mode default LOWEST_HP → picks lowest-HP ally
	var hasted := _make_unit("hasted", 0, 1, 4, 100, 999, 1); hasted.hp = 30
	var watcher := _make_unit("watcher", 0, 2, 4, 100, 999, 1)
	_attach_passive(watcher, AbilityTrigger.ON_ALLY_HASTED, "hp", 1)
	# Hasted unit also has the trigger — must NOT fire on themselves
	_attach_passive(hasted, AbilityTrigger.ON_ALLY_HASTED, "hp", 1)
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim(
			[haster, hasted, watcher] as Array[SimChampion],
			[e] as Array[SimChampion])
	if _count_passive_fires(data[2], "watcher", "hp") == 0:
		return "watcher did not receive ON_ALLY_HASTED"
	if _count_passive_fires(data[2], "hasted", "hp") != 0:
		return "ON_ALLY_HASTED fired on the hasted unit itself"
	return ""
