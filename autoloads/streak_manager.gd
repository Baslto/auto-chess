extends Node

var current_streak: int = 0

signal streak_changed(new_value: int)


# Records the outcome of a PvP round only. PvE rounds must NOT call this —
# per economy.md, PvE-Runden unterbrechen die Streak nicht.
func record_pvp_result(won: bool) -> void:
	if won:
		current_streak += 1
	else:
		current_streak = 0
	streak_changed.emit(current_streak)


# Pure mapping streak → gold bonus per economy.md table.
static func bonus_for_streak(streak: int) -> int:
	if streak >= 5:
		return 3
	if streak >= 3:
		return 2
	if streak >= 2:
		return 1
	return 0


func reset_for_new_run() -> void:
	current_streak = 0
	streak_changed.emit(current_streak)
