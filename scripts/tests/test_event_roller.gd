# Run: godot --headless --script res://scripts/tests/test_event_roller.gd
#
# M61 Schritt 3: EventRoller (deterministic) + RolledEvent snapshot tests.
# Schicht-1 only — synthetic EventData fixtures, no autoload.
extends SceneTree

const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")
const EventRoller := preload("res://scripts/battle/event_roller.gd")


func _init() -> void:
	print("\n=== M61 Schritt 3: EventRoller ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# RolledEvent
		["RolledEvent defaults",                       _test_rolled_event_defaults],
		["RolledEvent snapshot roundtrip",             _test_rolled_event_snap],
		# Deterministic rolling
		["same seed → same option set",                _test_determinism],
		["different seeds eventually differ",          _test_seed_variation],
		# Option counts
		["pool ≥ MAX → exactly OPTIONS_MAX options",   _test_full_pool],
		["pool < MAX returns smaller slot",            _test_small_pool],
		["empty pool returns empty slot",              _test_empty_pool],
		# Exclusion
		["excluded_ids never appear in result",        _test_exclusion],
		["exclusion of all events returns empty",      _test_exclusion_full],
		# No duplicates within a slot
		["no duplicate event_id within one slot",      _test_no_intra_slot_duplicates],
		# Tag sub-roll
		["NONE filter_mode → resolved_tag empty",      _test_tag_none],
		["RARITY filter_mode → resolved_tag empty",    _test_tag_rarity],
		["THEME filter_pool used when non-empty",      _test_tag_filter_pool],
		["THEME falls back to available_tags",         _test_tag_fallback],
		["THEME with no candidates → empty resolved_tag", _test_tag_no_candidates],
		# Weighted sampling
		["heavy weight dominates over many rolls",     _test_weighting],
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
			print("  ✗ " + name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Fixtures ────────────────────────────────────────────────────────────────

func _make_event(event_id: String, weight: int = 100, fmode: int = FilterMode.NONE,
		pool: Array = []) -> EventData:
	var e := EventData.new()
	e.event_id = event_id
	e.event_type = EventType.SHOP
	e.weight = weight
	e.filter_mode = fmode
	if not pool.is_empty():
		e.filter_pool = PackedStringArray(pool)
	return e

func _make_rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return rng

func _ids_of(rolled: Array) -> Array:
	var out: Array = []
	for r in rolled:
		out.append(r.event_id)
	return out


# ── RolledEvent ─────────────────────────────────────────────────────────────

func _test_rolled_event_defaults() -> String:
	var re := RolledEvent.new()
	if re.event_id != "": return "event_id default"
	if re.resolved_tag != "": return "resolved_tag default"
	if re.seed != 0: return "seed default"
	if re.consumed: return "consumed default"
	return ""

func _test_rolled_event_snap() -> String:
	var re := RolledEvent.new()
	re.event_id = "shop_keyword"
	re.resolved_tag = "DAMAGE"
	re.seed = 12345
	re.consumed = true
	var snap: Dictionary = re.to_snap()
	var rev := RolledEvent.from_snap(snap)
	if rev.event_id != re.event_id: return "event_id mismatch"
	if rev.resolved_tag != re.resolved_tag: return "resolved_tag mismatch"
	if rev.seed != re.seed: return "seed mismatch"
	if rev.consumed != re.consumed: return "consumed mismatch"
	return ""


# ── Determinism ────────────────────────────────────────────────────────────

func _test_determinism() -> String:
	var pool: Array = [
		_make_event("a"), _make_event("b"), _make_event("c"),
		_make_event("d"), _make_event("e"),
	]
	var a: Array = EventRoller.roll_slot(pool, [], _make_rng(42))
	var b: Array = EventRoller.roll_slot(pool, [], _make_rng(42))
	if _ids_of(a) != _ids_of(b):
		return "rolls differ: %s vs %s" % [str(_ids_of(a)), str(_ids_of(b))]
	return ""

func _test_seed_variation() -> String:
	var pool: Array = [
		_make_event("a"), _make_event("b"), _make_event("c"),
		_make_event("d"), _make_event("e"), _make_event("f"),
	]
	var seen_distinct: bool = false
	var first: Array = _ids_of(EventRoller.roll_slot(pool, [], _make_rng(1)))
	for s in range(2, 30):
		var roll: Array = _ids_of(EventRoller.roll_slot(pool, [], _make_rng(s)))
		if roll != first:
			seen_distinct = true
			break
	if not seen_distinct:
		return "expected at least one differing roll across 30 seeds"
	return ""


# ── Option counts ──────────────────────────────────────────────────────────

func _test_full_pool() -> String:
	var pool: Array = [
		_make_event("a"), _make_event("b"), _make_event("c"),
		_make_event("d"), _make_event("e"),
	]
	var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(7))
	if roll.size() != EventRoller.OPTIONS_MAX:
		return "expected %d, got %d" % [EventRoller.OPTIONS_MAX, roll.size()]
	return ""

func _test_small_pool() -> String:
	var pool: Array = [_make_event("a"), _make_event("b")]
	var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(7))
	if roll.size() != 2:
		return "expected 2, got %d" % roll.size()
	return ""

func _test_empty_pool() -> String:
	var roll: Array = EventRoller.roll_slot([], [], _make_rng(7))
	if not roll.is_empty():
		return "expected empty"
	return ""


# ── Exclusion ──────────────────────────────────────────────────────────────

func _test_exclusion() -> String:
	var pool: Array = [
		_make_event("a"), _make_event("b"), _make_event("c"),
		_make_event("d"), _make_event("e"),
	]
	for s in range(20):
		var roll: Array = EventRoller.roll_slot(pool, ["b", "d"], _make_rng(s))
		for re in roll:
			if re.event_id == "b" or re.event_id == "d":
				return "excluded id %s appeared at seed %d" % [re.event_id, s]
	return ""

func _test_exclusion_full() -> String:
	var pool: Array = [_make_event("a"), _make_event("b")]
	var roll: Array = EventRoller.roll_slot(pool, ["a", "b"], _make_rng(1))
	if not roll.is_empty():
		return "expected empty after excluding everything"
	return ""


# ── No intra-slot duplicates ───────────────────────────────────────────────

func _test_no_intra_slot_duplicates() -> String:
	var pool: Array = [
		_make_event("a"), _make_event("b"), _make_event("c"),
		_make_event("d"), _make_event("e"),
	]
	for s in range(20):
		var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(s))
		var ids: Array = _ids_of(roll)
		var seen := {}
		for id in ids:
			if seen.has(id):
				return "duplicate %s at seed %d (ids=%s)" % [id, s, str(ids)]
			seen[id] = true
	return ""


# ── Tag sub-roll ───────────────────────────────────────────────────────────

func _test_tag_none() -> String:
	var pool: Array = [_make_event("shop_standard")]
	var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(1))
	if roll[0].resolved_tag != "":
		return "expected empty resolved_tag, got '%s'" % roll[0].resolved_tag
	return ""

func _test_tag_rarity() -> String:
	var e := _make_event("shop_ultra_focus", 100, FilterMode.RARITY)
	var pool: Array = [e]
	var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(1))
	if roll[0].resolved_tag != "":
		return "RARITY should leave resolved_tag empty"
	return ""

func _test_tag_filter_pool() -> String:
	# When EventData.filter_pool is non-empty, it takes precedence.
	var e := _make_event("shop_theme", 100, FilterMode.THEME, ["yokai", "fey"])
	var pool: Array = [e]
	# available_tags suggests "robots" — but filter_pool should override.
	var rolled_tags := {}
	for s in range(20):
		var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(s), {FilterMode.THEME: ["robots"]})
		var tag: String = roll[0].resolved_tag
		if not (tag in ["yokai", "fey"]):
			return "got tag '%s' which is not in filter_pool" % tag
		rolled_tags[tag] = true
	# Both tags should appear across 20 seeds.
	if not rolled_tags.has("yokai") or not rolled_tags.has("fey"):
		return "expected both filter_pool tags to be picked across seeds"
	return ""

func _test_tag_fallback() -> String:
	# When EventData.filter_pool is empty, fall back to available_tags.
	var e := _make_event("shop_theme", 100, FilterMode.THEME, [])
	var pool: Array = [e]
	var available := {FilterMode.THEME: ["beasts", "demonic", "eldritch"]}
	for s in range(10):
		var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(s), available)
		var tag: String = roll[0].resolved_tag
		if not (tag in ["beasts", "demonic", "eldritch"]):
			return "got tag '%s' which is not in available_tags" % tag
	return ""

func _test_tag_no_candidates() -> String:
	var e := _make_event("shop_theme", 100, FilterMode.THEME, [])
	var pool: Array = [e]
	var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(1), {})
	if roll[0].resolved_tag != "":
		return "expected empty when no candidates available"
	return ""


# ── Weighted sampling ──────────────────────────────────────────────────────

func _test_weighting() -> String:
	# Heavy-weight event "h" (weight 1000) vs three light events (weight 1 each).
	# Over many rolls, "h" should appear in the vast majority of slot results.
	var pool: Array = [
		_make_event("h", 1000), _make_event("a", 1),
		_make_event("b", 1), _make_event("c", 1),
	]
	var h_count: int = 0
	var iterations: int = 200
	for s in range(iterations):
		var roll: Array = EventRoller.roll_slot(pool, [], _make_rng(s))
		for re in roll:
			if re.event_id == "h":
				h_count += 1
				break
	# Pool size 4, OPTIONS_MAX 3 → h appears in essentially every slot.
	# Hard floor: 90% of slots contain h.
	if h_count < int(iterations * 0.9):
		return "h appeared in only %d / %d rolls (expected ≥ %d)" \
			% [h_count, iterations, int(iterations * 0.9)]
	return ""
