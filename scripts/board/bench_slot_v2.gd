class_name BenchSlotV2
extends PanelContainer

# Ein Bench-Slot — Drag-Quelle und Drop-Ziel. Akzeptiert Drops auch wenn
# bereits besetzt (für Swap). Die eigentliche Tausch-Logik liegt im
# Orchestrator (main_screen_v2.gd) und ist nicht hier im Slot.

const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const UnitData        := preload("res://scripts/data/unit_data.gd")

signal drop_received(slot_index: int, payload: Dictionary)

var slot_index: int = 0
var unit_data: UnitData = null
var instance_id: int = 0

var _occupant: SmallUnitCardV2 = null


func _get_minimum_size() -> Vector2:
	return custom_minimum_size


func setup(idx: int) -> void:
	slot_index = idx


func set_occupant(visual: SmallUnitCardV2, data: UnitData, iid: int) -> void:
	clear_occupant()
	if visual == null:
		return
	_occupant = visual
	unit_data = data
	instance_id = iid
	if visual.get_parent() != null:
		visual.get_parent().remove_child(visual)
	add_child(visual)


func clear_occupant() -> Dictionary:
	if _occupant == null:
		return {}
	var result := {
		"visual":      _occupant,
		"unit_data":   unit_data,
		"instance_id": instance_id,
	}
	if is_instance_valid(_occupant) and _occupant.get_parent() == self:
		remove_child(_occupant)
	_occupant = null
	unit_data = null
	instance_id = 0
	return result


# Wie clear_occupant, aber ohne Mutation — gibt nur das ab, was drin liegt.
func peek_occupant() -> Dictionary:
	if _occupant == null:
		return {}
	return {
		"visual":      _occupant,
		"unit_data":   unit_data,
		"instance_id": instance_id,
	}


func is_occupied() -> bool:
	return _occupant != null


func get_visual() -> SmallUnitCardV2:
	return _occupant


# ── Drag & Drop ─────────────────────────────────────────────────────────────


func _get_drag_data(_at_position: Vector2):
	if not is_occupied():
		return null
	var preview := Label.new()
	preview.text = unit_data.display_name if unit_data != null else "?"
	set_drag_preview(preview)
	return {
		"unit_data":   unit_data,
		"instance_id": instance_id,
		"source_kind": "bench",
		"source_pos":  slot_index,
	}


func _can_drop_data(_at_position: Vector2, data) -> bool:
	if not (data is Dictionary):
		return false
	if not data.has("unit_data") or not data.has("source_kind"):
		return false
	# Allow Drop auch wenn besetzt — der Orchestrator entscheidet ob's
	# ein Swap wird oder einfach abgelegt werden kann.
	# Block: Drop auf den eigenen Source-Slot (No-Op).
	if data.source_kind == "bench" and data.source_pos == slot_index:
		return false
	return true


func _drop_data(_at_position: Vector2, data) -> void:
	drop_received.emit(slot_index, data)
