class_name SimChampion
extends RefCounted

const TargetMode := preload("res://scripts/data/target_mode.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const ActiveModifier := preload("res://scripts/battle/active_modifier.gd")

const MIN_ACTION_COOLDOWN_TICKS: int = 20

const _BURN_TICK_INTERVAL: int = 30
const _POISON_TICK_INTERVAL: int = 30
const _BURN_DECAY: float = 0.95
const _DAMAGE_RECEIVED_MANA: int = 5
const _BURN_TICK_MANA: int = 5
const _POISON_TICK_MANA: int = 5
const _HEAL_BURN_REDUCTION: float = 0.1
const _HEAL_POISON_REDUCTION: float = 0.1

var id: String = ""
# The originating UnitData.unit_id — preserved separately so callers can
# resolve the resource for tooltips/visuals even when `id` was made unique
# (e.g. "p17", "ironwall_2") to avoid actor_id collisions in the event stream.
var unit_id: String = ""
var team: int = 0
var sim_index: int = 0

var col: int = 0
var row: int = 0

var max_hp: int = 1
var hp: int = 1
var shield: int = 0

var action_cooldown_ticks: int = 20
var current_cooldown: int = 0
# Tick at which the unit most recently performed an action. Used by
# CDR_APPLY to enforce a minimum of MIN_ACTION_COOLDOWN_TICKS * tick_scale
# real ticks between consecutive actions. Initial value is far negative so
# the first action / pre-combat CDR is unrestricted.
var last_action_tick: int = -100000
var attack_range: int = 1

var move_speed_ticks: int = 15
var current_move_cooldown: int = 0
var allow_diagonal_attacks: bool = false

var base_threat: int = 6
var target_mode: int = TargetMode.HIGHEST_THREAT
# Ally-side target mode for supportive keywords (M16). Default LOWEST_HP_PCT —
# picks the ally with the lowest hp/max_hp ratio so shields/heals favour the
# unit closest to dying rather than the one with the smallest hp pool.
var ally_target_mode: int = TargetMode.LOWEST_HP_PCT

var mana_cost: int = 0
var mana_current: int = 0

var keywords: Array[int] = []
var keyword_values: Dictionary = {}

# M41a — Theme tags (Bazaar-Style). Mirror of UnitData.themes; populated by
# UnitData.to_sim_champion(). Used by ability conditions (condition_target_theme,
# condition_ally_theme). Empty for legacy units / monsters without theme tags.
var themes: PackedStringArray = []

# Crit-System (M14). RNG seed = hash(_current_tick * 7919 + sim_index * 31 + _crit_roll_counter).
# BattleSimulation sets _current_tick at tick start and resets _crit_roll_counter.
# Both default to 0 — direct apply_keyword tests can drive them manually.
var crit_chance: int = 0           # 0..100 percent
var crit_damage_pct: int = 200     # 200 = ×2 damage on crit
var crit_guaranteed_charges: int = 0
var _current_tick: int = 0
var _crit_roll_counter: int = 0

# Number of enemy/ally targets the unit's action affects (M15). Default 1.
var action_targets: int = 1

# Caster-stat scaling for action DAMAGE (M18). When non-empty, action DAMAGE
# value = round(read(damage_from_caster_stat) × damage_scale_percent / 100),
# overriding keyword_values[DAMAGE]. Allowed stats match ability_handler's
# _read_caster_dynamic_stat (max_hp, hp_current, total_damage_dealt, …).
var damage_from_caster_stat: String = ""
var damage_scale_percent: int = 0

# Conditional damage multipliers (M20). Each AbilityEffectData with
# effect = ACTION_DAMAGE_MULT is evaluated each action; when conditions hold,
# action DAMAGE × (1 + value/100). Multiplicative across entries.
var action_damage_mods: Array = []   # Array[AbilityEffectData]

# M24 — Action-multiplier state
# next_actions_damage_mult is stored as percent (200 = ×2.0). When
# next_actions_remaining > 0, action DAMAGE × (mult/100); decrement after action.
var next_actions_damage_mult: int = 100   # 100 = no scaling
var next_actions_remaining: int = 0
# Multiplies kill_damage_total accumulation (Warlord). Stored as percent.
var kill_multiplier_pct: int = 100        # 100 = ×1.0

# Damage-threshold passive counter (M-extra). Each time
# total_damage_dealt crosses `passive_trigger_param`, this counter
# increments and ON_DAMAGE_THRESHOLD fires. Reset per fight.
var damage_threshold_fires: int = 0
var action_threshold_fires: int = 0
var hit_received_count: int = 0
var hit_threshold_fires: int = 0

# Per-fight trackers (M17a). Reset by BattleSimulation.run() each fight.
var total_damage_dealt: int = 0
var total_actions_taken: int = 0
var kill_count: int = 0
var kill_damage_total: int = 0   # Sum of victims' DAMAGE keyword values (Warlord)

# M41b — Generic counters for theme-system threshold triggers (Awakening,
# Cultivation-Breakthroughs). All reset per fight by BattleSimulation.run().
# Each counts the number of apply-events from this unit, not stack values.
var crit_count: int = 0                  # successful crits via _roll_crit
var slow_applied_count: int = 0          # SLOW keyword apply events
var stun_applied_count: int = 0          # STUN keyword apply events
var burn_dealt_count: int = 0            # BURN apply events
var poison_dealt_count: int = 0          # POISON apply events
var dot_stacks_applied_count: int = 0    # burn_dealt_count + poison_dealt_count sum
var heal_action_count: int = 0           # HEALING apply events
var ally_death_count: int = 0            # incremented when a teammate dies

# Run-scope (M17b). instance_id == -1 means unmanaged (test units, monsters).
# pending_permanent_grants accumulates run-permanent stat grants during a fight;
# BattleSimulation collects them into BattleResult.permanent_grants.
var instance_id: int = -1
var pending_permanent_grants: Array = []   # Array[Dictionary{stat, value}]

# Display-only metadata for the UI layer (D4 ghost replay). Set by
# BoardBuilder.build from the source GhostUnit so enemy SmallUnitCards can
# render the originating unit's level badge and run-permanent buff tooltips.
# Combat logic ignores these — the stats are already baked into max_hp etc.
var display_level: int = 1
var display_modifiers: Dictionary = {}   # Dictionary{stat: int} — aggregated

var stun_remaining: int = 0
var kw_burn_stacks: int = 0
var kw_poison_stacks: int = 0
# Per-source DoT attribution (M14). source_id (String) → stacks (int).
# Sum of values equals kw_*_stacks when DoT was applied via apply_keyword;
# remains empty when stacks were set directly (legacy test paths).
var kw_burn_sources: Dictionary = {}
var kw_poison_sources: Dictionary = {}
var slow_active_value: int = 0
# Hasted-state (M-extra). HASTE-keyword apply sets max(remaining, value);
# BattleSimulation decrements per tick. While > 0, "while hasted" passives
# fire and conditional crit bonuses apply.
var hasted_remaining: int = 0

# Conditional crit-chance bonuses (M-extra). Added on top of `crit_chance`
# during _roll_crit when the condition holds. Stored as int percent (0..100).
var crit_chance_while_hasted: int = 0
var crit_chance_while_shielded: int = 0

# Multiplier applied to tick-based intervals (BURN/POISON cadence). Set by
# BattleSimulation.run() so the same SimChampion can run at different speeds.
# Default 1 keeps existing keyword tests deterministic.
var tick_scale: int = 1

var active_effects: Array = []        # Array[AbilityEffectData]
var passive_trigger: int = -1         # AbilityTrigger constant; -1 = no passive
var passive_trigger_param: float = 0.0
var passive_effects: Array = []       # Array[AbilityEffectData]
# M41c — once_per_fight flag for primary passive. Mirror of UnitData.
var passive_once_per_fight: bool = false
var extra_passives: Array = []        # Array[PassiveData] — additional passives
var active_modifiers: Array[ActiveModifier] = []

# M41c — Set of ability_ids that have already fired their once_per_fight
# passive this fight. Reset to {} by BattleSimulation.run(). Keys are
# auto-generated ids ("%s_passive" or "%s_passive_%d"); values are `true`.
var fired_once_per_fight_ability_ids: Dictionary = {}

# Tracks the most recent unit that dealt direct damage to this one — used to
# attribute ON_KILL when a unit dies.
var last_damaged_by: SimChampion = null

# Updated each tick by BattleSimulation: how many enemies will act against this
# unit this tick. Used by TARGET_ALLY_MOST_TARGETED ability targeting.
var targeting_count: int = 0

# Debug-only: incremented per tick the unit is ready (cd=0, alive, not stunned)
# but did not perform an action. Reset on action. BattleSimulation emits one
# DEBUG_IDLE event when this crosses IDLE_DEBUG_THRESHOLD so investigators can
# spot units that visually appear "stuck ready". Not persisted across fights.
var idle_ready_ticks: int = 0


func is_alive() -> bool:
	return hp > 0


func chebyshev_dist(other_col: int, other_row: int) -> int:
	return maxi(absi(col - other_col), absi(row - other_row))


func manhattan_dist(other_col: int, other_row: int) -> int:
	return absi(col - other_col) + absi(row - other_row)


func get_threat(from_col: int, from_row: int) -> float:
	var dist: int = maxi(chebyshev_dist(from_col, from_row), 1)
	var hp_ratio: float = (float(hp) / float(max_hp)) if max_hp > 0 else 0.0
	var shield_bonus: float = 2.0 if shield > 0 else 0.0
	return float(base_threat) + 8.0 / float(dist) + 2.0 * hp_ratio + shield_bonus


func take_damage(amount: int, ignore_shield: bool = false) -> void:
	if amount <= 0:
		return
	var remaining: int = amount
	if not ignore_shield and shield > 0:
		var absorbed: int = mini(shield, remaining)
		shield -= absorbed
		remaining -= absorbed
	hp = maxi(hp - remaining, 0)


func get_keyword_stacks(kw: int) -> int:
	match kw:
		KeywordType.BURN:   return kw_burn_stacks
		KeywordType.POISON: return kw_poison_stacks
		KeywordType.STUN:   return stun_remaining
		KeywordType.SHIELD: return shield
	return 0


func set_keyword_stacks(kw: int, value: int) -> void:
	var v: int = maxi(value, 0)
	match kw:
		KeywordType.BURN:
			kw_burn_stacks = v
			if v == 0:
				kw_burn_sources.clear()
			elif not kw_burn_sources.is_empty():
				_scale_sources_to_total(kw_burn_sources, v)
		KeywordType.POISON:
			kw_poison_stacks = v
			if v == 0:
				kw_poison_sources.clear()
			elif not kw_poison_sources.is_empty():
				_scale_sources_to_total(kw_poison_sources, v)
		KeywordType.STUN:   stun_remaining = v
		KeywordType.SHIELD: shield = v


# Largest-remainder rescale of `buckets` to sum to `new_total`. Mutates in-place.
# Buckets with zero share after scaling are removed.
static func _scale_sources_to_total(buckets: Dictionary, new_total: int) -> void:
	if new_total <= 0:
		buckets.clear()
		return
	var keys: Array = buckets.keys()
	var weight_sum: int = 0
	for k in keys:
		weight_sum += int(buckets[k])
	if weight_sum <= 0:
		buckets.clear()
		return
	var shares: Dictionary = {}
	var fracs: Array = []   # [{key, frac}]
	var assigned: int = 0
	for k in keys:
		var f: float = float(new_total) * float(int(buckets[k])) / float(weight_sum)
		var fl: int = int(floor(f))
		shares[k] = fl
		assigned += fl
		fracs.append({"key": k, "frac": f - float(fl)})
	var remainder: int = new_total - assigned
	fracs.sort_custom(_frac_desc)
	for i in range(remainder):
		if i >= fracs.size():
			break
		var key = fracs[i]["key"]
		shares[key] = int(shares[key]) + 1
	buckets.clear()
	for k in shares.keys():
		var v: int = int(shares[k])
		if v > 0:
			buckets[k] = v


static func _frac_desc(a: Dictionary, b: Dictionary) -> bool:
	if a["frac"] != b["frac"]:
		return float(a["frac"]) > float(b["frac"])
	return String(a["key"]) < String(b["key"])


func grant_mana(amount: int) -> void:
	if mana_cost <= 0 or amount <= 0:
		return
	mana_current = mini(mana_current + amount, mana_cost)


# Applies a keyword effect from this unit to `target`. Returns a Dictionary
# describing the outcome (used by BattleSimulation to emit KEYWORD_APPLY).
# Fields: keyword, target_id, stacks, damage (signed: <0 = heal), hp_after.
func apply_keyword(kw: int, value: int, target: SimChampion) -> Dictionary:
	var result: Dictionary = {
		"keyword":   kw,
		"target_id": target.id,
		"stacks":    0,
		"damage":    0,
		"hp_after":  target.hp,
	}
	if value <= 0:
		return result

	match kw:
		KeywordType.DAMAGE:
			var is_crit: bool = _roll_crit()
			var dmg_value: int = value
			if is_crit:
				dmg_value = int(round(float(value) * float(crit_damage_pct) / 100.0))
			var hp_before: int = target.hp
			var shield_before: int = target.shield
			target.take_damage(dmg_value)
			var dealt: int = (hp_before - target.hp) + (shield_before - target.shield)
			# `damage` is the nominal post-crit value (matches what the chip would
			# show) so the visualizer's float-text and the Tooltip/Chip stay in
			# sync even on overkill. Stats use `dealt` (clamped) so total_damage
			# remains accurate. shield_after lets the visualizer mirror shield
			# state without back-deriving it from `damage`.
			result["damage"] = dmg_value
			result["damage_dealt"] = dealt
			result["hp_after"] = target.hp
			result["shield_after"] = target.shield
			result["is_crit"] = is_crit
			result["shield_broke"] = shield_before > 0 and target.shield == 0
			if dealt > 0:
				target.grant_mana(_DAMAGE_RECEIVED_MANA)
				target.last_damaged_by = self
				total_damage_dealt += dealt

		KeywordType.BURN:
			target.kw_burn_stacks += value
			target.kw_burn_sources[id] = int(target.kw_burn_sources.get(id, 0)) + value
			result["stacks"] = target.kw_burn_stacks
			burn_dealt_count += 1
			dot_stacks_applied_count += 1

		KeywordType.POISON:
			target.kw_poison_stacks += value
			target.kw_poison_sources[id] = int(target.kw_poison_sources.get(id, 0)) + value
			result["stacks"] = target.kw_poison_stacks
			poison_dealt_count += 1
			dot_stacks_applied_count += 1

		KeywordType.STUN:
			if value > target.stun_remaining:
				target.stun_remaining = value
			result["stacks"] = target.stun_remaining
			stun_applied_count += 1

		KeywordType.SLOW:
			if value > target.slow_active_value:
				var extra: int = value - target.slow_active_value
				target.current_cooldown += extra
				target.slow_active_value = value
			result["stacks"] = target.slow_active_value
			slow_applied_count += 1

		KeywordType.HEALING:
			heal_action_count += 1
			var heal_amount: int = mini(value, target.max_hp - target.hp)
			if heal_amount > 0:
				target.hp += heal_amount
			var burn_remove: int = int(floor(float(value) * _HEAL_BURN_REDUCTION))
			var poison_remove: int = int(floor(float(value) * _HEAL_POISON_REDUCTION))
			target.kw_burn_stacks = maxi(0, target.kw_burn_stacks - burn_remove)
			target.kw_poison_stacks = maxi(0, target.kw_poison_stacks - poison_remove)
			if not target.kw_burn_sources.is_empty():
				_scale_sources_to_total(target.kw_burn_sources, target.kw_burn_stacks)
			if not target.kw_poison_sources.is_empty():
				_scale_sources_to_total(target.kw_poison_sources, target.kw_poison_stacks)
			# `damage` is the nominal heal (negative) so the visualizer's "+N"
			# matches the heal-chip; overheal is no longer hidden. heal_dealt
			# carries the clamped amount for stats/triggers.
			result["damage"] = -value
			result["damage_dealt"] = -heal_amount
			result["hp_after"] = target.hp

		KeywordType.HASTE:
			target.current_cooldown = maxi(0, target.current_cooldown - value)
			# Also set the hasted-state for "while hasted" conditionals.
			if value > target.hasted_remaining:
				target.hasted_remaining = value
			result["stacks"] = value

		KeywordType.SHIELD:
			target.shield += value
			result["stacks"] = value

	return result


# Per-tick DoT/HoT processing. Returns Array of result Dictionaries, one
# per fired effect. Each dict matches the apply_keyword shape.
func tick_keywords(tick: int, _allies: Array) -> Array:
	var results: Array = []
	var burn_interval: int = _BURN_TICK_INTERVAL * tick_scale
	var poison_interval: int = _POISON_TICK_INTERVAL * tick_scale

	if tick % burn_interval == 0 and kw_burn_stacks > 0:
		var pre_decay_stacks: int = kw_burn_stacks
		var burn_power: int = kw_burn_stacks * 2
		var shield_absorbed: int = mini(shield, burn_power)
		shield -= shield_absorbed
		var excess: int = burn_power - shield_absorbed
		var hp_damage: int = excess / 2
		if hp_damage > 0:
			hp = maxi(hp - hp_damage, 0)
		var pre_decay_sources: Dictionary = kw_burn_sources.duplicate()
		# Decay AFTER damage (per design).
		var decayed: int = int(floor(float(kw_burn_stacks) * _BURN_DECAY))
		if decayed < 1:
			decayed = 0
		kw_burn_stacks = decayed
		if not kw_burn_sources.is_empty():
			_scale_sources_to_total(kw_burn_sources, decayed)
		grant_mana(_BURN_TICK_MANA)
		# Float-Text shows nominal stacks (= chip), not hp-damage — shield
		# absorption stays visible via the shield bar only.
		_append_dot_results(results, KeywordType.BURN, pre_decay_sources,
				pre_decay_stacks)

	if tick % poison_interval == 0 and kw_poison_stacks > 0:
		var dmg: int = kw_poison_stacks
		hp = maxi(hp - dmg, 0)
		grant_mana(_POISON_TICK_MANA)
		_append_dot_results(results, KeywordType.POISON, kw_poison_sources.duplicate(), dmg)

	return results


# Appends one tick-result Dictionary per source bucket (largest-remainder split
# of `total_damage` over bucket weights). When `weights` is empty (legacy
# direct-stacks path), appends a single result with source_id = "".
func _append_dot_results(out: Array, kw: int, weights: Dictionary, total_damage: int) -> void:
	var stacks_after: int = kw_burn_stacks if kw == KeywordType.BURN else kw_poison_stacks
	if weights.is_empty():
		out.append({
			"keyword":      kw,
			"source_id":    "",
			"target_id":    id,
			"damage":       total_damage,
			"hp_after":     hp,
			"stacks":       stacks_after,
			"shield_after": shield,
		})
		return
	var shares: Dictionary = {}
	var weight_sum: int = 0
	for k in weights.keys():
		weight_sum += int(weights[k])
	var fracs: Array = []
	var assigned: int = 0
	for k in weights.keys():
		var f: float = float(total_damage) * float(int(weights[k])) / float(weight_sum)
		var fl: int = int(floor(f))
		shares[k] = fl
		assigned += fl
		fracs.append({"key": k, "frac": f - float(fl)})
	fracs.sort_custom(_frac_desc)
	var remainder: int = total_damage - assigned
	for i in range(remainder):
		if i >= fracs.size():
			break
		shares[fracs[i]["key"]] = int(shares[fracs[i]["key"]]) + 1
	# Emit results sorted by descending share for deterministic event order.
	# Source-id ASC tiebreaker keeps order stable when shares are equal —
	# otherwise Dictionary insertion order would leak into replays.
	var keys: Array = shares.keys()
	keys.sort_custom(func(a, b):
		var sa: int = int(shares[a])
		var sb: int = int(shares[b])
		if sa != sb:
			return sa > sb
		return String(a) < String(b))
	for k in keys:
		out.append({
			"keyword":      kw,
			"source_id":    k,
			"target_id":    id,
			"damage":       int(shares[k]),
			"hp_after":     hp,
			"stacks":       stacks_after,
			"shield_after": shield,
		})


# Deterministic crit roll. Consumes a guaranteed charge if available; otherwise
# rolls hash(tick * 7919 + sim_index * 31 + roll_counter) % 100 < crit_chance.
# Counter increments on every call (per-DAMAGE-roll uniqueness within a tick).
func _roll_crit() -> bool:
	if crit_guaranteed_charges > 0:
		crit_guaranteed_charges -= 1
		_crit_roll_counter += 1
		crit_count += 1
		return true
	var idx: int = _crit_roll_counter
	_crit_roll_counter += 1
	# Effective crit chance includes "while hasted/shielded" bonuses.
	var eff_chance: int = crit_chance
	if hasted_remaining > 0:
		eff_chance += crit_chance_while_hasted
	if shield > 0:
		eff_chance += crit_chance_while_shielded
	if eff_chance <= 0:
		return false
	if eff_chance >= 100:
		crit_count += 1
		return true
	var seed_v: int = hash(_current_tick * 7919 + sim_index * 31 + idx)
	var roll: int = seed_v % 100
	if roll < 0:
		roll += 100
	if roll < eff_chance:
		crit_count += 1
		return true
	return false
