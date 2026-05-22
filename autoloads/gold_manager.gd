extends Node

const START_GOLD: int = 10
const INCOME_BASE: int = 4
const INCOME_WIN: int = 1
const INTEREST_RATE: float = 0.1
const INTEREST_CAP: int = 5
const REROLL_COST: int = 2
const XP_BUY_COST: int = 4

var gold: int = START_GOLD

signal gold_changed(new_value: int)


func add(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)


func spend(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true


func can_afford(amount: int) -> bool:
	return gold >= amount


func calculate_interest() -> int:
	return mini(int(float(gold) * INTEREST_RATE), INTEREST_CAP)


func award_round_income(won: bool, streak_bonus: int = 0) -> void:
	add(calculate_interest())
	add(INCOME_BASE)
	if won:
		add(INCOME_WIN)
	if streak_bonus > 0:
		add(streak_bonus)


func reset_for_new_run() -> void:
	gold = START_GOLD
	gold_changed.emit(gold)
