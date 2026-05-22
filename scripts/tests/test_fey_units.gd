# Run: godot --headless --script res://scripts/tests/test_fey_units.gd
# M48 — Fey unit validation (9 units, HEAL-primary).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

const FEY_ALL: Array = [
	"res://data/units/themes/fey/pixie.tres",
	"res://data/units/themes/fey/phooka.tres",
	"res://data/units/themes/fey/dryad.tres",
	"res://data/units/themes/fey/punk_banshee.tres",
	"res://data/units/themes/fey/druid.tres",
	"res://data/units/themes/fey/beast_druid.tres",
	"res://data/units/themes/fey/banshee.tres",
	"res://data/units/themes/fey/unicorn.tres",
	"res://data/units/themes/fey/treant.tres",
]


func _init() -> void:
	print("\n=== M48 Fey Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 9 Fey units load",      _test_load],
		["all units have Fey tag",    _test_tag],
		["cross-units have 2 themes", _test_cross],
		["rarity 2:2:2:2:1",          _test_rarity],
		["cost == rarity + 1",        _test_cost],
		["HEAL dominates (≥4 units)", _test_heal_primary],
		["unit_ids unique",           _test_unique],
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
	for p in FEY_ALL:
		if load(p) == null:
			return "load failed: %s" % p
	return ""


func _test_tag() -> String:
	for p in FEY_ALL:
		var u := load(p) as UnitData
		if not u.themes.has("Fey"):
			return "%s missing Fey tag" % u.unit_id
	return ""


func _test_cross() -> String:
	var crosses := {"beast_druid": "Tiere", "punk_banshee": "Memes"}
	for uid in crosses.keys():
		var u: UnitData = null
		for p in FEY_ALL:
			var x := load(p) as UnitData
			if x.unit_id == uid:
				u = x
				break
		if u == null or u.themes.size() != 2 or not u.themes.has(crosses[uid]):
			return "%s cross broken" % uid
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for p in FEY_ALL:
		counts[(load(p) as UnitData).rarity] += 1
	var expected: Array = [2, 2, 2, 2, 1]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d, expected %d" % [i + 1, counts[i], expected[i]]
	return ""


func _test_cost() -> String:
	for p in FEY_ALL:
		var u := load(p) as UnitData
		if u.cost != u.rarity + 1:
			return "%s: cost=%d" % [u.unit_id, u.cost]
	return ""


func _test_heal_primary() -> String:
	var c := 0
	for p in FEY_ALL:
		if (load(p) as UnitData).keywords.has(KeywordType.HEALING):
			c += 1
	if c < 4:
		return "only %d HEAL units" % c
	return ""


func _test_unique() -> String:
	var seen := {}
	for p in FEY_ALL:
		var u := load(p) as UnitData
		if seen.has(u.unit_id):
			return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""
