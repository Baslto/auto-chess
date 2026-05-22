extends Node

const MAX_LEVEL: int = 8
const XP_PER_ROUND: int = 2
const XP_BUY_COST: int = 4
const XP_BUY_AMOUNT: int = 4

# Cumulative XP thresholds. Index = level − 1 (XP_TABLE[0] is level 1, no XP).
# A unit at `current_level = N` levels up when `current_xp >= XP_TABLE[N]`.
const XP_TABLE: Array[int] = [0, 2, 6, 14, 28, 52, 92, 152]

# Shop rarity odds per level. Outer index = level − 1, inner = rarity index
# (0 = COMMON … 4 = LEGENDARY). Values per design/shop.md.
# Ultra appears no earlier than Lv5; the Lv4 row is Common-Uncommon-Rare only.
const SHOP_ODDS: Array = [
	[1.00, 0.00, 0.00, 0.00, 0.00],
	[0.80, 0.20, 0.00, 0.00, 0.00],
	[0.65, 0.30, 0.05, 0.00, 0.00],
	[0.50, 0.35, 0.15, 0.00, 0.00],
	[0.40, 0.35, 0.22, 0.03, 0.00],
	[0.20, 0.30, 0.39, 0.08, 0.03],
	[0.10, 0.20, 0.50, 0.14, 0.06],
	[0.05, 0.10, 0.25, 0.35, 0.25],
]

var current_level: int = 1
var current_xp: int = 0

signal level_changed(new_level: int)
signal xp_changed(new_xp: int)


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	while current_level < MAX_LEVEL and current_xp >= XP_TABLE[current_level]:
		current_level += 1
		level_changed.emit(current_level)
	xp_changed.emit(current_xp)


func current_odds() -> Array:
	var idx: int = clampi(current_level - 1, 0, SHOP_ODDS.size() - 1)
	return SHOP_ODDS[idx]


# XP-Fortschritt innerhalb des aktuellen Levels (für Header / Progress-Bar).
# Auf MAX_LEVEL ist xp_to_next_level() = 0 (kein nächster Level).
func get_xp_in_level() -> int:
	var base: int = XP_TABLE[current_level - 1]
	return maxi(current_xp - base, 0)


func xp_to_next_level() -> int:
	if current_level >= MAX_LEVEL:
		return 0
	return XP_TABLE[current_level] - XP_TABLE[current_level - 1]


func board_slots() -> int:
	return mini(current_level, 7)


func reset_for_new_run() -> void:
	current_level = 1
	current_xp = 0
	level_changed.emit(current_level)
	xp_changed.emit(current_xp)
