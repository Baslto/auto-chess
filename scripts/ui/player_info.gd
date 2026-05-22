class_name PlayerInfoV2
extends PanelContainer

# v2 Player-Info-Panel (top-left in main_v2). Setter-API für den
# Bridge-Controller — alles Bindings laufen über main_screen_v2.gd.

@onready var _name:        Label       = $HBox/InfoMargin/Info/NameRow/Name
@onready var _level:       Label       = $HBox/InfoMargin/Info/NameRow/Level
@onready var _xp_value:    Label       = $HBox/InfoMargin/Info/NameRow/XpValue
@onready var _prestige:    Label       = $HBox/InfoMargin/Info/StatsRow/Prestige
@onready var _wins:        Label       = $HBox/InfoMargin/Info/StatsRow/Wins
@onready var _gold:        Label       = $HBox/InfoMargin/Info/GoldRow/Gold
@onready var _avatar:      TextureRect = $HBox/Avatar
@onready var _placeholder: Label       = $HBox/Avatar/Placeholder


func set_player_name(value: String) -> void:
	var text := value.strip_edges() if value != null else ""
	if text.is_empty():
		text = "Spieler"
	_name.text = text
	# Avatar-Placeholder zeigt die Initiale solange kein echtes Profilbild da ist.
	if _placeholder != null:
		_placeholder.text = text.substr(0, 1).to_upper()


func set_level(lvl: int) -> void:
	_level.text = "Lv.%d" % lvl


# current = XP innerhalb des aktuellen Levels.
# next_level = XP-Bedarf für den nächsten Level-Up.
# Beide < 0  → zeigt "MAX" (Max-Level erreicht).
func set_xp(current: int, next_level: int) -> void:
	if next_level <= 0:
		_xp_value.text = "MAX"
	else:
		_xp_value.text = "%d / %d" % [current, next_level]


func set_prestige(value: int, max_value: int = 15) -> void:
	_prestige.text = "%d / %d" % [value, max_value]


func set_wins(value: int, max_value: int = 10) -> void:
	_wins.text = "%d / %d" % [value, max_value]


func set_gold(value: int) -> void:
	_gold.text = str(value)


func set_avatar(texture: Texture2D) -> void:
	if texture != null:
		_avatar.texture = texture
		if _placeholder != null:
			_placeholder.visible = false
	else:
		_avatar.texture = null
		if _placeholder != null:
			_placeholder.visible = true
