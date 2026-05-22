extends SceneTree

# Regression: stellt sicher dass jede Instanz von small_unit_card_v2.tscn
# ihre eigene StyleBox hat (resource_local_to_scene). Wenn das brechen
# würde, würden alle Cards den gleichen Rahmen teilen und nur die letzte
# gesetzte Rarity wäre sichtbar.
#
# Rarity-Color-Anwendung wird hier NICHT getestet — setup() läuft erst nach
# _ready() (deferred via @onready) und das wäre in _init() ein async Pfad,
# der den SceneTree-Test umständlich macht. Das wurde stattdessen am echten
# Bug (in small_unit_card_v2.gd `_apply_card_style`) durch Code-Review gefixt.

const CardScene := preload("res://scenes/small_unit_card_v2.tscn")


func _init() -> void:
	var a: Node = CardScene.instantiate()
	var b: Node = CardScene.instantiate()
	root.add_child(a)
	root.add_child(b)
	var sb_a: StyleBox = a.get_theme_stylebox("panel")
	var sb_b: StyleBox = b.get_theme_stylebox("panel")
	assert(sb_a != sb_b, "Panel StyleBox is shared across instances")
	var badge_a: StyleBox = (a.get_node("Layout/Portrait/LevelBadge") as Control).get_theme_stylebox("panel")
	var badge_b: StyleBox = (b.get_node("Layout/Portrait/LevelBadge") as Control).get_theme_stylebox("panel")
	assert(badge_a != badge_b, "Badge StyleBox is shared across instances")
	print("OK")
	quit(0)
