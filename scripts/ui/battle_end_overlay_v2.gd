class_name BattleEndOverlayV2
extends Control

# Modal nach jedem Kampf — kombiniert Result + komplette Stats-Tabelle.
#
# winner_team:
#   0  → Sieg (grün)
#   1  → Niederlage (rot)
#  -1  → Unentschieden (neutral)

signal dismissed

const BattleResult   := preload("res://scripts/battle/battle_result.gd")
const CombatStats    := preload("res://scripts/battle/combat_stats.gd")
const KeywordType    := preload("res://scripts/data/keyword_type.gd")
const UnitCardTokens := preload("res://scripts/ui/unit_card_tokens.gd")

const _WIN   := Color(0.25, 0.85, 0.45, 1)
const _LOSS  := Color(0.95, 0.35, 0.25, 1)
const _DRAW  := Color(0.85, 0.85, 0.85, 1)

const _NUM_COLS: int = 9
const _COL_TITLES: Array = ["Einheit", "DMG", "BURN", "POISON", "Heilung",
		"Schild", "Crits", "Kills", "Fähig."]
const _SORT_KEYS: Array = ["_name", "dmg_dealt_total", "burn", "poison",
		"healing_done", "shield_granted", "crits", "kills", "abilities_used"]

@onready var _title:   Label          = $CenterContainer/Panel/Margin/VBox/Title
@onready var _detail:  Label          = $CenterContainer/Panel/Margin/VBox/Detail
@onready var _tab_bar: TabBar         = $CenterContainer/Panel/Margin/VBox/TabBar
@onready var _table:   GridContainer  = $CenterContainer/Panel/Margin/VBox/Scroll/Table
@onready var _button:  Button         = $CenterContainer/Panel/Margin/VBox/Continue
@onready var _panel:   PanelContainer = $CenterContainer/Panel

var _per_unit: Dictionary = {}
var _names: Dictionary = {}
var _current_team: int = 0
var _sort_column: int = 1
var _sort_desc: bool = true


func _ready() -> void:
	visible = false
	_button.pressed.connect(_on_continue)
	_tab_bar.tab_changed.connect(_on_tab_changed)
	_table.columns = _NUM_COLS
	if _tab_bar.tab_count == 0:
		_tab_bar.add_tab("Spieler")
		_tab_bar.add_tab("Gegner")


# Vollständige API. result/names/teams optional — wenn null/leer wird die
# Stats-Tabelle versteckt (z.B. Demo-Preview ohne echten Kampf).
func show_result(winner_team: int, reward_text: String = "",
		result = null, names: Dictionary = {}, teams: Dictionary = {}) -> void:
	var col: Color
	match winner_team:
		0:
			_title.text = "Sieg!"
			col = _WIN
		1:
			_title.text = "Niederlage"
			col = _LOSS
		_:
			_title.text = "Unentschieden"
			col = _DRAW
	_title.add_theme_color_override("font_color", col)
	_apply_border(col)

	_detail.text = reward_text
	_detail.visible = not reward_text.is_empty()

	_names = names
	if result != null:
		var stats: Dictionary = CombatStats.aggregate(result, teams)
		_per_unit = stats["per_unit"]
		_tab_bar.visible = true
		_table.get_parent().visible = true
		_current_team = 0
		_tab_bar.current_tab = 0
		_sort_column = 1
		_sort_desc = true
		_rebuild_table()
	else:
		_per_unit = {}
		_tab_bar.visible = false
		_table.get_parent().visible = false

	visible = true


func _apply_border(col: Color) -> void:
	var sb := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(col.r, col.g, col.b, 0.85)


func _on_tab_changed(idx: int) -> void:
	_current_team = idx
	_rebuild_table()


func _on_continue() -> void:
	visible = false
	dismissed.emit()


func _on_header_pressed(column: int) -> void:
	if column == _sort_column:
		_sort_desc = not _sort_desc
	else:
		_sort_column = column
		_sort_desc = column != 0
	_rebuild_table()


func _rebuild_table() -> void:
	for child in _table.get_children():
		child.queue_free()

	for i in range(_NUM_COLS):
		var arrow: String = ""
		if i == _sort_column:
			arrow = "  ▼" if _sort_desc else "  ▲"
		var header := Button.new()
		header.text = String(_COL_TITLES[i]) + arrow
		header.flat = true
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_theme_color_override("font_color", UnitCardTokens.TEXT_LABEL)
		header.pressed.connect(_on_header_pressed.bind(i))
		_table.add_child(header)

	var rows: Array = _filtered_sorted_rows()
	if rows.is_empty():
		var empty := Label.new()
		empty.text = "— Keine Einträge —"
		empty.add_theme_color_override("font_color", UnitCardTokens.TEXT_MUTED)
		_table.add_child(empty)
		for i in range(_NUM_COLS - 1):
			_table.add_child(Control.new())
		return

	for row in rows:
		_append_row(row)


func _filtered_sorted_rows() -> Array:
	var rows: Array = []
	for uid in _per_unit.keys():
		var u: Dictionary = _per_unit[uid]
		if int(u.get("team", -1)) != _current_team:
			continue
		var burn: int = int(u["dmg_dealt_by_kw"].get(KeywordType.BURN, 0))
		var poison: int = int(u["dmg_dealt_by_kw"].get(KeywordType.POISON, 0))
		rows.append({
			"id":              uid,
			"_name":           _display_name(uid),
			"dmg_dealt_total": int(u["dmg_dealt_total"]),
			"burn":            burn,
			"poison":          poison,
			"healing_done":    int(u["healing_done"]),
			"shield_granted":  int(u["shield_granted"]),
			"crits":           int(u["crits"]),
			"kills":           int(u["kills"]),
			"abilities_used":  int(u["abilities_used"]),
			"is_alive":        bool(u["is_alive_at_end"]),
		})
	var key: String = String(_SORT_KEYS[_sort_column])
	var desc: bool = _sort_desc
	rows.sort_custom(func(a, b):
		var av = a[key]
		var bv = b[key]
		if av == bv:
			return String(a["_name"]) < String(b["_name"])
		return (av > bv) if desc else (av < bv)
	)
	return rows


func _append_row(row: Dictionary) -> void:
	var color: Color = UnitCardTokens.TEXT_PRIMARY if row["is_alive"] else UnitCardTokens.TEXT_GHOST
	_table.add_child(_make_cell(String(row["_name"]), color, false, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["dmg_dealt_total"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["burn"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["poison"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["healing_done"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["shield_granted"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["crits"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["kills"]), color, true, row["is_alive"]))
	_table.add_child(_make_cell(_fmt(row["abilities_used"]), color, true, row["is_alive"]))


func _make_cell(text: String, color: Color, right_align: bool, alive: bool) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_align else HORIZONTAL_ALIGNMENT_LEFT
	if not alive:
		lbl.modulate = Color(1, 1, 1, 0.6)
	return lbl


func _fmt(n: int) -> String:
	return "—" if n == 0 else str(n)


func _display_name(uid: String) -> String:
	if _names.has(uid):
		return String(_names[uid])
	return uid


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed \
			and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE):
		_on_continue()
		get_viewport().set_input_as_handled()
