extends Node

const UnitData := preload("res://scripts/data/unit_data.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")

const XP_PER_ROUND: int = 2
# A duplicate shop buy of an already-owned unit converts to XP for that
# instance instead of a second roster slot. Equal to one round of board use.
const XP_PER_DUPLICATE_BUY: int = 2
const _UNIT_DIR: String = "res://data/units/"

var instance_xp: Dictionary = {}        # iid: int → xp: int
var instance_levels: Dictionary = {}    # iid: int → level: int
var next_instance_id: int = 0

# iid → unit_id (string) for signal payload
var _instance_unit_id: Dictionary = {}
# unit_id → UnitData (cached)
var _unit_data_cache: Dictionary = {}
# unit_id → iid — tracks the player's currently-owned instance per unit_id.
# Roster is unique per player; a duplicate buy adds XP to this instance.
var _owned_units: Dictionary = {}

signal unit_leveled_up(instance_id: int, unit_id: String, new_level: int, rewards: Array)


# Registers a new unit instance. Production callers pass only the unit_id;
# the .tres is loaded from data/units/. Tests can inject `unit_data` directly.
# Returns the new instance_id.
func register_unit(unit_id: String, unit_data: UnitData = null) -> int:
	var iid: int = next_instance_id
	next_instance_id += 1
	instance_xp[iid] = 0
	instance_levels[iid] = 1
	_instance_unit_id[iid] = unit_id
	_owned_units[unit_id] = iid
	if unit_data != null:
		_unit_data_cache[unit_id] = unit_data
	elif not _unit_data_cache.has(unit_id):
		var path: String = _UNIT_DIR + unit_id + ".tres"
		if ResourceLoader.exists(path):
			_unit_data_cache[unit_id] = ResourceLoader.load(path)
	return iid


func has_unit(unit_id: String) -> bool:
	return _owned_units.has(unit_id)


func get_instance_for_unit(unit_id: String) -> int:
	return _owned_units.get(unit_id, -1)


# Adds XP to an instance and returns the list of new levels reached.
func add_xp(instance_id: int, amount: int) -> Array:
	if not instance_xp.has(instance_id) or amount <= 0:
		return []
	instance_xp[instance_id] += amount
	var new_level: int = level_for_total_xp(instance_xp[instance_id])
	var levels_gained: Array = []
	while instance_levels[instance_id] < new_level:
		instance_levels[instance_id] += 1
		levels_gained.append(instance_levels[instance_id])
		var rewards: Array = _rewards_for(instance_id, instance_levels[instance_id])
		unit_leveled_up.emit(
			instance_id,
			_instance_unit_id[instance_id],
			instance_levels[instance_id],
			rewards)
	return levels_gained


func get_xp(instance_id: int) -> int:
	return instance_xp.get(instance_id, 0)


func get_level(instance_id: int) -> int:
	return instance_levels.get(instance_id, 1)


# Maps a total XP value to the corresponding unit level per the design's
# tier-based curve (1-5: 10/lvl, 6-10: 25/lvl, 11-15: 50/lvl, 16+: 100/lvl).
static func level_for_total_xp(total_xp: int) -> int:
	if total_xp < 0:
		return 1
	var level: int = 1
	var spent: int = 0
	while spent + _xp_for_next(level) <= total_xp:
		spent += _xp_for_next(level)
		level += 1
	return level


static func _xp_for_next(current_level: int) -> int:
	if current_level <= 5:
		return 6
	if current_level <= 10:
		return 15
	if current_level <= 15:
		return 30
	return 60


# XP earned within the current level (i.e. progress toward next level-up).
static func xp_in_level(total_xp: int, level: int) -> int:
	var spent: int = 0
	for lvl in range(1, level):
		spent += _xp_for_next(lvl)
	return total_xp - spent


# XP needed to advance from `level` to `level + 1`.
static func xp_to_next_level(level: int) -> int:
	return _xp_for_next(level)


func _rewards_for(instance_id: int, level: int) -> Array:
	var unit_id: String = _instance_unit_id.get(instance_id, "")
	var ud: UnitData = _unit_data_cache.get(unit_id)
	if ud == null:
		return []
	return ud.get_rewards_for_level(level)


func unregister_unit(instance_id: int) -> void:
	var unit_id: String = _instance_unit_id.get(instance_id, "")
	# Only clear ownership if the iid being unregistered is still the current
	# owner — defensive against stale calls.
	if unit_id != "" and _owned_units.get(unit_id, -1) == instance_id:
		_owned_units.erase(unit_id)
	instance_xp.erase(instance_id)
	instance_levels.erase(instance_id)
	_instance_unit_id.erase(instance_id)


func reset_for_new_run() -> void:
	instance_xp.clear()
	instance_levels.clear()
	_instance_unit_id.clear()
	_owned_units.clear()
	next_instance_id = 0
	# Keep _unit_data_cache — it's read-only and useful across runs.
