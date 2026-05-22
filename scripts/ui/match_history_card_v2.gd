class_name MatchHistoryCardV2
extends PanelContainer

# Einzeleintrag in der Match-History. Wird per setup(record) gefüllt:
# - ResultStrip farbcodiert (Victory blau / Defeat rot)
# - ResultLabel + RoundLabel
# - BoardRow mit kleinen UnitCards (Scale 0.7)
# - Stats: Wins / Final-Round / Prestige
# - Econ: Level + Gold
# - Datum

const RunRecord := preload("res://scripts/data/run_record.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const BoardBuilder := preload("res://scripts/battle/board_builder.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const _SmallCardScene := preload("res://scenes/small_unit_card_v2.tscn")

const _COLOR_VICTORY: Color = Color("#3498db")  # blau (LoL-Style)
const _COLOR_DEFEAT:  Color = Color("#e74c3c")  # rot
const _CARD_SCALE: float = 0.7

@onready var _result_strip: ColorRect = $Layout/ResultStrip
@onready var _result_label: Label     = $Layout/Content/InnerHBox/LeftBlock/ResultLabel
@onready var _round_label:  Label     = $Layout/Content/InnerHBox/LeftBlock/RoundLabel
@onready var _board_row:    HBoxContainer = $Layout/Content/InnerHBox/BoardRow
@onready var _kda_label:    Label     = $Layout/Content/InnerHBox/StatsBlock/KdaLabel
@onready var _econ_label:   Label     = $Layout/Content/InnerHBox/StatsBlock/EconLabel
@onready var _date_label:   Label     = $Layout/Content/InnerHBox/DateBlock/DateLabel

# RunRecord cached bis _ready, damit setup() vor _ready ohne onready-Refs
# nicht crasht (Profile-Page fügt Karten ans MatchList und setzt synchron).
var _pending_record: RunRecord = null


func setup(record: RunRecord) -> void:
	_pending_record = record
	if is_inside_tree():
		_apply()


func _ready() -> void:
	if _pending_record != null:
		_apply()


func _apply() -> void:
	if _pending_record == null:
		return
	var rec: RunRecord = _pending_record
	var is_victory: bool = rec.result == "victory"
	var col: Color = _COLOR_VICTORY if is_victory else _COLOR_DEFEAT

	_result_strip.color = col
	_result_label.text = "VICTORY" if is_victory else "DEFEAT"
	_result_label.add_theme_color_override("font_color", col)
	_round_label.text = "Runde %d" % rec.final_round

	_kda_label.text = "%dW · R%d · P%d" % [rec.wins, rec.final_round, rec.prestige]
	_econ_label.text = "Lvl %d · %d Gold" % [rec.player_level, rec.gold_remaining]
	_date_label.text = _format_date(rec.created_iso)

	_fill_board_row(rec.final_board)


func _fill_board_row(units: Array) -> void:
	# Existierende Cards aufräumen (Re-Setup vermeiden, aber sicher gegen
	# unsachgemäße Wiederverwendung).
	for child in _board_row.get_children():
		child.queue_free()

	for gu in units:
		var ud: UnitData = BoardBuilder.load_unit_data(gu.unit_id)
		if ud == null:
			continue
		# SmallUnitCardV2 mit run-permanenten Buffs darstellen.
		var display_ud: UnitData = BoardBuilder.effective_unit_data(
				ud, gu.unit_level, gu.modifiers)
		var card = _SmallCardScene.instantiate()
		_board_row.add_child(card)
		card.scale = Vector2(_CARD_SCALE, _CARD_SCALE)
		card.setup(display_ud, false, gu.unit_level, -1, -1, gu.instance_id)
		card.set_hp(display_ud.max_hp, display_ud.max_hp)
		# In der History sind HP/MP/CD-Bars nicht relevant — die Card hat
		# trotzdem korrekten max_hp Wert für Tooltip-Konsistenz.


# PB liefert created als "YYYY-MM-DD HH:MM:SS.fffZ" oder ähnlich. Wir kürzen
# auf "DD.MM.YYYY" für die UI — keine Lokalisierungs-Logik nötig hier.
static func _format_date(iso: String) -> String:
	if iso.is_empty() or iso.length() < 10:
		return "—"
	var ymd: String = iso.substr(0, 10)   # "2026-05-17"
	var parts: PackedStringArray = ymd.split("-")
	if parts.size() != 3:
		return ymd
	return "%s.%s.%s" % [parts[2], parts[1], parts[0]]
