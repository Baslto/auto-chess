# Run: godot --headless --script res://scripts/tests/test_robots_units.gd
# M49 — Roboter unit validation (14 units, SHIELD-primary + HASTE-secondary).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

const ROBOTS_ALL: Array = [
	"res://data/units/themes/robots/wart_1.tres",
	"res://data/units/themes/robots/wache_2.tres",
	"res://data/units/themes/robots/boost_3.tres",
	"res://data/units/themes/robots/merc_7.tres",
	"res://data/units/themes/robots/scout_5.tres",
	"res://data/units/themes/robots/inferno_1.tres",
	"res://data/units/themes/robots/cryo_x.tres",
	"res://data/units/themes/robots/medic_12.tres",
	"res://data/units/themes/robots/emp_9.tres",
	"res://data/units/themes/robots/rust_bucket_666.tres",
	"res://data/units/themes/robots/mahou_delta.tres",
	"res://data/units/themes/robots/goliath_mk4.tres",
	"res://data/units/themes/robots/phantom_delta.tres",
	"res://data/units/themes/robots/overlord_omega.tres",
]


func _init() -> void:
	print("\n=== M49 Roboter Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 14 Roboter units load",      _test_load],
		["all units have Roboter tag",     _test_tag],
		["cross-units have 2 themes",      _test_cross],
		["rarity 3:5:3:2:1",               _test_rarity],
		["cost == rarity + 1",             _test_cost],
		["SHIELD dominates (≥7 units)",    _test_shield_primary],
		["unit_ids unique",                _test_unique],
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


func _test_load() -> String:
	for p in ROBOTS_ALL:
		if load(p) == null:
			return "load failed: %s" % p
	return ""


func _test_tag() -> String:
	for p in ROBOTS_ALL:
		var u := load(p) as UnitData
		if not u.themes.has("Roboter"):
			return "%s missing Roboter tag" % u.unit_id
	return ""


func _test_cross() -> String:
	var crosses := {"rust_bucket_666": "Piraten", "mahou_delta": "MagicalGirls"}
	for uid in crosses.keys():
		var u: UnitData = null
		for p in ROBOTS_ALL:
			var x := load(p) as UnitData
			if x.unit_id == uid:
				u = x
				break
		if u == null or u.themes.size() != 2 or not u.themes.has(crosses[uid]):
			return "%s cross broken" % uid
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for p in ROBOTS_ALL:
		counts[(load(p) as UnitData).rarity] += 1
	var expected: Array = [3, 5, 3, 2, 1]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d, expected %d (counts=%s)" % [i + 1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost() -> String:
	for p in ROBOTS_ALL:
		var u := load(p) as UnitData
		if u.cost != u.rarity + 1:
			return "%s: cost=%d" % [u.unit_id, u.cost]
	return ""


func _test_shield_primary() -> String:
	var c := 0
	for p in ROBOTS_ALL:
		if (load(p) as UnitData).keywords.has(KeywordType.SHIELD):
			c += 1
	if c < 7:
		return "only %d SHIELD units (expected ≥7 for SHIELD-primary)" % c
	return ""


func _test_unique() -> String:
	var seen := {}
	for p in ROBOTS_ALL:
		var u := load(p) as UnitData
		if seen.has(u.unit_id):
			return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""
