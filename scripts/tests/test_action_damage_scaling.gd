# Run: godot --headless --script res://scripts/tests/test_action_damage_scaling.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")


func _init() -> void:
	print("\n=== M18 Action-Damage Caster-Scaling Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["empty stat → keyword_values[DAMAGE] used (baseline)", _test_baseline_no_scaling],
		["max_hp × 4% (Lifewall)",                              _test_max_hp_4pct],
		["max_hp × 8% (Vitalborn)",                             _test_max_hp_8pct],
		["scaled damage updates with max_hp growth",            _test_dynamic_max_hp],
		["scale 0 + flat → flat damage (no scaling addend)",    _test_scale_zero],
		["flat damage adds on top of scaled HP damage",         _test_flat_plus_scaled],
		["non-DAMAGE keywords unaffected",                      _test_non_damage_unaffected],
		["UnitData preserves scaling fields",                   _test_unit_data_preserves],
		["crit applies on top of scaled damage",                _test_crit_on_scaled],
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


func _first_dmg_event(events: Array, actor: String) -> BattleEvent:
	var first_tick: int = -1
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == actor:
			first_tick = ev.tick
			break
	for ev in events:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.actor_id == actor \
				and ev.keyword == KeywordType.DAMAGE:
			return ev
	return null


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_baseline_no_scaling() -> String:
	var p := _make_unit("p", 0, 0, 4, 100, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 17}
	# damage_from_caster_stat default = "" → use keyword value
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	if ev.damage != 17:
		return "expected 17 baseline, got %d" % ev.damage
	return ""


func _test_max_hp_4pct() -> String:
	var p := _make_unit("p", 0, 0, 4, 600, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 0}    # ignored when scaling
	p.damage_from_caster_stat = "max_hp"
	p.damage_scale_percent = 4
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 600 × 4% = 24
	if ev.damage != 24:
		return "expected 24 (600×4%), got %d" % ev.damage
	return ""


func _test_max_hp_8pct() -> String:
	var p := _make_unit("p", 0, 0, 4, 680, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 0}
	p.damage_from_caster_stat = "max_hp"
	p.damage_scale_percent = 8
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 680 × 8% = 54.4 → round to 54
	if ev.damage != 54:
		return "expected 54 (680×8%), got %d" % ev.damage
	return ""


func _test_dynamic_max_hp() -> String:
	# After max_hp grows mid-fight, the scaled action damage should grow too.
	# We verify by directly calling apply_keyword via SimChampion semantics.
	var p := _make_unit("p", 0, 0, 4, 500, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 0}
	p.damage_from_caster_stat = "max_hp"
	p.damage_scale_percent = 10
	var e := _make_unit("e", 1, 0, 3, 99999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var sim := BattleSimulation.new()
	sim.run(t0, t1)
	var hp_at_end: int = e.hp
	# Now bump p.max_hp and run a second fight
	p.max_hp = 1000
	p.hp = 1000
	var e2 := _make_unit("e2", 1, 0, 3, 99999, 999, 1)
	var sim2 := BattleSimulation.new()
	sim2.run(t0, [e2] as Array[SimChampion])
	var damage_dealt_first: int = 99999 - hp_at_end
	var damage_dealt_second: int = 99999 - e2.hp
	if damage_dealt_second <= damage_dealt_first:
		return "expected higher dmg with higher max_hp; first=%d second=%d" \
				% [damage_dealt_first, damage_dealt_second]
	return ""


func _test_scale_zero() -> String:
	var p := _make_unit("p", 0, 0, 4, 600, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	p.damage_from_caster_stat = "max_hp"
	p.damage_scale_percent = 0
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# Scale 0 → 0 skalierter Anteil; Flat = 100 bleibt erhalten (Buff-Wirkung).
	if ev.damage != 100:
		return "expected 100 (flat only, scale=0 adds nothing), got %d" % ev.damage
	return ""


func _test_flat_plus_scaled() -> String:
	# Flat-Damage-Buff (z. B. von Bladeward) muss auf eine HP-skalierte Unit
	# wirken: 600 × 5% = 30 (scale) + 35 (flat buff) = 65.
	var p := _make_unit("p", 0, 0, 4, 600, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 35}
	p.damage_from_caster_stat = "max_hp"
	p.damage_scale_percent = 5
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	if ev.damage != 65:
		return "expected 65 (30 scaled + 35 flat), got %d" % ev.damage
	return ""


func _test_non_damage_unaffected() -> String:
	# Unit with HEAL keyword and the new fields set — HEAL should ignore scaling.
	var h := _make_unit("h", 0, 0, 4, 100, 5, 3)
	h.keywords = [KeywordType.HEALING]
	h.keyword_values = {KeywordType.HEALING: 25}
	h.damage_from_caster_stat = "max_hp"   # only DAMAGE should care
	h.damage_scale_percent = 50
	var ally := _make_unit("ally", 0, 1, 4, 100, 999, 1); ally.hp = 30
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [h, ally]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	# Find the first HEAL event for h on its first action tick.
	var heal_v: int = -1
	var first_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "h":
			first_tick = ev.tick
			break
	for ev in data[2]:
		if ev.tick == first_tick \
				and ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.actor_id == "h" \
				and ev.keyword == KeywordType.HEALING:
			heal_v = -ev.damage   # damage is signed; heal is negative
			break
	if heal_v != 25:
		return "expected heal 25 (unscaled), got %d" % heal_v
	return ""


func _test_unit_data_preserves() -> String:
	var ud := UnitData.new()
	ud.unit_id = "x"
	ud.damage_from_caster_stat = "max_hp"
	ud.damage_scale_percent = 6
	var sim: SimChampion = ud.to_sim_champion()
	if sim.damage_from_caster_stat != "max_hp":
		return "stat not preserved: '%s'" % sim.damage_from_caster_stat
	if sim.damage_scale_percent != 6:
		return "scale not preserved: %d" % sim.damage_scale_percent
	return ""


func _test_crit_on_scaled() -> String:
	var p := _make_unit("p", 0, 0, 4, 500, 5, 3)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 0}
	p.damage_from_caster_stat = "max_hp"
	p.damage_scale_percent = 10  # base 50
	p.crit_chance = 100
	p.crit_damage_pct = 200
	var e := _make_unit("e", 1, 0, 3, 9999, 999, 1)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data: Array = _run_sim(t0, t1)
	var ev: BattleEvent = _first_dmg_event(data[2], "p")
	if ev == null: return "no DAMAGE event"
	# 50 × 2 = 100 on crit
	if ev.damage != 100:
		return "expected 100 (50×crit2x), got %d" % ev.damage
	if not ev.is_crit:
		return "is_crit not set"
	return ""
