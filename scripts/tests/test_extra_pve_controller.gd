# Run: godot --headless --script res://scripts/tests/test_extra_pve_controller.gd
#
# M61 Schritt 7: ExtraPveController tests.
# Uses real PveManager.new() (it just loads .tres from data/pve/) but mocks
# game/gold/level managers via simple stub objects.
extends SceneTree

const ExtraPveController := preload("res://scripts/pve/extra_pve_controller.gd")
const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")
const PveBoard := preload("res://scripts/data/pve_board.gd")
const PveManager := preload("res://autoloads/pve_manager.gd")
const GoldManager := preload("res://autoloads/gold_manager.gd")
const LevelManager := preload("res://autoloads/level_manager.gd")


func _init() -> void:
	print("\n=== M61 Schritt 7: ExtraPveController ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Round resolution
		["_resolve_pve_round: 1 → 1",                  _test_round_1],
		["_resolve_pve_round: 5 → 2 (nearest at-or-below)", _test_round_5],
		["_resolve_pve_round: 6 → 6",                  _test_round_6],
		["_resolve_pve_round: 30 → 27 (after end stays at last)", _test_round_30],
		# start()
		["start without managers returns false",       _test_start_no_managers],
		["start emits extra_pve_started",              _test_start_emits],
		["start loads board for payload.difficulty",   _test_start_loads_board],
		["start returns false on invalid difficulty",  _test_start_invalid_difficulty],
		["start sets is_active=true on success",       _test_start_sets_active],
		# finish_combat()
		["finish_combat without active is noop",       _test_finish_no_active],
		["finish_combat(true) awards gold + xp",       _test_finish_wins_reward],
		["finish_combat(false) awards nothing",        _test_finish_loss_no_reward],
		["finish_combat emits extra_pve_finished",     _test_finish_emits],
		["finish_combat clears is_active",             _test_finish_clears_active],
		# Multiple cycles
		["second start works after finish",            _test_start_again],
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

# Tiny stub Node that exposes current_round / current_run_id as properties.
class FakeGameManager:
	extends Node
	var current_round: int = 1
	var current_run_id: int = 0

func _make_controller(round_num: int = 6) -> ExtraPveController:
	var ctrl := ExtraPveController.new()
	var game := FakeGameManager.new()
	game.current_round = round_num
	game.current_run_id = 42
	var pve := PveManager.new()
	var gold := GoldManager.new()
	gold.gold = 0
	var level := LevelManager.new()
	level.current_xp = 0
	level.current_level = 1
	ctrl.set_managers(game, pve, gold, level)
	return ctrl

func _make_event(difficulty: int, reward_gold: int = 0,
		reward_xp: int = 0) -> EventData:
	var e := EventData.new()
	e.event_id = "extra_pve_test"
	e.event_type = EventType.EXTRA_PVE
	e.payload = {
		"difficulty": difficulty,
		"reward_gold": reward_gold,
		"reward_xp": reward_xp,
	}
	return e

func _make_rolled() -> RolledEvent:
	var re := RolledEvent.new()
	re.event_id = "extra_pve_test"
	re.seed = 12345
	return re


# ── Round resolution ───────────────────────────────────────────────────────

func _test_round_1() -> String:
	if ExtraPveController._resolve_pve_round(1) != 1: return "expected 1"
	return ""

func _test_round_5() -> String:
	if ExtraPveController._resolve_pve_round(5) != 2:
		return "expected 2 (nearest PvE round ≤ 5)"
	return ""

func _test_round_6() -> String:
	if ExtraPveController._resolve_pve_round(6) != 6: return "expected 6"
	return ""

func _test_round_30() -> String:
	if ExtraPveController._resolve_pve_round(30) != 27: return "expected 27"
	return ""


# ── start() ────────────────────────────────────────────────────────────────

func _test_start_no_managers() -> String:
	var ctrl := ExtraPveController.new()
	# No set_managers; _pve is null.
	var ok: bool = ctrl.start(_make_rolled(), _make_event(1))
	if ok: return "expected false without pve_manager"
	return ""

func _test_start_emits() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	var captured := {"called": false, "diff": -1}
	ctrl.extra_pve_started.connect(
		func(_board, _rolled, ed):
			captured.called = true
			captured.diff = int(ed.payload.get("difficulty", -1)))
	var ok: bool = ctrl.start(_make_rolled(), _make_event(2))
	if not ok: return "start should succeed for diff 2"
	if not captured.called: return "extra_pve_started not emitted"
	if captured.diff != 2: return "wrong difficulty in signal payload"
	return ""

func _test_start_loads_board() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	var captured := {"board": null}
	ctrl.extra_pve_started.connect(
		func(board, _rolled, _ed):
			captured.board = board)
	ctrl.start(_make_rolled(), _make_event(3))
	if captured.board == null: return "no board captured"
	var board: PveBoard = captured.board
	if board.difficulty != 3:
		return "board difficulty=%d, expected 3" % board.difficulty
	# current_round=6 → resolves to 6 directly
	if board.round != 6:
		return "board round=%d, expected 6" % board.round
	if board.units.is_empty():
		return "board should have units"
	return ""

func _test_start_invalid_difficulty() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	var ok: bool = ctrl.start(_make_rolled(), _make_event(99))
	if ok: return "expected false for difficulty 99"
	return ""

func _test_start_sets_active() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	if ctrl.is_active(): return "should start inactive"
	ctrl.start(_make_rolled(), _make_event(1))
	if not ctrl.is_active(): return "should be active after start"
	return ""


# ── finish_combat() ────────────────────────────────────────────────────────

func _test_finish_no_active() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	# No start() — finish_combat should be a safe noop.
	ctrl.finish_combat(true)
	# Reaching here without crash is enough; verify gold not awarded.
	if ctrl.is_active(): return "noop should not flip is_active"
	return ""

func _test_finish_wins_reward() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	ctrl.start(_make_rolled(), _make_event(2, 5, 3))
	# Inspect managers via the private refs would require accessor. Easier: read
	# them through the controller's _gold/_level. But those are private. Use
	# set_managers to inject locally and read directly.
	var gold := GoldManager.new()
	gold.gold = 0
	var level := LevelManager.new()
	level.current_xp = 0
	level.current_level = 1
	var game := FakeGameManager.new()
	game.current_round = 6
	game.current_run_id = 42
	var pve := PveManager.new()
	ctrl.set_managers(game, pve, gold, level)
	# Re-start so the controller picks up the new managers.
	ctrl.start(_make_rolled(), _make_event(2, 5, 3))
	ctrl.finish_combat(true)
	if gold.gold != 5: return "expected gold +5, got %d" % gold.gold
	if level.current_xp != 3:
		return "expected xp +3, got %d" % level.current_xp
	return ""

func _test_finish_loss_no_reward() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	var gold := GoldManager.new()
	gold.gold = 0
	var level := LevelManager.new()
	level.current_xp = 0
	level.current_level = 1
	var game := FakeGameManager.new()
	game.current_round = 6
	game.current_run_id = 42
	var pve := PveManager.new()
	ctrl.set_managers(game, pve, gold, level)
	ctrl.start(_make_rolled(), _make_event(2, 5, 3))
	ctrl.finish_combat(false)
	if gold.gold != 0: return "loss should award no gold"
	if level.current_xp != 0: return "loss should award no xp"
	return ""

func _test_finish_emits() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	ctrl.start(_make_rolled(), _make_event(1))
	var captured := {"called": false}
	ctrl.extra_pve_finished.connect(func(): captured.called = true)
	ctrl.finish_combat(true)
	if not captured.called: return "extra_pve_finished not emitted"
	return ""

func _test_finish_clears_active() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	ctrl.start(_make_rolled(), _make_event(1))
	ctrl.finish_combat(false)
	if ctrl.is_active(): return "is_active should be false after finish"
	return ""


# ── Multiple cycles ────────────────────────────────────────────────────────

func _test_start_again() -> String:
	var ctrl: ExtraPveController = _make_controller(6)
	ctrl.start(_make_rolled(), _make_event(1))
	ctrl.finish_combat(true)
	# Second cycle should work.
	if not ctrl.start(_make_rolled(), _make_event(2)):
		return "second start failed"
	if not ctrl.is_active(): return "should be active after second start"
	return ""
