# Run: godot --headless --script res://scripts/tests/test_keywords.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")

func _init() -> void:
	print("\n=== M2 Keyword Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Apply (offensive)
		["DAMAGE: hp decreases",                            _test_damage_hp],
		["DAMAGE: shield absorbs first",                    _test_damage_shield],
		["DAMAGE: target gains +5 mana",                    _test_damage_target_mana],
		["BURN: stacks accumulate additively",              _test_burn_stacks_additive],
		["POISON: stacks accumulate additively",            _test_poison_stacks_additive],
		["STUN: higher value overrides, lower ignored",     _test_stun_override],
		["SLOW: cd increases by value",                     _test_slow_cd_increase],
		["SLOW: lower value ignored, higher adds delta",    _test_slow_higher_overrides],
		# Apply (supportive)
		["HEALING: hp increases up to max",                 _test_heal_hp_caps],
		["HEALING: reduces burn stacks by 10% of value",    _test_heal_reduces_burn],
		["HEALING: reduces poison stacks by 10% of value",  _test_heal_reduces_poison],
		["HASTE: cd reduces by value, min 0",               _test_haste_cd_reduce],
		["SHIELD: stacks additively",                       _test_shield_additive],
		# Burn tick
		["BURN tick: no shield → stacks dmg to hp",         _test_burn_tick_no_shield],
		["BURN tick: shielded → 2x shield dmg, half hp",    _test_burn_tick_shield_partial],
		["BURN tick: shield ≥ stacks*2 → no hp dmg",        _test_burn_tick_shield_full],
		["BURN tick: stacks decay by 5%",                   _test_burn_decay],
		["BURN tick: stack 1 decays to 0",                  _test_burn_decay_zero],
		["BURN tick: only at multiples of 30",              _test_burn_tick_interval],
		# Poison tick
		["POISON tick: damage = stacks, ignores shield",    _test_poison_tick_ignores_shield],
		["POISON tick: stacks DO NOT decay",                _test_poison_no_decay],
		["POISON tick: only at multiples of 30",            _test_poison_tick_interval],
		# Mana from DoT
		["BURN tick: target gains +5 mana",                 _test_burn_tick_mana],
		["POISON tick: target gains +5 mana",               _test_poison_tick_mana],
		# Stun + cooldown freeze
		["STUN freezes cooldown countdown in sim",          _test_stun_freezes_cooldown],
		# Integration
		["DAMAGE keyword in sim kills enemy",               _test_sim_damage_kills],
		["DAMAGE emits KEYWORD_APPLY event with damage",    _test_sim_damage_event],
		["BURN keyword in sim DoT-kills enemy",             _test_sim_burn_kills],
		["BURN tick emits KEYWORD_TICK event",              _test_sim_burn_tick_event],
		["HEALING heals lowest-hp ally in sim",             _test_sim_healing_heals],
		["HEALING ACTION sets target_ally_id",              _test_sim_healing_target_ally],
		["SHIELD adds to ally in sim",                      _test_sim_shield_adds],
		["ACTION event emitted BEFORE KEYWORD_APPLY",       _test_sim_action_before_apply],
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
			print("  ✗ " + name + "\n      → " + err)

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


# ── Apply: offensive ─────────────────────────────────────────────────────────

func _test_damage_hp() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 100
	src.apply_keyword(KeywordType.DAMAGE, 30, t)
	if t.hp != 70: return "expected 70, got %d" % t.hp
	return ""

func _test_damage_shield() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 100; t.shield = 20
	src.apply_keyword(KeywordType.DAMAGE, 30, t)
	if t.shield != 0: return "expected shield 0, got %d" % t.shield
	if t.hp != 90: return "expected hp 90, got %d" % t.hp
	return ""

func _test_damage_target_mana() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 100; t.mana_cost = 50
	src.apply_keyword(KeywordType.DAMAGE, 10, t)
	if t.mana_current != 5:
		return "expected target mana 5, got %d" % t.mana_current
	return ""

func _test_burn_stacks_additive() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"
	src.apply_keyword(KeywordType.BURN, 3, t)
	if t.kw_burn_stacks != 3: return "expected 3, got %d" % t.kw_burn_stacks
	src.apply_keyword(KeywordType.BURN, 4, t)
	if t.kw_burn_stacks != 7: return "expected 7 (additive), got %d" % t.kw_burn_stacks
	return ""

func _test_poison_stacks_additive() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"
	src.apply_keyword(KeywordType.POISON, 2, t)
	src.apply_keyword(KeywordType.POISON, 3, t)
	if t.kw_poison_stacks != 5: return "expected 5, got %d" % t.kw_poison_stacks
	return ""

func _test_stun_override() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"
	src.apply_keyword(KeywordType.STUN, 5, t)
	if t.stun_remaining != 5: return "expected 5"
	src.apply_keyword(KeywordType.STUN, 3, t)
	if t.stun_remaining != 5: return "lower stun must not override"
	src.apply_keyword(KeywordType.STUN, 8, t)
	if t.stun_remaining != 8: return "higher stun must override, got %d" % t.stun_remaining
	return ""

func _test_slow_cd_increase() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.current_cooldown = 10
	src.apply_keyword(KeywordType.SLOW, 5, t)
	if t.current_cooldown != 15:
		return "expected cd 15, got %d" % t.current_cooldown
	if t.slow_active_value != 5:
		return "expected slow_active 5"
	return ""

func _test_slow_higher_overrides() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.current_cooldown = 10
	src.apply_keyword(KeywordType.SLOW, 5, t)  # cd → 15, active = 5
	src.apply_keyword(KeywordType.SLOW, 3, t)  # lower, no change
	if t.current_cooldown != 15:
		return "lower slow must not stack: cd=%d" % t.current_cooldown
	src.apply_keyword(KeywordType.SLOW, 8, t)  # higher, +3
	if t.current_cooldown != 18:
		return "expected cd 18 (15+3), got %d" % t.current_cooldown
	if t.slow_active_value != 8: return "expected slow_active 8"
	return ""


# ── Apply: supportive ────────────────────────────────────────────────────────

func _test_heal_hp_caps() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 50
	src.apply_keyword(KeywordType.HEALING, 30, t)
	if t.hp != 80: return "expected 80, got %d" % t.hp
	src.apply_keyword(KeywordType.HEALING, 999, t)
	if t.hp != 100: return "expected 100 (capped), got %d" % t.hp
	return ""

func _test_heal_reduces_burn() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 100
	t.kw_burn_stacks = 10
	src.apply_keyword(KeywordType.HEALING, 50, t)  # 0.1 * 50 = 5 stacks removed
	if t.kw_burn_stacks != 5:
		return "expected burn 5, got %d" % t.kw_burn_stacks
	src.apply_keyword(KeywordType.HEALING, 100, t)  # remove 10 → cap at 0
	if t.kw_burn_stacks != 0:
		return "expected burn 0, got %d" % t.kw_burn_stacks
	return ""

func _test_heal_reduces_poison() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.max_hp = 100; t.hp = 100
	t.kw_poison_stacks = 8
	src.apply_keyword(KeywordType.HEALING, 30, t)  # 3 stacks removed
	if t.kw_poison_stacks != 5:
		return "expected poison 5, got %d" % t.kw_poison_stacks
	return ""

func _test_haste_cd_reduce() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.current_cooldown = 10
	src.apply_keyword(KeywordType.HASTE, 4, t)
	if t.current_cooldown != 6: return "expected cd 6, got %d" % t.current_cooldown
	src.apply_keyword(KeywordType.HASTE, 99, t)
	if t.current_cooldown != 0: return "expected cd 0 (clamped), got %d" % t.current_cooldown
	return ""

func _test_shield_additive() -> String:
	var src := SimChampion.new()
	var t := SimChampion.new()
	t.id = "t"; t.shield = 0
	src.apply_keyword(KeywordType.SHIELD, 30, t)
	if t.shield != 30: return "expected 30, got %d" % t.shield
	src.apply_keyword(KeywordType.SHIELD, 20, t)
	if t.shield != 50: return "expected 50, got %d" % t.shield
	return ""


# ── Burn tick ────────────────────────────────────────────────────────────────

func _test_burn_tick_no_shield() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.shield = 0
	c.kw_burn_stacks = 5
	var results := c.tick_keywords(30, [])
	if results.size() != 1: return "expected 1 result"
	var r: Dictionary = results[0]
	if r["damage"] != 5: return "expected hp damage 5, got %d" % r["damage"]
	if c.hp != 95: return "hp expected 95, got %d" % c.hp
	# decay: 5*0.95 = 4.75 → 4
	if c.kw_burn_stacks != 4: return "stacks expected 4, got %d" % c.kw_burn_stacks
	return ""

func _test_burn_tick_shield_partial() -> String:
	# 5 stacks, shield 6 → burn_power 10, shield absorbs 6, excess 4, hp_dmg 2
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.shield = 6
	c.kw_burn_stacks = 5
	c.tick_keywords(30, [])
	if c.shield != 0: return "shield expected 0, got %d" % c.shield
	if c.hp != 98: return "hp expected 98, got %d" % c.hp
	return ""

func _test_burn_tick_shield_full() -> String:
	# 5 stacks, shield 12 → burn_power 10, absorbs 10, shield→2, no hp dmg
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.shield = 12
	c.kw_burn_stacks = 5
	c.tick_keywords(30, [])
	if c.shield != 2: return "shield expected 2, got %d" % c.shield
	if c.hp != 100: return "hp expected 100 (no damage), got %d" % c.hp
	return ""

func _test_burn_decay() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 1000; c.hp = 1000
	c.kw_burn_stacks = 20
	c.tick_keywords(30, [])
	# 20 * 0.95 = 19 → 19
	if c.kw_burn_stacks != 19: return "expected 19, got %d" % c.kw_burn_stacks
	return ""

func _test_burn_decay_zero() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.kw_burn_stacks = 1
	c.tick_keywords(30, [])
	# 1 * 0.95 = 0.95 → floor 0
	if c.kw_burn_stacks != 0: return "expected 0, got %d" % c.kw_burn_stacks
	return ""

func _test_burn_tick_interval() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.kw_burn_stacks = 5
	c.tick_keywords(10, [])
	c.tick_keywords(29, [])
	c.tick_keywords(31, [])
	if c.hp != 100: return "burn must not tick at non-multiples of 30, hp=%d" % c.hp
	if c.kw_burn_stacks != 5: return "stacks must not change at non-tick"
	return ""


# ── Poison tick ──────────────────────────────────────────────────────────────

func _test_poison_tick_ignores_shield() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.shield = 50
	c.kw_poison_stacks = 3
	var results := c.tick_keywords(30, [])
	if results.size() != 1: return "expected 1 result"
	var r: Dictionary = results[0]
	if r["damage"] != 3: return "expected damage 3, got %d" % r["damage"]
	if c.hp != 97: return "hp expected 97, got %d" % c.hp
	if c.shield != 50: return "shield must be untouched, got %d" % c.shield
	return ""

func _test_poison_no_decay() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 200; c.hp = 200; c.kw_poison_stacks = 4
	c.tick_keywords(30, [])
	c.tick_keywords(60, [])
	if c.kw_poison_stacks != 4: return "poison stacks must not decay, got %d" % c.kw_poison_stacks
	return ""

func _test_poison_tick_interval() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.kw_poison_stacks = 3
	c.tick_keywords(10, [])  # not a poison tick
	c.tick_keywords(29, [])
	if c.hp != 100: return "poison must not tick at non-multiples of 30, hp=%d" % c.hp
	c.tick_keywords(30, [])
	if c.hp != 97: return "expected poison tick at 30, hp=%d" % c.hp
	return ""


# ── DoT mana ────────────────────────────────────────────────────────────────

func _test_burn_tick_mana() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.kw_burn_stacks = 3
	c.mana_cost = 100
	c.tick_keywords(30, [])
	if c.mana_current != 5: return "expected mana 5, got %d" % c.mana_current
	return ""

func _test_poison_tick_mana() -> String:
	var c := SimChampion.new()
	c.id = "x"; c.max_hp = 100; c.hp = 100; c.kw_poison_stacks = 2
	c.mana_cost = 100
	c.tick_keywords(30, [])
	if c.mana_current != 5: return "expected mana 5, got %d" % c.mana_current
	return ""


# ── Stun + cooldown freeze (M2 design refinement) ───────────────────────────

func _test_stun_freezes_cooldown() -> String:
	# p with stun=5 and action_cd=1 should NOT have cd counted while stunned.
	# Without freeze: cd would tick from 1→0 immediately at tick 1.
	# With freeze: cd stays at 1 for ticks 1-5 (stunned), then drops to 0 at tick 6.
	# First action: tick 6 (not tick 5).
	var p := _make_unit("p", 0, 3, 4, 100, 1, 1)
	p.stun_remaining = 5
	var e := _make_unit("e", 1, 3, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var first_action_tick: int = -1
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "p":
			first_action_tick = ev.tick
			break
	if first_action_tick != 6:
		return "expected first action tick 6 (5 stun + 1 cd), got %d" % first_action_tick
	return ""


# ── Integration tests ──────────────────────────────────────────────────────

func _test_sim_damage_kills() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 30}
	var e := _make_unit("e", 1, 3, 3, 50, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var r: BattleResult = data[1]
	if r.winner_team != 0: return "expected winner 0, got %d" % r.winner_team
	return ""

func _test_sim_damage_event() -> String:
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 100}
	var e := _make_unit("e", 1, 3, 3, 200, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.DAMAGE:
			if ev.target_id != "e": return "expected target_id 'e', got '%s'" % ev.target_id
			if ev.damage <= 0: return "expected damage > 0, got %d" % ev.damage
			return ""
	return "no KEYWORD_APPLY for DAMAGE"

func _test_sim_burn_kills() -> String:
	var p := _make_unit("p", 0, 3, 4, 200, 5, 1)
	p.keywords = [KeywordType.BURN]
	p.keyword_values = {KeywordType.BURN: 4}
	var e := _make_unit("e", 1, 3, 3, 30, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var r: BattleResult = data[1]
	if r.winner_team != 0: return "expected winner 0, got %d" % r.winner_team
	return ""

func _test_sim_burn_tick_event() -> String:
	var p := _make_unit("p", 0, 3, 4, 200, 5, 1)
	p.keywords = [KeywordType.BURN]
	p.keyword_values = {KeywordType.BURN: 4}
	var e := _make_unit("e", 1, 3, 3, 999, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.KEYWORD_TICK \
				and ev.keyword == KeywordType.BURN:
			# actor_id is now the *source* of the DoT (M14 source attribution),
			# target_id is the victim.
			if ev.actor_id != "p":
				return "burn tick source should be applier, got '%s'" % ev.actor_id
			if ev.target_id != "e":
				return "burn tick target should be victim, got '%s'" % ev.target_id
			if ev.damage <= 0: return "expected burn tick damage > 0"
			return ""
	return "no KEYWORD_TICK for BURN"

func _test_sim_healing_heals() -> String:
	var healer := _make_unit("h", 0, 0, 4, 100, 5, 1)
	healer.keywords = [KeywordType.HEALING]
	healer.keyword_values = {KeywordType.HEALING: 30}
	var ally := _make_unit("a", 0, 1, 4, 100, 999, 999)
	ally.hp = 30
	var e := _make_unit("e", 1, 0, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [healer, ally]
	var t1: Array[SimChampion] = [e]
	_run_sim(t0, t1)
	if ally.hp <= 30: return "ally should be healed, hp=%d" % ally.hp
	return ""

func _test_sim_healing_target_ally() -> String:
	var healer := _make_unit("h", 0, 0, 4, 100, 5, 1)
	healer.keywords = [KeywordType.HEALING]
	healer.keyword_values = {KeywordType.HEALING: 30}
	var ally := _make_unit("a", 0, 1, 4, 100, 999, 999)
	ally.hp = 30
	var e := _make_unit("e", 1, 0, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [healer, ally]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	for ev in data[2]:
		if ev.type == BattleEvent.Type.ACTION and ev.actor_id == "h":
			if ev.target_ally_id != "a":
				return "target_ally_id expected 'a', got '%s'" % ev.target_ally_id
			return ""
	return "no ACTION for h"

func _test_sim_shield_adds() -> String:
	var shielder := _make_unit("s", 0, 0, 4, 100, 5, 1)
	shielder.keywords = [KeywordType.SHIELD]
	shielder.keyword_values = {KeywordType.SHIELD: 20}
	var ally := _make_unit("a", 0, 1, 4, 100, 999, 999)
	ally.hp = 50
	var e := _make_unit("e", 1, 0, 3, 100, 999, 999)
	var t0: Array[SimChampion] = [shielder, ally]
	var t1: Array[SimChampion] = [e]
	_run_sim(t0, t1)
	if ally.shield <= 0: return "ally should have shield, got %d" % ally.shield
	return ""

func _test_sim_action_before_apply() -> String:
	# Per design: ACTION marks the cast cue; KEYWORD_APPLY is effect delivery.
	# So in the event stream, ACTION must appear BEFORE the apply events for
	# the same actor on the same tick.
	var p := _make_unit("p", 0, 3, 4, 100, 5, 1)
	p.keywords = [KeywordType.DAMAGE]
	p.keyword_values = {KeywordType.DAMAGE: 10}
	var e := _make_unit("e", 1, 3, 3, 200, 999, 999)
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	var data := _run_sim(t0, t1)
	var seen_action: bool = false
	for ev in data[2]:
		if ev.actor_id != "p" or ev.tick != 5:
			continue
		if ev.type == BattleEvent.Type.ACTION:
			seen_action = true
		elif ev.type == BattleEvent.Type.KEYWORD_APPLY:
			if not seen_action:
				return "KEYWORD_APPLY emitted before ACTION on tick 5"
			return ""
	return "no KEYWORD_APPLY for p on tick 5"
