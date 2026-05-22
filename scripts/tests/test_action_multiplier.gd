# Run: godot --headless --script res://scripts/tests/test_action_multiplier.gd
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
	print("\n=== M24 Action-Multiplier Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["NEXT_N_ACTIONS sets mult + remaining",          _test_next_n_sets_state],
		["mult applies to action DAMAGE",                 _test_next_n_applies_dmg],
		["mult expires after N actions",                  _test_next_n_expires],
		["mult applies per-target in multi-target action",_test_next_n_multi_target],
		["mult × ACTION_DAMAGE_MULT × crit compound",     _test_next_n_compound],
		["kill_multiplier_pct scales kill_damage_total",  _test_kill_multiplier],
		["default kill_multiplier_pct = 100",             _test_kill_multiplier_default],
		["UnitData preserves kill_multiplier_pct",        _test_unit_data_kill_mult],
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


func _dmg_events(events: Array, actor: String) -> Array:
	var out: Array = []
	for ev in events:
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.actor_id == actor \
				and ev.keyword == KeywordType.DAMAGE:
			out.append(ev)
	return out


# ── NEXT_N_ACTIONS_DAMAGE_MULT ───────────────────────────────────────────────

func _test_next_n_sets_state() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.NEXT_N_ACTIONS_DAMAGE_MULT
	eff.target = AbilityEffectData.Target.SELF
	eff.value = 100         # +100% = ×2
	eff.target_param = 4    # N actions
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [], 0, null)
	if caster.next_actions_remaining != 4:
		return "expected remaining 4, got %d" % caster.next_actions_remaining
	if caster.next_actions_damage_mult != 200:
		return "expected mult 200 (=×2.0), got %d" % caster.next_actions_damage_mult
	return ""


func _test_next_n_applies_dmg() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	p.next_actions_damage_mult = 200   # ×2
	p.next_actions_remaining = 1
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var dmg_evs: Array = _dmg_events(data[2], "p")
	if dmg_evs.is_empty(): return "no DAMAGE event"
	# First action should be doubled to 40
	if dmg_evs[0].damage != 40:
		return "first action expected 40 (×2), got %d" % dmg_evs[0].damage
	return ""


func _test_next_n_expires() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	p.next_actions_damage_mult = 200
	p.next_actions_remaining = 2
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var dmg_evs: Array = _dmg_events(data[2], "p")
	if dmg_evs.size() < 3:
		return "expected >= 3 dmg events, got %d" % dmg_evs.size()
	if dmg_evs[0].damage != 40: return "1st: 40 expected, got %d" % dmg_evs[0].damage
	if dmg_evs[1].damage != 40: return "2nd: 40 expected, got %d" % dmg_evs[1].damage
	if dmg_evs[2].damage != 20:
		return "3rd: 20 expected (mult expired), got %d" % dmg_evs[2].damage
	return ""


func _test_next_n_multi_target() -> String:
	# action_targets=2, mult ×2, both targets in range. Both should get doubled damage.
	var p := _make_unit("p", 0, 0, 4, 100, 999, 3)  # cd=999 → only first action fires
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 20}
	p.action_targets = 2
	p.next_actions_damage_mult = 200
	p.next_actions_remaining = 1
	# Override cd=1 for first action then back to 999
	p.action_cooldown_ticks = 1
	var e1 := _make_unit("e1", 1, 0, 3, 9999, 999, 1)
	var e2 := _make_unit("e2", 1, 1, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e1, e2]
	var data: Array = _run_sim(t0, t1)
	# Find ACTION tick for p (first one)
	var first_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			first_tick = ev.tick
			break
	var hits_doubled: int = 0
	for ev in data[2]:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.actor_id == "p" \
				and ev.keyword == KeywordType.DAMAGE \
				and ev.damage == 40:
			hits_doubled += 1
	if hits_doubled != 2:
		return "expected 2 doubled hits same tick, got %d" % hits_doubled
	return ""


func _test_next_n_compound() -> String:
	# next_actions ×2, ACTION_DAMAGE_MULT +50% (active), crit ×2.
	# Expected: 100 × 1.5 (admm) × 2 (next_n) × 2 (crit) = 600
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.hp = 30   # below 50%
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	p.crit_chance = 100
	p.crit_damage_pct = 200
	p.next_actions_damage_mult = 200
	p.next_actions_remaining = 1
	var admm := AbilityEffectData.new()
	admm.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	admm.value = 50
	admm.condition_self_hp_pct_below = 50
	p.action_damage_mods = [admm]
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var data: Array = _run_sim([p] as Array[SimChampion], [e] as Array[SimChampion])
	var dmg_evs: Array = _dmg_events(data[2], "p")
	if dmg_evs.is_empty(): return "no DAMAGE event"
	if dmg_evs[0].damage != 600:
		return "expected 600 (100×1.5×2×2), got %d" % dmg_evs[0].damage
	return ""


# ── kill_multiplier_pct ──────────────────────────────────────────────────────

func _test_kill_multiplier() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 200}
	p.kill_multiplier_pct = 150   # ×1.5
	var e := _make_unit("e", 1, 0, 3, 50, 999, 1)
	e.keyword_values = {KeywordType.DAMAGE: 40}
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	_run_sim(t0, t1)
	# 40 (e.damage) × 1.5 = 60
	if p.kill_damage_total != 60:
		return "expected 60 (40×1.5), got %d" % p.kill_damage_total
	return ""


func _test_kill_multiplier_default() -> String:
	var c := SimChampion.new()
	if c.kill_multiplier_pct != 100:
		return "default expected 100 (=×1.0), got %d" % c.kill_multiplier_pct
	return ""


func _test_unit_data_kill_mult() -> String:
	var ud := UnitData.new()
	ud.unit_id = "x"
	ud.kill_multiplier_pct = 200
	var sim: SimChampion = ud.to_sim_champion()
	if sim.kill_multiplier_pct != 200:
		return "expected 200, got %d" % sim.kill_multiplier_pct
	return ""
