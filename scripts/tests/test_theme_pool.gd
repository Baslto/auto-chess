# Run: godot --headless --script res://scripts/tests/test_theme_pool.gd
#
# Theme-Pool — validates UnitPool.load_all() returns the full Phase-5
# 134-unit roster across 12 themes with the design's pyramid rarity-
# distribution and shop-safety constraints.
extends SceneTree

const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

const EXPECTED_COUNT: int = 134
const PHASE5_THEMES: Array = [
	"Xianxia", "KoreanMurimReturner", "Yokai", "Nordic", "Fey",
	"Roboter", "Piraten", "MagicalGirls", "Superheroes",
	"Fahrzeuge", "Tiere", "Memes",
]
# Per-theme minimum unit counts (by theme-tag count, not folder count).
# Cross-units are counted in EVERY theme they're tagged with.
const MIN_PER_THEME: Dictionary = {
	"Xianxia":             16,
	"KoreanMurimReturner": 14,
	"Yokai":               9,
	"Nordic":              9,
	"Fey":                 9,
	"Roboter":             14,
	"Piraten":             13,
	"MagicalGirls":        9,
	"Superheroes":         10,
	"Fahrzeuge":           12,
	"Tiere":               10,
	"Memes":               9,
}


func _init() -> void:
	print("\n=== Theme-Pool Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["load_all() returns 134 .tres files",            _test_pool_count],
		["all UnitData entries non-null",                 _test_no_nulls],
		["all 12 themes are represented",                 _test_all_themes_present],
		["per-theme min counts (incl. cross-arrivals)",   _test_per_theme_counts],
		["cost == rarity + 1",                            _test_cost_rarity],
		["unit_ids unique",                               _test_unique_ids],
		["display_names unique",                          _test_unique_names],
		["aggregate rarity distribution matches pyramid", _test_rarity_pyramid],
		["each rarity has ≥5 units (shop-safety)",        _test_min_per_rarity],
		["all units have non-empty themes array",         _test_themes_field_set],
	]
	for entry in tests:
		total += 1
		var err: String = entry[1].call()
		if err.is_empty():
			print("  ✓ " + entry[0])
		else:
			failed += 1
			print("  ✗ %s\n      → %s" % [entry[0], err])
	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _test_pool_count() -> String:
	var pool: Array = UnitPool.load_all()
	if pool.size() != EXPECTED_COUNT:
		return "expected %d, got %d" % [EXPECTED_COUNT, pool.size()]
	return ""


func _test_no_nulls() -> String:
	var pool: Array = UnitPool.load_all()
	for i in range(pool.size()):
		if pool[i] == null:
			return "null entry at index %d" % i
		if not (pool[i] is UnitData):
			return "entry %d is not UnitData" % i
	return ""


func _test_all_themes_present() -> String:
	var pool: Array = UnitPool.load_all()
	var seen: Dictionary = {}
	for u in pool:
		for theme_name in u.themes:
			seen[String(theme_name)] = true
	for theme_name in PHASE5_THEMES:
		if not seen.has(theme_name):
			return "missing theme: %s" % theme_name
	return ""


func _test_per_theme_counts() -> String:
	var pool: Array = UnitPool.load_all()
	var counts: Dictionary = {}
	for theme_name in PHASE5_THEMES:
		counts[theme_name] = 0
	for u in pool:
		for theme_name in u.themes:
			var t: String = String(theme_name)
			if counts.has(t):
				counts[t] += 1
	for theme_name in MIN_PER_THEME.keys():
		var min_count: int = MIN_PER_THEME[theme_name]
		if counts[theme_name] < min_count:
			return "%s has %d units (min %d, counts=%s)" \
					% [theme_name, counts[theme_name], min_count, str(counts)]
	return ""


func _test_cost_rarity() -> String:
	var pool: Array = UnitPool.load_all()
	for u in pool:
		if u.cost != u.rarity + 1:
			return "%s: cost=%d, rarity=%d (expected cost=%d)" \
					% [u.unit_id, u.cost, u.rarity, u.rarity + 1]
	return ""


func _test_unique_ids() -> String:
	var pool: Array = UnitPool.load_all()
	var seen: Dictionary = {}
	for u in pool:
		if seen.has(u.unit_id):
			return "duplicate unit_id: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""


func _test_unique_names() -> String:
	var pool: Array = UnitPool.load_all()
	var seen: Dictionary = {}
	for u in pool:
		if seen.has(u.display_name):
			return "duplicate display_name: %s" % u.display_name
		seen[u.display_name] = true
	return ""


func _test_rarity_pyramid() -> String:
	# Per design/index.md Phase-5: aggregate target 30:32:30:25:18.
	# Tolerance ±2 since per-theme decisions can shift counts slightly.
	var pool: Array = UnitPool.load_all()
	var counts: Array = [0, 0, 0, 0, 0]
	for u in pool:
		counts[u.rarity] += 1
	var expected: Array = [30, 32, 30, 25, 18]
	var labels: Array = ["Common", "Uncommon", "Rare", "Ultra", "Legendary"]
	for i in range(5):
		var diff: int = abs(counts[i] - expected[i])
		if diff > 2:
			return "%s: %d (expected ~%d, tolerance ±2, counts=%s)" \
					% [labels[i], counts[i], expected[i], str(counts)]
	return ""


func _test_min_per_rarity() -> String:
	var pool: Array = UnitPool.load_all()
	var counts: Array = [0, 0, 0, 0, 0]
	for u in pool:
		counts[u.rarity] += 1
	var labels: Array = ["Common", "Uncommon", "Rare", "Ultra", "Legendary"]
	for i in range(5):
		if counts[i] < 5:
			return "%s has only %d units (min 5)" % [labels[i], counts[i]]
	return ""


func _test_themes_field_set() -> String:
	var pool: Array = UnitPool.load_all()
	for u in pool:
		if u.themes.is_empty():
			return "%s has empty themes array" % u.unit_id
	return ""
