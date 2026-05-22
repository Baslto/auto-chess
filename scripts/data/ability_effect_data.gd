class_name AbilityEffectData
extends Resource

enum Effect {
	STAT_BONUS,
	KEYWORD_APPLY,
	# M20 — multiplies action DAMAGE by value% when conditions hold (continuous eval).
	# Lives in unit.action_damage_mods, not in passive/active flow.
	ACTION_DAMAGE_MULT,
	# M21 — stack manipulation
	KEYWORD_MULTIPLY,             # target.kw_<keyword>_stacks = round(× value/100)
	KEYWORD_CONSUME_AS_DAMAGE,    # damage = stacks × value, then stacks = 0
	SHIELD_CONSUME_AS_DAMAGE,     # damage = caster.shield × value/100, then caster.shield = 0
	# M22 — sets target.target_mode to value (= TargetMode enum int).
	TARGET_MODE_SET,
	# M23 — reduces target.current_cooldown by `value` ticks (× caster.tick_scale).
	# Like HASTE but does NOT trigger ON_ALLY_HASTED.
	CDR_APPLY,
	# M24 — sets target.next_actions_damage_mult = 100 + value, remaining = target_param.
	# value = +%, so 100 = +100% = ×2 damage; target_param = number of actions.
	NEXT_N_ACTIONS_DAMAGE_MULT,
	# M-extra — adds `value` to target.crit_guaranteed_charges (next N attacks crit).
	CRIT_GUARANTEED_CHARGES_ADD,
}

enum Target {
	SELF,
	ALL_ALLIES,
	ALL_ENEMIES,
	TARGET_CONTEXT,
	TARGET_ALLY,
	NEAREST_N,
	ENEMIES_IN_RANGE,
	ALLIES_IN_RANGE,
	TARGET_ALLY_HIGHEST_HP,
	TARGET_ALLY_MOST_TARGETED,
	# M16
	TARGET_ALLY_HIGHEST_DAMAGE,
	TARGET_N_ALLIES_HIGHEST_DAMAGE,
	TARGET_N_ALLIES_LOWEST_HP,
	RANDOM_ENEMIES,
	RANDOM_ALLIES,
	# Top-N highest-threat enemies (cf. unit's HIGHEST_THREAT target_mode but
	# usable as an ability target). target_param = N.
	HIGHEST_N_THREAT,
}

@export var effect: Effect = Effect.STAT_BONUS
@export var target: Target = Target.SELF

# NEAREST_N: number of targets. *_IN_RANGE: chebyshev radius.
@export var target_param: int = 0

@export var value: int = 0
@export var duration_seconds: float = 0.0

# STAT_BONUS specifics.
@export var stat: String = ""
@export var stat_is_percent: bool = false

# KEYWORD_APPLY specifics. KeywordType integer constant; -1 = unset.
@export var keyword: int = -1

# Optional target filter — drops resolved targets that don't have at least
# `condition_value_min` stacks of `condition_keyword`. -1 disables filter.
@export var condition_keyword: int = -1
@export var condition_value_min: int = 0

# M20 — Conditional Effects (continuous evaluation).
# Self-conditions gate the entire effect (if not met, effect is skipped).
# Target-conditions filter resolved targets (or gate ACTION_DAMAGE_MULT).
@export var condition_self_hp_pct_below: int = -1   # -1 = aus
@export var condition_self_has_shield: int = 0      # 1=true, -1=false, 0=ignore
@export var condition_self_hasted: int = 0          # placeholder until HASTE-state
@export var condition_target_stunned: int = 0       # 1=true, -1=false, 0=ignore
@export var condition_target_slowed: int = 0

# ctx_target-keyword condition (M-extra): gates the entire effect by the
# triggering-context unit's keyword stacks. E.g. ON_KILL passives that should
# only fire when the killed target had burn: condition_ctx_keyword=BURN
# condition_ctx_value_min=1. -1 disables.
@export var condition_ctx_keyword: int = -1
@export var condition_ctx_value_min: int = 0

# Run-scope permanent buff (M17b). Only meaningful for STAT_BONUS with
# duration_seconds <= 0 and a target whose instance_id >= 0. When all conditions
# hold, the grant is queued onto target.pending_permanent_grants and surfaces
# in BattleResult.permanent_grants — RunController persists via RunModifierManager.
@export var is_run_permanent: bool = false

# Caster-derived value (KEYWORD_APPLY only).
# When non-empty, final value = round(caster_stat × value_scale_percent / 100),
# overriding the static `value`. Empty string keeps static behavior.
# Allowed stats: shield_current, hp_current, max_hp, mana_current,
# damage, burn, poison, stun, slow, healing, haste, shield, plus per-fight
# trackers (total_damage_dealt, kill_count, kill_damage_total, total_actions_taken).
@export var value_from_caster_stat: String = ""
@export var value_scale_percent: int = 0

# ctx_target-derived value (M-extra). When non-empty, final value =
# round(ctx_target_stat × value_scale_percent / 100). Takes precedence over
# value_from_caster_stat when both set. Useful for "gain X equal to killed
# unit's Y" patterns (Warlord ON_KILL).
@export var value_from_ctx_target_stat: String = ""

# M41a — Theme filters. When non-empty, drops resolved targets that don't
# have the theme tag in their `themes` array. condition_target_theme is used
# for enemy-side effects (debuffs), condition_ally_theme for ally-side
# (buffs, heals). Empty = no filter (apply to all resolved targets).
@export var condition_target_theme: String = ""
@export var condition_ally_theme: String = ""

# M41b — Generic counter condition. When non-empty, gates the entire effect
# by `_read_caster_dynamic_stat(caster, condition_self_counter) >= min`.
# Used for threshold triggers (Awakening at "3rd Slow applied" / "5 Crits" /
# "10 DoT-Stacks applied" / etc.). Empty disables the check.
@export var condition_self_counter: String = ""
@export var condition_self_counter_min: int = 0
