# Run: godot --headless --script res://scripts/tests/test_dot_split_tiebreaker.gd
#
# Regression-Test für DoT-Split-Determinismus (sim_champion.gd).
# Wenn mehrere Quellen denselben Keyword-Stack auf demselben Ziel halten,
# splittet `_append_dot_results` den Tick-Schaden largest-remainder über die
# Quellen. Bei identischen Gewichten / Anteilen muss die Sortierung über
# einen stabilen Tiebreaker (source_id ASC) aufgelöst werden — sonst hängt
# die Event-Reihenfolge an Dictionary-Insertion-Order und ist nicht
# replay-stabil zwischen Clients.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")


func _init() -> void:
	print("\n=== DoT-Split Tiebreaker Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["equal weights: source_ids sorted ascending",       _test_equal_weights_sorted],
		["equal weights: insertion order does not matter",   _test_insertion_order_invariant],
		["equal fracs: remainder distribution is stable",    _test_remainder_stable],
		["unequal weights: descending share, source_id ties", _test_mixed_tiebreaker],
		["_scale_sources_to_total stable across insertion",  _test_scale_sources_stable],
	]

	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + test_name)
		else:
			failed += 1
			print("  ✗ " + test_name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func _make_target() -> SimChampion:
	var c := SimChampion.new()
	c.id = "target"
	c.max_hp = 100
	c.hp = 100
	return c


func _source_ids(results: Array) -> Array:
	var out: Array = []
	for r in results:
		out.append(r["source_id"])
	return out


# ── Tests ────────────────────────────────────────────────────────────────────

func _test_equal_weights_sorted() -> String:
	# 3 sources with equal weights, total 9 → 3 each, no remainder.
	# Output must be ordered source_id ASC for stability.
	var c := _make_target()
	var weights: Dictionary = {"c": 3, "a": 3, "b": 3}
	var results: Array = []
	c._append_dot_results(results, KeywordType.BURN, weights, 9)
	var ids: Array = _source_ids(results)
	if ids != ["a", "b", "c"]:
		return "expected [a,b,c], got %s" % str(ids)
	return ""


func _test_insertion_order_invariant() -> String:
	# Same weights, different insertion orders → identical output.
	var permutations: Array = [
		{"a": 4, "b": 4, "c": 4},
		{"c": 4, "b": 4, "a": 4},
		{"b": 4, "a": 4, "c": 4},
		{"c": 4, "a": 4, "b": 4},
	]
	var reference: Array = []
	for i in range(permutations.size()):
		var c := _make_target()
		var results: Array = []
		c._append_dot_results(results, KeywordType.BURN, permutations[i], 12)
		var ids: Array = _source_ids(results)
		if i == 0:
			reference = ids
		elif ids != reference:
			return "insertion %s yielded %s, expected %s" % [
				str(permutations[i].keys()), str(ids), str(reference)]
	return ""


func _test_remainder_stable() -> String:
	# 3 sources with equal weights but total=10 → floor 3 each + 1 remainder.
	# The +1 must go to the source with the smallest id (deterministic).
	var c := _make_target()
	var weights: Dictionary = {"c": 1, "a": 1, "b": 1}
	var results: Array = []
	c._append_dot_results(results, KeywordType.BURN, weights, 10)
	# Shares: a=4, b=3, c=3 (a gets the remainder) — sorted descending = [a, b, c].
	# b and c tie on share=3, tiebreaker source_id ASC keeps b before c.
	var ids: Array = _source_ids(results)
	if ids != ["a", "b", "c"]:
		return "expected [a,b,c], got %s" % str(ids)
	# Damage values:
	if int(results[0]["damage"]) != 4:
		return "a should get 4, got %d" % int(results[0]["damage"])
	if int(results[1]["damage"]) != 3:
		return "b should get 3, got %d" % int(results[1]["damage"])
	if int(results[2]["damage"]) != 3:
		return "c should get 3, got %d" % int(results[2]["damage"])
	return ""


func _test_mixed_tiebreaker() -> String:
	# 4 sources, weights make shares = [5, 3, 3, 1]. The two ties on share=3
	# must resolve by source_id ASC.
	var c := _make_target()
	var weights: Dictionary = {"d": 1, "z": 3, "a": 5, "m": 3}
	var results: Array = []
	c._append_dot_results(results, KeywordType.BURN, weights, 12)
	var ids: Array = _source_ids(results)
	# Expected: a (5), m (3), z (3), d (1)
	if ids != ["a", "m", "z", "d"]:
		return "expected [a,m,z,d], got %s" % str(ids)
	return ""


func _test_scale_sources_stable() -> String:
	# _scale_sources_to_total uses the same _frac_desc sort. Equal weights
	# scaled to fewer total stacks must yield the same Dictionary regardless
	# of insertion order.
	var permutations: Array = [
		{"a": 3, "b": 3, "c": 3},
		{"c": 3, "a": 3, "b": 3},
		{"b": 3, "c": 3, "a": 3},
	]
	var reference: Dictionary = {}
	for i in range(permutations.size()):
		var buckets: Dictionary = permutations[i].duplicate()
		SimChampion._scale_sources_to_total(buckets, 7)
		if i == 0:
			reference = buckets
			continue
		if buckets.size() != reference.size():
			return "size mismatch at %d: %d vs %d" % [i, buckets.size(), reference.size()]
		for k in reference.keys():
			if not buckets.has(k):
				return "missing key %s at %d" % [k, i]
			if int(buckets[k]) != int(reference[k]):
				return "key %s: %d vs %d at %d" % [k, int(buckets[k]), int(reference[k]), i]
	return ""
