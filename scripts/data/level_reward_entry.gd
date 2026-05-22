class_name LevelRewardEntry
extends Resource

const LevelReward := preload("res://scripts/data/unit_level_data.gd")

@export var level: int = 2
@export var rewards: Array[LevelReward] = []
