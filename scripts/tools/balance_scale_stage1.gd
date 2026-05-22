# Stage-1 balance pass: scales BURN ×3, POISON ×3, DAMAGE ×1.5 across all unit
# and monster .tres files. Touches keyword_values plus every LevelReward and
# AbilityEffectData that contributes the same currency, so the upgrade paths
# stay in lockstep with the base values.
#
# Run once headless. Idempotency is the caller's responsibility — running it
# twice double-scales. The diff lands in the .tres files (commit + revert).

extends SceneTree

const KeywordType := preload("res://scripts/data/keyword_type.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")

const BURN_MULT: float = 3.0
const POISON_MULT: float = 3.0
const DAMAGE_MULT: float = 1.5

const DIRS: Array = ["res://data/units/", "res://data/monsters/"]


func _init() -> void:
	var total: int = 0
	var changed: int = 0
	for dir in DIRS:
		var files: Array = _list_tres(dir)
		for path in files:
			total += 1
			if _migrate_file(path):
				changed += 1
	print("== Stage-1 scaling done: %d files changed / %d total ==" % [changed, total])
	quit()


func _list_tres(dir_path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir_path)
	if d == null:
		push_error("Cannot open %s" % dir_path)
		return out
	d.list_dir_begin()
	var f: String = d.get_next()
	while f != "":
		if not d.current_is_dir() and f.ends_with(".tres"):
			out.append(dir_path + f)
		f = d.get_next()
	return out


func _migrate_file(path: String) -> bool:
	var ud: UnitData = load(path)
	if ud == null:
		push_error("Failed to load %s" % path)
		return false

	# 1. keyword_values base scaling
	if ud.keywords.has(KeywordType.DAMAGE):
		ud.keyword_values[KeywordType.DAMAGE] = _scale(
			int(ud.keyword_values.get(KeywordType.DAMAGE, 0)), DAMAGE_MULT)
	if ud.keywords.has(KeywordType.BURN):
		ud.keyword_values[KeywordType.BURN] = _scale(
			int(ud.keyword_values.get(KeywordType.BURN, 0)), BURN_MULT)
	if ud.keywords.has(KeywordType.POISON):
		ud.keyword_values[KeywordType.POISON] = _scale(
			int(ud.keyword_values.get(KeywordType.POISON, 0)), POISON_MULT)

	# 2. abilities (active, passive, extra_passives)
	for eff in ud.active_effects:
		_scale_ability_effect(eff)
	for eff in ud.passive_effects:
		_scale_ability_effect(eff)
	for pd in ud.extra_passives:
		if pd == null:
			continue
		for eff in pd.effects:
			_scale_ability_effect(eff)

	# 3. level rewards
	for entry in ud.level_rewards:
		if entry == null:
			continue
		for r: LevelReward in entry.rewards:
			_scale_level_reward(r)

	# 4. action_damage_mods are pure multipliers (ACTION_DAMAGE_MULT), DO NOT scale.

	var err := ResourceSaver.save(ud, path)
	if err != OK:
		push_error("Save failed for %s: %d" % [path, err])
		return false
	return true


func _scale_ability_effect(eff: AbilityEffectData) -> void:
	if eff == null:
		return
	# Caster-stat-derived values are auto-scaled via the caster's base stat —
	# don't double-scale.
	if eff.value_from_caster_stat != "" or eff.value_from_ctx_target_stat != "":
		return
	match eff.effect:
		AbilityEffectData.Effect.KEYWORD_APPLY:
			if eff.keyword == KeywordType.DAMAGE:
				eff.value = _scale(eff.value, DAMAGE_MULT)
			elif eff.keyword == KeywordType.BURN:
				eff.value = _scale(eff.value, BURN_MULT)
			elif eff.keyword == KeywordType.POISON:
				eff.value = _scale(eff.value, POISON_MULT)
		AbilityEffectData.Effect.STAT_BONUS:
			match eff.stat:
				"damage": eff.value = _scale(eff.value, DAMAGE_MULT)
				"burn":   eff.value = _scale(eff.value, BURN_MULT)
				"poison": eff.value = _scale(eff.value, POISON_MULT)


func _scale_level_reward(r: LevelReward) -> void:
	if r == null:
		return
	match r.type:
		"STAT_BONUS":
			match r.stat:
				"damage": r.value = _scale(r.value, DAMAGE_MULT)
				"burn":   r.value = _scale(r.value, BURN_MULT)
				"poison": r.value = _scale(r.value, POISON_MULT)
		"KEYWORD_UPGRADE":
			match r.keyword:
				"DAMAGE": r.value = _scale(r.value, DAMAGE_MULT)
				"BURN":   r.value = _scale(r.value, BURN_MULT)
				"POISON": r.value = _scale(r.value, POISON_MULT)
		"KEYWORD_ADD":
			match r.keyword:
				"DAMAGE": r.value = _scale(r.value, DAMAGE_MULT)
				"BURN":   r.value = _scale(r.value, BURN_MULT)
				"POISON": r.value = _scale(r.value, POISON_MULT)
		"ABILITY_UNLOCK", "ACTION_DAMAGE_MOD_ADD", "ACTION_DAMAGE_MOD_REPLACE", "EXTRA_PASSIVE_UNLOCK":
			for eff: AbilityEffectData in r.ability_effects:
				_scale_ability_effect(eff)
		# ABILITY_UPGRADE (r.value is a flat add applied to existing effects, so
		# follows the same scaling as the underlying ability values).
		"ABILITY_UPGRADE":
			# Without knowing which keyword the upgraded ability uses, we keep
			# this conservative: scale by DAMAGE since most ABILITY_UPGRADEs in
			# the roster target damage-flavored effects. If a poison/burn unit
			# uses ABILITY_UPGRADE, its delta will be slightly off — verify
			# spot-check after running.
			r.value = _scale(r.value, DAMAGE_MULT)


func _scale(v: int, mult: float) -> int:
	if v == 0:
		return 0
	return int(round(float(v) * mult))
