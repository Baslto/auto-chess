class_name LoginRegisterModalV2
extends Control

# Modal für Login / Register — v2 Stil, kompatibel zum bestehenden
# PlayerIdentity-Validation-Helper. Trennt Login und Register als
# separate Buttons.

const PlayerIdentity := preload("res://autoloads/player_identity.gd")

signal login_submitted(username: String, password: String)
signal register_submitted(username: String, password: String)

@onready var _panel:        PanelContainer = $CenterContainer/Panel
@onready var _username:     LineEdit       = $CenterContainer/Panel/Margin/VBox/UsernameField
@onready var _password:     LineEdit       = $CenterContainer/Panel/Margin/VBox/PasswordField
@onready var _login_btn:    Button         = $CenterContainer/Panel/Margin/VBox/Buttons/LoginButton
@onready var _register_btn: Button         = $CenterContainer/Panel/Margin/VBox/Buttons/RegisterButton
@onready var _close_btn:    Button         = $CenterContainer/Panel/Margin/VBox/Header/CloseButton
@onready var _message:      Label          = $CenterContainer/Panel/Margin/VBox/Message


func _ready() -> void:
	visible = false
	_login_btn.pressed.connect(_on_login)
	_register_btn.pressed.connect(_on_register)
	_close_btn.pressed.connect(close)
	# Kein Enter→Login Auto-Submit — der Spieler muss bewusst einen der
	# beiden Buttons drücken damit Login vs Register klar ist.
	_message.text = ""


func open() -> void:
	visible = true
	_username.grab_focus()
	_set_busy(false)
	_message.text = ""


func close() -> void:
	visible = false


# Wird von außen aufgerufen wenn Backend mit Fehler antwortet.
func show_error(msg: String) -> void:
	_message.text = msg
	_message.add_theme_color_override("font_color", Color(0.95, 0.4, 0.4))
	_set_busy(false)


func show_status(msg: String) -> void:
	_message.text = msg
	_message.add_theme_color_override("font_color", Color(0.7, 0.85, 1))


func _validate() -> Dictionary:
	var user: String = _username.text.strip_edges()
	var pw: String = _password.text
	var u_err := PlayerIdentity.validate_username(user)
	if u_err != "":
		show_error(u_err)
		return {}
	var p_err := PlayerIdentity.validate_password(pw)
	if p_err != "":
		show_error(p_err)
		return {}
	return {"username": user, "password": pw}


func _on_login() -> void:
	var creds := _validate()
	if creds.is_empty():
		return
	show_status("Anmelden …")
	_set_busy(true)
	login_submitted.emit(creds.username, creds.password)


func _on_register() -> void:
	var creds := _validate()
	if creds.is_empty():
		return
	show_status("Registrieren …")
	_set_busy(true)
	register_submitted.emit(creds.username, creds.password)


func _set_busy(busy: bool) -> void:
	_login_btn.disabled = busy
	_register_btn.disabled = busy
	_username.editable = not busy
	_password.editable = not busy


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
