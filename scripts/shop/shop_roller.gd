class_name ShopRoller
extends RefCounted

const RarityType := preload("res://scripts/data/rarity_type.gd")


# Picks `count` units from `pool` weighted by `level_odds` (5 floats, one per
# rarity). Falls back to lower rarities if the chosen rarity is empty in the
# pool. `rng` is taken explicitly so callers control determinism.
static func roll(level_odds: Array, pool: Array, count: int,
		rng: RandomNumberGenerator) -> Array:
	var result: Array = []
	var by_rarity: Array = _group_by_rarity(pool)
	for i in range(count):
		var rarity: int = _weighted_pick_rarity(level_odds, rng)
		while rarity > 0 and by_rarity[rarity].is_empty():
			rarity -= 1
		if by_rarity[rarity].is_empty():
			continue
		var bucket: Array = by_rarity[rarity]
		var pick = bucket[rng.randi() % bucket.size()]
		result.append(pick)
	return result


static func _group_by_rarity(pool: Array) -> Array:
	var groups: Array = [[], [], [], [], []]
	for u in pool:
		if u.rarity >= 0 and u.rarity < groups.size():
			groups[u.rarity].append(u)
	return groups


static func _weighted_pick_rarity(odds: Array, rng: RandomNumberGenerator) -> int:
	var roll_value: float = rng.randf()
	var cumulative: float = 0.0
	for i in range(odds.size()):
		cumulative += odds[i]
		if roll_value < cumulative:
			return i
	return odds.size() - 1
