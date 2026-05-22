class_name UnitLevelHandler
extends RefCounted

const LevelReward := preload("res://scripts/data/unit_level_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const RoleType := preload("res://scripts/data/role_type.gd")


static func base_hp_per_level(role: int) -> int:
	match role:
		RoleType.TANK:     return 20
		RoleType.FIGHTER:  return 15
		RoleType.ASSASSIN: return 12
		RoleType.SUPPORT:  return 10
		RoleType.CARRY:    return 10
	return 10


# Applies a single LevelReward to a SimChampion. Pure Schicht-1 logic,
# no autoload access.
static func apply_reward(reward: LevelReward, champion: SimChampion) -> void:
	if reward == null or champion == null:
		return
	match reward.type:
		"STAT_BONUS":
			_apply_stat(champion, reward.stat, reward.value)
		"STAT_BONUS_PCT":
			var base: int = _read_stat(champion, reward.stat)
			var delta: int = int(round(float(base) * float(reward.value) / 100.0))
			_apply_stat(champion, reward.stat, delta)
		"KEYWORD_ADD":
			var kw_id: int = _keyword_id(reward.keyword)
			if kw_id < 0:
				return
			if champion.keywords.size() >= 2:
				return
			if kw_id in champion.keywords:
				return
			champion.keywords.append(kw_id)
			champion.keyword_values[kw_id] = reward.value
		"KEYWORD_UPGRADE":
			var kw_id: int = _keyword_id(reward.keyword)
			if kw_id < 0:
				return
			if not champion.keyword_values.has(kw_id):
				return
			champion.keyword_values[kw_id] += reward.value
		"ABILITY_UNLOCK":
			if reward.ability_effects.is_empty():
				return
			if reward.ability_is_active:
				champion.active_effects = reward.ability_effects.duplicate(true)
			else:
				champion.passive_trigger = reward.ability_trigger
				champion.passive_trigger_param = reward.ability_trigger_param
				champion.passive_effects = reward.ability_effects.duplicate(true)
		"ABILITY_UPGRADE":
			_upgrade_ability(champion, reward.value)
		"ACTION_DAMAGE_MOD_ADD":
			if reward.ability_effects.is_empty():
				return
			for eff in reward.ability_effects:
				champion.action_damage_mods.append(eff)
		"ACTION_DAMAGE_MOD_REPLACE":
			# Replaces an existing mod at index `value` with reward.ability_effects[0].
			# Used for "raise threshold at higher level" patterns (Lastblood Lv 8).
			if reward.ability_effects.is_empty():
				return
			var idx: int = reward.value
			if idx < 0 or idx >= champion.action_damage_mods.size():
				return
			champion.action_damage_mods[idx] = reward.ability_effects[0]
		"EXTRA_PASSIVE_UNLOCK":
			# Appends a PassiveData built from reward.ability_trigger +
			# ability_trigger_param + ability_effects to champion.extra_passives.
			if reward.ability_effects.is_empty():
				return
			var PassiveDataLocal := preload("res://scripts/data/passive_data.gd")
			var pd: Resource = PassiveDataLocal.new()
			pd.trigger = reward.ability_trigger
			pd.trigger_param = reward.ability_trigger_param
			var typed: Array[Resource] = []
			typed.assign(reward.ability_effects)
			pd.effects = typed
			champion.extra_passives.append(pd)


static func _keyword_id(name: String) -> int:
	match name:
		"DAMAGE":  return KeywordType.DAMAGE
		"BURN":    return KeywordType.BURN
		"POISON":  return KeywordType.POISON
		"STUN":    return KeywordType.STUN
		"SLOW":    return KeywordType.SLOW
		"HEALING": return KeywordType.HEALING
		"HASTE":   return KeywordType.HASTE
		"SHIELD":  return KeywordType.SHIELD
	return -1


# ── Stat helpers (mirror AbilityHandler's behaviour) ────────────────────────

static func _apply_stat(c: SimChampion, stat: String, delta: int) -> void:
	match stat:
		"hp":
			c.max_hp += delta
			c.hp = maxi(c.hp + delta, 0)
		"damage":
			var current: int = c.keyword_values.get(KeywordType.DAMAGE, 0)
			c.keyword_values[KeywordType.DAMAGE] = current + delta
		"action_cooldown_ticks":
			c.action_cooldown_ticks = maxi(c.action_cooldown_ticks + delta,
					SimChampion.MIN_ACTION_COOLDOWN_TICKS)
		"attack_range":
			c.attack_range = maxi(c.attack_range + delta, 1)
			c.allow_diagonal_attacks = c.attack_range > 1
		"crit_chance":
			c.crit_chance = clampi(c.crit_chance + delta, 0, 100)
		"crit_damage_pct":
			c.crit_damage_pct = maxi(c.crit_damage_pct + delta, 100)
		"action_targets":
			c.action_targets = maxi(c.action_targets + delta, 1)
		"kill_multiplier_pct":
			c.kill_multiplier_pct = maxi(c.kill_multiplier_pct + delta, 0)
		"damage_scale_percent":
			c.damage_scale_percent = maxi(c.damage_scale_percent + delta, 0)
		"crit_chance_while_hasted":
			c.crit_chance_while_hasted = clampi(c.crit_chance_while_hasted + delta, 0, 100)
		"crit_chance_while_shielded":
			c.crit_chance_while_shielded = clampi(c.crit_chance_while_shielded + delta, 0, 100)
		_:
			# Generic keyword-value stat (burn, poison, healing, etc.)
			var kw: int = _stat_to_keyword(stat)
			if kw >= 0:
				var cur: int = c.keyword_values.get(kw, 0)
				c.keyword_values[kw] = maxi(cur + delta, 0)


static func _read_stat(c: SimChampion, stat: String) -> int:
	match stat:
		"hp":
			return c.max_hp
		"damage":
			return c.keyword_values.get(KeywordType.DAMAGE, 0)
		"action_cooldown_ticks":
			return c.action_cooldown_ticks
		"attack_range":
			return c.attack_range
		"crit_chance":
			return c.crit_chance
		"crit_damage_pct":
			return c.crit_damage_pct
		"action_targets":
			return c.action_targets
		"kill_multiplier_pct":
			return c.kill_multiplier_pct
		"damage_scale_percent":
			return c.damage_scale_percent
		"crit_chance_while_hasted":
			return c.crit_chance_while_hasted
		"crit_chance_while_shielded":
			return c.crit_chance_while_shielded
	var kw: int = _stat_to_keyword(stat)
	if kw >= 0:
		return c.keyword_values.get(kw, 0)
	return 0


static func _stat_to_keyword(stat: String) -> int:
	match stat:
		"burn":    return KeywordType.BURN
		"poison":  return KeywordType.POISON
		"stun":    return KeywordType.STUN
		"slow":    return KeywordType.SLOW
		"healing": return KeywordType.HEALING
		"haste":   return KeywordType.HASTE
		"shield":  return KeywordType.SHIELD
	return -1


# Deep-copies the active (or passive if no active) effects so per-instance
# upgrades don't mutate the shared .tres resource. Adds value_delta to every
# effect's value.
static func _upgrade_ability(c: SimChampion, value_delta: int) -> void:
	var source: Array = []
	var slot: String = ""
	if not c.active_effects.is_empty():
		source = c.active_effects
		slot = "active"
	elif not c.passive_effects.is_empty():
		source = c.passive_effects
		slot = "passive"
	if source.is_empty():
		return
	var duped: Array = []
	for eff_res in source:
		var ef: AbilityEffectData = eff_res.duplicate(true)
		ef.value += value_delta
		duped.append(ef)
	if slot == "active":
		c.active_effects = duped
	else:
		c.passive_effects = duped
