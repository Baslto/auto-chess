class_name PveBoard
extends Resource

@export var round: int = 1
@export var difficulty: int = 1

# Array[GhostUnit] — unit_id verweist auf data/monsters/<id>.tres (M11).
@export var units: Array[Resource] = []
