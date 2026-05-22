class_name KeywordChip
extends PanelContainer

const UnitCardTokens := preload("res://scripts/ui/unit_card_tokens.gd")

enum ChipStyle { SOLID, DASHED }

@onready var _label: Label = $Label


func setup(keyword: int, display_text: String, style: ChipStyle = ChipStyle.SOLID, font_size: int = 11) -> void:
	_label.text = display_text
	_label.add_theme_font_size_override("font_size", font_size)
	_apply_style(UnitCardTokens.keyword_color(keyword), style)


func _apply_style(kw_color: Color, style: ChipStyle) -> void:
	var sb := StyleBoxFlat.new()
	sb.corner_radius_top_left     = 3
	sb.corner_radius_top_right    = 3
	sb.corner_radius_bottom_left  = 3
	sb.corner_radius_bottom_right = 3
	sb.content_margin_left   = 4
	sb.content_margin_right  = 4
	sb.content_margin_top    = 1
	sb.content_margin_bottom = 1

	if style == ChipStyle.SOLID:
		sb.bg_color = kw_color
		_label.modulate = UnitCardTokens.BG_DEEP
	else:
		sb.bg_color = UnitCardTokens.BG_DEEP
		sb.border_width_left   = 1
		sb.border_width_right  = 1
		sb.border_width_top    = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(kw_color.r, kw_color.g, kw_color.b, 0.53)
		_label.modulate = kw_color

	add_theme_stylebox_override("panel", sb)
