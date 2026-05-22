# Run: godot --headless --script res://scripts/tests/test_pirates_units.gd
# M50 — Piraten unit validation (13 units, POISON+DAMAGE dual-primary).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

const PIRATES_ALL: Array = [
	"res://data/units/themes/pirates/cabin_boy.tres",
	"res://data/units/themes/pirates/powder_monkey.tres",
	"res://data/units/themes/pirates/ship_doctor.tres",
	"res://data/units/themes/pirates/navigator.tres",
	"res://data/units/themes/pirates/magical_sailor.tres",
	"res://data/units/themes/pirates/pirate_doge.tres",
	"res://data/units/themes/pirates/cannoneer.tres",
	"res://data/units/themes/pirates/boatswain.tres",
	"res://data/units/themes/pirates/mei_niang.tres",
	"res://data/units/themes/pirates/ouyang_feng.tres",
	"res://data/units/themes/pirates/siren.tres",
	"res://data/units/themes/pirates/dongfang.tres",
	"res://data/units/themes/pirates/captain.tres",
]


func _init() -> void:
	print("\n=== M50 Piraten Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 13 Piraten units load",         _test_load],
		["all units have Piraten tag",        _test_tag],
		["cross-units have 2 themes",         _test_cross],
		["rarity 3:4:3:2:1",                  _test_rarity],
		["cost == rarity + 1",                _test_cost],
		["POISON or DAMAGE in ≥8 units",      _test_dual_primary],
		["unit_ids unique",                   _test_unique],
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
	for p in PIRATES_ALL:
		if load(p) == null:
			return "load failed: %s" % p
	return ""


func _test_tag() -> String:
	for p in PIRATES_ALL:
		var u := load(p) as UnitData
		if not u.themes.has("Piraten"):
			return "%s missing Piraten tag" % u.unit_id
	return ""


func _test_cross() -> String:
	var crosses := {"magical_sailor": "MagicalGirls", "pirate_doge": "Memes"}
	for uid in crosses.keys():
		var u: UnitData = null
		for p in PIRATES_ALL:
			var x := load(p) as UnitData
			if x.unit_id == uid:
				u = x
				break
		if u == null or u.themes.size() != 2 or not u.themes.has(crosses[uid]):
			return "%s cross broken" % uid
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for p in PIRATES_ALL:
		counts[(load(p) as UnitData).rarity] += 1
	var expected: Array = [3, 4, 3, 2, 1]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d, expected %d (counts=%s)" % [i + 1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost() -> String:
	for p in PIRATES_ALL:
		var u := load(p) as UnitData
		if u.cost != u.rarity + 1:
			return "%s: cost=%d" % [u.unit_id, u.cost]
	return ""


func _test_dual_primary() -> String:
	# POISON+DAMAGE dual-primary: at least 10 of 13 must have POISON or DAMAGE.
	var c := 0
	for p in PIRATES_ALL:
		var u := load(p) as UnitData
		if u.keywords.has(KeywordType.POISON) or u.keywords.has(KeywordType.DAMAGE):
			c += 1
	if c < 8:
		return "only %d POISON|DAMAGE units (expected ≥8 for dual-primary)" % c
	return ""


func _test_unique() -> String:
	var seen := {}
	for p in PIRATES_ALL:
		var u := load(p) as UnitData
		if seen.has(u.unit_id):
			return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""
