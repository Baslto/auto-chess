# M53 — Fahrzeuge units (12).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")

const VEH_ALL: Array = [
	"res://data/units/themes/vehicles/e_scooter.tres",
	"res://data/units/themes/vehicles/ambulance.tres",
	"res://data/units/themes/vehicles/bumper_car.tres",
	"res://data/units/themes/vehicles/police_car.tres",
	"res://data/units/themes/vehicles/wizard_broom.tres",
	"res://data/units/themes/vehicles/apache.tres",
	"res://data/units/themes/vehicles/race_car.tres",
	"res://data/units/themes/vehicles/fire_truck.tres",
	"res://data/units/themes/vehicles/ice_cream_truck.tres",
	"res://data/units/themes/vehicles/tank.tres",
	"res://data/units/themes/vehicles/ufo.tres",
	"res://data/units/themes/vehicles/drachen_bus.tres",
]


func _init() -> void:
	print("\n=== M53 Fahrzeuge Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 12 load",                    _test_load],
		["all have Fahrzeuge tag",         _test_tag],
		["3 cross-units to 3 themes",      _test_cross],
		["rarity 3:3:3:2:1",               _test_rarity],
		["cost == rarity + 1",             _test_cost],
		["unique ids",                     _test_unique],
	]
	for entry in tests:
		total += 1
		var err: String = entry[1].call()
		if err.is_empty(): print("  ✓ " + entry[0])
		else: failed += 1; print("  ✗ %s\n      → %s" % [entry[0], err])
	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _test_load() -> String:
	for p in VEH_ALL:
		if load(p) == null: return "load failed: %s" % p
	return ""


func _test_tag() -> String:
	for p in VEH_ALL:
		var u := load(p) as UnitData
		if not u.themes.has("Fahrzeuge"): return "%s missing tag" % u.unit_id
	return ""


func _test_cross() -> String:
	var crosses := {"wizard_broom": "Fey", "ufo": "Roboter", "drachen_bus": "Xianxia"}
	for uid in crosses.keys():
		var u: UnitData = null
		for p in VEH_ALL:
			var x := load(p) as UnitData
			if x.unit_id == uid: u = x; break
		if u == null or u.themes.size() != 2 or not u.themes.has(crosses[uid]):
			return "%s cross broken" % uid
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for p in VEH_ALL: counts[(load(p) as UnitData).rarity] += 1
	var expected: Array = [3, 3, 3, 2, 1]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d vs %d (counts=%s)" % [i+1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost() -> String:
	for p in VEH_ALL:
		var u := load(p) as UnitData
		if u.cost != u.rarity + 1: return "%s cost" % u.unit_id
	return ""


func _test_unique() -> String:
	var seen := {}
	for p in VEH_ALL:
		var u := load(p) as UnitData
		if seen.has(u.unit_id): return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""
