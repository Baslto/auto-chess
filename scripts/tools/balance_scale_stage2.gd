# Stage-2 balance pass: Burn ×1.5 (additional, to differentiate from Poison),
# Healing ×2 (matches scaled damage), Shield ×1.5. Touches keyword_values plus
# every LevelReward and AbilityEffectData that contributes the same currency,
# so upgrade paths stay in lockstep with the base values.
#
# Run once headless. Idempotency is the caller's responsibility — running it
# twice double-scales. Backup .tres files first.

extends SceneTree

const KeywordType := preload("res://scripts/data/keyword_type.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")

const BURN_MULT: float = 1.5
const HEAL_MULT: float = 2.0
const SHIELD_MULT: float = 1.5

# Units only. Monsters intentionally excluded — PvE was already tuned hard
# before Stage 1, and scaling monster heal/shield/burn up would make it worse.
const DIRS: Array = ["res://data/units/"]


func _init() -> void:
	var total: int = 0
	var changed: int = 0
	for dir in DIRS:
		var files: Array = _list_tres(dir)
		for path in files:
			total += 1
			if _migrate_file(path):
				changed += 1
	print("== Stage-2 scaling done: %d files changed / %d total ==" % [changed, total])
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

	if ud.keywords.has(KeywordType.BURN):
		ud.keyword_values[KeywordType.BURN] = _scale(
			int(ud.keyword_values.get(KeywordType.BURN, 0)), BURN_MULT)
	if ud.keywords.has(KeywordType.HEALING):
		ud.keyword_values[KeywordType.HEALING] = _scale(
			int(ud.keyword_values.get(KeywordType.HEALING, 0)), HEAL_MULT)
	if ud.keywords.has(KeywordType.SHIELD):
		ud.keyword_values[KeywordType.SHIELD] = _scale(
			int(ud.keyword_values.get(KeywordType.SHIELD, 0)), SHIELD_MULT)

	for eff in ud.active_effects:
		_scale_ability_effect(eff)
	for eff in ud.passive_effects:
		_scale_ability_effect(eff)
	for pd in ud.extra_passives:
		if pd == null:
			continue
		for eff in pd.effects:
			_scale_ability_effect(eff)

	for entry in ud.level_rewards:
		if entry == null:
			continue
		for r: LevelReward in entry.rewards:
			_scale_level_reward(r)

	var err := ResourceSaver.save(ud, path)
	if err != OK:
		push_error("Save failed for %s: %d" % [path, err])
		return false
	return true


func _scale_ability_effect(eff: AbilityEffectData) -> void:
	if eff == null:
		return
	if eff.value_from_caster_stat != "" or eff.value_from_ctx_target_stat != "":
		return
	match eff.effect:
		AbilityEffectData.Effect.KEYWORD_APPLY:
			if eff.keyword == KeywordType.BURN:
				eff.value = _scale(eff.value, BURN_MULT)
			elif eff.keyword == KeywordType.HEALING:
				eff.value = _scale(eff.value, HEAL_MULT)
			elif eff.keyword == KeywordType.SHIELD:
				eff.value = _scale(eff.value, SHIELD_MULT)
		AbilityEffectData.Effect.STAT_BONUS:
			match eff.stat:
				"burn":    eff.value = _scale(eff.value, BURN_MULT)
				"healing": eff.value = _scale(eff.value, HEAL_MULT)
				"shield":  eff.value = _scale(eff.value, SHIELD_MULT)


func _scale_level_reward(r: LevelReward) -> void:
	if r == null:
		return
	match r.type:
		"STAT_BONUS":
			match r.stat:
				"burn":    r.value = _scale(r.value, BURN_MULT)
				"healing": r.value = _scale(r.value, HEAL_MULT)
				"shield":  r.value = _scale(r.value, SHIELD_MULT)
		"KEYWORD_UPGRADE":
			match r.keyword:
				"BURN":    r.value = _scale(r.value, BURN_MULT)
				"HEALING": r.value = _scale(r.value, HEAL_MULT)
				"SHIELD":  r.value = _scale(r.value, SHIELD_MULT)
		"KEYWORD_ADD":
			match r.keyword:
				"BURN":    r.value = _scale(r.value, BURN_MULT)
				"HEALING": r.value = _scale(r.value, HEAL_MULT)
				"SHIELD":  r.value = _scale(r.value, SHIELD_MULT)
		"ABILITY_UNLOCK", "ACTION_DAMAGE_MOD_ADD", "ACTION_DAMAGE_MOD_REPLACE", "EXTRA_PASSIVE_UNLOCK":
			for eff: AbilityEffectData in r.ability_effects:
				_scale_ability_effect(eff)
		# ABILITY_UPGRADE: same caveat as Stage-1 — we can't know which keyword
		# the underlying ability uses without re-resolving the unit's effective
		# slot. Leave the delta untouched; ABILITY_UPGRADEs in the roster mostly
		# target DAMAGE, which Stage-1 already handled.


func _scale(v: int, mult: float) -> int:
	if v == 0:
		return 0
	return int(round(float(v) * mult))
