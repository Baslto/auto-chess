class_name IngameMenuModalV2
extends Control

# In-Game Pause-Menü. Wird vom MenuButton im TopBar oder via ESC geöffnet.
# Bietet Resume / Einstellungen / Surrender / Zurück zum Hauptmenü.
#
# Phase-aware: Surrender + Hauptmenü sind nur in PRE_ROUND/PRE_ROUND_SPECIAL
# verfügbar. Während eines Kampfs (PVE_ROUND / PVP_ROUND) sind sie gesperrt
# damit der Spieler den Battle-Flow nicht halb abbrechen kann.
#
# Surrender hat eine 2-Stage-Bestätigung: erster Klick fragt nach, zweiter
# bestätigt. Verhindert versehentliches Run-Verwerfen.

const RoundPhase := preload("res://scripts/data/round_phase.gd")
const _MAIN_MENU_SCENE := "res://scenes/main_menu_v2.tscn"

signal resumed
signal settings_requested
signal surrender_confirmed
signal main_menu_requested

@onready var _resume_btn:     Button = $Backdrop/Center/Panel/Margin/VBox/Buttons/ResumeButton
@onready var _settings_btn:   Button = $Backdrop/Center/Panel/Margin/VBox/Buttons/SettingsButton
@onready var _surrender_btn:  Button = $Backdrop/Center/Panel/Margin/VBox/Buttons/SurrenderButton
@onready var _home_btn:       Button = $Backdrop/Center/Panel/Margin/VBox/Buttons/HomeButton

@onready var _gm: Node = get_node("/root/GameManager")
@onready var _prestige: Node = get_node("/root/PrestigeManager")

var _surrender_armed: bool = false


func _ready() -> void:
	visible = false
	_resume_btn.pressed.connect(_on_resume)
	_settings_btn.pressed.connect(_on_settings)
	_surrender_btn.pressed.connect(_on_surrender)
	_home_btn.pressed.connect(_on_main_menu)


func open() -> void:
	_surrender_armed = false
	_surrender_btn.text = "Aufgeben"
	_refresh_phase_state()
	visible = true


func close() -> void:
	visible = false
	_surrender_armed = false
	_surrender_btn.text = "Aufgeben"


func toggle() -> void:
	if visible:
		close()
	else:
		open()


# Phase-Awareness: Surrender + Hauptmenü gesperrt während aktiver Kampfphase.
func _refresh_phase_state() -> void:
	var phase: int = _gm.current_phase if _gm != null else -1
	var is_combat: bool = phase == RoundPhase.PVE_ROUND or phase == RoundPhase.PVP_ROUND
	_surrender_btn.disabled = is_combat
	_home_btn.disabled = is_combat


func _on_resume() -> void:
	close()
	resumed.emit()


func _on_settings() -> void:
	# Placeholder — Settings-Modal kommt später.
	print("[IngameMenuModal] settings requested")
	settings_requested.emit()


func _on_surrender() -> void:
	if not _surrender_armed:
		_surrender_armed = true
		_surrender_btn.text = "Wirklich aufgeben?"
		return
	# Bestätigt — Surrender ausführen. PrestigeManager feuert run_lost,
	# MainScreen läuft den Defeat-Flow (RunRecord-Upload + Save-Delete + Modal).
	close()
	if _prestige != null and _prestige.has_method("surrender"):
		_prestige.surrender()
	surrender_confirmed.emit()


func _on_main_menu() -> void:
	close()
	main_menu_requested.emit()
	get_tree().change_scene_to_file(_MAIN_MENU_SCENE)


# ESC-Shortcut zum Schließen (das Öffnen erfolgt zentral via MainScreen).
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
