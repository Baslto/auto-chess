class_name PveSelectionV2
extends Control

# Modal-Auswahl für PvE-Schwierigkeit.
# Logik parallel zu PveController.gd, nutzt aber den v2 Card-Stil
# und das Shop-Modal-Pattern (Klick außerhalb / Esc schließen).

const PveDifficultyCardV2 := preload("res://scripts/ui/pve_difficulty_card_v2.gd")
const PveRewardData       := preload("res://scripts/data/pve_reward_data.gd")

signal difficulty_selected(difficulty: int)
signal closed

@onready var _panel: PanelContainer = $CenterContainer/Panel
@onready var _cards_row: HBoxContainer = $CenterContainer/Panel/Margin/VBox/Cards
@onready var _close_btn: Button = $CenterContainer/Panel/Margin/VBox/Header/CloseButton

@onready var _pve: Node = get_node_or_null("/root/PveManager")


func _ready() -> void:
	visible = false
	_close_btn.pressed.connect(close)
	var idx: int = 1
	for child in _cards_row.get_children():
		if child is PveDifficultyCardV2:
			var card: PveDifficultyCardV2 = child
			var reward: PveRewardData = null
			if _pve != null:
				reward = _pve.get_rewards(idx)
			card.setup(idx, reward)
			card.card_clicked.connect(_on_card_clicked)
			idx += 1
	# Bridge öffnet das Modal über _on_battle_should_start(round_type)
	# wenn die Runde PvE ist — kein Self-Wiring an den Fight-Button.


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _on_card_clicked(difficulty: int) -> void:
	difficulty_selected.emit(difficulty)
	close()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if not _panel.get_global_rect().has_point(get_global_mouse_position()):
			close()
