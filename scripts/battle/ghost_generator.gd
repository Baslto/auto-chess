class_name GhostGenerator
extends RefCounted

const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

const _GRID_COLS: int = 7
const _ENEMY_ROWS: int = 3
const _MAX_UNITS: int = 7
const _MAX_LEVEL: int = 8

# Mirrors LevelManager.SHOP_ODDS — duplicated to keep Schicht 1 free of Autoload
# dependencies. Keep in sync with autoloads/level_manager.gd.
const _SHOP_ODDS: Array = [
	[1.00, 0.00, 0.00, 0.00, 0.00],  # L1
	[0.80, 0.20, 0.00, 0.00, 0.00],  # L2
	[0.65, 0.30, 0.05, 0.00, 0.00],  # L3
	[0.50, 0.35, 0.13, 0.02, 0.00],  # L4
	[0.35, 0.35, 0.22, 0.07, 0.01],  # L5
	[0.20, 0.30, 0.33, 0.14, 0.03],  # L6
	[0.10, 0.20, 0.35, 0.25, 0.10],  # L7
	[0.05, 0.10, 0.25, 0.35, 0.25],  # L8
]


static func generate(round_num: int, seed_value: int, pool: Array = []) -> GhostSnapshot:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var roster: Array = pool if not pool.is_empty() else UnitPool.load_all()
	var expected_level: int = _expected_player_level(round_num)
	var max_units: int = mini(expected_level, _MAX_UNITS)
	var odds: Array = _SHOP_ODDS[expected_level - 1]
	var unit_level_cap: int = _max_unit_level(round_num)
	var by_rarity: Dictionary = _bucketize_by_rarity(roster)

	var snapshot := GhostSnapshot.new()
	snapshot.run_id = -1
	snapshot.round = round_num
	snapshot.player_level = expected_level

	var occupied: Dictionary = {}
	var used_ids: Dictionary = {}
	var board: Array = []

	for _i in range(max_units):
		var rarity: int = _roll_rarity(odds, rng)
		var pick: UnitData = _pick_from_rarity(rarity, by_rarity, used_ids, rng)
		if pick == null:
			break
		var pos = _role_cell(pick.role, occupied, rng)
		if pos == null:
			break

		var ghost := GhostUnit.new()
		ghost.unit_id = pick.unit_id
		ghost.instance_id = 0
		ghost.unit_level = _pick_level(unit_level_cap, rng)
		ghost.board_pos = pos
		board.append(ghost)
		occupied[pos] = true
		used_ids[pick.unit_id] = true

	snapshot.board.assign(board)
	return snapshot


# Expected player level at the start of a PvP round. Curve assumes auto-XP
# plus the typical ~1 PvE win and occasional XP buys.
static func _expected_player_level(round_num: int) -> int:
	return clampi(1 + round_num / 2, 2, _MAX_LEVEL)


# Cap on per-unit level scaling. Players rarely level units past 1 before
# round 7, hit L2 mid-game, and only see L3 late.
static func _max_unit_level(round_num: int) -> int:
	if round_num <= 7:
		return 1
	if round_num <= 12:
		return 2
	return 3


# Lower levels weighted higher: L1=4, L2=2, L3=1 (rescaled to cap).
static func _pick_level(cap: int, rng: RandomNumberGenerator) -> int:
	if cap <= 1:
		return 1
	var total: int = 0
	for lvl in range(1, cap + 1):
		total += 5 - lvl
	var roll: int = rng.randi_range(1, total)
	var cum: int = 0
	for lvl in range(1, cap + 1):
		cum += 5 - lvl
		if roll <= cum:
			return lvl
	return 1


static func _roll_rarity(odds: Array, rng: RandomNumberGenerator) -> int:
	var roll: float = rng.randf()
	var cumulative: float = 0.0
	for r in range(odds.size()):
		cumulative += odds[r]
		if roll <= cumulative:
			return r
	return 0


static func _bucketize_by_rarity(roster: Array) -> Dictionary:
	var buckets: Dictionary = {}
	for u in roster:
		var r: int = u.rarity
		if not buckets.has(r):
			buckets[r] = []
		buckets[r].append(u)
	return buckets


# Picks a unit of the rolled rarity. If the bucket is empty or fully used,
# walks down to lower rarities, then upward as last resort. Roster is unique:
# each unit_id appears at most once on the generated board.
static func _pick_from_rarity(rarity: int, by_rarity: Dictionary,
		used_ids: Dictionary, rng: RandomNumberGenerator) -> UnitData:
	for r in range(rarity, -1, -1):
		var pick: UnitData = _try_pick(r, by_rarity, used_ids, rng)
		if pick != null:
			return pick
	for r in range(rarity + 1, 5):
		var pick: UnitData = _try_pick(r, by_rarity, used_ids, rng)
		if pick != null:
			return pick
	return null


static func _try_pick(rarity: int, by_rarity: Dictionary,
		used_ids: Dictionary, rng: RandomNumberGenerator) -> UnitData:
	if not by_rarity.has(rarity):
		return null
	var available: Array = []
	for u in by_rarity[rarity]:
		if not used_ids.has(u.unit_id):
			available.append(u)
	if available.is_empty():
		return null
	return available[rng.randi_range(0, available.size() - 1)]


# Returns a free cell in a row appropriate for the unit's role.
# Row 2 = frontline (closest to player), Row 0 = backline.
static func _role_cell(role: int, occupied: Dictionary,
		rng: RandomNumberGenerator) -> Variant:
	var preferred: Array = _preferred_rows(role).duplicate()
	for i in range(preferred.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = preferred[i]
		preferred[i] = preferred[j]
		preferred[j] = tmp
	for row in preferred:
		for _attempt in range(10):
			var pos := Vector2i(rng.randi_range(0, _GRID_COLS - 1), row)
			if not occupied.has(pos):
				return pos
		for c in range(_GRID_COLS):
			var pos := Vector2i(c, row)
			if not occupied.has(pos):
				return pos
	return _free_cell(occupied, rng)


static func _preferred_rows(role: int) -> Array:
	match role:
		RoleType.TANK:     return [2]
		RoleType.FIGHTER:  return [1, 2]
		RoleType.CARRY:    return [0, 1]
		RoleType.SUPPORT:  return [0]
		RoleType.ASSASSIN: return [0, 1]
		_:                 return [0, 1, 2]


static func _free_cell(occupied: Dictionary, rng: RandomNumberGenerator) -> Variant:
	for _i in range(50):
		var pos := Vector2i(rng.randi_range(0, _GRID_COLS - 1),
				rng.randi_range(0, _ENEMY_ROWS - 1))
		if not occupied.has(pos):
			return pos
	for r in range(_ENEMY_ROWS):
		for c in range(_GRID_COLS):
			var pos := Vector2i(c, r)
			if not occupied.has(pos):
				return pos
	return null
