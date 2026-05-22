class_name UnitData
extends Resource

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const CooldownScore := preload("res://scripts/data/cooldown_score.gd")

@export var unit_id: String = ""
@export var display_name: String = ""
@export var rarity: int = RarityType.COMMON
@export var role: int = RoleType.FIGHTER
@export var cost: int = 1
@export var max_hp: int = 100
@export var attack_range: int = 1
# -1 = auto: derive from CooldownScore.recommend() at to_sim_champion() time.
# Any non-negative value overrides the score (used for scaling units and
# bespoke pacing — see design/units.md).
@export var action_cooldown_ticks: int = -1
@export var base_threat: int = 6
@export var keywords: Array[int] = []
@export var keyword_values: Dictionary = {}
@export var target_mode: int = TargetMode.HIGHEST_THREAT
# M16 — supportive keyword ally selector. Default LOWEST_HP_PCT (hp / max_hp).
@export var ally_target_mode: int = TargetMode.LOWEST_HP_PCT

# M41a — Theme tags (Bazaar-Style). Units can belong to 1–2 themes (Xianxia,
# KMR, Yokai, …). Theme tags are pure metadata used by ability conditions
# (condition_target_theme, condition_ally_theme) — no automatic threshold
# synergies. Default empty for legacy units.
@export var themes: PackedStringArray = []

# Crit-System (M14). 0..100 percent crit chance; 200 = ×2 damage on crit.
@export var crit_chance: int = 0
@export var crit_damage_pct: int = 200
# Conditional crit-chance bonuses (M-extra). Added when condition holds.
@export var crit_chance_while_hasted: int = 0
@export var crit_chance_while_shielded: int = 0

# Multi-Target (M15). Action affects up to N enemies/allies.
@export var action_targets: int = 1

# Caster-stat-scaled action DAMAGE (M18). Non-empty stat name overrides
# keyword_values[DAMAGE] with round(stat × damage_scale_percent / 100).
@export var damage_from_caster_stat: String = ""
@export var damage_scale_percent: int = 0

# M20 — conditional ACTION_DAMAGE_MULT entries; multiplicative on action damage.
@export var action_damage_mods: Array[Resource] = []

# M24 — kill_damage_total accumulator multiplier (percent). 100 = ×1.0.
@export var kill_multiplier_pct: int = 100

# Active ability effects (fired when mana_cost > 0 and mana fills up).
# Invariant per design/abilities.md: active_effects non-empty ⇔ mana_cost > 0
@export var active_effects: Array[Resource] = []
@export var mana_cost: int = 0

# Passive ability. passive_trigger = -1 means no passive.
@export var passive_trigger: int = -1
# Interval in seconds for EVERY_N_TICKS passives. Unused for other triggers.
@export var passive_trigger_param: float = 0.0
@export var passive_effects: Array[Resource] = []

# M41c — once_per_fight flag for the primary passive. When true, the primary
# passive can fire at most once per fight; tracked under ability_id =
# `"%s_passive" % unit_id`. On firing, BattleSim dispatches
# ON_ALLY_ONCE_PER_FIGHT_FIRED to teammates (excluding source).
@export var passive_once_per_fight: bool = false

# Additional passives for units that need multiple triggers (M-extra).
# Each entry is a PassiveData (trigger + trigger_param + effects).
@export var extra_passives: Array[Resource] = []

@export var level_rewards: Array[LevelRewardEntry] = []


func effective_cooldown_ticks() -> int:
	if action_cooldown_ticks >= 0:
		return action_cooldown_ticks
	return CooldownScore.recommend(keywords, keyword_values, attack_range)


func get_rewards_for_level(lvl: int) -> Array:
	for entry: LevelRewardEntry in level_rewards:
		if entry.level == lvl:
			return entry.rewards
	return []


func to_sim_champion() -> SimChampion:
	var c := SimChampion.new()
	c.id = unit_id
	c.unit_id = unit_id
	c.max_hp = max_hp
	c.hp = max_hp
	c.attack_range = attack_range
	c.allow_diagonal_attacks = attack_range > 1
	c.action_cooldown_ticks = effective_cooldown_ticks()
	c.base_threat = base_threat
	c.keywords = keywords.duplicate()
	c.keyword_values = keyword_values.duplicate()
	c.target_mode = target_mode
	c.ally_target_mode = ally_target_mode
	c.crit_chance = crit_chance
	c.crit_damage_pct = crit_damage_pct
	c.crit_chance_while_hasted = crit_chance_while_hasted
	c.crit_chance_while_shielded = crit_chance_while_shielded
	c.action_targets = action_targets
	c.damage_from_caster_stat = damage_from_caster_stat
	c.damage_scale_percent = damage_scale_percent
	c.action_damage_mods = action_damage_mods.duplicate()
	c.kill_multiplier_pct = kill_multiplier_pct
	c.active_effects = active_effects.duplicate()
	c.mana_cost = mana_cost
	c.passive_trigger = passive_trigger
	c.passive_trigger_param = passive_trigger_param
	c.passive_effects = passive_effects.duplicate()
	c.passive_once_per_fight = passive_once_per_fight
	c.extra_passives = extra_passives.duplicate()
	c.themes = themes.duplicate()
	return c
