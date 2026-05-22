class_name RunOverOverlayV2
extends Control

# Modal nach Run-Ende — won = true (10 Wins erreicht) oder false
# (Prestige aufgebraucht). Dramatischer als das BattleEnd-Modal.

signal new_run_requested
signal main_menu_requested

const _WIN  := Color(1, 0.92, 0.4, 1)     # gold
const _LOSS := Color(0.95, 0.3, 0.2, 1)   # rot
const _MAIN_MENU_SCENE := "res://scenes/main_menu_v2.tscn"

@onready var _title:  Label          = $CenterContainer/Panel/Margin/VBox/Title
@onready var _detail: Label          = $CenterContainer/Panel/Margin/VBox/Detail
@onready var _button: Button         = $CenterContainer/Panel/Margin/VBox/NewRun
@onready var _home_btn: Button       = $CenterContainer/Panel/Margin/VBox/HomeButton
@onready var _panel:  PanelContainer = $CenterContainer/Panel


func _ready() -> void:
	_button.pressed.connect(_on_new_run)
	_home_btn.pressed.connect(_on_main_menu)
	visible = false


func show_result(won: bool) -> void:
	var col: Color
	if won:
		_title.text = "Run gewonnen!"
		_detail.text = "10 Wins erreicht."
		col = _WIN
	else:
		_title.text = "Run verloren"
		_detail.text = "Prestige aufgebraucht."
		col = _LOSS
	_title.add_theme_color_override("font_color", col)
	_apply_border(col)
	visible = true


func _apply_border(col: Color) -> void:
	var sb := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(col.r, col.g, col.b, 0.85)


func _on_new_run() -> void:
	visible = false
	new_run_requested.emit()


func _on_main_menu() -> void:
	visible = false
	main_menu_requested.emit()
	get_tree().change_scene_to_file(_MAIN_MENU_SCENE)
