class_name BenchControllerV2
extends PanelContainer

# Bench-Controller für bench_v2.tscn.
# Slots (5×) sind im .tscn statisch als $VBox/Slot0..Slot4 angelegt —
# diese werden im _ready() eingesammelt + verkabelt.

const BenchSlotV2     := preload("res://scripts/board/bench_slot_v2.gd")
const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const UnitData        := preload("res://scripts/data/unit_data.gd")

const MAX_SLOTS: int = 5

signal placement_changed
signal bench_full_changed(is_full: bool)
signal drop_received(target_slot: int, payload: Dictionary)

var _slots: Array[BenchSlotV2] = []
var _last_full: bool = false


func _ready() -> void:
	var idx: int = 0
	for child in $VBox.get_children():
		if child is BenchSlotV2:
			var s: BenchSlotV2 = child
			s.setup(idx)
			s.drop_received.connect(_on_slot_drop)
			_slots.append(s)
			idx += 1


func add_unit(visual: SmallUnitCardV2, unit_data: UnitData,
		instance_id: int) -> bool:
	for s in _slots:
		if not s.is_occupied():
			s.set_occupant(visual, unit_data, instance_id)
			_emit_full_change()
			placement_changed.emit()
			return true
	return false


func remove_unit(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= _slots.size():
		return {}
	var result: Dictionary = _slots[slot_index].clear_occupant()
	if not result.is_empty():
		_emit_full_change()
		placement_changed.emit()
	return result


func place_at(slot_index: int, visual: SmallUnitCardV2,
		unit_data: UnitData, instance_id: int) -> void:
	if slot_index < 0 or slot_index >= _slots.size():
		return
	_slots[slot_index].set_occupant(visual, unit_data, instance_id)
	_emit_full_change()
	placement_changed.emit()


func has_room() -> bool:
	return _count_occupied() < MAX_SLOTS


func is_full() -> bool:
	return _count_occupied() >= MAX_SLOTS


func collect_iids() -> Array[int]:
	var out: Array[int] = []
	for s in _slots:
		if s.is_occupied():
			out.append(s.instance_id)
	return out


func find_visual_by_iid(iid: int) -> SmallUnitCardV2:
	for s in _slots:
		if s.is_occupied() and s.instance_id == iid:
			return s.get_visual()
	return null


func get_slot(idx: int) -> BenchSlotV2:
	if idx < 0 or idx >= _slots.size():
		return null
	return _slots[idx]


func _count_occupied() -> int:
	var n: int = 0
	for s in _slots:
		if s.is_occupied():
			n += 1
	return n


func _emit_full_change() -> void:
	var now_full: bool = is_full()
	if now_full != _last_full:
		_last_full = now_full
		bench_full_changed.emit(now_full)


func _on_slot_drop(target_slot: int, payload: Dictionary) -> void:
	drop_received.emit(target_slot, payload)
