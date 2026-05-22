class_name ProfilePageV2
extends Control

# Profil-Seite. Vom Hauptmenü via "Profil"-Button erreichbar.
#
# Header: Avatar + Display-Name + aggregierte Stats (Games / Wins / Defeats).
# Match-History: ScrollContainer mit MatchHistoryCardV2 pro RunRecord.
#
# Stats werden aus den geholten Records clientseitig aggregiert (siehe
# design/profile_page.md §Datenquelle). Für >500 Runs leicht ungenau, OK für v1.

const _MAIN_MENU_SCENE := "res://scenes/main_menu_v2.tscn"
const _MatchHistoryCardScene := preload("res://scenes/match_history_card_v2.tscn")
const RunRecord := preload("res://scripts/data/run_record.gd")

@onready var _back_btn:       Button       = $BackButton
@onready var _avatar:         Node         = $ContentArea/VBox/HeaderPanel/Header/Avatar
@onready var _name_label:     Label        = $ContentArea/VBox/HeaderPanel/Header/HeaderText/DisplayName
@onready var _games_value:    Label        = $ContentArea/VBox/HeaderPanel/Header/HeaderText/StatsRow/GamesStat/Value
@onready var _wins_value:     Label        = $ContentArea/VBox/HeaderPanel/Header/HeaderText/StatsRow/WinsStat/Value
@onready var _defeats_value:  Label        = $ContentArea/VBox/HeaderPanel/Header/HeaderText/StatsRow/DefeatsStat/Value
@onready var _scroll:         ScrollContainer = $ContentArea/VBox/MatchScroll
@onready var _match_list:     VBoxContainer = $ContentArea/VBox/MatchScroll/MatchList
@onready var _status_label:   Label        = $ContentArea/VBox/MatchScroll/MatchList/StatusLabel

@onready var _network:  Node = get_node("/root/NetworkClient")
@onready var _identity: Node = get_node("/root/PlayerIdentity")


func _ready() -> void:
	_back_btn.pressed.connect(_on_back)

	# Header sofort befüllen (Daten aus PlayerIdentity, kein Netz nötig).
	var display_name: String = _identity.display_name if _identity != null else ""
	_name_label.text = display_name if not display_name.is_empty() else "—"
	if _avatar != null and _avatar.has_method("set_display_name"):
		_avatar.set_display_name(display_name)

	_games_value.text = "—"
	_wins_value.text = "—"
	_defeats_value.text = "—"
	_status_label.text = "Lade Match-History…"
	_status_label.visible = true

	# Ohne Auth gehen wir direkt zurück — passiert nicht im normalen Flow,
	# weil Hauptmenü Login erzwingt, aber Defensiv-Code schadet nicht.
	if _network == null or not _network.is_authenticated():
		_status_label.text = "Nicht eingeloggt."
		return

	_network.runs_fetched.connect(_on_runs_fetched)
	_network.fetch_runs()


func _on_back() -> void:
	get_tree().change_scene_to_file(_MAIN_MENU_SCENE)


func _on_runs_fetched(records: Array, error_msg: String) -> void:
	# Defensive — gegen Mehrfach-Emits durch Late-Connect.
	if _network.runs_fetched.is_connected(_on_runs_fetched):
		_network.runs_fetched.disconnect(_on_runs_fetched)

	if not error_msg.is_empty():
		_status_label.text = "Konnte History nicht laden: %s" % error_msg
		return

	# Aggregat-Stats über alle gefetchten Records.
	var games: int = records.size()
	var wins: int = 0
	var defeats: int = 0
	for r in records:
		if r is RunRecord:
			if r.result == "victory":
				wins += 1
			elif r.result == "defeat":
				defeats += 1
	_games_value.text = str(games)
	_wins_value.text = str(wins)
	_defeats_value.text = str(defeats)

	if records.is_empty():
		_status_label.text = "Noch keine Runs gespielt. Spiel deinen ersten Run!"
		return

	_status_label.visible = false
	for r in records:
		if not (r is RunRecord):
			continue
		var card = _MatchHistoryCardScene.instantiate()
		_match_list.add_child(card)
		card.setup(r)
