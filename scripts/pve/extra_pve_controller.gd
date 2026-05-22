class_name ExtraPveController
extends Node

# Schicht-3 coordinator for Extra-PvE events (M61 Schritt 7).
# Loads the relevant PvE board for the event's difficulty using the same
# `data/pve/round_*/difficulty_*/` pool as the regular PvE selection screen
# — Extra-PvE doesn't have its own board content, it just opens an extra
# combat slot. The actual combat orchestration (visuals, simulation) lives in
# main_screen and listens to the `extra_pve_started` signal. Once combat ends
# the orchestrator calls `finish_combat(player_won)` to settle rewards and
# advance the EventController.
# See design/events.md §EXTRA_PVE + design/pve.md §Extra-PvE.

const PveBoard := preload("res://scripts/data/pve_board.gd")
const EventData := preload("res://scripts/data/event_data.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")

# PvE rounds with hand-curated boards (matches design/run_loop.md run schedule).
const PVE_ROUNDS: Array[int] = [1, 2, 6, 9, 12, 15, 18, 21, 24, 27]

signal extra_pve_started(board: PveBoard, rolled: RolledEvent, event_data: EventData)
signal extra_pve_finished()

var _game: Node = null
var _pve: Node = null
var _gold: Node = null
var _level: Node = null

var _active_rolled: RolledEvent = null
var _active_event: EventData = null


func _ready() -> void:
	# Production wiring: pull autoloads when added to the scene tree.
	if _game == null:
		_game = get_node_or_null("/root/GameManager")
	if _pve == null:
		_pve = get_node_or_null("/root/PveManager")
	if _gold == null:
		_gold = get_node_or_null("/root/GoldManager")
	if _level == null:
		_level = get_node_or_null("/root/LevelManager")


# For tests / explicit setup. Pass null for any manager not under test.
func set_managers(game_mgr, pve_mgr, gold_mgr, level_mgr) -> void:
	_game = game_mgr
	_pve = pve_mgr
	_gold = gold_mgr
	_level = level_mgr


# Starts an Extra-PvE encounter. Returns true if a board was found and the
# `extra_pve_started` signal was emitted; false otherwise (caller should then
# treat the event as failed and advance).
func start(rolled: RolledEvent, event_data: EventData) -> bool:
	if rolled == null or event_data == null:
		push_warning("ExtraPveController.start: missing rolled/event_data")
		return false
	if _pve == null or not _pve.has_method("get_board"):
		push_warning("ExtraPveController: no pve_manager wired")
		return false
	var difficulty: int = int(event_data.payload.get("difficulty", 1))
	var current_round: int = _read_current_round()
	var run_id: int = _read_run_id()
	var pve_round: int = _resolve_pve_round(current_round)
	var board: PveBoard = _pve.get_board(pve_round, difficulty, run_id)
	if board == null:
		push_warning("ExtraPveController: no board for round %d / diff %d" \
			% [pve_round, difficulty])
		return false
	_active_rolled = rolled
	_active_event = event_data
	extra_pve_started.emit(board, rolled, event_data)
	return true


# Called by the combat orchestrator when the sub-fight finishes. On win,
# pays out `payload.reward_gold` + `payload.reward_xp` (defaults 0). Always
# emits `extra_pve_finished` to release the EventController.
func finish_combat(player_won: bool) -> void:
	if _active_event == null:
		# Defensive — finish without start is a noop.
		return
	if player_won:
		var gold: int = int(_active_event.payload.get("reward_gold", 0))
		var xp: int = int(_active_event.payload.get("reward_xp", 0))
		if gold > 0 and _gold != null and _gold.has_method("add"):
			_gold.add(gold)
		if xp > 0 and _level != null and _level.has_method("add_xp"):
			_level.add_xp(xp)
	_active_rolled = null
	_active_event = null
	extra_pve_finished.emit()


# Returns true if a board has been loaded but combat hasn't finished yet.
func is_active() -> bool:
	return _active_event != null


# ── Internal ────────────────────────────────────────────────────────────────

func _read_current_round() -> int:
	if _game == null:
		return 1
	var cr = _game.get("current_round")
	if cr == null:
		return 1
	return int(cr)


func _read_run_id() -> int:
	if _game == null:
		return 0
	var rid = _game.get("current_run_id")
	if rid == null:
		return 0
	return int(rid)


# Picks the nearest PVE_ROUND at or below `current_round`. Used so that an
# Extra-PvE event triggered before round 6 still has board content (mapped to
# round 2 or 1). After round 27, stays at 27.
static func _resolve_pve_round(current_round: int) -> int:
	var best: int = PVE_ROUNDS[0]
	for r in PVE_ROUNDS:
		if r <= current_round:
			best = r
		else:
			break
	return best
