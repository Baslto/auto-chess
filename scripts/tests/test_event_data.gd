# Run: godot --headless --script res://scripts/tests/test_event_data.gd
#
# M61 Schritt 1: EventData + EventType + FilterMode foundation tests.
# Schicht-1: pure resource integrity, no Node/Autoload.
extends SceneTree

const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")

func _init() -> void:
	print("\n=== M61 Schritt 1: EventData Foundation ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Enums
		["EventType enum has expected variants", _test_event_type_values],
		["FilterMode enum has expected variants", _test_filter_mode_values],
		["EventType variants are distinct", _test_event_type_distinct],
		["FilterMode variants are distinct", _test_filter_mode_distinct],
		# EventData defaults
		["EventData defaults are sensible", _test_event_data_defaults],
		# Roundtrip
		["EventData save/load roundtrip preserves fields", _test_event_data_roundtrip],
		# Type-specific payload patterns
		["GOLD event payload accepts gold field", _test_gold_payload],
		["EXTRA_PVE event payload accepts difficulty field", _test_extra_pve_payload],
		["SHOP RARITY payload accepts boost field", _test_shop_rarity_payload],
		# Filter pool
		["filter_pool is PackedStringArray", _test_filter_pool_type],
		["filter_pool empty by default", _test_filter_pool_default_empty],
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


# ── Enums ───────────────────────────────────────────────────────────────────

func _test_event_type_values() -> String:
	# Sanity-check the named variants exist as int constants.
	if EventType.SHOP < 0: return "SHOP unset"
	if EventType.GOLD < 0: return "GOLD unset"
	if EventType.XP < 0: return "XP unset"
	if EventType.EXTRA_PVE < 0: return "EXTRA_PVE unset"
	return ""

func _test_filter_mode_values() -> String:
	if FilterMode.NONE < 0: return "NONE unset"
	if FilterMode.KEYWORD < 0: return "KEYWORD unset"
	if FilterMode.THEME < 0: return "THEME unset"
	if FilterMode.RARITY < 0: return "RARITY unset"
	return ""

func _test_event_type_distinct() -> String:
	var seen := {}
	for v in [EventType.SHOP, EventType.GOLD, EventType.XP, EventType.EXTRA_PVE]:
		if seen.has(v): return "duplicate EventType value: %d" % v
		seen[v] = true
	return ""

func _test_filter_mode_distinct() -> String:
	var seen := {}
	for v in [FilterMode.NONE, FilterMode.KEYWORD, FilterMode.THEME, FilterMode.RARITY]:
		if seen.has(v): return "duplicate FilterMode value: %d" % v
		seen[v] = true
	return ""


# ── EventData defaults ─────────────────────────────────────────────────────

func _test_event_data_defaults() -> String:
	var e := EventData.new()
	if e.event_id != "": return "event_id default should be empty"
	if e.event_type != EventType.SHOP:
		return "event_type default should be SHOP"
	if e.weight != 100: return "weight default 100 expected"
	if e.min_level != 1: return "min_level default 1 expected"
	if e.max_per_run != -1: return "max_per_run default -1 expected"
	if e.filter_mode != FilterMode.NONE:
		return "filter_mode default should be NONE"
	if not e.filter_pool.is_empty():
		return "filter_pool default should be empty"
	if e.rarity_focus != -1: return "rarity_focus default -1 expected"
	if not e.payload.is_empty():
		return "payload default should be empty Dictionary"
	return ""


# ── Roundtrip ───────────────────────────────────────────────────────────────

func _test_event_data_roundtrip() -> String:
	var e := EventData.new()
	e.event_id = "shop_keyword"
	e.event_type = EventType.SHOP
	e.display_name = "Keyword Shop"
	e.description = "A shop focused on one keyword."
	e.weight = 80
	e.min_level = 2
	e.max_per_run = 3
	e.filter_mode = FilterMode.KEYWORD
	e.filter_pool = PackedStringArray(["DAMAGE", "SHIELD"])
	e.payload = {"boost": 0.0}

	var path := "user://test_event_data_roundtrip.tres"
	var err := ResourceSaver.save(e, path)
	if err != OK:
		return "save failed: %d" % err

	var loaded: EventData = ResourceLoader.load(path)
	if loaded == null: return "load returned null"
	if loaded.event_id != "shop_keyword": return "event_id mismatch"
	if loaded.event_type != EventType.SHOP: return "event_type mismatch"
	if loaded.display_name != "Keyword Shop": return "display_name mismatch"
	if loaded.weight != 80: return "weight mismatch"
	if loaded.min_level != 2: return "min_level mismatch"
	if loaded.max_per_run != 3: return "max_per_run mismatch"
	if loaded.filter_mode != FilterMode.KEYWORD: return "filter_mode mismatch"
	if loaded.filter_pool.size() != 2:
		return "filter_pool size mismatch: %d" % loaded.filter_pool.size()
	if loaded.filter_pool[0] != "DAMAGE":
		return "filter_pool[0]=%s" % loaded.filter_pool[0]
	if not loaded.payload.has("boost"): return "payload missing boost"
	return ""


# ── Payload shapes ─────────────────────────────────────────────────────────

func _test_gold_payload() -> String:
	var e := EventData.new()
	e.event_id = "gold_small"
	e.event_type = EventType.GOLD
	e.payload = {"gold": 5}
	if int(e.payload.get("gold", 0)) != 5:
		return "payload.gold not preserved"
	return ""

func _test_extra_pve_payload() -> String:
	var e := EventData.new()
	e.event_id = "extra_pve_common"
	e.event_type = EventType.EXTRA_PVE
	e.payload = {"difficulty": 1, "reward_gold": 1}
	if int(e.payload.get("difficulty", 0)) != 1: return "difficulty not preserved"
	if int(e.payload.get("reward_gold", 0)) != 1: return "reward_gold not preserved"
	return ""

func _test_shop_rarity_payload() -> String:
	var e := EventData.new()
	e.event_id = "shop_ultra_focus"
	e.event_type = EventType.SHOP
	e.filter_mode = FilterMode.RARITY
	e.rarity_focus = 3  # placeholder; real RarityType.ULTRA used at runtime
	e.payload = {"boost": 0.4}
	if float(e.payload.get("boost", 0.0)) != 0.4:
		return "boost not preserved"
	return ""


# ── filter_pool ─────────────────────────────────────────────────────────────

func _test_filter_pool_type() -> String:
	var e := EventData.new()
	e.filter_pool = PackedStringArray(["yokai", "fey"])
	if not (e.filter_pool is PackedStringArray):
		return "filter_pool should be PackedStringArray"
	if e.filter_pool.size() != 2: return "size != 2"
	return ""

func _test_filter_pool_default_empty() -> String:
	var e := EventData.new()
	if not e.filter_pool.is_empty(): return "default should be empty"
	return ""
