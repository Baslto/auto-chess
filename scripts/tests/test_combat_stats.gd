extends SceneTree

const BattleEvent  := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const CombatStats  := preload("res://scripts/battle/combat_stats.gd")
const SimChampion  := preload("res://scripts/battle/sim_champion.gd")
const KeywordType  := preload("res://scripts/data/keyword_type.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_test_burn_source_bucket_recorded()
	_test_burn_two_sources_split_proportional()
	_test_burn_decay_keeps_proportions()
	_test_heal_reduces_buckets_proportional()
	_test_poison_two_sources_split()
	_test_set_keyword_stacks_zero_clears_buckets()
	_test_legacy_direct_stacks_emits_single_tick()
	_test_aggregate_basic_damage_per_keyword()
	_test_aggregate_dot_attribution()
	_test_aggregate_healing_split()
	_test_aggregate_kills()
	_test_aggregate_crits_and_abilities()
	_test_aggregate_storm_bucket()

	print("CombatStats: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _assert(test_name: String, condition: bool, msg: String = "") -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		print("FAIL [%s]%s" % [test_name, (" — " + msg) if msg != "" else ""])


func _make_champ(cid: String) -> SimChampion:
	var c := SimChampion.new()
	c.id = cid
	c.max_hp = 1000
	c.hp = 1000
	return c


# ── SimChampion source-attribution ───────────────────────────────────────────

func _test_burn_source_bucket_recorded() -> void:
	var src := _make_champ("p0")
	var tgt := _make_champ("e0")
	src.apply_keyword(KeywordType.BURN, 4, tgt)
	_assert("burn_total", tgt.kw_burn_stacks == 4, "total=%d" % tgt.kw_burn_stacks)
	_assert("burn_bucket_p0", tgt.kw_burn_sources.get("p0", 0) == 4,
		"p0=%d" % tgt.kw_burn_sources.get("p0", 0))


func _test_burn_two_sources_split_proportional() -> void:
	# p0 applies 6, p1 applies 4 → total 10 → tick damage = 10*2/2 = 10
	# Largest-remainder split: 6 and 4 (exact).
	var p0 := _make_champ("p0")
	var p1 := _make_champ("p1")
	var tgt := _make_champ("e0")
	tgt.shield = 0
	p0.apply_keyword(KeywordType.BURN, 6, tgt)
	p1.apply_keyword(KeywordType.BURN, 4, tgt)
	var results: Array = tgt.tick_keywords(30, [])
	_assert("burn_two_results_count", results.size() == 2,
		"expected 2, got %d" % results.size())
	var by_src: Dictionary = {}
	for r in results:
		by_src[r.get("source_id", "")] = r.get("damage", 0)
	_assert("burn_two_p0_dmg", by_src.get("p0", 0) == 6, "p0=%s" % str(by_src))
	_assert("burn_two_p1_dmg", by_src.get("p1", 0) == 4, "p1=%s" % str(by_src))
	_assert("burn_two_sum_eq_hp", tgt.hp == 1000 - 10, "hp=%d" % tgt.hp)


func _test_burn_decay_keeps_proportions() -> void:
	# p0:6, p1:4 → after decay total = floor(10*0.95) = 9
	# Largest-remainder split of 9 in ratio 6:4 → 6*9/10=5.4→5, 4*9/10=3.6→3.
	# Remainder 1 goes to largest fractional → p1 (.6 > .4). → 5 / 4.
	var p0 := _make_champ("p0")
	var p1 := _make_champ("p1")
	var tgt := _make_champ("e0")
	p0.apply_keyword(KeywordType.BURN, 6, tgt)
	p1.apply_keyword(KeywordType.BURN, 4, tgt)
	tgt.tick_keywords(30, [])
	_assert("burn_decay_total", tgt.kw_burn_stacks == 9,
		"total=%d" % tgt.kw_burn_stacks)
	var sum: int = 0
	for k in tgt.kw_burn_sources.keys():
		sum += int(tgt.kw_burn_sources[k])
	_assert("burn_decay_buckets_sum_match_total", sum == tgt.kw_burn_stacks,
		"sum=%d total=%d" % [sum, tgt.kw_burn_stacks])
	_assert("burn_decay_p0", int(tgt.kw_burn_sources.get("p0", 0)) == 5,
		"p0=%d" % int(tgt.kw_burn_sources.get("p0", 0)))
	_assert("burn_decay_p1", int(tgt.kw_burn_sources.get("p1", 0)) == 4,
		"p1=%d" % int(tgt.kw_burn_sources.get("p1", 0)))


func _test_heal_reduces_buckets_proportional() -> void:
	# p0:6, p1:4 → total 10. Heal 50 → 0.1*50 = 5 stacks removed → new total 5.
	# Split 5 in ratio 6:4 → 6*5/10=3, 4*5/10=2 → exact, no remainder.
	var p0 := _make_champ("p0")
	var p1 := _make_champ("p1")
	var healer := _make_champ("h0")
	var tgt := _make_champ("e0")
	p0.apply_keyword(KeywordType.BURN, 6, tgt)
	p1.apply_keyword(KeywordType.BURN, 4, tgt)
	healer.apply_keyword(KeywordType.HEALING, 50, tgt)
	_assert("heal_burn_total", tgt.kw_burn_stacks == 5,
		"total=%d" % tgt.kw_burn_stacks)
	_assert("heal_burn_p0", int(tgt.kw_burn_sources.get("p0", 0)) == 3,
		"p0=%d" % int(tgt.kw_burn_sources.get("p0", 0)))
	_assert("heal_burn_p1", int(tgt.kw_burn_sources.get("p1", 0)) == 2,
		"p1=%d" % int(tgt.kw_burn_sources.get("p1", 0)))


func _test_poison_two_sources_split() -> void:
	# p0:3, p1:5 → total 8, tick damage = 8 (stacks=damage). Split: 3, 5 exact.
	var p0 := _make_champ("p0")
	var p1 := _make_champ("p1")
	var tgt := _make_champ("e0")
	p0.apply_keyword(KeywordType.POISON, 3, tgt)
	p1.apply_keyword(KeywordType.POISON, 5, tgt)
	var results: Array = tgt.tick_keywords(30, [])
	_assert("poison_two_results_count", results.size() == 2,
		"expected 2, got %d" % results.size())
	var by_src: Dictionary = {}
	for r in results:
		by_src[r.get("source_id", "")] = r.get("damage", 0)
	_assert("poison_two_p0_dmg", by_src.get("p0", 0) == 3, str(by_src))
	_assert("poison_two_p1_dmg", by_src.get("p1", 0) == 5, str(by_src))
	_assert("poison_two_hp", tgt.hp == 1000 - 8, "hp=%d" % tgt.hp)


func _test_set_keyword_stacks_zero_clears_buckets() -> void:
	var p0 := _make_champ("p0")
	var tgt := _make_champ("e0")
	p0.apply_keyword(KeywordType.BURN, 5, tgt)
	tgt.set_keyword_stacks(KeywordType.BURN, 0)
	_assert("set_zero_total", tgt.kw_burn_stacks == 0)
	_assert("set_zero_buckets_empty", tgt.kw_burn_sources.is_empty())


func _test_legacy_direct_stacks_emits_single_tick() -> void:
	# Direct assignment (no source) must still produce a tick event with source_id="".
	var tgt := _make_champ("e0")
	tgt.kw_burn_stacks = 5
	var results: Array = tgt.tick_keywords(30, [])
	_assert("legacy_one_result", results.size() == 1)
	_assert("legacy_source_empty",
		String(results[0].get("source_id", "x")) == "",
		"got '%s'" % str(results[0].get("source_id", "x")))
	_assert("legacy_damage", int(results[0].get("damage", 0)) == 5)


# ── CombatStats.aggregate ────────────────────────────────────────────────────

func _ev(type: int, tick: int = 0) -> BattleEvent:
	var e := BattleEvent.new()
	e.type = type
	e.tick = tick
	return e


func _make_result(evs: Array) -> BattleResult:
	var r := BattleResult.new()
	for ev in evs:
		r.events.append(ev)
	r.winner_team = 0
	return r


func _test_aggregate_basic_damage_per_keyword() -> void:
	# p0 deals 30 DAMAGE to e0.
	var apply := _ev(BattleEvent.Type.KEYWORD_APPLY, 10)
	apply.actor_id = "p0"
	apply.target_id = "e0"
	apply.keyword = KeywordType.DAMAGE
	apply.damage = 30
	apply.hp_after = 70
	var teams := {"p0": 0, "e0": 1}
	var stats: Dictionary = CombatStats.aggregate(_make_result([apply]), teams)
	var p0: Dictionary = stats["per_unit"]["p0"]
	var e0: Dictionary = stats["per_unit"]["e0"]
	_assert("agg_dmg_dealt", int(p0["dmg_dealt_total"]) == 30,
		"got %d" % p0["dmg_dealt_total"])
	_assert("agg_dmg_dealt_kw",
		int(p0["dmg_dealt_by_kw"].get(KeywordType.DAMAGE, 0)) == 30)
	_assert("agg_dmg_taken", int(e0["dmg_taken_total"]) == 30)
	_assert("agg_dmg_taken_kw",
		int(e0["dmg_taken_by_kw"].get(KeywordType.DAMAGE, 0)) == 30)


func _test_aggregate_dot_attribution() -> void:
	# Two BURN sources tick on e0 with split damage 6 and 4.
	var t1 := _ev(BattleEvent.Type.KEYWORD_TICK, 30)
	t1.actor_id = "p0"; t1.target_id = "e0"
	t1.keyword = KeywordType.BURN
	t1.damage = 6
	var t2 := _ev(BattleEvent.Type.KEYWORD_TICK, 30)
	t2.actor_id = "p1"; t2.target_id = "e0"
	t2.keyword = KeywordType.BURN
	t2.damage = 4
	var teams := {"p0": 0, "p1": 0, "e0": 1}
	var stats: Dictionary = CombatStats.aggregate(_make_result([t1, t2]), teams)
	var p0: Dictionary = stats["per_unit"]["p0"]
	var p1: Dictionary = stats["per_unit"]["p1"]
	var e0: Dictionary = stats["per_unit"]["e0"]
	_assert("dot_attr_p0", int(p0["dmg_dealt_by_kw"].get(KeywordType.BURN, 0)) == 6)
	_assert("dot_attr_p1", int(p1["dmg_dealt_by_kw"].get(KeywordType.BURN, 0)) == 4)
	_assert("dot_attr_taken_burn",
		int(e0["dmg_taken_by_kw"].get(KeywordType.BURN, 0)) == 10)
	_assert("dot_attr_taken_total", int(e0["dmg_taken_total"]) == 10)


func _test_aggregate_healing_split() -> void:
	# Healer h0 heals warrior w0 for 20 (KEYWORD_APPLY HEAL has damage = -20).
	var heal := _ev(BattleEvent.Type.KEYWORD_APPLY, 10)
	heal.actor_id = "h0"; heal.target_id = "w0"
	heal.keyword = KeywordType.HEALING
	heal.damage = -20
	heal.hp_after = 80
	var teams := {"h0": 0, "w0": 0}
	var stats: Dictionary = CombatStats.aggregate(_make_result([heal]), teams)
	_assert("heal_done",
		int(stats["per_unit"]["h0"]["healing_done"]) == 20)
	_assert("heal_received",
		int(stats["per_unit"]["w0"]["healing_received"]) == 20)
	_assert("heal_not_in_dmg_dealt",
		int(stats["per_unit"]["h0"]["dmg_dealt_total"]) == 0)


func _test_aggregate_kills() -> void:
	# Killing blow: p0 deals damage, then e0 dies → p0 gets the kill.
	# Another damager (p1) hit earlier but was not the last.
	var dmg1 := _ev(BattleEvent.Type.KEYWORD_APPLY, 5)
	dmg1.actor_id = "p1"; dmg1.target_id = "e0"
	dmg1.keyword = KeywordType.DAMAGE; dmg1.damage = 10
	var dmg2 := _ev(BattleEvent.Type.KEYWORD_APPLY, 8)
	dmg2.actor_id = "p0"; dmg2.target_id = "e0"
	dmg2.keyword = KeywordType.DAMAGE; dmg2.damage = 90
	var death := _ev(BattleEvent.Type.DEATH, 8)
	death.actor_id = "e0"
	var teams := {"p0": 0, "p1": 0, "e0": 1}
	var stats: Dictionary = CombatStats.aggregate(_make_result([dmg1, dmg2, death]), teams)
	_assert("kill_p0", int(stats["per_unit"]["p0"]["kills"]) == 1)
	_assert("kill_p1_none", int(stats["per_unit"]["p1"]["kills"]) == 0)
	_assert("kill_e0_dead", not bool(stats["per_unit"]["e0"]["is_alive_at_end"]))


func _test_aggregate_crits_and_abilities() -> void:
	var crit := _ev(BattleEvent.Type.KEYWORD_APPLY, 5)
	crit.actor_id = "p0"; crit.target_id = "e0"
	crit.keyword = KeywordType.DAMAGE; crit.damage = 60; crit.is_crit = true
	var nocrit := _ev(BattleEvent.Type.KEYWORD_APPLY, 6)
	nocrit.actor_id = "p0"; nocrit.target_id = "e0"
	nocrit.keyword = KeywordType.DAMAGE; nocrit.damage = 20; nocrit.is_crit = false
	var ability := _ev(BattleEvent.Type.ABILITY, 7)
	ability.actor_id = "p0"; ability.ability_id = "fireball"
	var teams := {"p0": 0, "e0": 1}
	var stats: Dictionary = CombatStats.aggregate(_make_result([crit, nocrit, ability]), teams)
	_assert("crits_one", int(stats["per_unit"]["p0"]["crits"]) == 1)
	_assert("abil_one", int(stats["per_unit"]["p0"]["abilities_used"]) == 1)


func _test_aggregate_storm_bucket() -> void:
	# STORM_TICK damage goes into target's storm bucket only (no attacker).
	var storm := _ev(BattleEvent.Type.STORM_TICK, 700)
	storm.target_id = "p0"; storm.damage = 2; storm.hp_after = 98
	var teams := {"p0": 0}
	var stats: Dictionary = CombatStats.aggregate(_make_result([storm]), teams)
	var p0: Dictionary = stats["per_unit"]["p0"]
	_assert("storm_taken_total", int(p0["dmg_taken_total"]) == 2)
	_assert("storm_bucket",
		int(p0["dmg_taken_by_kw"].get("storm", 0)) == 2,
		"buckets=%s" % str(p0["dmg_taken_by_kw"]))
