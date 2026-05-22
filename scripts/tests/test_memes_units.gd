# M55 — Memes units (9).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")

const M_ALL: Array = [
	"res://data/units/themes/memes/npc.tres",
	"res://data/units/themes/memes/doge.tres",
	"res://data/units/themes/memes/trollface.tres",
	"res://data/units/themes/memes/sad_pepe.tres",
	"res://data/units/themes/memes/stonks_man.tres",
	"res://data/units/themes/memes/karen.tres",
	"res://data/units/themes/memes/this_is_fine.tres",
	"res://data/units/themes/memes/gigachad.tres",
	"res://data/units/themes/memes/nyan_cat.tres",
]


func _init() -> void:
	print("\n=== M55 Memes Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 9 load",                     _test_load],
		["all have Memes tag",             _test_tag],
		["Doge has Tiere cross",           _test_cross],
		["rarity 2:2:1:2:2",               _test_rarity],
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
	for p in M_ALL:
		if load(p) == null: return "load failed: %s" % p
	return ""


func _test_tag() -> String:
	for p in M_ALL:
		var u := load(p) as UnitData
		if not u.themes.has("Memes"): return "%s missing tag" % u.unit_id
	return ""


func _test_cross() -> String:
	var doge := load("res://data/units/themes/memes/doge.tres") as UnitData
	if doge.themes.size() != 2 or not doge.themes.has("Tiere"):
		return "Doge missing Tiere cross"
	return ""


func _test_rarity() -> String:
	var counts: Array = [0, 0, 0, 0, 0]
	for p in M_ALL: counts[(load(p) as UnitData).rarity] += 1
	var expected: Array = [2, 2, 1, 2, 2]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: %d vs %d (counts=%s)" % [i+1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost() -> String:
	for p in M_ALL:
		var u := load(p) as UnitData
		if u.cost != u.rarity + 1: return "%s cost" % u.unit_id
	return ""


func _test_unique() -> String:
	var seen := {}
	for p in M_ALL:
		var u := load(p) as UnitData
		if seen.has(u.unit_id): return "duplicate: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""
