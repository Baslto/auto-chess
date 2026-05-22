# Run: godot --headless --script res://scripts/tests/test_event_handler.gd
#
# M61 Schritt 4: EventHandler.execute() tests for GOLD + XP (simplest paths).
# SHOP / EXTRA_PVE are deliberately stubbed; tests just verify they return false
# without throwing.
extends SceneTree

const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")
const EventContext := preload("res://scripts/data/event_context.gd")
const EventHandler := preload("res://scripts/battle/event_handler.gd")
const GoldManager := preload("res://autoloads/gold_manager.gd")
const LevelManager := preload("res://autoloads/level_manager.gd")


func _init() -> void:
	print("\n=== M61 Schritt 4: EventHandler ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Dispatch + guards
		["execute(null) returns false",                _test_execute_null],
		["execute on unknown event_id returns false",  _test_execute_unknown],
		# GOLD
		["GOLD event adds gold via context manager",   _test_gold_adds],
		["GOLD event sets consumed=true",              _test_gold_sets_consumed],
		["GOLD without gold_manager fails (warn)",     _test_gold_missing_manager],
		# XP
		["XP event adds player XP via context manager",_test_xp_adds],
		["XP event sets consumed=true",                _test_xp_sets_consumed],
		["XP without level_manager fails (warn)",      _test_xp_missing_manager],
		["XP with xp ≤ 0 returns false",               _test_xp_zero],
		# SHOP (M61 Schritt 6)
		["SHOP without shop_controller returns false", _test_shop_missing_controller],
		["SHOP calls shop_controller.open_for_event",  _test_shop_calls_controller],
		["SHOP sets consumed=true on success",         _test_shop_sets_consumed],
		# EXTRA_PVE (M61 Schritt 7)
		["EXTRA_PVE without pve_controller returns false", _test_extra_pve_missing_controller],
		["EXTRA_PVE calls pve_controller.start",       _test_extra_pve_calls_controller],
		["EXTRA_PVE consumed=true on successful start", _test_extra_pve_sets_consumed],
		["EXTRA_PVE consumed=false if controller.start returns false", _test_extra_pve_failure_path],
		# Multiple dispatches via fake registry
		["dispatch picks correct branch per type",     _test_dispatch_per_type],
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

# Minimal stub registry that just exposes get_data on a Dictionary.
class FakeRegistry:
	var events: Dictionary = {}
	func get_data(event_id: String) -> EventData:
		return events.get(event_id)

func _make_gold_event(event_id: String, gold: int) -> EventData:
	var e := EventData.new()
	e.event_id = event_id
	e.event_type = EventType.GOLD
	e.payload = {"gold": gold}
	return e

func _make_xp_event(event_id: String, xp: int) -> EventData:
	var e := EventData.new()
	e.event_id = event_id
	e.event_type = EventType.XP
	e.payload = {"xp": xp}
	return e

func _make_ctx() -> EventContext:
	var ctx := EventContext.new()
	var gm := GoldManager.new()
	gm.gold = 0
	ctx.gold_manager = gm
	var lm := LevelManager.new()
	lm.current_xp = 0
	lm.current_level = 1
	ctx.level_manager = lm
	return ctx

func _make_rolled(event_id: String) -> RolledEvent:
	var re := RolledEvent.new()
	re.event_id = event_id
	return re


# ── Tests ───────────────────────────────────────────────────────────────────

func _test_execute_null() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	if EventHandler.execute(null, reg, ctx) != false:
		return "expected false on null rolled"
	return ""

func _test_execute_unknown() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	var re := _make_rolled("does_not_exist")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false for unknown event_id"
	if re.consumed:
		return "consumed should remain false"
	return ""


# GOLD

func _test_gold_adds() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	reg.events["gold_small"] = _make_gold_event("gold_small", 5)
	var re := _make_rolled("gold_small")
	var ok: bool = EventHandler.execute(re, reg, ctx)
	if not ok: return "execute returned false"
	if ctx.gold_manager.gold != 5:
		return "expected gold=5, got %d" % ctx.gold_manager.gold
	return ""

func _test_gold_sets_consumed() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	reg.events["gold_small"] = _make_gold_event("gold_small", 5)
	var re := _make_rolled("gold_small")
	EventHandler.execute(re, reg, ctx)
	if not re.consumed: return "consumed should be true after success"
	return ""

func _test_gold_missing_manager() -> String:
	var ctx := EventContext.new()  # no gold_manager
	var reg := FakeRegistry.new()
	reg.events["gold_small"] = _make_gold_event("gold_small", 5)
	var re := _make_rolled("gold_small")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false without gold_manager"
	if re.consumed: return "consumed should remain false on failure"
	return ""


# XP

func _test_xp_adds() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	reg.events["xp_boost"] = _make_xp_event("xp_boost", 4)
	var re := _make_rolled("xp_boost")
	var ok: bool = EventHandler.execute(re, reg, ctx)
	if not ok: return "execute returned false"
	if ctx.level_manager.current_xp != 4:
		return "expected xp=4, got %d" % ctx.level_manager.current_xp
	return ""

func _test_xp_sets_consumed() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	reg.events["xp_boost"] = _make_xp_event("xp_boost", 4)
	var re := _make_rolled("xp_boost")
	EventHandler.execute(re, reg, ctx)
	if not re.consumed: return "consumed should be true after success"
	return ""

func _test_xp_missing_manager() -> String:
	var ctx := EventContext.new()  # no level_manager
	var reg := FakeRegistry.new()
	reg.events["xp_boost"] = _make_xp_event("xp_boost", 4)
	var re := _make_rolled("xp_boost")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false without level_manager"
	return ""

func _test_xp_zero() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	reg.events["xp_zero"] = _make_xp_event("xp_zero", 0)
	var re := _make_rolled("xp_zero")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false when xp == 0"
	return ""


# SHOP (M61 Schritt 6)

# Minimal mock for ShopModalV2.open_for_event(rolled, event_data).
class MockShop:
	var open_calls: Array = []
	func open_for_event(rolled, event_data) -> void:
		open_calls.append({"event_id": event_data.event_id,
			"resolved_tag": rolled.resolved_tag})

func _make_shop_event(event_id: String, fmode: int = FilterMode.NONE) -> EventData:
	var e := EventData.new()
	e.event_id = event_id
	e.event_type = EventType.SHOP
	e.filter_mode = fmode
	return e

func _test_shop_missing_controller() -> String:
	var ctx := _make_ctx()  # no shop_controller assigned
	var reg := FakeRegistry.new()
	reg.events["shop_standard"] = _make_shop_event("shop_standard")
	var re := _make_rolled("shop_standard")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false without shop_controller"
	if re.consumed: return "consumed must remain false on failure"
	return ""

func _test_shop_calls_controller() -> String:
	var ctx := _make_ctx()
	var shop := MockShop.new()
	ctx.shop_controller = shop
	var reg := FakeRegistry.new()
	reg.events["shop_keyword"] = _make_shop_event("shop_keyword", FilterMode.KEYWORD)
	var re := _make_rolled("shop_keyword")
	re.resolved_tag = "DAMAGE"
	var ok: bool = EventHandler.execute(re, reg, ctx)
	if not ok: return "expected true on successful dispatch"
	if shop.open_calls.size() != 1:
		return "expected 1 open_for_event call, got %d" % shop.open_calls.size()
	var call: Dictionary = shop.open_calls[0]
	if call["event_id"] != "shop_keyword":
		return "wrong event_id: %s" % call["event_id"]
	if call["resolved_tag"] != "DAMAGE":
		return "wrong resolved_tag: %s" % call["resolved_tag"]
	return ""

func _test_shop_sets_consumed() -> String:
	var ctx := _make_ctx()
	ctx.shop_controller = MockShop.new()
	var reg := FakeRegistry.new()
	reg.events["shop_standard"] = _make_shop_event("shop_standard")
	var re := _make_rolled("shop_standard")
	EventHandler.execute(re, reg, ctx)
	if not re.consumed: return "consumed should be true after SHOP dispatch"
	return ""

# EXTRA_PVE (M61 Schritt 7)

class MockExtraPve:
	var start_calls: Array = []
	var return_value: bool = true
	func start(rolled, event_data) -> bool:
		start_calls.append({"event_id": event_data.event_id,
			"difficulty": int(event_data.payload.get("difficulty", 0))})
		return return_value

func _make_extra_pve_event(difficulty: int = 1) -> EventData:
	var e := EventData.new()
	e.event_id = "extra_pve_test"
	e.event_type = EventType.EXTRA_PVE
	e.payload = {"difficulty": difficulty, "reward_gold": 2, "reward_xp": 1}
	return e

func _test_extra_pve_missing_controller() -> String:
	var ctx := _make_ctx()  # no pve_controller
	var reg := FakeRegistry.new()
	reg.events["extra_pve_test"] = _make_extra_pve_event(1)
	var re := _make_rolled("extra_pve_test")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false without pve_controller"
	if re.consumed: return "consumed must remain false on failure"
	return ""

func _test_extra_pve_calls_controller() -> String:
	var ctx := _make_ctx()
	var mock := MockExtraPve.new()
	ctx.pve_controller = mock
	var reg := FakeRegistry.new()
	reg.events["extra_pve_test"] = _make_extra_pve_event(3)
	var re := _make_rolled("extra_pve_test")
	var ok: bool = EventHandler.execute(re, reg, ctx)
	if not ok: return "expected true"
	if mock.start_calls.size() != 1:
		return "expected 1 start call, got %d" % mock.start_calls.size()
	if mock.start_calls[0]["difficulty"] != 3:
		return "wrong difficulty forwarded"
	return ""

func _test_extra_pve_sets_consumed() -> String:
	var ctx := _make_ctx()
	ctx.pve_controller = MockExtraPve.new()
	var reg := FakeRegistry.new()
	reg.events["extra_pve_test"] = _make_extra_pve_event(1)
	var re := _make_rolled("extra_pve_test")
	EventHandler.execute(re, reg, ctx)
	if not re.consumed: return "consumed should be true after success"
	return ""

func _test_extra_pve_failure_path() -> String:
	var ctx := _make_ctx()
	var mock := MockExtraPve.new()
	mock.return_value = false
	ctx.pve_controller = mock
	var reg := FakeRegistry.new()
	reg.events["extra_pve_test"] = _make_extra_pve_event(99)
	var re := _make_rolled("extra_pve_test")
	if EventHandler.execute(re, reg, ctx) != false:
		return "expected false when controller.start returns false"
	if re.consumed: return "consumed should remain false on failure"
	return ""


# Cross-type dispatch

func _test_dispatch_per_type() -> String:
	var ctx := _make_ctx()
	var reg := FakeRegistry.new()
	reg.events["gold_small"] = _make_gold_event("gold_small", 3)
	reg.events["gold_large"] = _make_gold_event("gold_large", 7)
	reg.events["xp_boost"] = _make_xp_event("xp_boost", 5)

	# Run three events in sequence on the same context.
	EventHandler.execute(_make_rolled("gold_small"), reg, ctx)
	EventHandler.execute(_make_rolled("gold_large"), reg, ctx)
	EventHandler.execute(_make_rolled("xp_boost"), reg, ctx)

	if ctx.gold_manager.gold != 10:
		return "expected gold 3+7=10, got %d" % ctx.gold_manager.gold
	if ctx.level_manager.current_xp != 5:
		return "expected xp 5, got %d" % ctx.level_manager.current_xp
	return ""
