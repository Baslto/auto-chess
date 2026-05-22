class_name StarterPicker
extends RefCounted

const RarityType := preload("res://scripts/data/rarity_type.gd")


# Picks a single random unit from `pool` whose rarity ≤ RARE. Returns null if
# the pool has no eligible unit. `rng` is taken explicitly for determinism.
static func pick(pool: Array, rng: RandomNumberGenerator) -> Variant:
	var eligible: Array = []
	for u in pool:
		if u != null and u.rarity <= RarityType.RARE:
			eligible.append(u)
	if eligible.is_empty():
		return null
	return eligible[rng.randi() % eligible.size()]
