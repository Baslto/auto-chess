class_name GridCellV2
extends PanelContainer

# Eine Cell im 7×3 Grid. Drag-Quelle + Drop-Ziel.
# Akzeptiert Drops auch wenn besetzt (Swap-Logik beim Orchestrator).

const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const UnitData        := preload("res://scripts/data/unit_data.gd")

signal drop_received(target_col: int, target_row: int, payload: Dictionary)

var col: int = 0
var row: int = 0
var is_enemy: bool = false
var accepts_drops: bool = true
var unit_data: UnitData = null
var instance_id: int = 0

var _occupant: SmallUnitCardV2 = null


func _get_minimum_size() -> Vector2:
	return custom_minimum_size


func setup(c: int, r: int, enemy: bool, allow_drops: bool) -> void:
	col = c
	row = r
	is_enemy = enemy
	accepts_drops = allow_drops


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


# Reset des Tracking ohne Visual zu verändern — für post-battle Cleanup
# wenn Visuals via anderem Pfad gefreed wurden.
func clear_tracking() -> void:
	_occupant = null
	unit_data = null
	instance_id = 0


# ── BattleVisualizer-API (kompat zu v1 TileView) ────────────────────────────


# Wird vom BattleVisualizer pro Move-Event aufgerufen — auf v1 toggled das den
# Tile-Hintergrund. Im v2-Layout reicht aktuell ein No-op weil Cells durchgehend
# einen Stylebox-Hintergrund haben; späteres Highlight wäre hier andockbar.
func notify_occupied(_occupied: bool) -> void:
	pass


# Kurzer Color-Flash auf der Cell — für Treffer / Heilung im Kampf.
func flash(color: Color) -> void:
	var t := create_tween()
	modulate = Color.WHITE
	t.tween_property(self, "modulate", color, 0.05)
	t.tween_property(self, "modulate", Color.WHITE, 0.2)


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
		"source_kind": "board",
		"source_pos":  Vector2i(col, row),
	}


func _can_drop_data(_at_position: Vector2, data) -> bool:
	if not accepts_drops:
		return false
	if not (data is Dictionary):
		return false
	if not data.has("unit_data") or not data.has("source_kind"):
		return false
	# Drop auf die eigene Cell wäre No-Op.
	if data.source_kind == "board" and data.source_pos == Vector2i(col, row):
		return false
	return true


func _drop_data(_at_position: Vector2, data) -> void:
	drop_received.emit(col, row, data)
