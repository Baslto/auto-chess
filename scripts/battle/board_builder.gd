class_name BoardBuilder
extends RefCounted

const UnitData := preload("res://scripts/data/unit_data.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")
const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const RunModifierManager := preload("res://autoloads/run_modifier_manager.gd")

# Player units: derived lazily from UnitPool's static manifest, so any unit
# added to data/units/ (and registered in unit_pool.gd via the
# generate_unit_pool tool) is picked up automatically. UnitPool itself uses
# preload() — export-safe.
static var _UNIT_MAP: Dictionary = {}

static func _unit_map() -> Dictionary:
	if _UNIT_MAP.is_empty():
		for u in UnitPool.load_all():
			_UNIT_MAP[u.unit_id] = u
	return _UNIT_MAP

# Monster map: lazy-loaded from data/monsters/ at first access. Any .tres in
# that directory is picked up automatically — keeps the code agnostic to which
# specific monster IDs exist (M65 Monster-Roster-Rework, Phase 6).
const _MONSTER_DIR := "res://data/monsters/"
static var _MONSTER_MAP: Dictionary = {}

static func _monster_map() -> Dictionary:
	if _MONSTER_MAP.is_empty():
		var dir := DirAccess.open(_MONSTER_DIR)
		if dir != null:
			dir.list_dir_begin()
			var fname := dir.get_next()
			while fname != "":
				if not dir.current_is_dir() and fname.ends_with(".tres"):
					var ud: UnitData = ResourceLoader.load(_MONSTER_DIR + fname)
					if ud != null and not ud.unit_id.is_empty():
						_MONSTER_MAP[ud.unit_id] = ud
				fname = dir.get_next()
			dir.list_dir_end()
	return _MONSTER_MAP


# Looks up UnitData by id, checking units first then monsters.
# Returns null if the id is not found.
static func load_unit_data(unit_id: String) -> UnitData:
	var units: Dictionary = _unit_map()
	if units.has(unit_id):
		return units[unit_id]
	var monsters: Dictionary = _monster_map()
	if monsters.has(unit_id):
		return monsters[unit_id]
	return null


# Builds Array[SimChampion] from a list of GhostUnit (PvE board, ghost
# snapshot). Sets team and position. Applies level_rewards 2..unit_level
# via UnitLevelHandler.apply_reward, then applies any run-permanent buffs
# captured on the GhostUnit (snapshot replay path — see D4). Unknown
# unit_ids are silently skipped. Each champion gets a unique `id` like
# "<unit_id>_<index>" so duplicate monster types don't collide in the
# event stream's actor_id.
static func build(units: Array, team: int) -> Array[SimChampion]:
	var out: Array[SimChampion] = []
	var index: int = 0
	for gu in units:
		var ud: UnitData = load_unit_data(gu.unit_id)
		if ud == null:
			continue
		var sc: SimChampion = ud.to_sim_champion()
		sc.team = team
		sc.col = gu.board_pos.x
		sc.row = gu.board_pos.y
		sc.id = "%s_%d" % [ud.unit_id, index]
		_apply_levels(sc, ud, gu.unit_level)
		var ghost_mods: Dictionary = gu.modifiers if "modifiers" in gu else {}
		if not ghost_mods.is_empty():
			RunModifierManager.apply_modifiers(sc, ghost_mods)
		sc.display_level = gu.unit_level
		sc.display_modifiers = ghost_mods
		out.append(sc)
		index += 1
	return out


# Builds Array[SimChampion] for the player side. `placements` is a list of
# Dictionaries {unit_data, instance_id, col, row}. The current unit_level for
# each instance is read from `xp_mgr` (UnitXpManager). Each champion's `id` is
# set to "p<instance_id>" so duplicate unit types stay distinguishable in
# events and so MainScreen can map iids ↔ visuals after combat.
static func build_player_lineup(placements: Array, xp_mgr: Node) -> Array[SimChampion]:
	var out: Array[SimChampion] = []
	for p in placements:
		var ud: UnitData = p.unit_data
		if ud == null:
			continue
		var sc: SimChampion = ud.to_sim_champion()
		sc.team = 0
		sc.col = p.col
		sc.row = p.row
		var iid: int = p.instance_id
		sc.id = "p%d" % iid
		sc.instance_id = iid
		var level: int = xp_mgr.get_level(iid) if xp_mgr != null else 1
		_apply_levels(sc, ud, level)
		out.append(sc)
	return out


# Returns the max_hp a unit has at the given level, including base HP per level
# and any explicit HP rewards. Use this for UI display outside of combat.
static func leveled_max_hp(ud: UnitData, level: int) -> int:
	if level <= 1:
		return ud.max_hp
	var sc: SimChampion = ud.to_sim_champion()
	_apply_levels(sc, ud, level)
	return sc.max_hp


# Like leveled_max_hp but also adds run-permanent "hp" grants. `modifiers` is
# the Dictionary{stat: int} returned by RunModifierManager.get_modifiers.
static func effective_max_hp(ud: UnitData, level: int, modifiers: Dictionary) -> int:
	return leveled_max_hp(ud, level) + int(modifiers.get("hp", 0))


# Returns a UnitData whose displayable fields reflect `level` rewards
# (keyword values, action stats, abilities). Returns `ud` unchanged when
# no level reward is in scope.
static func leveled_unit_data(ud: UnitData, level: int) -> UnitData:
	return effective_unit_data(ud, level, {})


# Like leveled_unit_data but also applies run-permanent modifiers. `modifiers`
# is the Dictionary{stat: int} returned by RunModifierManager.
# Use this for UI display outside of combat.
static func effective_unit_data(ud: UnitData, level: int, modifiers: Dictionary) -> UnitData:
	var has_level_reward: bool = false
	if level > 1:
		for lvl in range(2, level + 1):
			if not ud.get_rewards_for_level(lvl).is_empty():
				has_level_reward = true
				break
	# At level 1 the base hp-per-level is irrelevant; only level >= 2 changes
	# stats. Without rewards or modifiers there's nothing to materialize.
	if not has_level_reward and modifiers.is_empty():
		return ud
	var sc: SimChampion = ud.to_sim_champion()
	_apply_levels(sc, ud, level)
	RunModifierManager.apply_modifiers(sc, modifiers)
	var dup: UnitData = ud.duplicate(false)
	dup.max_hp = sc.max_hp
	var kws: Array[int] = []
	kws.assign(sc.keywords)
	dup.keywords = kws
	dup.keyword_values = sc.keyword_values.duplicate()
	dup.action_cooldown_ticks = sc.action_cooldown_ticks
	dup.attack_range = sc.attack_range
	dup.crit_chance = sc.crit_chance
	dup.crit_damage_pct = sc.crit_damage_pct
	dup.crit_chance_while_hasted = sc.crit_chance_while_hasted
	dup.crit_chance_while_shielded = sc.crit_chance_while_shielded
	dup.action_targets = sc.action_targets
	dup.kill_multiplier_pct = sc.kill_multiplier_pct
	dup.damage_scale_percent = sc.damage_scale_percent
	var ae: Array[Resource] = []
	ae.assign(sc.active_effects)
	dup.active_effects = ae
	dup.passive_trigger = sc.passive_trigger
	dup.passive_trigger_param = sc.passive_trigger_param
	var pe: Array[Resource] = []
	pe.assign(sc.passive_effects)
	dup.passive_effects = pe
	var xp: Array[Resource] = []
	xp.assign(sc.extra_passives)
	dup.extra_passives = xp
	return dup


static func _apply_levels(sc: SimChampion, ud: UnitData, target_level: int) -> void:
	if target_level <= 1:
		return
	var hp_per_lv: int = UnitLevelHandler.base_hp_per_level(ud.role)
	for lvl in range(2, target_level + 1):
		sc.max_hp += hp_per_lv
		sc.hp += hp_per_lv
		for r in ud.get_rewards_for_level(lvl):
			UnitLevelHandler.apply_reward(r, sc)
