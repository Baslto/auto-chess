class_name TooltipBuilder
extends RefCounted

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

const HUD_GOLD := "Wird im Shop für Units, Reroll und XP ausgegeben."
const HUD_PRESTIGE := "Verloren bei PvP-Niederlage (Rundennummer wird abgezogen). Bei 0 endet der Run."
const HUD_WINS := "Gesammelt durch PvP-Siege. 10 Wins gewinnen den Run."
const HUD_ROUND := "Aktuelle Runde. PvE-Runden bei 1, 2 und ab 6 jede 3."
const HUD_LEVEL := "Spieler-Level. Je höher, desto seltenere Units im Shop."


# Builds the multi-line tooltip text for a unit (used on UnitVisual, BenchSlot,
# ShopSlot). `current_level` of 0 or 1 hides the "Lvl N" suffix.
# `xp_in_level`/`xp_to_next` are optional — when both >= 0, the level header
# also shows progress as "XP M/N".
static func unit_block(unit_data: UnitData, current_level: int = 0,
		xp_in_level: int = -1, xp_to_next: int = -1) -> String:
	if unit_data == null:
		return ""
	var lines: PackedStringArray = []

	# Header: "Name (Rarity) — Lvl N · XP M/T"
	var header: String = unit_data.display_name
	header += " (%s)" % _rarity_name(unit_data.rarity)
	if current_level > 1:
		header += " — Lvl %d" % current_level
		if xp_in_level >= 0 and xp_to_next > 0:
			header += " · XP %d/%d" % [xp_in_level, xp_to_next]
	elif xp_in_level >= 0 and xp_to_next > 0:
		header += " — Lvl 1 · XP %d/%d" % [xp_in_level, xp_to_next]
	lines.append(header)

	# Stats: "ROLE · HP N · CD N · Range N · Threat N"
	var stat_parts: PackedStringArray = [
		_role_name(unit_data.role),
		"HP %d" % unit_data.max_hp,
		"CD %ss" % _fmt_sec(float(unit_data.effective_cooldown_ticks()) / 20.0),
		"Range %d" % unit_data.attack_range,
		"Threat %d" % unit_data.base_threat,
	]
	lines.append(" · ".join(stat_parts))

	# Action damage scaling (M18): for units like Lifewall whose action damage
	# is derived from a caster stat. Flat keyword_values[DAMAGE] addiert sich
	# zur Skalierung (z. B. Buffs auf HP-skalierte Units).
	if unit_data.damage_from_caster_stat != "" and unit_data.damage_scale_percent > 0:
		var scale_part: String = "%d%% × %s" \
				% [unit_data.damage_scale_percent,
					_caster_stat_label(unit_data.damage_from_caster_stat)]
		var flat_dmg: int = int(unit_data.keyword_values.get(KeywordType.DAMAGE, 0))
		if flat_dmg > 0:
			lines.append("Action DMG: %d + %s" % [flat_dmg, scale_part])
		else:
			lines.append("Action DMG: %s" % scale_part)

	# Keywords (skip DAMAGE label when scaling is set — der Wert steht bereits
	# in der "Action DMG"-Zeile darüber).
	if not unit_data.keywords.is_empty():
		var kw_parts: PackedStringArray = []
		for kw in unit_data.keywords:
			if kw == KeywordType.DAMAGE and unit_data.damage_from_caster_stat != "":
				continue
			var v: int = int(unit_data.keyword_values.get(kw, 0))
			kw_parts.append("%s(%d)" % [_keyword_name(kw), v])
		if not kw_parts.is_empty():
			lines.append("Keywords: " + " + ".join(kw_parts))

	# Multi-target (M15)
	if unit_data.action_targets > 1:
		lines.append("Action Targets: %d" % unit_data.action_targets)

	# Targeting (only when non-default)
	if unit_data.target_mode != TargetMode.HIGHEST_THREAT:
		lines.append("Targeting (enemies): " + _target_mode_name(unit_data.target_mode))
	if unit_data.ally_target_mode != TargetMode.LOWEST_HP_PCT:
		lines.append("Targeting (allies): " + _target_mode_name(unit_data.ally_target_mode))

	# Crit-System (M14 + conditional)
	if unit_data.crit_chance > 0 or unit_data.crit_chance_while_hasted > 0 \
			or unit_data.crit_chance_while_shielded > 0:
		var crit_parts: PackedStringArray = []
		if unit_data.crit_chance > 0:
			crit_parts.append("%d%%" % unit_data.crit_chance)
		if unit_data.crit_chance_while_hasted > 0:
			crit_parts.append("+%d%% while Hasted" % unit_data.crit_chance_while_hasted)
		if unit_data.crit_chance_while_shielded > 0:
			crit_parts.append("+%d%% while Shielded" % unit_data.crit_chance_while_shielded)
		var crit_line: String = "Crit Chance: " + ", ".join(crit_parts)
		if unit_data.crit_damage_pct != 200:
			crit_line += " · Crit-DMG ×%.2f" % (float(unit_data.crit_damage_pct) / 100.0)
		lines.append(crit_line)

	# Kill multiplier (M24)
	if unit_data.kill_multiplier_pct != 100:
		lines.append("Kill-Multiplier ×%.2f" % (float(unit_data.kill_multiplier_pct) / 100.0))

	# Conditional action-damage mods (M20)
	if not unit_data.action_damage_mods.is_empty():
		for mod_res in unit_data.action_damage_mods:
			var m: AbilityEffectData = mod_res
			if m == null: continue
			lines.append("Conditional: +%d%% DMG %s" % [m.value, _condition_suffix(m)])

	if not unit_data.passive_effects.is_empty():
		lines.append("Passive: " + ability_description(
				unit_data.passive_trigger, unit_data.passive_trigger_param,
				unit_data.passive_effects))

	# Extra passives (M-extra)
	if not unit_data.extra_passives.is_empty():
		for pd in unit_data.extra_passives:
			if pd == null: continue
			lines.append("Passive: " + ability_description(
					pd.trigger, pd.trigger_param, pd.effects))

	if not unit_data.active_effects.is_empty():
		var prefix := "Active"
		if unit_data.mana_cost > 0:
			prefix = "Active (%d Mana)" % unit_data.mana_cost
		lines.append(prefix + ": " + ability_description(
				AbilityTrigger.MANA_FULL, 0.0, unit_data.active_effects))

	return "\n".join(lines)


# Produces a short status tooltip for a battle-status keyword and current value.
static func status_block(keyword: int, stacks: int) -> String:
	match keyword:
		KeywordType.BURN:
			return ("Burn — %d Stacks\n"
				+ "1 Stack = 1 Schaden pro 10 Ticks (gegen HP).\n"
				+ "Verdoppelt gegen Shield. Decay -5%%/Tick.") % stacks
		KeywordType.POISON:
			return ("Poison — %d Stacks\n"
				+ "1 Stack = 1 Schaden pro 15 Ticks.\n"
				+ "Ignoriert Shield. Kein Decay.") % stacks
		KeywordType.STUN:
			return ("Stun — %d Ticks\n"
				+ "Unit kann nicht handeln, Cooldown ist eingefroren.") % stacks
		KeywordType.SLOW:
			return "Slow aktiv\nNächste Aktion verzögert."
		KeywordType.SHIELD:
			return ("Shield — %d\n"
				+ "Absorbiert Schaden vor HP. Burn macht doppelten Shield-Schaden.") % stacks
		KeywordType.HEALING:
			return "Healing\nSofortige Heilung; reduziert Burn/Poison-Stacks."
		KeywordType.HASTE:
			return "Haste\nReduziert nächsten Cooldown."
		KeywordType.DAMAGE:
			return "Damage\nDirekter Schaden. Trifft Shield vor HP."
	return ""


static func ability_description(trigger: int, trigger_param: float, effects: Array) -> String:
	if effects.is_empty():
		return ""
	var trigger_label: String = _trigger_name(trigger)
	if trigger == AbilityTrigger.EVERY_N_TICKS and trigger_param > 0.0:
		trigger_label += "(%ss)" % _fmt_sec(trigger_param)
	elif trigger == AbilityTrigger.ON_DAMAGE_THRESHOLD and trigger_param > 0.0:
		trigger_label += "(every %d dmg)" % int(round(trigger_param))
	elif trigger == AbilityTrigger.ON_ACTION_THRESHOLD and trigger_param > 0.0:
		trigger_label += "(every %d actions)" % int(round(trigger_param))
	elif trigger == AbilityTrigger.ON_HIT_THRESHOLD and trigger_param > 0.0:
		trigger_label += "(every %d hits)" % int(round(trigger_param))
	var effect_parts: PackedStringArray = []
	for ef_res in effects:
		var ef: AbilityEffectData = ef_res
		effect_parts.append(_effect_description(ef))
	return "%s → %s" % [trigger_label, " + ".join(effect_parts)]


# ── Internal label maps ─────────────────────────────────────────────────────

static func _rarity_name(rarity: int) -> String:
	match rarity:
		RarityType.COMMON:    return "Common"
		RarityType.UNCOMMON:  return "Uncommon"
		RarityType.RARE:      return "Rare"
		RarityType.ULTRA:     return "Ultra"
		RarityType.LEGENDARY: return "Legendary"
		-1:                   return "Monster"
	return "?"

static func _role_name(role: int) -> String:
	match role:
		RoleType.TANK:     return "TANK"
		RoleType.FIGHTER:  return "FIGHTER"
		RoleType.CARRY:    return "CARRY"
		RoleType.SUPPORT:  return "SUPPORT"
		RoleType.ASSASSIN: return "ASSASSIN"
	return "?"

static func _keyword_name(kw: int) -> String:
	match kw:
		KeywordType.DAMAGE:  return "DAMAGE"
		KeywordType.BURN:    return "BURN"
		KeywordType.POISON:  return "POISON"
		KeywordType.STUN:    return "STUN"
		KeywordType.SLOW:    return "SLOW"
		KeywordType.HEALING: return "HEAL"
		KeywordType.HASTE:   return "HASTE"
		KeywordType.SHIELD:  return "SHIELD"
	return "?"

static func _target_mode_name(tm: int) -> String:
	match tm:
		TargetMode.HIGHEST_THREAT: return "HIGHEST_THREAT"
		TargetMode.LOWEST_THREAT:  return "LOWEST_THREAT"
		TargetMode.LOWEST_HP:      return "LOWEST_HP"
		TargetMode.LOWEST_HP_PCT:  return "LOWEST_HP_PCT"
		TargetMode.NEAREST:        return "NEAREST"
		TargetMode.RANDOM:         return "RANDOM"
		TargetMode.LOWEST_MAX_HP:  return "LOWEST_MAX_HP"
		TargetMode.HIGHEST_DAMAGE: return "HIGHEST_DAMAGE"
		TargetMode.SELF:           return "SELF"
	return "?"

static func _trigger_name(trigger: int) -> String:
	match trigger:
		AbilityTrigger.MANA_FULL:                return "MANA_FULL"
		AbilityTrigger.COMBAT_START:             return "COMBAT_START"
		AbilityTrigger.ON_ACTION:                return "ON_ACTION"
		AbilityTrigger.ON_HIT_RECEIVED:          return "ON_HIT_RECEIVED"
		AbilityTrigger.ON_HEAL_RECEIVED:         return "ON_HEAL_RECEIVED"
		AbilityTrigger.ON_ALLY_HEALED:           return "ON_ALLY_HEALED"
		AbilityTrigger.ON_KILL:                  return "ON_KILL"
		AbilityTrigger.ON_ALLY_DEATH:            return "ON_ALLY_DEATH"
		AbilityTrigger.ON_DEATH:                 return "ON_DEATH"
		AbilityTrigger.EVERY_N_TICKS:            return "EVERY_N_TICKS"
		AbilityTrigger.ON_SHIELD_RECEIVED:       return "ON_SHIELD_RECEIVED"
		AbilityTrigger.ON_CRIT:                  return "ON_CRIT"
		AbilityTrigger.ON_ALLY_CRIT:             return "ON_ALLY_CRIT"
		AbilityTrigger.ON_DAMAGE:                return "ON_DAMAGE"
		AbilityTrigger.ON_HEAL_ACTION:           return "ON_HEAL_ACTION"
		AbilityTrigger.ON_SHIELD_BREAK:          return "ON_SHIELD_BREAK"
		AbilityTrigger.ON_SHIELD_GIVEN:          return "ON_SHIELD_GIVEN"
		AbilityTrigger.ON_BURN_DEALT:            return "ON_BURN_DEALT"
		AbilityTrigger.ON_POISON_DEALT:          return "ON_POISON_DEALT"
		AbilityTrigger.ON_SLOW_APPLIED:          return "ON_SLOW_APPLIED"
		AbilityTrigger.ON_STUN_APPLIED:          return "ON_STUN_APPLIED"
		AbilityTrigger.ON_ALLY_HASTED:           return "ON_ALLY_HASTED"
		AbilityTrigger.ON_ANY_ENEMY_STUNNED:     return "ON_ANY_ENEMY_STUNNED"
		AbilityTrigger.ON_DAMAGE_THRESHOLD:      return "ON_DAMAGE_THRESHOLD"
		AbilityTrigger.ON_ANY_ALLY_HEALED:       return "ON_ANY_ALLY_HEALED"
		AbilityTrigger.ON_ACTION_THRESHOLD:      return "ON_ACTION_THRESHOLD"
		AbilityTrigger.ON_ANY_ALLY_SHIELDED:     return "ON_ANY_ALLY_SHIELDED"
		AbilityTrigger.ON_ANY_ALLY_DAMAGE_DEALT: return "ON_ANY_ALLY_DAMAGE_DEALT"
		AbilityTrigger.ON_HIT_THRESHOLD:         return "ON_HIT_THRESHOLD"
	return "?"

static func _target_label(target: int, target_param: int) -> String:
	match target:
		AbilityEffectData.Target.SELF:                          return "sich selbst"
		AbilityEffectData.Target.ALL_ALLIES:                    return "alle Verbündeten"
		AbilityEffectData.Target.ALL_ENEMIES:                   return "alle Feinde"
		AbilityEffectData.Target.TARGET_CONTEXT:                return "Kontext-Ziel"
		AbilityEffectData.Target.TARGET_ALLY:                   return "schwächsten Verbündeten"
		AbilityEffectData.Target.NEAREST_N:                     return "%d nächste Feinde" % target_param
		AbilityEffectData.Target.ENEMIES_IN_RANGE:              return "Feinde in Reichweite %d" % target_param
		AbilityEffectData.Target.ALLIES_IN_RANGE:               return "Verbündete in Reichweite %d" % target_param
		AbilityEffectData.Target.TARGET_ALLY_HIGHEST_HP:        return "stärksten Verbündeten"
		AbilityEffectData.Target.TARGET_ALLY_MOST_TARGETED:     return "meist-angegriffenen Verbündeten"
		AbilityEffectData.Target.TARGET_ALLY_HIGHEST_DAMAGE:    return "DMG-stärksten Verbündeten"
		AbilityEffectData.Target.TARGET_N_ALLIES_HIGHEST_DAMAGE: return "%d DMG-stärkste Verbündete" % target_param
		AbilityEffectData.Target.TARGET_N_ALLIES_LOWEST_HP:     return "%d schwächste Verbündete" % target_param
		AbilityEffectData.Target.RANDOM_ENEMIES:                return "%d zufällige Feinde" % target_param
		AbilityEffectData.Target.RANDOM_ALLIES:                 return "%d zufällige Verbündete" % target_param
		AbilityEffectData.Target.HIGHEST_N_THREAT:              return "%d Feinde mit höchstem Threat" % target_param
	return "?"

static func _effect_description(ef: AbilityEffectData) -> String:
	var target_part: String = _target_label(ef.target, ef.target_param)
	var condition_suffix: String = _condition_suffix(ef)

	match ef.effect:
		AbilityEffectData.Effect.STAT_BONUS:
			var unit: String = "%" if ef.stat_is_percent else ""
			var dur: String = ""
			if ef.duration_seconds > 0.0:
				dur = " für %ss" % _fmt_sec(ef.duration_seconds)
			var perm_tag: String = " (run-perm)" if ef.is_run_permanent else ""
			var value_str: String
			if ef.value_from_ctx_target_stat != "":
				value_str = "+%d%% × ctx %s" \
					% [ef.value_scale_percent, _caster_stat_label(ef.value_from_ctx_target_stat)]
			elif ef.value_from_caster_stat != "":
				value_str = "+%d%% × %s" \
					% [ef.value_scale_percent, _caster_stat_label(ef.value_from_caster_stat)]
			else:
				var sign: String = "+" if ef.value >= 0 else ""
				value_str = "%s%d%s" % [sign, ef.value, unit]
			return "%s %s auf %s%s%s%s" \
				% [value_str, ef.stat, target_part, dur, perm_tag, condition_suffix]
		AbilityEffectData.Effect.KEYWORD_APPLY:
			var kw_label: String = _keyword_name(ef.keyword)
			if ef.value_from_ctx_target_stat != "":
				return "%s [%d%% × ctx %s] auf %s%s" \
					% [kw_label, ef.value_scale_percent,
						_caster_stat_label(ef.value_from_ctx_target_stat),
						target_part, condition_suffix]
			elif ef.value_from_caster_stat != "":
				return "%s [%d%% × %s] auf %s%s" \
					% [kw_label, ef.value_scale_percent,
						_caster_stat_label(ef.value_from_caster_stat),
						target_part, condition_suffix]
			return "%s(%d) auf %s%s" \
				% [kw_label, ef.value, target_part, condition_suffix]
		AbilityEffectData.Effect.ACTION_DAMAGE_MULT:
			return "Action-DMG ×%.2f%s" \
				% [1.0 + float(ef.value) / 100.0, condition_suffix]
		AbilityEffectData.Effect.KEYWORD_MULTIPLY:
			return "%s ×%.2f auf %s%s" \
				% [_keyword_name(ef.keyword), float(ef.value) / 100.0,
					target_part, condition_suffix]
		AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE:
			return "%s Stacks ×%d als DMG (consume) auf %s%s" \
				% [_keyword_name(ef.keyword), ef.value, target_part, condition_suffix]
		AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE:
			return "Eigener Shield ×%d%% als DMG auf %s%s" \
				% [ef.value, target_part, condition_suffix]
		AbilityEffectData.Effect.TARGET_MODE_SET:
			return "Targeting → %s auf %s" % [_target_mode_name(ef.value), target_part]
		AbilityEffectData.Effect.CDR_APPLY:
			return "CDR %ss auf %s%s" \
				% [_fmt_sec(float(ef.value) / 20.0), target_part, condition_suffix]
		AbilityEffectData.Effect.NEXT_N_ACTIONS_DAMAGE_MULT:
			return "Nächste %d Actions: DMG ×%.2f" \
				% [ef.target_param, 1.0 + float(ef.value) / 100.0]
		AbilityEffectData.Effect.CRIT_GUARANTEED_CHARGES_ADD:
			return "+%d garantierte Crits auf %s" % [ef.value, target_part]
	return "?"


# Composes a condition suffix from all the per-effect condition fields. Returns
# empty string if no conditions are set.
static func _condition_suffix(ef: AbilityEffectData) -> String:
	var parts: PackedStringArray = []
	if ef.condition_keyword >= 0:
		parts.append("Ziel hat ≥%d %s" \
			% [ef.condition_value_min, _keyword_name(ef.condition_keyword)])
	if ef.condition_ctx_keyword >= 0:
		parts.append("ctx hat ≥%d %s" \
			% [ef.condition_ctx_value_min, _keyword_name(ef.condition_ctx_keyword)])
	if ef.condition_self_hp_pct_below >= 0:
		parts.append("HP < %d%%" % ef.condition_self_hp_pct_below)
	if ef.condition_self_has_shield == 1:
		parts.append("self shielded")
	elif ef.condition_self_has_shield == -1:
		parts.append("self unshielded")
	if ef.condition_self_hasted == 1:
		parts.append("self hasted")
	elif ef.condition_self_hasted == -1:
		parts.append("self not hasted")
	if ef.condition_target_stunned == 1:
		parts.append("Ziel stunned")
	elif ef.condition_target_stunned == -1:
		parts.append("Ziel nicht stunned")
	if ef.condition_target_slowed == 1:
		parts.append("Ziel slowed")
	elif ef.condition_target_slowed == -1:
		parts.append("Ziel nicht slowed")
	if parts.is_empty():
		return ""
	return " (wenn " + ", ".join(parts) + ")"


# Maps caster_stat IDs to short labels.
static func _caster_stat_label(stat: String) -> String:
	match stat:
		"shield_current":      return "aktueller Shield"
		"hp_current":          return "aktuelle HP"
		"max_hp":              return "max HP"
		"mana_current":        return "aktuelles Mana"
		"total_damage_dealt":  return "total DMG dealt"
		"total_actions_taken": return "total Actions"
		"kill_count":          return "Kills"
		"kill_damage_total":   return "Kill-DMG total"
		"damage":              return "DMG-Wert"
		"burn":                return "BURN-Wert"
		"poison":              return "POISON-Wert"
		"healing":             return "HEAL-Wert"
		"shield":              return "SHIELD-Wert"
	return stat


static func _fmt_sec(s: float) -> String:
	return ("%.2f" % snappedf(s, 0.01)).rstrip("0").rstrip(".")
