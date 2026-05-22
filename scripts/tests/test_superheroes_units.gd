# M52 — Superhelden units (10).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")

const SH_ALL: Array = [
	"res://data/units/themes/superheroes/streamer_x.tres",
	"res://data/units/themes/superheroes/dr_recovery.tres",
	"res://data/units/themes/superheroes/inkblot.tres",
	"res://data/units/themes/superheroes/knight_watch.tres",
	"res://data/units/themes/superheroes/oma_garn.tres",
	"res://data/units/themes/superheroes/blur.tres",
	"res://data/units/themes/superheroes/plus_ultra.tres",
	"res://data/units/themes/superheroes/tech_mogul.tres",
	"res://data/units/themes/superheroes/mindbender.tres",
	"res://data/units/themes/superheroes/apex.tres",
]


func _init() -> void:
	print("\n=== M52 Superhelden Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 10 load",                   _test_load],
		["all have Superheroes tag",      _test_tag],
		["rarity 2:2:3:2:1",              _test_rarity],
		["cost == rarity + 1",            _test_cost],
		["unique ids",                    _test_unique],
	]
	for entry in tests:
		total += 1
		var err: String = entry[1].call()
		if err.is_empty(): print("  ✓ " + entry[0])
		else: failed += 1; print("  ✗ %s\n      → %s" % [entry[0], err])
	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _test_load() -> String:
	for p in SH_ALL:
		if load(p) == null: return "load failed: %s" % p
	return ""


func _test_tag() -> String:
	for p in SH_ALL:
		var u := load(p) as UnitData
		if not u.themes.has("Superheroes"): return "%s missing tag" % u.unit_id
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for p in SH_ALL: counts[(load(p) as UnitData).rarity] += 1
	var expected: Array = [2, 2, 3, 2, 1]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d vs %d (counts=%s)" % [i+1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost() -> String:
	for p in SH_ALL:
		var u := load(p) as UnitData
		if u.cost != u.rarity + 1: return "%s cost" % u.unit_id
	return ""


func _test_unique() -> String:
	var seen := {}
	for p in SH_ALL:
		var u := load(p) as UnitData
		if seen.has(u.unit_id): return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""
