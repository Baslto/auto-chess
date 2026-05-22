# Löscht alle gespeicherten Ghost-Snapshots aus dem user:// Verzeichnis.
# Run: godot --headless --script res://scripts/tools/clear_ghost_pool.gd
extends SceneTree

const BASE := "user://ghosts/"

func _init() -> void:
	var deleted := _delete_subtree(BASE)
	print("Ghost pool cleared. %d Datei(en) gelöscht." % deleted)
	quit(0)


func _delete_subtree(path: String) -> int:
	var dir := DirAccess.open(path)
	if dir == null:
		return 0
	var count := 0
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if dir.current_is_dir():
			count += _delete_subtree(path + entry + "/")
			DirAccess.remove_absolute(path + entry)
		else:
			dir.remove(entry)
			count += 1
		entry = dir.get_next()
	dir.list_dir_end()
	return count
