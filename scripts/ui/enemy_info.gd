class_name EnemyInfoV2
extends PanelContainer

# v2 Enemy-Info-Panel (top-right in main_v2). Reduzierte Variante des
# PlayerInfo — kein Gold, kein eigener XP-Fortschritt.

@onready var _name:        Label       = $HBox/InfoMargin/Info/NameRow/Name
@onready var _level:       Label       = $HBox/InfoMargin/Info/NameRow/Level
@onready var _prestige:    Label       = $HBox/InfoMargin/Info/PrestigeRow/Prestige
@onready var _avatar:      TextureRect = $HBox/Avatar
@onready var _placeholder: Label       = $HBox/Avatar/Placeholder


func set_enemy_name(value: String) -> void:
	var text := value.strip_edges() if value != null else ""
	if text.is_empty():
		text = "Gegner"
	_name.text = text
	# Avatar-Placeholder updated mit der Initiale (oder "?" wenn leer).
	if _placeholder != null:
		_placeholder.text = text.substr(0, 1).to_upper() if not text.is_empty() else "?"


func set_level(lvl: int) -> void:
	if lvl <= 0:
		_level.text = "Lv.?"
	else:
		_level.text = "Lv.%d" % lvl


func set_prestige(value: int, max_value: int = 15) -> void:
	# max_value <= 0 → unbekannt (z.B. PvE-Welle, Bot-Gegner ohne Snapshot).
	if max_value <= 0:
		_prestige.text = "—"
	else:
		_prestige.text = "%d / %d" % [value, max_value]


# Wenn echte Avatar-Textur gesetzt wird (späterer Ghost-Profilbild-Support),
# blenden wir den "?"-Placeholder aus. null oder fehlende Texture → Placeholder
# bleibt sichtbar mit der aktuellen Initiale.
func set_avatar(texture: Texture2D) -> void:
	if texture != null:
		_avatar.texture = texture
		if _placeholder != null:
			_placeholder.visible = false
	else:
		_avatar.texture = null
		if _placeholder != null:
			_placeholder.visible = true
