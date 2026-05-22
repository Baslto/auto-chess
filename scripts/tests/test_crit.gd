# Run: godot --headless --script res://scripts/tests/test_crit.gd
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
	print("\n=== M14 Crit-System Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["chance 0 → never crits",                          _test_chance_zero_never_crit],
		["chance 100 → always crits",                       _test_chance_full_always_crit],
		["crit damage default 200% (×2)",                   _test_crit_damage_default_200],
		["crit damage custom 300% (×3)",                    _test_crit_damage_custom_300],
		["guaranteed charge crits at 0% chance",            _test_guaranteed_overrides_chance],
		["guaranteed charge consumed",                      _test_guaranteed_decrements],
		["guaranteed depleted → fallback to chance",        _test_guaranteed_depleted_fallback],
		["crit only on DAMAGE keyword",                     _test_crit_only_on_damage],
		["result dict carries is_crit flag",                _test_result_is_crit_flag],
		["deterministic: same seed → same crit sequence",   _test_deterministic_same_seed],
		["roll counter increments per damage roll only",    _test_roll_counter_increments],
		["sim resets roll counter per tick",                _test_sim_resets_roll_counter_per_tick],
		["ON_CRIT passive fires on crit actor",             _test_sim_on_crit_fires],
		["ON_ALLY_CRIT passive fires on allies",            _test_sim_on_ally_crit_fires],
		["no ON_CRIT when not crit",                        _test_sim_no_crit_no_trigger],
		["UnitData.to_sim_champion preserves crit stats",   _test_unit_data_preserves_crit],
		["STAT_BONUS stat=crit_chance modifies value",      _test_stat_bonus_crit_chance],
		["KEYWORD_APPLY event carries is_crit",             _test_event_carries_is_crit],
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
		hp: int = 100, cd: int = 1, range_: int = 1) -> SimChampion:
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


# ── Apply: chance edge cases ─────────────────────────────────────────────────

func _test_chance_zero_never_crit() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	for i in range(50):
		src._current_tick = i + 1
		src._crit_roll_counter = 0
		var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 5, t)
		if r.get("is_crit", false):
			return "crit fired at chance 0 (iter %d)" % i
	return ""


func _test_chance_full_always_crit() -> String:
	var src := SimChampion.new()
	src.crit_chance = 100
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	for i in range(20):
		src._current_tick = i + 1
		src._crit_roll_counter = 0
		var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 5, t)
		if not r.get("is_crit", false):
			return "no crit at chance 100 (iter %d)" % i
	return ""


func _test_crit_damage_default_200() -> String:
	var src := SimChampion.new()
	src.crit_chance = 100
	# crit_damage_pct must default to 200
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src._current_tick = 1
	src.apply_keyword(KeywordType.DAMAGE, 50, t)
	if t.hp != 900:
		return "expected hp 900 (50×2=100 dmg), got %d" % t.hp
	return ""


func _test_crit_damage_custom_300() -> String:
	var src := SimChampion.new()
	src.crit_chance = 100
	src.crit_damage_pct = 300
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src._current_tick = 1
	src.apply_keyword(KeywordType.DAMAGE, 50, t)
	if t.hp != 850:
		return "expected hp 850 (50×3=150 dmg), got %d" % t.hp
	return ""


func _test_guaranteed_overrides_chance() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_guaranteed_charges = 1
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src._current_tick = 1
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 50, t)
	if not r.get("is_crit", false):
		return "guaranteed charge did not crit"
	return ""


func _test_guaranteed_decrements() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_guaranteed_charges = 2
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src._current_tick = 1
	src.apply_keyword(KeywordType.DAMAGE, 5, t)
	if src.crit_guaranteed_charges != 1:
		return "expected 1 charge left, got %d" % src.crit_guaranteed_charges
	src.apply_keyword(KeywordType.DAMAGE, 5, t)
	if src.crit_guaranteed_charges != 0:
		return "expected 0 charges left, got %d" % src.crit_guaranteed_charges
	return ""


func _test_guaranteed_depleted_fallback() -> String:
	var src := SimChampion.new()
	src.crit_chance = 0
	src.crit_guaranteed_charges = 1
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src._current_tick = 1
	var r1: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 5, t)
	if not r1.get("is_crit", false):
		return "first call should crit (guaranteed)"
	var r2: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 5, t)
	if r2.get("is_crit", false):
		return "second should not crit (no chance, no charges)"
	return ""


func _test_crit_only_on_damage() -> String:
	var src := SimChampion.new()
	src.crit_chance = 100
	src.crit_guaranteed_charges = 99  # to make sure even without rng it would crit if logic wrong
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	var rb: Dictionary = src.apply_keyword(KeywordType.BURN, 5, t)
	if rb.get("is_crit", false):
		return "BURN must not crit"
	var rp: Dictionary = src.apply_keyword(KeywordType.POISON, 5, t)
	if rp.get("is_crit", false):
		return "POISON must not crit"
	var rh: Dictionary = src.apply_keyword(KeywordType.HEALING, 5, t)
	if rh.get("is_crit", false):
		return "HEALING must not crit"
	# Charges must remain untouched by non-DAMAGE keywords
	if src.crit_guaranteed_charges != 99:
		return "non-DAMAGE keyword consumed crit charge"
	return ""


func _test_result_is_crit_flag() -> String:
	var src := SimChampion.new()
	src.crit_chance = 100
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 1000; t.hp = 1000
	src._current_tick = 1
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if not r.has("is_crit"):
		return "result missing is_crit key"
	if r["is_crit"] != true:
		return "expected is_crit true"

	src.crit_chance = 0
	src._current_tick = 5
	src._crit_roll_counter = 0
	var r2: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if r2.get("is_crit", true):
		return "expected is_crit false at chance 0"
	return ""


func _test_deterministic_same_seed() -> String:
	var seq1: Array = _crit_sequence(7, 100, 50, 30)
	var seq2: Array = _crit_sequence(7, 100, 50, 30)
	if seq1 != seq2:
		return "non-deterministic same seed: %s vs %s" % [str(seq1), str(seq2)]
	# Different sim_index should diverge at some point
	var seq3: Array = _crit_sequence(8, 100, 50, 30)
	if seq1 == seq3:
		return "different sim_index produced identical sequence (seed leak?)"
	return ""


func _crit_sequence(sim_index: int, tick: int, chance: int, n: int) -> Array:
	var s := SimChampion.new()
	s.crit_chance = chance
	s.sim_index = sim_index
	s._current_tick = tick
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 99999; t.hp = 99999
	var out: Array = []
	for i in range(n):
		s._crit_roll_counter = i
		var r: Dictionary = s.apply_keyword(KeywordType.DAMAGE, 1, t)
		out.append(r.get("is_crit", false))
	return out


func _test_roll_counter_increments() -> String:
	var src := SimChampion.new()
	src.crit_chance = 50
	src._current_tick = 5
	src._crit_roll_counter = 0
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 9999; t.hp = 9999
	src.apply_keyword(KeywordType.DAMAGE, 5, t)
	if src._crit_roll_counter != 1:
		return "expected 1 after 1 DAMAGE roll, got %d" % src._crit_roll_counter
	src.apply_keyword(KeywordType.DAMAGE, 5, t)
	if src._crit_roll_counter != 2:
		return "expected 2, got %d" % src._crit_roll_counter
	# Non-DAMAGE should not increment
	src.apply_keyword(KeywordType.BURN, 3, t)
	if src._crit_roll_counter != 2:
		return "BURN incremented counter, got %d" % src._crit_roll_counter
	return ""


func _test_sim_resets_roll_counter_per_tick() -> String:
	# After running sim, attacker._crit_roll_counter should be small (reset each tick)
	# even after many actions across many ticks. We assert it never grows beyond
	# a sane per-tick bound (1 DAMAGE roll per action).
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 5}
	p.crit_chance = 50
	var e := _make_unit("e", 1, 3, 3, 99999, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	_run_sim(t0, t1)
	# After last tick, counter should reflect at most a handful of rolls in that tick.
	# A single-target DAMAGE attacker rolls at most 1 crit per action (= per cd cycle).
	if p._crit_roll_counter > 5:
		return "roll counter grew unbounded: %d" % p._crit_roll_counter
	return ""


# ── Sim-level passives ───────────────────────────────────────────────────────

func _test_sim_on_crit_fires() -> String:
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.unit_id = "atk"
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 10}
	atk.crit_chance = 100
	atk.passive_trigger = AbilityTrigger.ON_CRIT
	atk.passive_effects = [_stat_bonus_self("damage", 5)]
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 999)
	var t0: Array[SimChampion] = [atk]
	var t1: Array[SimChampion] = [def]
	var data: Array = _run_sim(t0, t1)
	# After at least one action the +5 damage stat_bonus must have been applied.
	var damage_now: int = atk.keyword_values.get(KeywordType.DAMAGE, 0)
	if damage_now <= 10:
		return "ON_CRIT did not boost damage; got %d" % damage_now
	# Verify a STAT_BONUS event with target_id atk fired
	var found: bool = false
	for ev in data[2]:
		if ev.type == BattleEvent.Type.STAT_BONUS \
				and ev.target_id == "atk" \
				and ev.stat == "damage":
			found = true
			break
	if not found:
		return "no STAT_BONUS event recorded for ON_CRIT"
	return ""


func _test_sim_on_ally_crit_fires() -> String:
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.unit_id = "atk"
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 10}
	atk.crit_chance = 100

	var ally := _make_unit("ally", 0, 4, 4, 100, 999, 999)
	ally.unit_id = "ally"
	ally.passive_trigger = AbilityTrigger.ON_ALLY_CRIT
	ally.passive_effects = [_stat_bonus_self("hp", 7)]

	var def := _make_unit("def", 1, 3, 3, 9999, 999, 999)
	var t0: Array[SimChampion] = [atk, ally]
	var t1: Array[SimChampion] = [def]
	_run_sim(t0, t1)

	if ally.max_hp <= 100:
		return "ON_ALLY_CRIT did not boost ally hp; max_hp=%d" % ally.max_hp
	return ""


func _test_sim_no_crit_no_trigger() -> String:
	var atk := _make_unit("atk", 0, 3, 4, 100, 5, 1)
	atk.unit_id = "atk"
	atk.keywords = [KeywordType.DAMAGE]
	atk.keyword_values = {KeywordType.DAMAGE: 10}
	atk.crit_chance = 0  # never crit
	atk.passive_trigger = AbilityTrigger.ON_CRIT
	atk.passive_effects = [_stat_bonus_self("damage", 5)]
	var def := _make_unit("def", 1, 3, 3, 9999, 999, 999)
	var t0: Array[SimChampion] = [atk]
	var t1: Array[SimChampion] = [def]
	_run_sim(t0, t1)
	if atk.keyword_values.get(KeywordType.DAMAGE, 0) != 10:
		return "ON_CRIT fired despite chance 0; damage=%d" % atk.keyword_values[KeywordType.DAMAGE]
	return ""


# ── Data-layer integration ───────────────────────────────────────────────────

func _test_unit_data_preserves_crit() -> String:
	var ud := UnitData.new()
	ud.unit_id = "x"
	ud.crit_chance = 25
	ud.crit_damage_pct = 250
	var sim: SimChampion = ud.to_sim_champion()
	if sim.crit_chance != 25:
		return "expected 25, got %d" % sim.crit_chance
	if sim.crit_damage_pct != 250:
		return "expected 250, got %d" % sim.crit_damage_pct
	return ""


func _test_stat_bonus_crit_chance() -> String:
	var c := SimChampion.new()
	c.crit_chance = 5
	var handler := AbilityHandler.new()
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.STAT_BONUS
	eff.target = AbilityEffectData.Target.SELF
	eff.stat = "crit_chance"
	eff.value = 10
	eff.duration_seconds = 0.0
	handler.fire([eff], "boost_crit", c, [c], [], 0, null)
	if c.crit_chance != 15:
		return "expected crit_chance 15, got %d" % c.crit_chance
	return ""


func _test_event_carries_is_crit() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	p.crit_chance = 100
	var e := _make_unit("e", 1, 3, 3, 9999, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE \
				and ev.actor_id == "p":
			if not ev.is_crit:
				return "DAMAGE event missing is_crit=true"
			return ""
	return "no DAMAGE KEYWORD_APPLY event"


# ── Internal helpers ─────────────────────────────────────────────────────────

func _stat_bonus_self(stat: String, value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.STAT_BONUS
	e.target = AbilityEffectData.Target.SELF
	e.stat = stat
	e.value = value
	e.duration_seconds = 0.0
	return e
