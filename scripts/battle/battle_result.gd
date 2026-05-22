class_name BattleResult
extends RefCounted

const BattleEvent := preload("res://scripts/battle/battle_event.gd")

var winner_team: int = -1
var ticks_elapsed: int = 0
var player_survivors: int = 0
var enemy_survivors: int = 0
var events: Array[BattleEvent] = []

# Run-scope permanent grants emitted during the fight (M17b).
# Each entry: {instance_id: int, stat: String, value: int}.
# RunController writes these to RunModifierManager after fight ends.
var permanent_grants: Array = []
