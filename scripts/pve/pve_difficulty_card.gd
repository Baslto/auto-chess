class_name PveDifficultyCard
extends Button

const PveRewardData := preload("res://scripts/data/pve_reward_data.gd")

signal card_clicked(difficulty: int)

const _NAMES: Array[String] = ["", "Common", "Uncommon", "Rare", "Ultra"]

@onready var _stage: Label = $VBox/Stage
@onready var _name: Label = $VBox/Name
@onready var _gold: Label = $VBox/Gold
@onready var _xp: Label = $VBox/XP

var _difficulty: int = 0


func _ready() -> void:
	pressed.connect(_on_pressed)


func setup(difficulty: int, reward: PveRewardData) -> void:
	_difficulty = difficulty
	_stage.text = "Stufe %d" % difficulty
	_name.text = _NAMES[difficulty] if difficulty < _NAMES.size() else ""
	if reward != null:
		_gold.text = "+%d Gold" % reward.gold
		_xp.text = "+%d XP" % reward.player_xp


func _on_pressed() -> void:
	card_clicked.emit(_difficulty)
