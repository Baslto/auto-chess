class_name LevelReward
extends Resource

# Reward type: STAT_BONUS | STAT_BONUS_PCT | KEYWORD_ADD | KEYWORD_UPGRADE | ABILITY_UNLOCK | ABILITY_UPGRADE
@export var type: String = "STAT_BONUS"

# Used by STAT_BONUS / STAT_BONUS_PCT.
@export var stat: String = ""

# Flat value (STAT_BONUS, KEYWORD_*, ABILITY_UPGRADE) or percent (STAT_BONUS_PCT).
@export var value: int = 0

# Used by KEYWORD_ADD / KEYWORD_UPGRADE: DAMAGE | BURN | POISON | STUN | SLOW | HEALING | HASTE | SHIELD
@export var keyword: String = ""

# Used by ABILITY_UNLOCK.
# true = active ability (mana-triggered); false = passive ability.
@export var ability_is_active: bool = false
# Trigger type for passive abilities (AbilityTrigger constant). Ignored when ability_is_active = true.
@export var ability_trigger: int = -1
# Interval for EVERY_N_TICKS passives. Ignored for other triggers.
@export var ability_trigger_param: float = 0.0
# The effects to apply. Array[AbilityEffectData].
@export var ability_effects: Array[Resource] = []
