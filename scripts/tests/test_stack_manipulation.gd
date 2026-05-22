# Run: godot --headless --script res://scripts/tests/test_stack_manipulation.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")


func _init() -> void:
	print("\n=== M21 Stack-Manipulation Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# KEYWORD_MULTIPLY
		["MULTIPLY POISON × 200 doubles stacks",            _test_multiply_poison_200],
		["MULTIPLY BURN × 0 zeroes stacks",                 _test_multiply_zero],
		["MULTIPLY only affects specified keyword",         _test_multiply_isolated],
		["MULTIPLY emits KEYWORD_APPLY event",              _test_multiply_event],
		# KEYWORD_CONSUME_AS_DAMAGE
		["CONSUME_AS_DAMAGE: dmg = stacks × value",         _test_consume_basic],
		["CONSUME_AS_DAMAGE: stacks zeroed after",          _test_consume_zeroes_stacks],
		["CONSUME_AS_DAMAGE: skipped if 0 stacks",          _test_consume_skip_no_stacks],
		["CONSUME_AS_DAMAGE: condition_value_min filter",   _test_consume_condition_filter],
		["CONSUME_AS_DAMAGE: emits event with damage",      _test_consume_event],
		# SHIELD_CONSUME_AS_DAMAGE
		["SHIELD_CONSUME × 150% applies dmg",               _test_shield_consume_150],
		["SHIELD_CONSUME zeros caster shield",              _test_shield_consume_zeroes],
		["SHIELD_CONSUME no shield → noop",                 _test_shield_consume_no_shield],
		["SHIELD_CONSUME hits ALL_ENEMIES targets",         _test_shield_consume_all_enemies],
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

func _make(id: String, hp: int = 100) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.max_hp = hp
	c.hp = hp
	return c


# ── KEYWORD_MULTIPLY ─────────────────────────────────────────────────────────

func _test_multiply_poison_200() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_poison_stacks = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_MULTIPLY
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 200   # × 2
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, null)
	if t.kw_poison_stacks != 10:
		return "expected 10, got %d" % t.kw_poison_stacks
	return ""


func _test_multiply_zero() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_burn_stacks = 8
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_MULTIPLY
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.BURN
	eff.value = 0
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, null)
	if t.kw_burn_stacks != 0:
		return "expected 0, got %d" % t.kw_burn_stacks
	return ""


func _test_multiply_isolated() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_burn_stacks = 5
	t.kw_poison_stacks = 7
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_MULTIPLY
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 200
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, null)
	if t.kw_burn_stacks != 5:
		return "burn must be unchanged, got %d" % t.kw_burn_stacks
	if t.kw_poison_stacks != 14:
		return "poison expected 14, got %d" % t.kw_poison_stacks
	return ""


func _test_multiply_event() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_poison_stacks = 4
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_MULTIPLY
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 200
	var h := AbilityHandler.new()
	var evs: Array = h.fire([eff], "x", caster, [caster], [t], 5, null)
	for ev in evs:
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.keyword == KeywordType.POISON \
				and ev.target_id == "t":
			if ev.stacks != 8:
				return "event stacks expected 8, got %d" % ev.stacks
			return ""
	return "no KEYWORD_APPLY event"


# ── KEYWORD_CONSUME_AS_DAMAGE ────────────────────────────────────────────────

func _test_consume_basic() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_poison_stacks = 8
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 25   # damage per stack
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, null)
	# 8 × 25 = 200 dmg
	if t.hp != 800:
		return "expected hp 800, got %d" % t.hp
	return ""


func _test_consume_zeroes_stacks() -> String:
	var caster := _make("c")
	var t := _make("t", 9999)
	t.kw_poison_stacks = 6
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 10
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, null)
	if t.kw_poison_stacks != 0:
		return "stacks not zeroed: %d" % t.kw_poison_stacks
	return ""


func _test_consume_skip_no_stacks() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_poison_stacks = 0
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 100
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, null)
	if t.hp != 1000:
		return "expected no damage, got hp %d" % t.hp
	return ""


func _test_consume_condition_filter() -> String:
	# Pestilence-style: only consume on targets with 5+ poison stacks
	var caster := _make("c")
	var weak := _make("weak", 1000); weak.kw_poison_stacks = 3
	var strong := _make("strong", 1000); strong.kw_poison_stacks = 8
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 25
	eff.condition_keyword = KeywordType.POISON
	eff.condition_value_min = 5
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [weak, strong], 0, null)
	if weak.hp != 1000 or weak.kw_poison_stacks != 3:
		return "weak should be filtered out, hp=%d stacks=%d" % [weak.hp, weak.kw_poison_stacks]
	if strong.hp != 800 or strong.kw_poison_stacks != 0:
		return "strong: expected hp 800, stacks 0; got %d / %d" % [strong.hp, strong.kw_poison_stacks]
	return ""


func _test_consume_event() -> String:
	var caster := _make("c")
	var t := _make("t", 1000)
	t.kw_poison_stacks = 5
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.keyword = KeywordType.POISON
	eff.value = 20
	var h := AbilityHandler.new()
	var evs: Array = h.fire([eff], "x", caster, [caster], [t], 7, null)
	for ev in evs:
		if ev.type == BattleEvent.Type.KEYWORD_APPLY \
				and ev.target_id == "t" \
				and ev.keyword == KeywordType.DAMAGE:
			if ev.damage != 100:
				return "event damage expected 100 (5×20), got %d" % ev.damage
			return ""
	return "no DAMAGE event from CONSUME"


# ── SHIELD_CONSUME_AS_DAMAGE ─────────────────────────────────────────────────

func _test_shield_consume_150() -> String:
	var caster := _make("c")
	caster.shield = 50
	var t := _make("t", 1000)
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 150   # × 1.5
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	# 50 × 1.5 = 75 dmg
	if t.hp != 925:
		return "expected hp 925, got %d" % t.hp
	return ""


func _test_shield_consume_zeroes() -> String:
	var caster := _make("c")
	caster.shield = 80
	var t := _make("t", 9999)
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 100
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	if caster.shield != 0:
		return "caster shield not zeroed: %d" % caster.shield
	return ""


func _test_shield_consume_no_shield() -> String:
	var caster := _make("c")
	caster.shield = 0
	var t := _make("t", 1000)
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.TARGET_CONTEXT
	eff.value = 200
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [t], 0, t)
	if t.hp != 1000:
		return "expected no damage, got hp %d" % t.hp
	return ""


func _test_shield_consume_all_enemies() -> String:
	var caster := _make("c")
	caster.shield = 40
	var e1 := _make("e1", 1000)
	var e2 := _make("e2", 1000)
	var eff := AbilityEffectData.new()
	eff.effect = AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE
	eff.target = AbilityEffectData.Target.ALL_ENEMIES
	eff.value = 100   # 1×
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [e1, e2], 0, null)
	# 40 × 1 = 40 dmg each
	if e1.hp != 960: return "e1 expected 960, got %d" % e1.hp
	if e2.hp != 960: return "e2 expected 960, got %d" % e2.hp
	# Shield consumed once
	if caster.shield != 0: return "shield not consumed: %d" % caster.shield
	return ""
