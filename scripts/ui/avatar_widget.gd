class_name AvatarWidget
extends PanelContainer

# Wiederverwendbares Avatar — 1 Buchstabe (Initial) auf farbigem Kreis.
# Farbe wird deterministisch aus dem Namen gehasht, sodass derselbe Spieler
# überall die gleiche Avatar-Farbe hat ohne dass irgendwo gespeichert wird.

const _PALETTE: Array[Color] = [
	Color("#e74c3c"),  # rot
	Color("#3498db"),  # blau
	Color("#2ecc71"),  # grün
	Color("#f39c12"),  # orange
	Color("#9b59b6"),  # violett
	Color("#1abc9c"),  # türkis
	Color("#e67e22"),  # dunkelorange
	Color("#34495e"),  # dunkelblau-grau
]

@export var diameter: int = 88 :
	set(value):
		diameter = value
		_refresh_size()

@onready var _initial: Label = $Initial

var _display_name: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_size()
	_refresh_visual()


# Setzt Initial + Hintergrundfarbe basierend auf dem Namen.
func set_display_name(name: String) -> void:
	_display_name = name
	if is_inside_tree():
		_refresh_visual()


static func color_for_name(name: String) -> Color:
	if name.is_empty():
		return _PALETTE[0]
	# String.hash() liefert int, kann negativ sein → maskieren.
	var h: int = name.hash() & 0x7fffffff
	return _PALETTE[h % _PALETTE.size()]


static func initial_for_name(name: String) -> String:
	if name.is_empty():
		return "?"
	return name.substr(0, 1).to_upper()


func _refresh_size() -> void:
	custom_minimum_size = Vector2(diameter, diameter)


func _refresh_visual() -> void:
	if _initial == null:
		return
	_initial.text = initial_for_name(_display_name)
	# Skalierende Font-Größe — 55% des Durchmessers passt für 1 Buchstabe.
	_initial.add_theme_font_size_override("font_size", int(diameter * 0.55))
	_initial.add_theme_color_override("font_color", Color.WHITE)
	_initial.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_initial.add_theme_constant_override("outline_size", 4)

	var box := StyleBoxFlat.new()
	box.bg_color = color_for_name(_display_name)
	# Kreisform: corner_radius = halbe Höhe. Beim Resize muss das mit.
	var r: int = int(diameter / 2.0)
	box.corner_radius_top_left = r
	box.corner_radius_top_right = r
	box.corner_radius_bottom_left = r
	box.corner_radius_bottom_right = r
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = 2
	box.border_color = Color(1, 1, 1, 0.25)
	add_theme_stylebox_override("panel", box)
