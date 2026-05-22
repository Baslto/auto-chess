# Run: godot --headless --script res://scripts/tests/test_ctx_conditions.gd
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")


func _init() -> void:
	print("\n=== ctx-keyword condition Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["fires when ctx has required keyword stacks",      _test_ctx_keyword_passes],
		["does NOT fire when ctx lacks the keyword",        _test_ctx_keyword_blocks],
		["ctx_target null with condition set → no fire",    _test_ctx_null_blocks],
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


# ── Helpers ───────────────────────────────────────────────────────────────────

func _stat_self(stat: String, value: int) -> AbilityEffectData:
	var e := AbilityEffectData.new()
	e.effect = AbilityEffectData.Effect.STAT_BONUS
	e.target = AbilityEffectData.Target.SELF
	e.stat = stat
	e.value = value
	e.duration_seconds = 0.0
	return e


# ── Tests ─────────────────────────────────────────────────────────────────────

func _test_ctx_keyword_passes() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var ctx := SimChampion.new(); ctx.id = "ctx"
	ctx.kw_burn_stacks = 3
	var eff := _stat_self("damage", 10)
	eff.condition_ctx_keyword = KeywordType.BURN
	eff.condition_ctx_value_min = 1
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [], 0, ctx)
	if caster.keyword_values.get(KeywordType.DAMAGE, 0) != 10:
		return "expected effect to fire (ctx had 3 burn), got %d" \
				% caster.keyword_values.get(KeywordType.DAMAGE, 0)
	return ""


func _test_ctx_keyword_blocks() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var ctx := SimChampion.new(); ctx.id = "ctx"
	# ctx has 0 burn stacks
	var eff := _stat_self("damage", 10)
	eff.condition_ctx_keyword = KeywordType.BURN
	eff.condition_ctx_value_min = 1
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [], 0, ctx)
	if caster.keyword_values.get(KeywordType.DAMAGE, 0) != 0:
		return "expected effect blocked (ctx had no burn)"
	return ""


func _test_ctx_null_blocks() -> String:
	var caster := SimChampion.new(); caster.id = "c"
	var eff := _stat_self("damage", 10)
	eff.condition_ctx_keyword = KeywordType.BURN
	eff.condition_ctx_value_min = 1
	var h := AbilityHandler.new()
	h.fire([eff], "x", caster, [caster], [], 0, null)
	if caster.keyword_values.get(KeywordType.DAMAGE, 0) != 0:
		return "expected blocked (no ctx)"
	return ""


# NOTE: Earlier roster-specific blazecleave-tests removed when the legacy
# 92-unit roster was retired. The engine-level condition_ctx_keyword tests
# above (lines 53-91) still cover the same condition mechanism without
# depending on a specific unit.
