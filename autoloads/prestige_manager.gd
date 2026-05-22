extends Node

const START_PRESTIGE: int = 15
const MAX_PRESTIGE: int = 15

var prestige: int = START_PRESTIGE

signal prestige_changed(new_value: int)
signal run_lost


func lose_prestige(round_num: int) -> void:
	var was_lost: bool = is_run_lost()
	prestige -= loss_for_round(round_num)
	prestige_changed.emit(prestige)
	if not was_lost and is_run_lost():
		run_lost.emit()


# Base 1 + 1 per round starting at round 3.
# R1/R2: 1 · R3: 2 · R4: 3 · R5: 4 · R6: 5 · …
static func loss_for_round(round_num: int) -> int:
	return 1 + maxi(0, round_num - 2)


func is_run_lost() -> bool:
	return prestige <= 0


# Spieler-getriggered Aufgabe (Surrender-Button im Ingame-Menu).
# Setzt prestige auf 0 und feuert run_lost — gleicher Pfad wie der
# normale Defeat, damit RunRecord-Upload + Save-Delete sauber laufen.
func surrender() -> void:
	if is_run_lost():
		return
	prestige = 0
	prestige_changed.emit(prestige)
	run_lost.emit()


func reset_for_new_run() -> void:
	prestige = START_PRESTIGE
	prestige_changed.emit(prestige)
