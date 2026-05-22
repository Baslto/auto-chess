extends Node

const RoundPhase := preload("res://scripts/data/round_phase.gd")
const RoundType := preload("res://scripts/data/round_type.gd")

const MAX_WINS: int = 10
const _COUNTER_PATH: String = "user://run_counter.dat"

var current_round: int = 1
var current_phase: int = RoundPhase.PRE_ROUND_SPECIAL
var current_run_id: int = 0
var wins: int = 0


func _ready() -> void:
	var f := FileAccess.open(_COUNTER_PATH, FileAccess.READ)
	if f != null:
		current_run_id = f.get_32()

signal phase_started(phase: int)
signal phase_ended(phase: int)
signal round_started(round_num: int, round_type: int)
signal wins_changed(new_wins: int)
signal run_won


func get_round_type(round_num: int) -> int:
	return RoundType.for_round(round_num)


func enter_phase(phase: int, force: bool = false) -> void:
	if phase == current_phase and not force:
		return
	if phase != current_phase:
		phase_ended.emit(current_phase)
	current_phase = phase
	phase_started.emit(phase)


func advance_round() -> void:
	current_round += 1
	round_started.emit(current_round, get_round_type(current_round))


func record_win() -> void:
	wins += 1
	wins_changed.emit(wins)
	if is_run_won():
		run_won.emit()


func is_run_won() -> bool:
	return wins >= MAX_WINS


func reset_for_new_run() -> void:
	current_round = 1
	current_run_id += 1
	wins = 0
	current_phase = RoundPhase.PRE_ROUND_SPECIAL
	var f := FileAccess.open(_COUNTER_PATH, FileAccess.WRITE)
	if f != null:
		f.store_32(current_run_id)
	wins_changed.emit(wins)
	round_started.emit(current_round, get_round_type(current_round))
