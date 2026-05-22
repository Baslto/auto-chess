# Run: godot --headless --script res://scripts/tests/test_board_load.gd
extends SceneTree

const PveBoard := preload("res://scripts/data/pve_board.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

func _init() -> void:
	print("\n=== Board Load Diagnostic ===\n")
	var path := "res://data/pve/round_1/difficulty_1/board_1.tres"
	var board = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if board == null:
		print("ERROR: could not load board")
		quit(1)
		return
	print("Board loaded. Units: %d" % board.units.size())
	for i in range(board.units.size()):
		var gu = board.units[i]
		print("  [%d] unit_id='%s'  board_pos=%s  (typed as: %s)" \
			% [i, gu.unit_id, str(gu.board_pos), gu.get_class()])
	print("")
	quit(0)
