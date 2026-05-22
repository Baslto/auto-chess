# Read-only export of the unit roster to CSV for spreadsheet overview.
# Run: godot --headless --script res://scripts/tools/export_units.gd
# Output:
#   res://exports/units.csv               — one row per unit (stats + abilities)
#   res://exports/unit_level_rewards.csv  — one row per (unit × level × reward)
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const IN_DIR := "res://data/units/"
const OUT_PATH := "res://exports/units.csv"
const OUT_REWARDS_PATH := "res://exports/unit_level_rewards.csv"

const RARITY_NAMES := {
	RarityType.COMMON: "COMMON",
	RarityType.UNCOMMON: "UNCOMMON",
	RarityType.RARE: "RARE",
	RarityType.ULTRA: "ULTRA",
	RarityType.LEGENDARY: "LEGENDARY",
}

const ROLE_NAMES := {
	RoleType.TANK: "TANK",
	RoleType.FIGHTER: "FIGHTER",
	RoleType.CARRY: "CARRY",
	RoleType.SUPPORT: "SUPPORT",
	RoleType.ASSASSIN: "ASSASSIN",
}

const TARGET_MODE_NAMES := {
	TargetMode.HIGHEST_THREAT: "HIGHEST_THREAT",
	TargetMode.LOWEST_THREAT: "LOWEST_THREAT",
	TargetMode.LOWEST_HP: "LOWEST_HP",
	TargetMode.NEAREST: "NEAREST",
}

const KEYWORD_NAMES := {
	KeywordType.DAMAGE: "DAMAGE",
	KeywordType.BURN: "BURN",
	KeywordType.POISON: "POISON",
	KeywordType.STUN: "STUN",
	KeywordType.SLOW: "SLOW",
	KeywordType.HEALING: "HEALING",
	KeywordType.HASTE: "HASTE",
	KeywordType.SHIELD: "SHIELD",
}

var TRIGGER_NAMES: Dictionary = {
	AbilityTrigger.MANA_FULL: "MANA_FULL",
	AbilityTrigger.COMBAT_START: "COMBAT_START",
	AbilityTrigger.ON_ACTION: "ON_ACTION",
	AbilityTrigger.ON_HIT_RECEIVED: "ON_HIT_RECEIVED",
	AbilityTrigger.ON_HEAL_RECEIVED: "ON_HEAL_RECEIVED",
	AbilityTrigger.ON_ALLY_HEALED: "ON_ALLY_HEALED",
	AbilityTrigger.ON_KILL: "ON_KILL",
	AbilityTrigger.ON_ALLY_DEATH: "ON_ALLY_DEATH",
	AbilityTrigger.ON_DEATH: "ON_DEATH",
	AbilityTrigger.EVERY_N_TICKS: "EVERY_N_TICKS",
	AbilityTrigger.ON_SHIELD_RECEIVED: "ON_SHIELD_RECEIVED",
}

var EFFECT_NAMES: Dictionary = {
	AbilityEffectData.Effect.STAT_BONUS: "STAT_BONUS",
	AbilityEffectData.Effect.KEYWORD_APPLY: "KEYWORD_APPLY",
}

var TARGET_NAMES: Dictionary = {
	AbilityEffectData.Target.SELF: "SELF",
	AbilityEffectData.Target.ALL_ALLIES: "ALL_ALLIES",
	AbilityEffectData.Target.ALL_ENEMIES: "ALL_ENEMIES",
	AbilityEffectData.Target.TARGET_CONTEXT: "TARGET_CONTEXT",
	AbilityEffectData.Target.TARGET_ALLY: "TARGET_ALLY",
	AbilityEffectData.Target.NEAREST_N: "NEAREST_N",
	AbilityEffectData.Target.ENEMIES_IN_RANGE: "ENEMIES_IN_RANGE",
	AbilityEffectData.Target.ALLIES_IN_RANGE: "ALLIES_IN_RANGE",
	AbilityEffectData.Target.TARGET_ALLY_HIGHEST_HP: "TARGET_ALLY_HIGHEST_HP",
	AbilityEffectData.Target.TARGET_ALLY_MOST_TARGETED: "TARGET_ALLY_MOST_TARGETED",
}

const REWARDS_HEADER := [
	"unit_id",
	"display_name",
	"level",
	"reward_index",
	"type",
	"description",
]

const HEADER := [
	"unit_id",
	"display_name",
	"rarity",
	"role",
	"cost",
	"max_hp",
	"attack_range",
	"action_cooldown_ticks",
	"base_threat",
	"mana_cost",
	"target_mode",
	"keywords",
	"keyword_values",
	"passive_ability_id",
	"passive_description",
	"active_ability_id",
	"active_description",
	"level_reward_levels",
]


func _init() -> void:
	var units := _load_units()
	if units.is_empty():
		push_error("no .tres files found in %s" % IN_DIR)
		quit(1)
		return

	units.sort_custom(_compare_units)

	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f == null:
		push_error("cannot open %s for writing" % OUT_PATH)
		quit(1)
		return

	f.store_csv_line(HEADER)
	for u: UnitData in units:
		f.store_csv_line(_unit_row(u))
	f.close()

	var rf := FileAccess.open(OUT_REWARDS_PATH, FileAccess.WRITE)
	if rf == null:
		push_error("cannot open %s for writing" % OUT_REWARDS_PATH)
		quit(1)
		return
	rf.store_csv_line(REWARDS_HEADER)
	var reward_rows := 0
	for u: UnitData in units:
		for row in _reward_rows(u):
			rf.store_csv_line(row)
			reward_rows += 1
	rf.close()

	print("exported %d units to %s" % [units.size(), OUT_PATH])
	print("exported %d level rewards to %s" % [reward_rows, OUT_REWARDS_PATH])
	quit(0)


func _load_units() -> Array:
	var out: Array = []
	var dir := DirAccess.open(IN_DIR)
	if dir == null:
		return out
	for file_name in dir.get_files():
		if not file_name.ends_with(".tres"):
			continue
		var path := IN_DIR + file_name
		var res := load(path)
		if res is UnitData:
			out.append(res)
	return out


func _compare_units(a: UnitData, b: UnitData) -> bool:
	if a.rarity != b.rarity:
		return a.rarity < b.rarity
	if a.cost != b.cost:
		return a.cost < b.cost
	return a.unit_id < b.unit_id


func _unit_row(u: UnitData) -> PackedStringArray:
	var row := PackedStringArray()
	row.append(u.unit_id)
	row.append(u.display_name)
	row.append(_lookup(RARITY_NAMES, u.rarity))
	row.append(_lookup(ROLE_NAMES, u.role))
	row.append(str(u.cost))
	row.append(str(u.max_hp))
	row.append(str(u.attack_range))
	row.append(str(u.effective_cooldown_ticks()))
	row.append(str(u.base_threat))
	row.append(str(u.mana_cost))
	row.append(_lookup(TARGET_MODE_NAMES, u.target_mode))
	row.append(_format_keywords(u.keywords))
	row.append(_format_keyword_values(u.keyword_values))
	row.append(u.unit_id + "_passive" if not u.passive_effects.is_empty() else "")
	row.append(_format_ability(u.passive_trigger, u.passive_trigger_param, u.passive_effects))
	row.append(u.unit_id + "_active" if not u.active_effects.is_empty() else "")
	row.append(_format_ability(AbilityTrigger.MANA_FULL, 0.0, u.active_effects))
	row.append(_format_reward_levels(u))
	return row


func _lookup(table: Dictionary, key: int) -> String:
	if table.has(key):
		return table[key]
	return "UNKNOWN(%d)" % key


func _format_float(v: float) -> String:
	var s := "%.2f" % v
	while s.ends_with("0") and not s.ends_with(".0"):
		s = s.substr(0, s.length() - 1)
	return s


func _format_keywords(keywords: Array) -> String:
	var names: Array[String] = []
	for k: int in keywords:
		names.append(_lookup(KEYWORD_NAMES, k))
	return ",".join(names)


func _format_keyword_values(values: Dictionary) -> String:
	var keys: Array = values.keys()
	keys.sort()
	var parts: Array[String] = []
	for k in keys:
		var key_str: String = KEYWORD_NAMES[k] if (k is int and KEYWORD_NAMES.has(k)) else str(k)
		parts.append("%s=%s" % [key_str, str(values[k])])
	return ";".join(parts)


func _format_ability(trigger: int, trigger_param: float, effects: Array) -> String:
	if effects.is_empty():
		return ""
	var trig: String = _lookup(TRIGGER_NAMES, trigger)
	if trigger == AbilityTrigger.EVERY_N_TICKS:
		trig = "EVERY_%ss" % _format_float(trigger_param)
	var parts: Array[String] = []
	for ef in effects:
		if ef is AbilityEffectData:
			parts.append(_format_effect(ef))
	return "[%s] %s" % [trig, " + ".join(parts)]


func _format_effect(ef: AbilityEffectData) -> String:
	var body: String
	if ef.effect == AbilityEffectData.Effect.STAT_BONUS:
		var sign_str := "+" if ef.value >= 0 else ""
		var unit := "%" if ef.stat_is_percent else ""
		var stat: String = ef.stat if ef.stat != "" else "?"
		body = "%s%s%d%s" % [stat, sign_str, ef.value, unit]
	elif ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY:
		var kw: String = _lookup(KEYWORD_NAMES, ef.keyword) if ef.keyword >= 0 else "?"
		if ef.value_from_caster_stat != "":
			body = "%s=%d%%×%s" % [kw, ef.value_scale_percent, ef.value_from_caster_stat]
		else:
			body = "%s=%d" % [kw, ef.value]
	else:
		body = _lookup(EFFECT_NAMES, ef.effect)

	var target: String = _lookup(TARGET_NAMES, ef.target)
	if ef.target == AbilityEffectData.Target.NEAREST_N:
		target = "NEAREST_%d" % ef.target_param
	elif ef.target == AbilityEffectData.Target.ENEMIES_IN_RANGE \
			or ef.target == AbilityEffectData.Target.ALLIES_IN_RANGE:
		target = "%s(r=%d)" % [target, ef.target_param]

	var out := "%s→%s" % [body, target]
	if ef.duration_seconds > 0.0:
		out += " for %ss" % _format_float(ef.duration_seconds)
	if ef.condition_keyword >= 0:
		var cond_kw: String = _lookup(KEYWORD_NAMES, ef.condition_keyword)
		out += " [if %s≥%d]" % [cond_kw, ef.condition_value_min]
	return out


func _format_reward_levels(u: UnitData) -> String:
	var levels: Array[String] = []
	for entry in u.level_rewards:
		levels.append(str(entry.level))
	return ",".join(levels)


func _reward_rows(u: UnitData) -> Array:
	var out: Array = []
	var entries := u.level_rewards.duplicate()
	entries.sort_custom(func(a, b): return a.level < b.level)
	for entry in entries:
		var idx := 0
		for r in entry.rewards:
			var row := PackedStringArray()
			row.append(u.unit_id)
			row.append(u.display_name)
			row.append(str(entry.level))
			row.append(str(idx))
			row.append(_reward_type_name(r))
			row.append(_reward_description(r))
			out.append(row)
			idx += 1
	return out


func _reward_type_name(r) -> String:
	if r == null:
		return ""
	return str(r.type)


func _reward_description(r) -> String:
	if r == null:
		return ""
	var t: String = str(r.type)
	match t:
		"STAT_BONUS":
			var sign_str := "+" if r.value >= 0 else ""
			return "%s%s%d" % [r.stat, sign_str, r.value]
		"STAT_BONUS_PCT":
			var sign_str := "+" if r.value >= 0 else ""
			return "%s%s%d%%" % [r.stat, sign_str, r.value]
		"KEYWORD_ADD":
			return "add %s=%d" % [r.keyword, r.value]
		"KEYWORD_UPGRADE":
			var sign_str := "+" if r.value >= 0 else ""
			return "%s%s%d" % [r.keyword, sign_str, r.value]
		"ABILITY_UNLOCK":
			if r.ability_effects.is_empty():
				return "unlock"
			return "unlock: %s" % ("active" if r.ability_is_active else "passive")
		"ABILITY_UPGRADE":
			var sign_str := "+" if r.value >= 0 else ""
			if r.stat != "":
				return "upgrade %s%s%d" % [r.stat, sign_str, r.value]
			return "upgrade %s%d" % [sign_str, r.value]
		_:
			return "%s value=%d" % [t, r.value]
