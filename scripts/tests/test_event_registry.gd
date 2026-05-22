# Run: godot --headless --script res://scripts/tests/test_event_registry.gd
#
# M61 Schritt 2: EventRegistry autoload tests.
# Validates lazy-load behaviour + filtering by min_level and max_per_run.
extends SceneTree

const EventRegistry := preload("res://autoloads/event_registry.gd")
const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")

func _init() -> void:
	print("\n=== M61 Schritt 2: EventRegistry ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Load
		["registry loads 14 events from data/events/", _test_count],
		["all expected event_ids present",             _test_all_ids],
		["unknown id returns null",                    _test_unknown_returns_null],
		# Spot checks per type
		["shop_standard: SHOP/FilterMode.NONE/L≥1",    _test_spot_shop_standard],
		["shop_keyword: SHOP/FilterMode.KEYWORD/L≥2",  _test_spot_shop_keyword],
		["shop_ultra_focus: RARITY filter + boost",    _test_spot_shop_ultra_focus],
		["gold_small: GOLD payload.gold=5",            _test_spot_gold_small],
		["xp_boost: XP payload.xp=4",                  _test_spot_xp_boost],
		["extra_pve_legendary: difficulty=5/L≥8",      _test_spot_extra_pve_legendary],
		["gold_interest_doubler: max_per_run=1",       _test_spot_interest_doubler],
		# Level gating
		["get_eligible at L1 excludes L≥2 events",     _test_eligible_l1],
		["get_eligible at L8 includes all events",     _test_eligible_l8],
		["get_eligible at L4 includes gold_large",     _test_eligible_l4_gold_large],
		# Max-per-run gating
		["max_per_run cap filters used-up events",     _test_max_per_run_cap],
		["max_per_run=-1 events are never cap-filtered", _test_max_per_run_unlimited],
		# Reload
		["reload() repopulates registry",              _test_reload_idempotent],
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


# ── Helpers ─────────────────────────────────────────────────────────────────

func _new_registry() -> EventRegistry:
	# Schicht-2 test pattern: instantiate directly without autoload wiring.
	return EventRegistry.new()

const EXPECTED_IDS: Array = [
	"shop_standard", "shop_keyword", "shop_theme",
	"shop_ultra_focus", "shop_legendary_focus",
	"gold_small", "gold_large", "gold_interest_doubler",
	"xp_boost",
	"extra_pve_common", "extra_pve_uncommon", "extra_pve_rare",
	"extra_pve_ultra", "extra_pve_legendary",
]


# ── Load ────────────────────────────────────────────────────────────────────

func _test_count() -> String:
	var r := _new_registry()
	if r.count() != EXPECTED_IDS.size():
		return "count=%d, expected %d" % [r.count(), EXPECTED_IDS.size()]
	return ""

func _test_all_ids() -> String:
	var r := _new_registry()
	var ids: Array = r.all_ids()
	for expected in EXPECTED_IDS:
		if not (expected in ids):
			return "missing event_id: %s" % expected
	return ""

func _test_unknown_returns_null() -> String:
	var r := _new_registry()
	if r.get_data("does_not_exist_xyz") != null:
		return "expected null for unknown id"
	return ""


# ── Spot checks ─────────────────────────────────────────────────────────────

func _test_spot_shop_standard() -> String:
	var r := _new_registry()
	var e := r.get_data("shop_standard")
	if e == null: return "shop_standard not found"
	if e.event_type != EventType.SHOP: return "event_type != SHOP"
	if e.filter_mode != FilterMode.NONE: return "filter_mode != NONE"
	if e.min_level != 1: return "min_level != 1"
	return ""

func _test_spot_shop_keyword() -> String:
	var r := _new_registry()
	var e := r.get_data("shop_keyword")
	if e == null: return "shop_keyword not found"
	if e.event_type != EventType.SHOP: return "event_type != SHOP"
	if e.filter_mode != FilterMode.KEYWORD: return "filter_mode != KEYWORD"
	if e.min_level != 2: return "min_level != 2"
	return ""

func _test_spot_shop_ultra_focus() -> String:
	var r := _new_registry()
	var e := r.get_data("shop_ultra_focus")
	if e == null: return "not found"
	if e.filter_mode != FilterMode.RARITY: return "filter_mode != RARITY"
	if e.rarity_focus < 0: return "rarity_focus unset"
	if float(e.payload.get("boost", 0.0)) != 0.4:
		return "boost should be 0.4"
	return ""

func _test_spot_gold_small() -> String:
	var r := _new_registry()
	var e := r.get_data("gold_small")
	if e == null: return "not found"
	if e.event_type != EventType.GOLD: return "event_type != GOLD"
	if int(e.payload.get("gold", 0)) != 5:
		return "payload.gold != 5"
	return ""

func _test_spot_xp_boost() -> String:
	var r := _new_registry()
	var e := r.get_data("xp_boost")
	if e == null: return "not found"
	if e.event_type != EventType.XP: return "event_type != XP"
	if int(e.payload.get("xp", 0)) != 4:
		return "payload.xp != 4"
	return ""

func _test_spot_extra_pve_legendary() -> String:
	var r := _new_registry()
	var e := r.get_data("extra_pve_legendary")
	if e == null: return "not found"
	if e.event_type != EventType.EXTRA_PVE: return "event_type != EXTRA_PVE"
	if int(e.payload.get("difficulty", 0)) != 5:
		return "payload.difficulty != 5"
	if e.min_level != 8: return "min_level != 8"
	return ""

func _test_spot_interest_doubler() -> String:
	var r := _new_registry()
	var e := r.get_data("gold_interest_doubler")
	if e == null: return "not found"
	if e.max_per_run != 1: return "max_per_run != 1"
	return ""


# ── Level gating ───────────────────────────────────────────────────────────

func _test_eligible_l1() -> String:
	var r := _new_registry()
	var elig: Array = r.get_eligible(1)
	# At L1, only events with min_level==1 should be eligible.
	# Per spec: shop_standard, gold_small, xp_boost, extra_pve_common.
	var ids: Array = []
	for e in elig:
		ids.append(e.event_id)
	if "shop_standard" not in ids:
		return "L1 should include shop_standard"
	if "shop_keyword" in ids:
		return "L1 should NOT include shop_keyword (min_level=2)"
	if "shop_ultra_focus" in ids:
		return "L1 should NOT include shop_ultra_focus (min_level=5)"
	if "extra_pve_legendary" in ids:
		return "L1 should NOT include extra_pve_legendary (min_level=8)"
	return ""

func _test_eligible_l8() -> String:
	var r := _new_registry()
	var elig: Array = r.get_eligible(8)
	if elig.size() != EXPECTED_IDS.size():
		return "L8 should yield all %d events, got %d" \
			% [EXPECTED_IDS.size(), elig.size()]
	return ""

func _test_eligible_l4_gold_large() -> String:
	var r := _new_registry()
	var elig: Array = r.get_eligible(4)
	var ids: Array = []
	for e in elig:
		ids.append(e.event_id)
	if "gold_large" not in ids:
		return "L4 should include gold_large (min_level=4)"
	if "shop_ultra_focus" in ids:
		return "L4 should NOT include shop_ultra_focus (min_level=5)"
	return ""


# ── Max-per-run gating ─────────────────────────────────────────────────────

func _test_max_per_run_cap() -> String:
	var r := _new_registry()
	# gold_interest_doubler has max_per_run=1. After 1 use, it should be filtered.
	var used := {"gold_interest_doubler": 1}
	var elig: Array = r.get_eligible(10, used)
	for e in elig:
		if e.event_id == "gold_interest_doubler":
			return "gold_interest_doubler should be filtered at usage=1"
	return ""

func _test_max_per_run_unlimited() -> String:
	var r := _new_registry()
	# shop_standard has max_per_run=-1 (unlimited). Even at usage=100 it stays.
	var used := {"shop_standard": 100}
	var elig: Array = r.get_eligible(10, used)
	for e in elig:
		if e.event_id == "shop_standard":
			return ""
	return "shop_standard should never be cap-filtered"


# ── Reload ─────────────────────────────────────────────────────────────────

func _test_reload_idempotent() -> String:
	var r := _new_registry()
	var n1: int = r.count()
	r.reload()
	var n2: int = r.count()
	if n1 != n2: return "count changed across reload: %d → %d" % [n1, n2]
	return ""
