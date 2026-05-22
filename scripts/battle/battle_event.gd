class_name BattleEvent
extends RefCounted

enum Type {
	MOVE,
	ACTION,
	KEYWORD_APPLY,
	KEYWORD_TICK,
	DEATH,
	BATTLE_END,
	ABILITY,
	STORM_TICK,
	STAT_BONUS,
	# Debug-only: emitted once per "idle streak" when a unit has been ready
	# (cd=0, alive, not stunned) for IDLE_DEBUG_THRESHOLD ticks without firing
	# an action. `actor_id` = the stuck unit, `debug_reason` = diagnosis.
	DEBUG_IDLE,
}

var type: int = Type.MOVE
var tick: int = 0
var actor_id: String = ""

# MOVE
var to_col: int = 0
var to_row: int = 0

# ACTION
var target_enemy_id: String = ""
var target_ally_id: String = ""

# KEYWORD_APPLY / KEYWORD_TICK
var target_id: String = ""
var keyword: int = -1
var stacks: int = 0
var damage: int = 0
var hp_after: int = 0
var shield_after: int = -1
var is_crit: bool = false

# BATTLE_END
var winner_team: int = -1

# ABILITY
var ability_id: String = ""
var targets: Array[String] = []

# STAT_BONUS  (ability_id + target_id + damage (= signed delta) reused from above)
var stat: String = ""
var is_run_permanent: bool = false

# DEBUG_IDLE
var debug_reason: String = ""
