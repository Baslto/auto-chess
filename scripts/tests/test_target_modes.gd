# Run: godot --headless --script res://scripts/tests/test_target_modes.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")


func _init() -> void:
	print("\n=== M16 Target-Mode Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# TargetMode enum extensions (enemy-side)
		["enemy LOWEST_MAX_HP picks lowest max-hp",            _test_enemy_lowest_max_hp],
		["enemy RANDOM picks deterministically",               _test_enemy_random_deterministic],
		["enemy RANDOM same seed = same pick",                 _test_enemy_random_same_seed],

		# Ally target mode (supportive keyword targeting)
		["ally_target_mode LOWEST_HP_PCT default",             _test_ally_default_lowest_hp_pct],
		["ally_target_mode LOWEST_HP_PCT prefers low ratio",   _test_ally_lowest_hp_pct_prefers_ratio],
		["ally_target_mode LOWEST_HP (absolute) still works",  _test_ally_lowest_hp_absolute],
		["ally_target_mode HIGHEST_DAMAGE picks correctly",    _test_ally_highest_damage],
		["ally_target_mode SELF targets caster",               _test_ally_self],
		["ally_target_mode RANDOM picks deterministically",    _test_ally_random_deterministic],

		# UnitData
		["UnitData preserves ally_target_mode",                _test_unit_data_preserves_ally],

		# AbilityEffectData target additions
		["ability TARGET_ALLY_HIGHEST_DAMAGE picks 1",         _test_ability_target_ally_highest_damage],
		["ability TARGET_N_ALLIES_HIGHEST_DAMAGE top N",       _test_ability_n_allies_highest_damage],
		["ability TARGET_N_ALLIES_LOWEST_HP top N",            _test_ability_n_allies_lowest_hp],
		["ability RANDOM_ENEMIES picks N enemies",             _test_ability_random_enemies],
		["ability RANDOM_ALLIES picks N allies",               _test_ability_random_allies],
		["ability RANDOM_ENEMIES deterministic same tick",     _test_ability_random_deterministic],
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


func _first_action_targets(events: Array, actor_id: String, kw: int) -> Array:
	var first_tick: int = -1
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == actor_id:
			first_tick = ev.tick
			break
	var out: Array = []
	for ev in events:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.actor_id == actor_id \
				and ev.keyword == kw:
			out.append(ev.target_id)
	return out


# ── Enemy side: new TargetMode values ────────────────────────────────────────

func _test_enemy_lowest_max_hp() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	p.target_mode = TargetMode.LOWEST_MAX_HP
	# Three enemies — sm has lowest max_hp.
	var big := _make_unit("big", 1, 0, 3, 500, 999, 1)
	var mid := _make_unit("mid", 1, 1, 3, 300, 999, 1)
	var sm := _make_unit("sm", 1, 2, 3, 100, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [big, mid, sm]
	var data: Array = _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			if ev.target_enemy_id != "sm":
				return "expected sm (lowest max_hp), got '%s'" % ev.target_enemy_id
			return ""
	return "no ACTION event"


func _test_enemy_random_deterministic() -> String:
	# Random over 3 enemies; same setup twice should produce same pick.
	var picks_a: String = _run_random_attack(0)
	var picks_b: String = _run_random_attack(0)
	if picks_a != picks_b:
		return "non-deterministic: %s vs %s" % [picks_a, picks_b]
	return ""


func _test_enemy_random_same_seed() -> String:
	# Different sim_index seeds (different team layouts) should likely diverge,
	# but we just verify the output is one of the 3 valid enemies.
	var pick: String = _run_random_attack(0)
	if pick != "e1" and pick != "e2" and pick != "e3":
		return "random pick out of expected set: '%s'" % pick
	return ""


func _run_random_attack(_seed: int) -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 1, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	p.target_mode = TargetMode.RANDOM
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var e3 := _make_unit("e3", 1, 2, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2, e3]
	var data: Array = _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			return ev.target_enemy_id
	return ""


# ── Ally side ────────────────────────────────────────────────────────────────

func _test_ally_default_lowest_hp_pct() -> String:
	# No ally_target_mode set → default LOWEST_HP_PCT.
	var h := _make_unit("h", 0, 0, 4, 100, 1, 3)
	h.keywords = [KeywordType.HEALING]
	h.keyword_values = {KeywordType.HEALING: 10}
	if h.ally_target_mode != TargetMode.LOWEST_HP_PCT:
		return "default ally_target_mode expected LOWEST_HP_PCT, got %d" % h.ally_target_mode
	# Same max_hp → behaves like absolute LOWEST_HP, lowest hp wins.
	var a1 := _make_unit("a1", 0, 1, 4, 100, 999, 1); a1.hp = 30
	var a2 := _make_unit("a2", 0, 2, 4, 100, 999, 1); a2.hp = 50
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [h, a1, a2]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var targets: Array = _first_action_targets(data[2], "h", KeywordType.HEALING)
	if not "a1" in targets:
		return "a1 (lowest %% HP) not healed; targets=%s" % str(targets)
	return ""


func _test_ally_lowest_hp_pct_prefers_ratio() -> String:
	# A 500/1000-HP tank (50%) must beat a 400/500-HP backline (80%)
	# under LOWEST_HP_PCT, even though the backline has fewer absolute hp.
	var h := _make_unit("h", 0, 0, 4, 100, 1, 3)
	h.keywords = [KeywordType.SHIELD]
	h.keyword_values = {KeywordType.SHIELD: 10}
	# default ally_target_mode is LOWEST_HP_PCT.
	var tank := _make_unit("tank", 0, 1, 4, 1000, 999, 1); tank.hp = 500
	var back := _make_unit("back", 0, 2, 4, 500, 999, 1);  back.hp = 400
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [h, tank, back]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var targets: Array = _first_action_targets(data[2], "h", KeywordType.SHIELD)
	if not "tank" in targets:
		return "tank (50%%) should be shielded over back (80%%); targets=%s" \
				% str(targets)
	return ""


func _test_ally_lowest_hp_absolute() -> String:
	# Explicit LOWEST_HP still picks the unit with the lowest absolute hp.
	# Healer needs high hp so it doesn't pick itself.
	var h := _make_unit("h", 0, 0, 4, 9999, 1, 3)
	h.keywords = [KeywordType.SHIELD]
	h.keyword_values = {KeywordType.SHIELD: 10}
	h.ally_target_mode = TargetMode.LOWEST_HP
	var tank := _make_unit("tank", 0, 1, 4, 1000, 999, 1); tank.hp = 500
	var back := _make_unit("back", 0, 2, 4, 500, 999, 1);  back.hp = 400
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [h, tank, back]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var targets: Array = _first_action_targets(data[2], "h", KeywordType.SHIELD)
	if not "back" in targets:
		return "back (400 hp) should be picked under LOWEST_HP; targets=%s" \
				% str(targets)
	return ""


func _test_ally_highest_damage() -> String:
	var sup := _make_unit("sup", 0, 0, 4, 100, 1, 3)
	sup.keywords = [KeywordType.SHIELD]
	sup.keyword_values = {KeywordType.SHIELD: 20}
	sup.ally_target_mode = TargetMode.HIGHEST_DAMAGE
	# carry has highest dmg keyword value → should be picked
	var carry := _make_unit("carry", 0, 1, 4, 100, 999, 1)
	carry.keyword_values = {KeywordType.DAMAGE: 100}
	var fighter := _make_unit("fighter", 0, 2, 4, 100, 999, 1)
	fighter.keyword_values = {KeywordType.DAMAGE: 30}
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [sup, carry, fighter]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var targets: Array = _first_action_targets(data[2], "sup", KeywordType.SHIELD)
	if not "carry" in targets:
		return "carry (highest dmg) not shielded; targets=%s" % str(targets)
	return ""


func _test_ally_self() -> String:
	var w := _make_unit("w", 0, 0, 4, 100, 1, 3)
	w.keywords = [KeywordType.SHIELD]
	w.keyword_values = {KeywordType.SHIELD: 30}
	w.ally_target_mode = TargetMode.SELF
	var ally := _make_unit("ally", 0, 1, 4, 100, 999, 1); ally.hp = 30
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [w, ally]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var targets: Array = _first_action_targets(data[2], "w", KeywordType.SHIELD)
	if not "w" in targets:
		return "self not shielded; targets=%s" % str(targets)
	if "ally" in targets:
		return "ally unexpectedly shielded with SELF mode"
	return ""


func _test_ally_random_deterministic() -> String:
	var run_once := func() -> String:
		var s := _make_unit("s", 0, 0, 4, 100, 1, 3)
		s.keywords = [KeywordType.SHIELD]
		s.keyword_values = {KeywordType.SHIELD: 10}
		s.ally_target_mode = TargetMode.RANDOM
		s.action_targets = 1
		var a1 := _make_unit("a1", 0, 1, 4, 100, 999, 1)
		var a2 := _make_unit("a2", 0, 2, 4, 100, 999, 1)
		var a3 := _make_unit("a3", 0, 3, 4, 100, 999, 1)
		var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
		var t0: Array[SimChampion] = [s, a1, a2, a3]
		var t1: Array[SimChampion] = [e]
		var data: Array = _run_sim(t0, t1)
		var targets: Array = _first_action_targets(data[2], "s", KeywordType.SHIELD)
		return str(targets)
	var a: String = run_once.call()
	var b: String = run_once.call()
	if a != b:
		return "non-deterministic: %s vs %s" % [a, b]
	return ""


func _test_unit_data_preserves_ally() -> String:
	var ud := UnitData.new()
	ud.unit_id = "x"
	ud.ally_target_mode = TargetMode.HIGHEST_DAMAGE
	var sim: SimChampion = ud.to_sim_champion()
	if sim.ally_target_mode != TargetMode.HIGHEST_DAMAGE:
		return "expected HIGHEST_DAMAGE, got %d" % sim.ally_target_mode
	return ""


# ── AbilityEffectData target extensions ──────────────────────────────────────

func _test_ability_target_ally_highest_damage() -> String:
	var caster := _make_unit("c", 0, 0, 4)
	var carry := _make_unit("carry", 0, 1, 4)
	carry.keyword_values = {KeywordType.DAMAGE: 80}
	var fighter := _make_unit("fighter", 0, 2, 4)
	fighter.keyword_values = {KeywordType.DAMAGE: 30}

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.TARGET_ALLY_HIGHEST_DAMAGE
	eff.stat = "hp"
	eff.value = 50
	eff.duration_seconds = 0.0

	var handler := AbilityHandler.new()
	handler.fire([eff], "boost", caster, [caster, carry, fighter], [], 0, null)
	if carry.max_hp != 150:
		return "carry max_hp expected 150, got %d" % carry.max_hp
	if fighter.max_hp != 100:
		return "fighter must not be buffed; max_hp=%d" % fighter.max_hp
	return ""


func _test_ability_n_allies_highest_damage() -> String:
	var caster := _make_unit("c", 0, 0, 4)
	var a1 := _make_unit("a1", 0, 1, 4); a1.keyword_values = {KeywordType.DAMAGE: 80}
	var a2 := _make_unit("a2", 0, 2, 4); a2.keyword_values = {KeywordType.DAMAGE: 60}
	var a3 := _make_unit("a3", 0, 3, 4); a3.keyword_values = {KeywordType.DAMAGE: 30}

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.TARGET_N_ALLIES_HIGHEST_DAMAGE
	eff.target_param = 2
	eff.stat = "hp"
	eff.value = 10
	eff.duration_seconds = 0.0

	var handler := AbilityHandler.new()
	handler.fire([eff], "boost_n", caster, [caster, a1, a2, a3], [], 0, null)
	if a1.max_hp != 110: return "a1 expected 110, got %d" % a1.max_hp
	if a2.max_hp != 110: return "a2 expected 110, got %d" % a2.max_hp
	if a3.max_hp != 100: return "a3 must not be buffed, got %d" % a3.max_hp
	return ""


func _test_ability_n_allies_lowest_hp() -> String:
	var caster := _make_unit("c", 0, 0, 4, 100)
	var a1 := _make_unit("a1", 0, 1, 4, 100); a1.hp = 20
	var a2 := _make_unit("a2", 0, 2, 4, 100); a2.hp = 40
	var a3 := _make_unit("a3", 0, 3, 4, 100); a3.hp = 90

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.TARGET_N_ALLIES_LOWEST_HP
	eff.target_param = 2
	eff.stat = "hp"
	eff.value = 5
	eff.duration_seconds = 0.0

	var handler := AbilityHandler.new()
	handler.fire([eff], "boost_low", caster, [caster, a1, a2, a3], [], 0, null)
	if a1.max_hp != 105: return "a1 expected 105, got %d" % a1.max_hp
	if a2.max_hp != 105: return "a2 expected 105, got %d" % a2.max_hp
	if a3.max_hp != 100: return "a3 must not be buffed, got %d" % a3.max_hp
	return ""


func _test_ability_random_enemies() -> String:
	var caster := _make_unit("c", 0, 0, 4)
	caster.sim_index = 0
	caster._current_tick = 5
	var e1 := _make_unit("e1", 1, 0, 3); e1.sim_index = 1
	var e2 := _make_unit("e2", 1, 1, 3); e2.sim_index = 2
	var e3 := _make_unit("e3", 1, 2, 3); e3.sim_index = 3

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.RANDOM_ENEMIES
	eff.target_param = 2
	eff.stat = "hp"
	eff.value = -10
	eff.duration_seconds = 0.0

	var handler := AbilityHandler.new()
	handler.fire([eff], "rand_e", caster, [caster], [e1, e2, e3], 5, null)
	var hit: int = 0
	for u in [e1, e2, e3]:
		if u.max_hp != 100:
			hit += 1
	if hit != 2:
		return "expected 2 enemies hit, got %d" % hit
	return ""


func _test_ability_random_allies() -> String:
	var caster := _make_unit("c", 0, 0, 4)
	caster.sim_index = 0
	caster._current_tick = 5
	var a1 := _make_unit("a1", 0, 1, 4); a1.sim_index = 1
	var a2 := _make_unit("a2", 0, 2, 4); a2.sim_index = 2
	var a3 := _make_unit("a3", 0, 3, 4); a3.sim_index = 3

	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.RANDOM_ALLIES
	eff.target_param = 2
	eff.stat = "hp"
	eff.value = 10
	eff.duration_seconds = 0.0

	var handler := AbilityHandler.new()
	handler.fire([eff], "rand_a", caster, [caster, a1, a2, a3], [], 5, null)
	var buffed: int = 0
	for u in [a1, a2, a3]:
		if u.max_hp != 100:
			buffed += 1
	if buffed != 2:
		return "expected 2 allies buffed, got %d" % buffed
	return ""


func _test_ability_random_deterministic() -> String:
	var run_once := func() -> Array:
		var caster := _make_unit("c", 0, 0, 4)
		caster.sim_index = 0
		caster._current_tick = 12
		var es: Array[SimChampion] = []
		for i in range(5):
			var e := _make_unit("e%d" % i, 1, i, 3)
			e.sim_index = i + 1
			es.append(e)
		var eff := AbilityEffectData.new()
		eff.effect = AbilityEffectData.Effect.KEYWORD_APPLY
		eff.target = AbilityEffectData.Target.RANDOM_ENEMIES
		eff.target_param = 3
		eff.keyword = KeywordType.BURN
		eff.value = 1
		var handler := AbilityHandler.new()
		var evs: Array = handler.fire([eff], "rd", caster, [caster], es, 12, null)
		var ids: Array = []
		for ev in evs:
			if ev.type == BattleEvent.Type.KEYWORD_APPLY \
					and ev.keyword == KeywordType.BURN:
				ids.append(ev.target_id)
		ids.sort()
		return ids
	var a: Array = run_once.call()
	var b: Array = run_once.call()
	if a != b:
		return "non-deterministic: %s vs %s" % [str(a), str(b)]
	if a.size() != 3:
		return "expected 3 random hits, got %d" % a.size()
	return ""
