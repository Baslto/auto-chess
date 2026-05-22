class_name AbilityHandler
extends RefCounted

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const ActiveModifier := preload("res://scripts/battle/active_modifier.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")


# Fires an ability given its effects array and a stable ability_id string
# (used to key ActiveModifiers). Iterates each AbilityEffectData entry,
# resolves its targets, applies STAT_BONUS or KEYWORD_APPLY. Returns BattleEvents.
func fire(
		effects: Array,
		ability_id: String,
		caster: SimChampion,
		allies: Array,
		enemies: Array,
		tick: int = 0,
		ctx_target: SimChampion = null
) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	if effects.is_empty():
		return events

	var all_target_ids: Array[String] = []

	for ed_res in effects:
		var ed: AbilityEffectData = ed_res
		# M20 — self-conditions gate the entire effect; ctx-keyword check added.
		if not _self_conditions_met(ed, caster, ctx_target):
			continue
		var targets: Array = _resolve_targets(ed, caster, allies, enemies, ctx_target)
		if ed.condition_keyword >= 0:
			targets = _filter_by_condition(targets, ed.condition_keyword, ed.condition_value_min)
		# M20 — additional target-state filters.
		if ed.condition_target_stunned != 0:
			targets = targets.filter(func(t: SimChampion) -> bool:
				return _bool_match(t.stun_remaining > 0, ed.condition_target_stunned))
		if ed.condition_target_slowed != 0:
			targets = targets.filter(func(t: SimChampion) -> bool:
				return _bool_match(t.slow_active_value > 0, ed.condition_target_slowed))
		# M41a — Theme filters. Drop targets missing the required theme tag.
		# condition_target_theme is checked against all resolved targets;
		# condition_ally_theme is treated as a synonym at the filter layer
		# (semantic difference is documentation-only — both filter by themes-array
		# membership). Empty string disables the filter.
		if ed.condition_target_theme != "":
			var t_theme: String = ed.condition_target_theme
			targets = targets.filter(func(t: SimChampion) -> bool:
				return t.themes.has(t_theme))
		if ed.condition_ally_theme != "":
			var a_theme: String = ed.condition_ally_theme
			targets = targets.filter(func(t: SimChampion) -> bool:
				return t.themes.has(a_theme))

		for t in targets:
			if not (t.id in all_target_ids):
				all_target_ids.append(t.id)
			match ed.effect:
				AbilityEffectData.Effect.STAT_BONUS:
					var stat_ev: BattleEvent = _apply_stat_bonus(
							ed, ability_id, t, caster.tick_scale, tick,
							caster.id, ctx_target)
					if stat_ev != null:
						events.append(stat_ev)
				AbilityEffectData.Effect.KEYWORD_APPLY:
					if ed.keyword < 0:
						continue
					var v: int = _resolve_keyword_value(ed, caster, ctx_target)
					# Scale tick-typed ability values so they keep relative
					# strength to scaled unit cooldowns/keyword durations.
					if ed.keyword == KeywordType.STUN \
							or ed.keyword == KeywordType.SLOW \
							or ed.keyword == KeywordType.HASTE:
						v = v * caster.tick_scale
					var r: Dictionary = caster.apply_keyword(ed.keyword, v, t)
					events.append(_make_keyword_apply_event(tick, caster.id, r))
				AbilityEffectData.Effect.KEYWORD_MULTIPLY:
					if ed.keyword < 0:
						continue
					var before: int = t.get_keyword_stacks(ed.keyword)
					var after: int = int(round(float(before) * float(ed.value) / 100.0))
					t.set_keyword_stacks(ed.keyword, after)
					events.append(_make_stack_event(tick, caster.id,
							ed.keyword, t.id, after))
				AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE:
					if ed.keyword < 0:
						continue
					var stacks: int = t.get_keyword_stacks(ed.keyword)
					if stacks <= 0:
						continue
					var dmg: int = stacks * ed.value
					t.set_keyword_stacks(ed.keyword, 0)
					var hp_before: int = t.hp
					var sh_before: int = t.shield
					t.take_damage(dmg, ed.keyword == KeywordType.POISON)
					var dealt: int = (hp_before - t.hp) + (sh_before - t.shield)
					events.append(_make_damage_event(tick, caster.id, t.id, dealt, t.hp))
				AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE:
					if caster.shield <= 0:
						continue
					var sd: int = int(round(float(caster.shield) * float(ed.value) / 100.0))
					var hp_before2: int = t.hp
					var sh_before2: int = t.shield
					t.take_damage(sd)
					var dealt2: int = (hp_before2 - t.hp) + (sh_before2 - t.shield)
					events.append(_make_damage_event(tick, caster.id, t.id, dealt2, t.hp))
				AbilityEffectData.Effect.ACTION_DAMAGE_MULT:
					# No-op here: ACTION_DAMAGE_MULT is evaluated by BattleSimulation
					# during the action's DAMAGE keyword (see _apply_action_damage_mods).
					pass
				AbilityEffectData.Effect.TARGET_MODE_SET:
					# value = new TargetMode enum int. Setter applies once per target.
					t.target_mode = ed.value
				AbilityEffectData.Effect.NEXT_N_ACTIONS_DAMAGE_MULT:
					t.next_actions_damage_mult = 100 + ed.value
					t.next_actions_remaining = ed.target_param
				AbilityEffectData.Effect.CRIT_GUARANTEED_CHARGES_ADD:
					t.crit_guaranteed_charges += maxi(ed.value, 0)
				AbilityEffectData.Effect.CDR_APPLY:
					# Tick-typed value scales with caster's tick_scale.
					var cdr_v: int = ed.value * caster.tick_scale
					# Enforce min 1s between consecutive actions on the target:
					# floor = max(0, last_action_tick + MIN*target.tick_scale - tick).
					# Before the first action of a fight last_action_tick is far
					# negative so floor collapses to 0 (unrestricted).
					var min_floor: int = maxi(0, t.last_action_tick \
							+ SimChampion.MIN_ACTION_COOLDOWN_TICKS * t.tick_scale - tick)
					var before_cd: int = t.current_cooldown
					var new_cd: int = maxi(min_floor, before_cd - cdr_v)
					if new_cd > before_cd:
						new_cd = before_cd
					t.current_cooldown = new_cd
					var reduced: int = before_cd - new_cd
					if reduced > 0:
						var cdr_ev := BattleEvent.new()
						cdr_ev.type = BattleEvent.Type.STAT_BONUS
						cdr_ev.tick = tick
						cdr_ev.actor_id = caster.id
						cdr_ev.ability_id = ability_id
						cdr_ev.target_id = t.id
						cdr_ev.stat = "current_cooldown"
						cdr_ev.damage = -reduced
						events.append(cdr_ev)
		# After processing all targets, consume caster shield once for
		# SHIELD_CONSUME_AS_DAMAGE (regardless of target count).
		if ed.effect == AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE \
				and not targets.is_empty():
			caster.shield = 0

	var ability_ev := BattleEvent.new()
	ability_ev.type = BattleEvent.Type.ABILITY
	ability_ev.tick = tick
	ability_ev.actor_id = caster.id
	ability_ev.ability_id = ability_id
	ability_ev.targets = all_target_ids
	events.append(ability_ev)

	return events


func tick_modifiers(unit: SimChampion, tick: int) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	if unit.active_modifiers.is_empty():
		return events
	var i: int = 0
	while i < unit.active_modifiers.size():
		var m: ActiveModifier = unit.active_modifiers[i]
		m.remaining_ticks -= 1
		if m.remaining_ticks <= 0:
			_modify_stat(unit, m.stat, -m.value)
			unit.active_modifiers.remove_at(i)
			var ev := BattleEvent.new()
			ev.type = BattleEvent.Type.STAT_BONUS
			ev.tick = tick
			ev.actor_id = unit.id
			ev.target_id = unit.id
			ev.stat = m.stat
			ev.damage = -m.value
			events.append(ev)
		else:
			i += 1
	return events


# ── Target resolution ────────────────────────────────────────────────────────

func _resolve_targets(
		ed: AbilityEffectData,
		caster: SimChampion,
		allies: Array,
		enemies: Array,
		ctx_target: SimChampion
) -> Array:
	match ed.target:
		AbilityEffectData.Target.SELF:
			return [caster]
		AbilityEffectData.Target.ALL_ALLIES:
			return _alive(allies)
		AbilityEffectData.Target.ALL_ENEMIES:
			return _alive(enemies)
		AbilityEffectData.Target.TARGET_CONTEXT:
			if ctx_target != null and ctx_target.is_alive():
				return [ctx_target]
			return []
		AbilityEffectData.Target.TARGET_ALLY:
			var a: SimChampion = _lowest_hp(_alive(allies))
			return [a] if a != null else []
		AbilityEffectData.Target.TARGET_ALLY_HIGHEST_HP:
			var a: SimChampion = _highest_hp(_alive(allies))
			return [a] if a != null else []
		AbilityEffectData.Target.TARGET_ALLY_MOST_TARGETED:
			var a: SimChampion = _most_targeted(_alive(allies))
			return [a] if a != null else []
		AbilityEffectData.Target.NEAREST_N:
			return _nearest_n(caster, _alive(enemies), ed.target_param)
		AbilityEffectData.Target.ENEMIES_IN_RANGE:
			return _in_range(caster, _alive(enemies), ed.target_param)
		AbilityEffectData.Target.ALLIES_IN_RANGE:
			return _in_range(caster, _alive(allies), ed.target_param)
		AbilityEffectData.Target.TARGET_ALLY_HIGHEST_DAMAGE:
			var a: SimChampion = _highest_damage(_alive(allies))
			return [a] if a != null else []
		AbilityEffectData.Target.TARGET_N_ALLIES_HIGHEST_DAMAGE:
			return _n_highest_damage(_alive(allies), ed.target_param)
		AbilityEffectData.Target.TARGET_N_ALLIES_LOWEST_HP:
			return _n_lowest_hp(_alive(allies), ed.target_param)
		AbilityEffectData.Target.RANDOM_ENEMIES:
			return _random_n(caster, _alive(enemies), ed.target_param)
		AbilityEffectData.Target.RANDOM_ALLIES:
			return _random_n(caster, _alive(allies), ed.target_param)
		AbilityEffectData.Target.HIGHEST_N_THREAT:
			return _n_highest_threat(caster, _alive(enemies), ed.target_param)
	return []


func _filter_by_condition(targets: Array, condition_kw: int, min_value: int) -> Array:
	var out: Array = []
	for t in targets:
		if _get_keyword_stacks(t, condition_kw) >= min_value:
			out.append(t)
	return out


# M20 — evaluates self-state conditions on `ed` against `caster`. Returns true
# if all set conditions are satisfied (or none are set).
func _self_conditions_met(ed: AbilityEffectData, caster: SimChampion,
		ctx_target: SimChampion = null) -> bool:
	if ed.condition_self_hp_pct_below >= 0:
		var pct: float = (float(caster.hp) / float(maxi(caster.max_hp, 1))) * 100.0
		if pct >= float(ed.condition_self_hp_pct_below):
			return false
	if ed.condition_self_has_shield != 0:
		if not _bool_match(caster.shield > 0, ed.condition_self_has_shield):
			return false
	if ed.condition_self_hasted != 0:
		if not _bool_match(caster.hasted_remaining > 0, ed.condition_self_hasted):
			return false
	# ctx_target-keyword condition (M-extra) — e.g. "fire only if killed target
	# had burn stacks". Caller passes the trigger's ctx_target.
	if ed.condition_ctx_keyword >= 0:
		if ctx_target == null:
			return false
		if ctx_target.get_keyword_stacks(ed.condition_ctx_keyword) < ed.condition_ctx_value_min:
			return false
	# M41b — Generic counter threshold. When set, reads the stat via
	# _read_caster_dynamic_stat and gates the effect by min value.
	if ed.condition_self_counter != "":
		var counter_val: int = _read_caster_dynamic_stat(caster, ed.condition_self_counter)
		if counter_val < ed.condition_self_counter_min:
			return false
	return true


# Encodes the int-tristate convention: 1 = require true, -1 = require false,
# 0 = no requirement (true). Returns whether the actual `state` matches.
static func _bool_match(state: bool, requirement: int) -> bool:
	if requirement == 0:
		return true
	if requirement > 0:
		return state
	return not state


func _get_keyword_stacks(unit: SimChampion, kw: int) -> int:
	match kw:
		KeywordType.BURN:
			return unit.kw_burn_stacks
		KeywordType.POISON:
			return unit.kw_poison_stacks
		KeywordType.STUN:
			return unit.stun_remaining
		KeywordType.SHIELD:
			return unit.shield
	return 0


# ── STAT_BONUS ───────────────────────────────────────────────────────────────

func _apply_stat_bonus(ed: AbilityEffectData, ability_id: String,
		target: SimChampion, tick_scale: int = 1,
		tick: int = 0, caster_id: String = "",
		ctx_target: SimChampion = null) -> BattleEvent:
	var delta: int = _compute_delta(ed, target, ctx_target)
	if delta == 0:
		return null

	if ed.duration_seconds <= 0.0:
		_modify_stat(target, ed.stat, delta)
		# Queue run-permanent grant if requested and target is managed (M17b).
		if ed.is_run_permanent and target.instance_id >= 0:
			target.pending_permanent_grants.append(
					{"stat": ed.stat, "value": delta})
	else:
		# Scale temporary-buff durations so they last proportionally longer.
		var scaled_duration: int = roundi(ed.duration_seconds * 20.0) * tick_scale

		var existing: ActiveModifier = null
		for m in target.active_modifiers:
			if m.ability_id == ability_id and m.stat == ed.stat:
				existing = m
				break

		if existing != null:
			existing.value += delta
			existing.remaining_ticks = scaled_duration
		else:
			var mod := ActiveModifier.new()
			mod.ability_id = ability_id
			mod.stat = ed.stat
			mod.value = delta
			mod.remaining_ticks = scaled_duration
			target.active_modifiers.append(mod)
		_modify_stat(target, ed.stat, delta)

	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.STAT_BONUS
	ev.tick = tick
	ev.actor_id = caster_id
	ev.ability_id = ability_id
	ev.target_id = target.id
	ev.stat = ed.stat
	ev.damage = delta
	ev.is_run_permanent = ed.is_run_permanent and ed.duration_seconds <= 0.0 and target.instance_id >= 0
	return ev


func _compute_delta(ed: AbilityEffectData, target: SimChampion,
		ctx_target: SimChampion = null) -> int:
	# ctx-target scaling takes precedence (e.g. Warlord ON_KILL gains
	# damage equal to killed unit's damage value).
	if ed.value_from_ctx_target_stat != "" and ctx_target != null:
		var ctx_v: int = _read_caster_dynamic_stat(
				ctx_target, ed.value_from_ctx_target_stat)
		return int(round(float(ctx_v) * float(ed.value_scale_percent) / 100.0))
	if not ed.stat_is_percent:
		return ed.value
	var base: int = _read_stat(target, ed.stat)
	return int(round(float(base) * float(ed.value) / 100.0))


func _modify_stat(target: SimChampion, stat: String, delta: int) -> void:
	match stat:
		"hp":
			target.max_hp += delta
			target.hp = maxi(target.hp + delta, 0)
		"action_cooldown_ticks":
			var min_cd: int = SimChampion.MIN_ACTION_COOLDOWN_TICKS * target.tick_scale
			target.action_cooldown_ticks = maxi(target.action_cooldown_ticks + delta, min_cd)
		"crit_chance":
			target.crit_chance = clampi(target.crit_chance + delta, 0, 100)
		"crit_damage_pct":
			target.crit_damage_pct = maxi(target.crit_damage_pct + delta, 100)
		"action_targets":
			target.action_targets = maxi(target.action_targets + delta, 1)
		"kill_multiplier_pct":
			target.kill_multiplier_pct = maxi(target.kill_multiplier_pct + delta, 0)
		"damage_scale_percent":
			target.damage_scale_percent = maxi(target.damage_scale_percent + delta, 0)
		"crit_chance_while_hasted":
			target.crit_chance_while_hasted = clampi(target.crit_chance_while_hasted + delta, 0, 100)
		"crit_chance_while_shielded":
			target.crit_chance_while_shielded = clampi(target.crit_chance_while_shielded + delta, 0, 100)
		"attack_range":
			target.attack_range = maxi(target.attack_range + delta, 1)
			target.allow_diagonal_attacks = target.attack_range > 1
		_:
			var kw: int = _stat_to_keyword(stat)
			if kw >= 0:
				var current: int = target.keyword_values.get(kw, 0)
				target.keyword_values[kw] = maxi(current + delta, 0)


func _read_stat(target: SimChampion, stat: String) -> int:
	match stat:
		"hp":
			return target.max_hp
		"action_cooldown_ticks":
			return target.action_cooldown_ticks
		"crit_chance":
			return target.crit_chance
		"crit_damage_pct":
			return target.crit_damage_pct
		"action_targets":
			return target.action_targets
		"kill_multiplier_pct":
			return target.kill_multiplier_pct
		"damage_scale_percent":
			return target.damage_scale_percent
		"crit_chance_while_hasted":
			return target.crit_chance_while_hasted
		"crit_chance_while_shielded":
			return target.crit_chance_while_shielded
		"attack_range":
			return target.attack_range
		_:
			var kw: int = _stat_to_keyword(stat)
			if kw >= 0:
				return target.keyword_values.get(kw, 0)
	return 0


# Maps a STAT_BONUS stat string to a Keyword enum value, or -1 if unmapped.
static func _stat_to_keyword(stat: String) -> int:
	match stat:
		"damage":  return KeywordType.DAMAGE
		"burn":    return KeywordType.BURN
		"poison":  return KeywordType.POISON
		"stun":    return KeywordType.STUN
		"slow":    return KeywordType.SLOW
		"healing": return KeywordType.HEALING
		"haste":   return KeywordType.HASTE
		"shield":  return KeywordType.SHIELD
	return -1


# Resolves a KEYWORD_APPLY effect's value. If value_from_caster_stat is set,
# derives value = round(caster_stat × value_scale_percent / 100). Otherwise
# returns the static `value`.
func _resolve_keyword_value(ed: AbilityEffectData, caster: SimChampion,
		ctx_target: SimChampion = null) -> int:
	if ed.value_from_ctx_target_stat != "" and ctx_target != null:
		var ctx_v: int = _read_caster_dynamic_stat(
				ctx_target, ed.value_from_ctx_target_stat)
		return int(round(float(ctx_v) * float(ed.value_scale_percent) / 100.0))
	if ed.value_from_caster_stat == "":
		return ed.value
	var caster_val: int = _read_caster_dynamic_stat(caster, ed.value_from_caster_stat)
	return int(round(float(caster_val) * float(ed.value_scale_percent) / 100.0))


func _read_caster_dynamic_stat(caster: SimChampion, stat: String) -> int:
	match stat:
		"shield_current":           return caster.shield
		"hp_current":               return caster.hp
		"max_hp":                   return caster.max_hp
		"mana_current":             return caster.mana_current
		# Per-fight trackers (M17a)
		"total_damage_dealt":       return caster.total_damage_dealt
		"total_actions_taken":      return caster.total_actions_taken
		"action_count":             return caster.total_actions_taken   # alias
		"kill_count":               return caster.kill_count
		"kill_damage_total":        return caster.kill_damage_total
		"hit_received_count":       return caster.hit_received_count
		# M41b — generic counters for theme-system threshold triggers
		"crit_count":               return caster.crit_count
		"slow_applied_count":       return caster.slow_applied_count
		"stun_applied_count":       return caster.stun_applied_count
		"burn_dealt_count":         return caster.burn_dealt_count
		"poison_dealt_count":       return caster.poison_dealt_count
		"dot_stacks_applied_count": return caster.dot_stacks_applied_count
		"heal_action_count":        return caster.heal_action_count
		"ally_death_count":         return caster.ally_death_count
	var kw: int = _stat_to_keyword(stat)
	if kw >= 0:
		return caster.keyword_values.get(kw, 0)
	return 0


# ── Helpers ──────────────────────────────────────────────────────────────────

func _alive(units: Array) -> Array:
	var out: Array = []
	for u in units:
		if u.is_alive():
			out.append(u)
	return out


func _lowest_hp(units: Array) -> SimChampion:
	var best: SimChampion = null
	for u in units:
		if best == null or u.hp < best.hp \
				or (u.hp == best.hp and u.sim_index < best.sim_index):
			best = u
	return best


func _highest_hp(units: Array) -> SimChampion:
	var best: SimChampion = null
	for u in units:
		if best == null or u.hp > best.hp \
				or (u.hp == best.hp and u.sim_index < best.sim_index):
			best = u
	return best


func _most_targeted(units: Array) -> SimChampion:
	var best: SimChampion = null
	for u in units:
		if best == null or u.targeting_count > best.targeting_count \
				or (u.targeting_count == best.targeting_count and u.sim_index < best.sim_index):
			best = u
	return best


func _n_highest_threat(caster: SimChampion, candidates: Array, n: int) -> Array:
	if candidates.is_empty() or n <= 0:
		return []
	var sorted: Array = candidates.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		var ta: float = a.get_threat(caster.col, caster.row)
		var tb: float = b.get_threat(caster.col, caster.row)
		if ta != tb:
			return ta > tb
		return a.sim_index < b.sim_index)
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


func _nearest_n(caster: SimChampion, candidates: Array, n: int) -> Array:
	var sorted: Array = candidates.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		var da: int = caster.chebyshev_dist(a.col, a.row)
		var db: int = caster.chebyshev_dist(b.col, b.row)
		if da != db: return da < db
		return a.sim_index < b.sim_index)
	if n <= 0 or n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


func _in_range(caster: SimChampion, candidates: Array, radius: int) -> Array:
	var out: Array = []
	for u in candidates:
		if caster.chebyshev_dist(u.col, u.row) <= radius:
			out.append(u)
	return out


func _highest_damage(units: Array) -> SimChampion:
	var best: SimChampion = null
	var best_v: int = -1
	for u in units:
		var v: int = u.keyword_values.get(KeywordType.DAMAGE, 0)
		if best == null or v > best_v \
				or (v == best_v and u.sim_index < best.sim_index):
			best = u
			best_v = v
	return best


func _n_highest_damage(units: Array, n: int) -> Array:
	if units.is_empty() or n <= 0:
		return []
	var sorted: Array = units.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		var da: int = a.keyword_values.get(KeywordType.DAMAGE, 0)
		var db: int = b.keyword_values.get(KeywordType.DAMAGE, 0)
		if da != db:
			return da > db
		return a.sim_index < b.sim_index)
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


func _n_lowest_hp(units: Array, n: int) -> Array:
	if units.is_empty() or n <= 0:
		return []
	var sorted: Array = units.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		if a.hp != b.hp:
			return a.hp < b.hp
		return a.sim_index < b.sim_index)
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


# Deterministic random pick. Seed from caster's tick + sim_index keeps replays stable.
func _random_n(caster: SimChampion, candidates: Array, n: int) -> Array:
	if candidates.is_empty() or n <= 0:
		return []
	if n >= candidates.size():
		return candidates.duplicate()
	var base_seed: int = hash(caster._current_tick * 7919 + caster.sim_index * 31)
	var out: Array = candidates.duplicate()
	var s: int = base_seed
	var size: int = out.size()
	for i in range(size - 1, 0, -1):
		s = hash(s * 1103515245 + 12345)
		var j: int = absi(s) % (i + 1)
		var tmp: SimChampion = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out.slice(0, n)


func _make_stack_event(tick: int, actor_id: String, kw: int,
		target_id: String, stacks: int) -> BattleEvent:
	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.KEYWORD_APPLY
	ev.tick = tick
	ev.actor_id = actor_id
	ev.target_id = target_id
	ev.keyword = kw
	ev.stacks = stacks
	return ev


func _make_damage_event(tick: int, actor_id: String, target_id: String,
		damage: int, hp_after: int) -> BattleEvent:
	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.KEYWORD_APPLY
	ev.tick = tick
	ev.actor_id = actor_id
	ev.target_id = target_id
	ev.keyword = KeywordType.DAMAGE
	ev.damage = damage
	ev.hp_after = hp_after
	return ev


func _make_keyword_apply_event(tick: int, actor_id: String, r: Dictionary) -> BattleEvent:
	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.KEYWORD_APPLY
	ev.tick = tick
	ev.actor_id = actor_id
	ev.target_id = r.get("target_id", "")
	ev.keyword = r.get("keyword", -1)
	ev.stacks = r.get("stacks", 0)
	ev.damage = r.get("damage", 0)
	ev.hp_after = r.get("hp_after", 0)
	ev.shield_after = r.get("shield_after", -1)
	ev.is_crit = r.get("is_crit", false)
	return ev
