# Run: godot --headless --script res://scripts/tests/test_multi_target.gd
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
	print("\n=== M15 Multi-Target Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["default action_targets = 1",                         _test_default_one],
		["action_targets=2 hits 2 enemies (DAMAGE)",           _test_two_enemies_damage],
		["action_targets=2 with 1 in-range hits only 1",       _test_only_one_in_range],
		["action_targets=2 HEAL hits 2 lowest-HP allies",      _test_two_allies_heal],
		["action_targets=3 SHIELD hits 3 lowest-HP allies",    _test_three_allies_shield],
		["targets ordered HIGHEST_THREAT first",               _test_ordering_highest_threat],
		["mixed offensive+supportive: 2 enemies + 2 allies",   _test_mixed_offensive_supportive],
		["ACTION event keeps primary target_enemy_id",         _test_action_event_primary],
		["ON_ACTION fires once per action (not per target)",   _test_on_action_once],
		["ON_HIT_RECEIVED fires per hit target",               _test_on_hit_per_target],
		["STAT_BONUS stat=action_targets adds count",          _test_stat_bonus_action_targets],
		["UnitData preserves action_targets",                  _test_unit_data_preserves],
		["action_targets > available enemies → all hit",       _test_more_targets_than_enemies],
		["sim_index tiebreaker for equal priority",            _test_sim_index_tiebreaker],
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


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_default_one() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	if p.action_targets != 1:
		return "default action_targets expected 1, got %d" % p.action_targets
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	var data: Array = _run_sim(t0, t1)
	var first_action_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			first_action_tick = ev.tick
			break
	if first_action_tick < 0:
		return "no ACTION event"
	var hit: Dictionary = {}
	for ev in data[2]:
		if ev.tick == first_action_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE:
			hit[ev.target_id] = true
	if hit.size() != 1:
		return "default should hit 1 enemy, hit %d (%s)" % [hit.size(), str(hit.keys())]
	return ""


func _test_two_enemies_damage() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 30}
	p.action_targets = 2
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	var data: Array = _run_sim(t0, t1)
	# Find the first ACTION event tick, count damage on that tick targeting e1/e2.
	var action_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			action_tick = ev.tick
			break
	if action_tick < 0:
		return "no ACTION event"
	var hit_e1: bool = false
	var hit_e2: bool = false
	for ev in data[2]:
		if ev.tick != action_tick: continue
		if ev.type != BattleEvent.Type.KEYWORD_APPLY: continue
		if ev.keyword != KeywordType.DAMAGE: continue
		if ev.target_id == "e1": hit_e1 = true
		if ev.target_id == "e2": hit_e2 = true
	if not (hit_e1 and hit_e2):
		return "expected both hit on tick %d; e1=%s e2=%s" % [action_tick, hit_e1, hit_e2]
	return ""


func _test_only_one_in_range() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 1)  # range 1 only
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 30}
	p.action_targets = 2
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)  # in range
	var e2 := _make_unit("e2", 1, 4, 0, 9999, 999, 1)  # far away
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	var data: Array = _run_sim(t0, t1)
	var action_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			action_tick = ev.tick
			break
	var damaged: Array[String] = []
	for ev in data[2]:
		if ev.tick == action_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE:
			damaged.append(ev.target_id)
	if damaged.size() != 1 or damaged[0] != "e1":
		return "expected only e1 hit, got %s" % str(damaged)
	return ""


func _test_two_allies_heal() -> String:
	var h := _make_unit("h", 0, 0, 4, 100, 5, 3)
	h.keywords = [KeywordType.HEALING]
	h.keyword_values = {KeywordType.HEALING: 20}
	h.action_targets = 2
	var a1 := _make_unit("a1", 0, 1, 4, 200, 999, 1); a1.hp = 50   # lowest
	var a2 := _make_unit("a2", 0, 2, 4, 200, 999, 1); a2.hp = 60   # second
	var a3 := _make_unit("a3", 0, 3, 4, 200, 999, 1); a3.hp = 199  # third (above h's 100)
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [h, a1, a2, a3]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var first_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "h":
			first_tick = ev.tick
			break
	var healed: Dictionary = {}
	for ev in data[2]:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.HEALING:
			healed[ev.target_id] = true
	if not healed.has("a1"): return "a1 not healed first action"
	if not healed.has("a2"): return "a2 not healed first action"
	if healed.has("a3"): return "a3 unexpectedly healed (not in 2 lowest)"
	return ""


func _test_three_allies_shield() -> String:
	var s := _make_unit("s", 0, 0, 4, 100, 5, 3)
	s.keywords = [KeywordType.SHIELD]
	s.keyword_values = {KeywordType.SHIELD: 15}
	s.action_targets = 3
	var a1 := _make_unit("a1", 0, 1, 4, 100, 999, 1); a1.hp = 30
	var a2 := _make_unit("a2", 0, 2, 4, 100, 999, 1); a2.hp = 40
	var a3 := _make_unit("a3", 0, 3, 4, 100, 999, 1); a3.hp = 50
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [s, a1, a2, a3]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var first_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "s":
			first_tick = ev.tick
			break
	var shielded: Dictionary = {}
	for ev in data[2]:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.SHIELD:
			shielded[ev.target_id] = true
	# 3 lowest-HP allies = a1(30), a2(40), a3(50) (s itself has hp=100).
	if not shielded.has("a1"): return "a1 not shielded first action"
	if not shielded.has("a2"): return "a2 not shielded first action"
	if not shielded.has("a3"): return "a3 not shielded first action"
	return ""


func _test_ordering_highest_threat() -> String:
	# action_targets=2, target_mode=HIGHEST_THREAT.
	# Expected: 2 highest-threat enemies hit; lowest-threat ignored.
	var p := _make_unit("p", 0, 0, 4, 100, 9999, 3)  # acts only once
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 1}
	p.action_targets = 2
	# 3 enemies: high, medium, low threat. HIGH = bigger base_threat.
	var hi := _make_unit("hi", 1, 0, 3, 100, 999, 1); hi.base_threat = 50
	var mid := _make_unit("mid", 1, 1, 3, 100, 999, 1); mid.base_threat = 20
	var lo := _make_unit("lo", 1, 2, 3, 100, 999, 1); lo.base_threat = 5
	# Use a small action_cooldown via hack: cd=1 means first action at tick 1.
	p.action_cooldown_ticks = 1
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [hi, mid, lo]
	var data: Array = _run_sim(t0, t1)
	var action_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			action_tick = ev.tick
			break
	var hit: Dictionary = {}
	for ev in data[2]:
		if ev.tick == action_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE:
			hit[ev.target_id] = true
	if hit.size() != 2:
		return "expected 2 hits, got %d (%s)" % [hit.size(), str(hit.keys())]
	if not hit.has("hi"):
		return "highest-threat 'hi' not hit"
	if not hit.has("mid"):
		return "second-highest 'mid' not hit"
	if hit.has("lo"):
		return "lowest-threat 'lo' should not be hit"
	return ""


func _test_mixed_offensive_supportive() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE, KeywordType.SHIELD]
	p.keyword_values = {KeywordType.DAMAGE: 5, KeywordType.SHIELD: 10}
	p.action_targets = 2
	var ally := _make_unit("ally", 0, 1, 4, 100, 999, 1); ally.hp = 30
	var ally2 := _make_unit("ally2", 0, 2, 4, 100, 999, 1); ally2.hp = 40
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p, ally, ally2]
	var t1: Array[SimChampion] = [e1, e2]
	_run_sim(t0, t1)
	if e1.hp >= 9999: return "e1 not damaged"
	if e2.hp >= 9999: return "e2 not damaged"
	# Lowest-HP ally is `ally` (hp 30). ally2 second.
	if ally.shield <= 0: return "ally not shielded"
	if ally2.shield <= 0: return "ally2 not shielded"
	return ""


func _test_action_event_primary() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	p.action_targets = 2
	var hi := _make_unit("hi", 1, 0, 3, 9999, 999, 1); hi.base_threat = 50
	var mid := _make_unit("mid", 1, 1, 3, 9999, 999, 1); mid.base_threat = 20
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [hi, mid]
	var data: Array = _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			if ev.target_enemy_id != "hi":
				return "primary target should be 'hi' (highest threat), got '%s'" % ev.target_enemy_id
			return ""
	return "no ACTION event"


func _test_on_action_once() -> String:
	# ON_ACTION should fire once per action regardless of action_targets.
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.unit_id = "p"
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 1}
	p.action_targets = 3
	# ON_ACTION effect: STAT_BONUS hp +1 self. Each fire bumps max_hp by 1.
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "hp"
	eff.value = 1
	eff.duration_seconds = 0.0
	p.passive_trigger = AbilityTrigger.ON_ACTION
	p.passive_effects = [eff]
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var e3 := _make_unit("e3", 1, 2, 3, 9999, 999, 1)
	# Run for very limited ticks via huge enemy hp + max_ticks default.
	# Action fires every action_cooldown_ticks=1 → many fires. Just verify ratio.
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2, e3]
	var data: Array = _run_sim(t0, t1)
	var actions: int = 0
	var stat_bonus_hp: int = 0
	for ev in data[2]:
		if ev.actor_id != "p":
			continue
		if ev.type == BattleEvent.Type.ACTION:
			actions += 1
		elif ev.type == BattleEvent.Type.STAT_BONUS \
				and ev.target_id == "p" \
				and ev.stat == "hp" \
				and ev.damage > 0:
			stat_bonus_hp += 1
	if actions == 0:
		return "no actions"
	if actions != stat_bonus_hp:
		return "ON_ACTION fired %d times for %d actions" % [stat_bonus_hp, actions]
	return ""


func _test_on_hit_per_target() -> String:
	# Each hit target should fire its own ON_HIT_RECEIVED.
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 1}
	p.action_targets = 2

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "hp"
	eff.value = 1
	eff.duration_seconds = 0.0

	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	e1.unit_id = "e1"
	e1.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	e1.passive_effects = [eff]
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	e2.unit_id = "e2"
	e2.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	e2.passive_effects = [eff]

	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	_run_sim(t0, t1)
	if e1.max_hp <= 9999:
		return "e1 ON_HIT_RECEIVED not fired; max_hp=%d" % e1.max_hp
	if e2.max_hp <= 9999:
		return "e2 ON_HIT_RECEIVED not fired; max_hp=%d" % e2.max_hp
	return ""


func _test_stat_bonus_action_targets() -> String:
	var c := SimChampion.new()
	c.action_targets = 1
	var handler := AbilityHandler.new()
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "action_targets"
	eff.value = 2
	eff.duration_seconds = 0.0
	handler.fire([eff], "boost_targets", c, [c], [], 0, null)
	if c.action_targets != 3:
		return "expected 3, got %d" % c.action_targets
	return ""


func _test_unit_data_preserves() -> String:
	var ud := UnitData.new()
	ud.unit_id = "x"
	ud.action_targets = 4
	var sim: SimChampion = ud.to_sim_champion()
	if sim.action_targets != 4:
		return "expected 4, got %d" % sim.action_targets
	return ""


func _test_more_targets_than_enemies() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 1}
	p.action_targets = 5
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	var data: Array = _run_sim(t0, t1)
	var action_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			action_tick = ev.tick
			break
	var hit: Dictionary = {}
	for ev in data[2]:
		if ev.tick == action_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE:
			hit[ev.target_id] = true
	if hit.size() != 2:
		return "expected 2 hits (all enemies), got %d" % hit.size()
	return ""


func _test_sim_index_tiebreaker() -> String:
	# Two enemies with identical threat (same base_threat, same distance).
	# Lower sim_index should be picked first when N=1.
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	p.action_targets = 1
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)  # sim_index 1
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)  # sim_index 2
	# Both at distance 1 (chebyshev), same base_threat 6 default. Tiebreaker: sim_index → e1.
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	var data: Array = _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			if ev.target_enemy_id != "e1":
				return "expected e1 (lower sim_index), got '%s'" % ev.target_enemy_id
			return ""
	return "no ACTION event"
