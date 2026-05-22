class_name GhostUnit
extends Resource

@export var unit_id: String = ""

# Eindeutig pro Spieler-Run für Pro-Instanz-XP-Replay (M10).
# Bei generierten/Monster-Boards: 0.
@export var instance_id: int = 0

@export var unit_level: int = 1
@export var board_pos: Vector2i = Vector2i.ZERO

# Run-permanente Stat-Buffs als aggregiertes Dictionary{stat: int} (Schema v4).
# Pro Stat wird die Summe aller Einzel-Grants gespeichert — `RunModifierManager`
# ist rein additiv, Reihenfolge und Granularität haben keine Bedeutung.
# Bei Replay reaktiviert `BoardBuilder.build` diese Buffs zusätzlich zum
# Level-Reward-Pfad. Leer für synthetische / Monster-Boards.
@export var modifiers: Dictionary = {}


# JSON kennt kein Vector2i — Position wird als col/row Ints serialisiert.
func to_dict() -> Dictionary:
	return {
		"unit_id": unit_id,
		"instance_id": instance_id,
		"unit_level": unit_level,
		"col": board_pos.x,
		"row": board_pos.y,
		"modifiers": modifiers.duplicate(true),
	}


static func from_dict(d: Dictionary) -> GhostUnit:
	var u := GhostUnit.new()
	u.unit_id = d.get("unit_id", "")
	u.instance_id = int(d.get("instance_id", 0))
	u.unit_level = int(d.get("unit_level", 1))
	u.board_pos = Vector2i(int(d.get("col", 0)), int(d.get("row", 0)))
	var mods_raw = d.get("modifiers", {})
	if mods_raw is Dictionary:
		# Normalize values to int — JSON.parse_string returns floats for numbers.
		for stat in mods_raw.keys():
			u.modifiers[String(stat)] = int(mods_raw[stat])
	return u
