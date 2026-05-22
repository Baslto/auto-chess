# Run: godot --headless --script res://scripts/tests/audit_cooldowns.gd
#
# Read-only diagnostic. Prints the recommended cooldown (from CooldownScore)
# for every unit alongside the value currently stored in the .tres, so the
# designer can decide which units should keep an explicit override.
extends SceneTree

const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const CooldownScore := preload("res://scripts/data/cooldown_score.gd")
const KW := preload("res://scripts/data/keyword_type.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")

var TRIGGER_NAMES: Dictionary = {
	AbilityTrigger.MANA_FULL:          "MANA",
	AbilityTrigger.COMBAT_START:       "COMBAT_START",
	AbilityTrigger.ON_ACTION:          "ON_ACTION",
	AbilityTrigger.ON_HIT_RECEIVED:    "ON_HIT",
	AbilityTrigger.ON_HEAL_RECEIVED:   "ON_HEAL_RX",
	AbilityTrigger.ON_ALLY_HEALED:     "ON_ALLY_HEALED",
	AbilityTrigger.ON_KILL:            "ON_KILL",
	AbilityTrigger.ON_ALLY_DEATH:      "ON_ALLY_DEATH",
	AbilityTrigger.ON_DEATH:           "ON_DEATH",
	AbilityTrigger.EVERY_N_TICKS:      "EVERY_N",
	AbilityTrigger.ON_SHIELD_RECEIVED: "ON_SHIELD_RX",
}

var TARGET_NAMES: Dictionary = {
	AbilityEffectData.Target.SELF:             "self",
	AbilityEffectData.Target.ALL_ALLIES:       "all_allies",
	AbilityEffectData.Target.ALL_ENEMIES:      "all_enemies",
	AbilityEffectData.Target.TARGET_CONTEXT:   "ctx",
	AbilityEffectData.Target.TARGET_ALLY:      "ally",
	AbilityEffectData.Target.NEAREST_N:        "nearest",
	AbilityEffectData.Target.ENEMIES_IN_RANGE: "enemies_rng",
	AbilityEffectData.Target.ALLIES_IN_RANGE:  "allies_rng",
}

const RARITY_NAMES: Array[String] = ["C", "U", "R", "Ul", "L"]


func _init() -> void:
	var units: Array = UnitPool.load_all()
	units.sort_custom(_sort_units)

	print("\n=== Cooldown Audit (%d Units) ===\n" % units.size())
	print("Score formula: keyword_value × weight, summed, × (1 + 0.1·(range−1))")
	print("Weights: DMG×1, BURN×25, POISON×30, STUN×4, SLOW×1.5, HEAL/SHLD×0.7, HASTE×2")
	print("")
	var header := "%-14s %-3s %-2s %-3s   %7s %5s %5s %6s   %s" % [
		"unit_id", "rar", "rg", "abi", "score", "rec", "cur", "diff", "keywords"
	]
	print(header)
	print("-".repeat(header.length()))

	var prev_rarity: int = -1
	for u in units:
		if u.rarity != prev_rarity and prev_rarity != -1:
			print("")
		prev_rarity = u.rarity
		var s := CooldownScore.score(u.keywords, u.keyword_values, u.attack_range)
		var rec := CooldownScore.recommend(u.keywords, u.keyword_values, u.attack_range)
		var cur: int = u.effective_cooldown_ticks()
		var diff: int = cur - rec
		var marker := "  "
		if absi(diff) >= 30:
			marker = "**"
		elif absi(diff) >= 15:
			marker = " *"
		var passive_data: Array = _get_passive(u)
		var active_effs: Array = _get_active_effects(u)
		var abi: String = ""
		if not passive_data.is_empty(): abi += "P"
		if not active_effs.is_empty(): abi += "A"
		if abi.is_empty(): abi = "-"
		print("%-14s %-3s %-2d %-3s   %7.1f %5d %5d %+6d %s %s" % [
			u.unit_id,
			RARITY_NAMES[u.rarity],
			u.attack_range,
			abi,
			s,
			rec,
			cur,
			diff,
			marker,
			_keywords_str(u),
		])
		if not passive_data.is_empty():
			print("                              passive: %s" % _describe_ability(
				passive_data[0], passive_data[1], passive_data[2]))
		if not active_effs.is_empty():
			print("                              active(%d): %s" % [
				u.mana_cost, _describe_ability(AbilityTrigger.MANA_FULL, 0.0, active_effs)])

	print("\n  Legend:  **  diff ≥ 30 ticks (1.5s),  *  diff ≥ 15 ticks (0.75s)")
	print("           abi: P=passive, A=active (override candidates)")
	quit()


func _sort_units(a, b) -> bool:
	if a.rarity != b.rarity:
		return a.rarity < b.rarity
	return a.unit_id < b.unit_id


func _keywords_str(u) -> String:
	var parts: Array[String] = []
	for kw in u.keywords:
		var name := _kw_name(kw)
		var val: int = int(u.keyword_values.get(kw, 0))
		parts.append("%s(%d)" % [name, val])
	return " + ".join(parts)


func _kw_name(kw: int) -> String:
	match kw:
		KW.DAMAGE:  return "DMG"
		KW.BURN:    return "BURN"
		KW.POISON:  return "POIS"
		KW.STUN:    return "STUN"
		KW.SLOW:    return "SLOW"
		KW.HEALING: return "HEAL"
		KW.HASTE:   return "HAST"
		KW.SHIELD:  return "SHLD"
		_:          return "?"


func _get_passive(u) -> Array:
	if not u.passive_effects.is_empty():
		return [u.passive_trigger, u.passive_trigger_param, u.passive_effects]
	for entry: LevelRewardEntry in u.level_rewards:
		for r in entry.rewards:
			if r.type == "ABILITY_UNLOCK" and not r.ability_effects.is_empty() \
					and not r.ability_is_active:
				return [r.ability_trigger, r.ability_trigger_param, r.ability_effects]
	return []


func _get_active_effects(u) -> Array:
	if not u.active_effects.is_empty():
		return u.active_effects
	for entry: LevelRewardEntry in u.level_rewards:
		for r in entry.rewards:
			if r.type == "ABILITY_UNLOCK" and not r.ability_effects.is_empty() \
					and r.ability_is_active:
				return r.ability_effects
	return []


func _describe_ability(trigger: int, trigger_param: float, effects: Array) -> String:
	var trig: String = TRIGGER_NAMES.get(trigger, "?")
	if trigger == AbilityTrigger.EVERY_N_TICKS and trigger_param > 0.0:
		trig += "(%.1fs)" % trigger_param
	var parts: Array[String] = []
	for ef_res in effects:
		parts.append(_describe_effect(ef_res))
	return "%s → %s" % [trig, ", ".join(parts)]


func _describe_effect(ef: AbilityEffectData) -> String:
	var target: String = TARGET_NAMES.get(ef.target, "?")
	if ef.target == AbilityEffectData.Target.NEAREST_N and ef.target_param > 0:
		target = "nearest_%d" % ef.target_param
	elif (ef.target == AbilityEffectData.Target.ENEMIES_IN_RANGE \
			or ef.target == AbilityEffectData.Target.ALLIES_IN_RANGE) \
			and ef.target_param > 0:
		target = "%s_r%d" % [target, ef.target_param]
	var body: String = ""
	match ef.effect:
		AbilityEffectData.Effect.KEYWORD_APPLY:
			var kw_name: String = _kw_name(ef.keyword) if ef.keyword >= 0 else "?"
			if ef.value_from_caster_stat != "":
				body = "%s(%d%% of caster.%s)" % [
					kw_name, ef.value_scale_percent, ef.value_from_caster_stat]
			else:
				body = "%s(%d)" % [kw_name, ef.value]
			if ef.duration_seconds > 0.0:
				body += " %.1fs" % ef.duration_seconds
			if ef.condition_keyword >= 0:
				body += " if %s≥%d" % [_kw_name(ef.condition_keyword), ef.condition_value_min]
		AbilityEffectData.Effect.STAT_BONUS:
			var stat: String = ef.stat if ef.stat != "" else "stat"
			var unit: String = "%" if ef.stat_is_percent else ""
			var sign: String = "+" if ef.value >= 0 else ""
			body = "%s%d%s %s" % [sign, ef.value, unit, stat]
			if ef.duration_seconds > 0.0:
				body += " %.1fs" % ef.duration_seconds
			else:
				body += " perm"
		_:
			body = "?"
	return "%s on %s" % [body, target]
