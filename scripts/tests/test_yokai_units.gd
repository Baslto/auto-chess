# Run: godot --headless --script res://scripts/tests/test_yokai_units.gd
#
# M46 — Yokai unit validation (9 units, SLOW-primary).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

const YOKAI_ALL: Array = [
	"res://data/units/themes/yokai/kappa.tres",
	"res://data/units/themes/yokai/inugami_doge.tres",
	"res://data/units/themes/yokai/tanuki.tres",
	"res://data/units/themes/yokai/pop_idol_kitsune.tres",
	"res://data/units/themes/yokai/nure_onna.tres",
	"res://data/units/themes/yokai/tengu.tres",
	"res://data/units/themes/yokai/yurei.tres",
	"res://data/units/themes/yokai/kitsune.tres",
	"res://data/units/themes/yokai/oni.tres",
]


func _init() -> void:
	print("\n=== M46 Yokai Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["all 9 Yokai units load",                 _test_roster_loads],
		["all units have Yokai tag",               _test_yokai_tag],
		["cross-units have 2 themes",              _test_cross_units],
		["rarity distribution 2:2:2:2:1",          _test_rarity],
		["cost == rarity + 1",                     _test_cost],
		["SLOW dominates (≥5 units)",              _test_slow_primary],
		["unit_ids unique",                        _test_unique_ids],
		["display_names unique",                   _test_unique_names],
	]

	for entry in tests:
		total += 1
		var name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + name)
		else:
			failed += 1
			print("  ✗ %s\n      → %s" % [name, err])

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _test_roster_loads() -> String:
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		if u == null:
			return "load failed: %s" % path
	return ""


func _test_yokai_tag() -> String:
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		if not u.themes.has("Yokai"):
			return "%s missing Yokai tag (themes=%s)" % [u.unit_id, str(u.themes)]
	return ""


func _test_cross_units() -> String:
	var crosses: Dictionary = {
		"inugami_doge":     "Memes",
		"pop_idol_kitsune": "MagicalGirls",
	}
	for unit_id in crosses.keys():
		var u: UnitData = null
		for path in YOKAI_ALL:
			var l := load(path) as UnitData
			if l.unit_id == unit_id:
				u = l
				break
		if u == null:
			return "missing %s" % unit_id
		if u.themes.size() != 2:
			return "%s has %d themes" % [unit_id, u.themes.size()]
		if not u.themes.has(crosses[unit_id]):
			return "%s missing %s tag" % [unit_id, crosses[unit_id]]
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		counts[u.rarity] += 1
	var expected: Array = [2, 2, 2, 2, 1]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d, expected %d (counts=%s)" \
					% [i + 1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost() -> String:
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		if u.cost != u.rarity + 1:
			return "%s: cost=%d, expected %d" % [u.unit_id, u.cost, u.rarity + 1]
	return ""


func _test_slow_primary() -> String:
	# SLOW-primary theme — at least 5 of 9 units must have SLOW keyword.
	var slow_count: int = 0
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		if u.keywords.has(KeywordType.SLOW):
			slow_count += 1
	if slow_count < 5:
		return "only %d units have SLOW (expected ≥5)" % slow_count
	return ""


func _test_unique_ids() -> String:
	var seen: Dictionary = {}
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		if seen.has(u.unit_id):
			return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""


func _test_unique_names() -> String:
	var seen: Dictionary = {}
	for path in YOKAI_ALL:
		var u := load(path) as UnitData
		if seen.has(u.display_name):
			return "duplicate name: %s" % u.display_name
		seen[u.display_name] = true
	return ""
