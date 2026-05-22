class_name PveController
extends PanelContainer

const PveRewardData := preload("res://scripts/data/pve_reward_data.gd")
const PveDifficultyCard := preload("res://scripts/pve/pve_difficulty_card.gd")

signal difficulty_selected(difficulty: int)
signal closed

@onready var _cards_row: HBoxContainer = $VBox/Cards
@onready var _close_button: Button = $VBox/Top/Close

@onready var _pve: Node = get_node("/root/PveManager")


func _ready() -> void:
	var idx: int = 1
	for child in _cards_row.get_children():
		if child is PveDifficultyCard:
			var card: PveDifficultyCard = child
			var reward: PveRewardData = _pve.get_rewards(idx)
			card.setup(idx, reward)
			card.card_clicked.connect(_on_card_clicked)
			idx += 1
	_close_button.pressed.connect(_on_close)
	visible = false


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _on_card_clicked(difficulty: int) -> void:
	difficulty_selected.emit(difficulty)
	close()


func _on_close() -> void:
	close()
