class_name MainMenuV2
extends Control

# Hauptmenü. Trigger:
#   • Spielen          → wechselt direkt zu main_v2.tscn (neuer Run)
#   • Run fortsetzen   → Placeholder (später: Save laden)
#   • Einstellungen    → öffnet Settings (Placeholder)
#   • Login            → öffnet das Login/Register-Modal
#                        wenn schon eingeloggt: Klick fragt nach Logout
#
# Auto-Login: wenn `PlayerIdentity` Credentials hat (saved in user://profile.cfg),
# wird beim _ready() still authentifiziert. Fehler dort sind silent — der
# Spieler wird nur informiert wenn er selbst über das Modal einen Login-Versuch
# startet.

const _MAIN_SCENE    := "res://scenes/main_v2.tscn"
const _PROFILE_SCENE := "res://scenes/profile_page_v2.tscn"

const SavedRunState := preload("res://scripts/data/saved_run_state.gd")

@onready var _play_btn:     Button = $CenterColumn/Stack/Buttons/PlayButton
@onready var _continue_btn: Button = $CenterColumn/Stack/Buttons/ContinueButton
@onready var _profile_btn:  Button = $CenterColumn/Stack/Buttons/ProfileButton
@onready var _settings_btn: Button = $CenterColumn/Stack/Buttons/SettingsButton
@onready var _logout_btn:   Button = $CenterColumn/Stack/Buttons/LogoutButton
@onready var _login_modal:  Node   = $LoginRegisterModal

@onready var _network:  Node = get_node("/root/NetworkClient")
@onready var _identity: Node = get_node("/root/PlayerIdentity")

# True während eines Auto-Login (silent). Steuert ob Fehler im Modal landen
# oder einfach verschluckt werden.
var _auto_login_in_flight: bool = false

# Letzte vom Modal eingegebene Credentials — bei erfolgreichem Login
# persistieren wir die in PlayerIdentity.
var _pending_username: String = ""
var _pending_password: String = ""

# M40 — Cached Save-State nach Fetch. Solange != null ist der Continue-Button
# aktivierbar (sofern auch eingeloggt). Wird beim Continue-Klick an
# NetworkClient.pending_saved_state weitergereicht und dann gecleart.
var _saved_state: SavedRunState = null


func _ready() -> void:
	_play_btn.pressed.connect(_on_play)
	_continue_btn.pressed.connect(_on_continue)
	_profile_btn.pressed.connect(_on_profile)
	_settings_btn.pressed.connect(_on_settings)
	_logout_btn.pressed.connect(_on_logout)

	_login_modal.login_submitted.connect(_on_login_submitted)
	_login_modal.register_submitted.connect(_on_register_submitted)
	# Login ist Pflicht — wenn der Spieler das Modal manuell schließt
	# (X-Button / Esc), poppt es sofort wieder auf solange er nicht
	# authentifiziert ist.
	_login_modal.visibility_changed.connect(_on_modal_visibility_changed)

	_network.authenticated.connect(_on_authenticated)
	_network.connection_state_changed.connect(_on_connection_state_changed)
	_network.saved_run_fetched.connect(_on_saved_run_fetched)

	# Saved-Credentials → still strict-login versuchen. Andernfalls direkt
	# das Login-Modal aufpoppen.
	if _identity.has_credentials():
		_auto_login_in_flight = true
		_network.login(_identity.username, _identity.password)
	else:
		_open_login_modal()

	_refresh_login_button()


func _on_play() -> void:
	if not _network.is_authenticated():
		_open_login_modal()
		return
	get_tree().change_scene_to_file(_MAIN_SCENE)


func _on_continue() -> void:
	if not _network.is_authenticated():
		_open_login_modal()
		return
	if _saved_state == null:
		# Defensive — Button sollte ohnehin disabled sein.
		return
	# State an NetworkClient durchreichen — MainScreen liest beim _ready.
	_network.pending_saved_state = _saved_state
	get_tree().change_scene_to_file(_MAIN_SCENE)


func _on_profile() -> void:
	if not _network.is_authenticated():
		_open_login_modal()
		return
	get_tree().change_scene_to_file(_PROFILE_SCENE)


func _on_settings() -> void:
	# Placeholder — Settings-Modal kommt später.
	print("[MainMenuV2] settings requested")


func _open_login_modal() -> void:
	if _login_modal != null and _login_modal.has_method("open"):
		_login_modal.open()


func _on_logout() -> void:
	# Login-Button ist nur sichtbar wenn eingeloggt → Klick = ausloggen.
	# Nach Logout poppt das Modal direkt wieder auf.
	_logout()
	_open_login_modal()


func _on_login_submitted(username: String, password: String) -> void:
	_auto_login_in_flight = false
	_pending_username = username
	_pending_password = password
	_network.login(username, password)


func _on_register_submitted(username: String, password: String) -> void:
	_auto_login_in_flight = false
	_pending_username = username
	_pending_password = password
	_network.register(username, password)


func _on_authenticated(success: bool, error_msg: String) -> void:
	if success:
		# Wenn ein modal-initiierter Login lief, persistieren wir jetzt die
		# Credentials. Auto-Login hat sie schon (kein erneutes Save nötig).
		if _pending_username != "":
			_identity.save_credentials(_pending_username, _pending_password)
		_pending_username = ""
		_pending_password = ""
		if _login_modal.visible:
			_login_modal.show_status("Eingeloggt.")
			_login_modal.close()
		_auto_login_in_flight = false
		# M40 — direkt nach Auth den eigenen Save-State holen damit der
		# Continue-Button aktivierbar wird.
		_network.fetch_saved_run()
		_refresh_login_button()
		return

	# Fehler
	_pending_username = ""
	_pending_password = ""
	if _auto_login_in_flight:
		# Silent — User hat den Login nicht aktiv angestoßen. Stattdessen
		# das Modal aufpoppen damit der User reagieren kann.
		_auto_login_in_flight = false
		_refresh_login_button()
		_open_login_modal()
		return
	if _login_modal.visible:
		_login_modal.show_error(error_msg if error_msg != "" else "Anmeldung fehlgeschlagen.")


func _on_connection_state_changed(_connected: bool) -> void:
	_refresh_login_button()


func _on_modal_visibility_changed() -> void:
	# Modal wurde versteckt aber Login fehlt → wieder öffnen.
	# Per call_deferred damit wir nicht mitten im hide()-Frame neu öffnen.
	if not _login_modal.visible and not _network.is_authenticated():
		call_deferred("_open_login_modal")


func _logout() -> void:
	_identity.clear_credentials()
	_network.logout()
	_saved_state = null
	_refresh_login_button()


# M40 — Saved-Run-Fetch nach Login. Nicht-null + kompatibel → Continue
# aktivierbar. Bei Fehler/null bleibt Button disabled.
func _on_saved_run_fetched(state: SavedRunState, _error_msg: String) -> void:
	_saved_state = state
	_refresh_login_button()


func _refresh_login_button() -> void:
	# Logout-Button nur sichtbar wenn eingeloggt — Modal übernimmt den Login.
	# Play/Continue sind ohne Login disabled — ohne Account kein Spiel.
	# Continue wird komplett ausgeblendet wenn kein Save existiert — sonst
	# könnte ein Disabled-Klick irreführend sein.
	var authed: bool = _network.is_authenticated()
	if authed:
		_logout_btn.text = "Logout (%s)" % _identity.username
		_logout_btn.visible = true
		_logout_btn.disabled = false
	else:
		_logout_btn.visible = false
	_play_btn.disabled = not authed
	_continue_btn.visible = authed and _has_saved_run()
	_continue_btn.disabled = not authed or not _has_saved_run()
	_profile_btn.disabled = not authed


func _has_saved_run() -> bool:
	return _saved_state != null
