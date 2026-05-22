class_name PveDifficultyCardV2
extends Button

# v2 Difficulty-Card für die PvE-Auswahl:
#   • Border + Akzentfarbe aus der Rarity (difficulty 1..4 → Common..Ultra)
#   • Stage prominent, Rarity-Name farbig, Rewards unten
#   • Lokale StyleBoxen pro Instance (sonst überschreiben sich die 4 Cards
#     gegenseitig die Borders).

const UnitCardTokens := preload("res://scripts/ui/unit_card_tokens.gd")
const PveRewardData  := preload("res://scripts/data/pve_reward_data.gd")
const RarityType     := preload("res://scripts/data/rarity_type.gd")

signal card_clicked(difficulty: int)

const _NAMES: Array[String] = ["", "COMMON", "UNCOMMON", "RARE", "ULTRA"]

@onready var _stage: Label = $Margin/VBox/Stage
@onready var _name: Label  = $Margin/VBox/Name
@onready var _gold: Label  = $Margin/VBox/Rewards/Gold
@onready var _xp: Label    = $Margin/VBox/Rewards/XP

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
	_apply_rarity_style(difficulty - 1)


# Erzeugt drei StyleBoxen (normal/hover/pressed) basierend auf der Rarity-Farbe.
# difficulty 1..4 mappt 1:1 auf RarityType.COMMON..ULTRA (0..3).
func _apply_rarity_style(rarity_idx: int) -> void:
	var accent: Color = UnitCardTokens.rarity_text_color(rarity_idx)
	_name.add_theme_color_override("font_color", accent)

	var bg_dark := Color(accent.r * 0.12, accent.g * 0.12, accent.b * 0.12, 0.92)
	var bg_hover := Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 0.95)
	var bg_press := Color(accent.r * 0.08, accent.g * 0.08, accent.b * 0.08, 0.95)

	add_theme_stylebox_override("normal",  _make_sb(bg_dark,  Color(accent.r, accent.g, accent.b, 0.7), 2))
	add_theme_stylebox_override("hover",   _make_sb(bg_hover, Color(accent.r, accent.g, accent.b, 1.0), 2))
	add_theme_stylebox_override("pressed", _make_sb(bg_press, Color(accent.r, accent.g, accent.b, 0.85), 2))
	add_theme_stylebox_override("focus",   _make_sb(Color(0, 0, 0, 0), Color(accent.r, accent.g, accent.b, 0.9), 2))


static func _make_sb(bg: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 8
	sb.content_margin_left = 14
	sb.content_margin_top = 14
	sb.content_margin_right = 14
	sb.content_margin_bottom = 14
	return sb


func _on_pressed() -> void:
	card_clicked.emit(_difficulty)
