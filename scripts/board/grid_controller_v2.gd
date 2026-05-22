class_name GridControllerV2
extends GridContainer

# Controller für die 7×3 Grids (EnemyGrid + PlayerGrid). Sammelt die
# statisch im .tscn definierten GridCellV2-Children ein und verkabelt
# ihre drop_received-Signale.
#
# `is_enemy` und `accepts_drops` werden per @export im Inspector / .tscn
# gesetzt:
#   PlayerGrid  → is_enemy=false, accepts_drops=true
#   EnemyGrid   → is_enemy=true,  accepts_drops=false

const GridCellV2      := preload("res://scripts/board/grid_cell_v2.gd")
const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const UnitData        := preload("res://scripts/data/unit_data.gd")

const ROWS: int = 3
const COLS: int = 7

@export var is_enemy: bool = false
@export var accepts_drops: bool = true

signal placement_changed
signal drop_received(target_col: int, target_row: int, payload: Dictionary)

var _cells: Dictionary = {}  # Vector2i(col, row) → GridCellV2


func _ready() -> void:
	var idx: int = 0
	for child in get_children():
		if child is GridCellV2:
			var cell: GridCellV2 = child
			var c: int = idx % COLS
			var r: int = idx / COLS
			cell.setup(c, r, is_enemy, accepts_drops)
			cell.drop_received.connect(_on_cell_drop)
			_cells[Vector2i(c, r)] = cell
			idx += 1


func place_unit(col: int, row: int, visual: SmallUnitCardV2,
		data: UnitData, iid: int) -> void:
	var cell: GridCellV2 = _cells.get(Vector2i(col, row))
	if cell != null:
		cell.set_occupant(visual, data, iid)
		placement_changed.emit()


func remove_unit(col: int, row: int) -> Dictionary:
	var cell: GridCellV2 = _cells.get(Vector2i(col, row))
	if cell == null:
		return {}
	var result: Dictionary = cell.clear_occupant()
	if not result.is_empty():
		placement_changed.emit()
	return result


# Wie remove_unit, aber ohne placement_changed — für Cleanup-Pfade wo die
# Visuals schon anderweitig gefreed wurden.
func remove_unit_silent(col: int, row: int) -> void:
	var cell: GridCellV2 = _cells.get(Vector2i(col, row))
	if cell != null:
		cell.clear_tracking()


func find_visual_by_iid(iid: int) -> SmallUnitCardV2:
	for pos in _cells:
		var cell: GridCellV2 = _cells[pos]
		if cell.is_occupied() and cell.instance_id == iid:
			return cell.get_visual()
	return null


func get_tile(col: int, row: int) -> GridCellV2:
	return _cells.get(Vector2i(col, row))


# Array[Dictionary] {unit_data, instance_id, col, row} für alle besetzten Cells.
func collect_placements() -> Array:
	var out: Array = []
	for pos in _cells:
		var cell: GridCellV2 = _cells[pos]
		if not cell.is_occupied():
			continue
		out.append({
			"unit_data":   cell.unit_data,
			"instance_id": cell.instance_id,
			"col":         pos.x,
			"row":         pos.y,
		})
	return out


func count_occupied() -> int:
	var n: int = 0
	for pos in _cells:
		if _cells[pos].is_occupied():
			n += 1
	return n


func has_room() -> bool:
	return count_occupied() < ROWS * COLS


func _on_cell_drop(target_col: int, target_row: int, payload: Dictionary) -> void:
	drop_received.emit(target_col, target_row, payload)
