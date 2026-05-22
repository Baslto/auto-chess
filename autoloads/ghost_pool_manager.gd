extends Node

const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostGenerator := preload("res://scripts/battle/ghost_generator.gd")

const MIN_POOL_SIZE: int = 5
const _DEFAULT_BASE: String = "user://ghosts/"
const _FETCH_TIMEOUT_FRAMES: int = 60 * 3   # ~3s @ 60fps — UX-Cap fürs PvP-Setup

# Mutable so tests can isolate filesystem state.
var base_path: String = _DEFAULT_BASE


# Sync-Variante — Cloud wird NICHT konsultiert. Wird von test_ghost_pool und
# anderen Stellen genutzt die definitiv offline arbeiten. Für die Game-Loop
# benutzt main_screen die async-Variante unten.
func get_ghost_for_round(round_num: int, current_run_id: int,
		force_generator: bool = false) -> GhostSnapshot:
	if not force_generator:
		var pool: Array = _load_pool(round_num, current_run_id)
		if pool.size() >= MIN_POOL_SIZE:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			return pool[rng.randi() % pool.size()]
	var seed_value: int = current_run_id * 1000 + round_num
	return GhostGenerator.generate(round_num, seed_value)


# Async-Variante mit voller Fallback-Kette: Cloud → lokal → Generator.
# Cloud-Fetch hat ein 3-Sekunden-Timeout, damit das PvP-Setup nicht hängt
# wenn das Backend langsam ist oder offline. Aufrufer muss `await` davor.
func get_ghost_for_round_async(round_num: int, current_run_id: int,
		force_generator: bool = false) -> GhostSnapshot:
	if force_generator:
		return _generate(round_num, current_run_id)

	var cloud_snap: GhostSnapshot = await _try_cloud_fetch(round_num)
	if cloud_snap != null:
		return cloud_snap

	var pool: Array = _load_pool(round_num, current_run_id)
	if pool.size() >= MIN_POOL_SIZE:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		return pool[rng.randi() % pool.size()]

	return _generate(round_num, current_run_id)


# Schreibt lokal + uploadet zur Cloud (fire-and-forget). Cloud-Upload läuft
# über call_deferred, damit der HTTPRequest NICHT im aktuellen Signal-/Frame-
# Stack passiert — direktes Aufrufen mitten im Fight-Setup hatte zu einem
# C++-Segfault geführt. Mit deferred wartet der Call auf den nächsten
# sauberen Frame-Tick und Godot's Internals sind stabil.
func save_snapshot(snapshot: GhostSnapshot) -> void:
	if snapshot.board.is_empty():
		return

	# player_id VOR dem lokalen Save setzen, damit auch die .tres-Datei
	# den Eigentümer kennt (für späteres Pool-Filtering).
	var nc: Node = get_node_or_null("/root/NetworkClient")
	if nc != null and nc.is_authenticated() and snapshot.player_id.is_empty():
		snapshot.player_id = nc.get_record_id()

	var dir_path: String = base_path + "round_%d/" % snapshot.round
	if not DirAccess.dir_exists_absolute(dir_path):
		DirAccess.make_dir_recursive_absolute(dir_path)
	var path: String = dir_path + "run_%d.tres" % snapshot.run_id
	ResourceSaver.save(snapshot, path)

	if nc != null and nc.is_authenticated():
		# Deferred — verhindert reentrant HTTPRequest beim Fight-Setup.
		nc.call_deferred("upload_snapshot", snapshot)


func clear_all() -> void:
	var dir := DirAccess.open(base_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if dir.current_is_dir() and entry.begins_with("round_"):
			_delete_round_dir(base_path + entry + "/")
		entry = dir.get_next()
	dir.list_dir_end()


# ── Internals ────────────────────────────────────────────────────────────────

func _try_cloud_fetch(round_num: int) -> GhostSnapshot:
	var nc: Node = get_node_or_null("/root/NetworkClient")
	if nc == null or not nc.is_authenticated():
		return null

	var result: Array = [null]
	var done: Array = [false]
	var cb: Callable = func(s: GhostSnapshot, _msg: String) -> void:
		result[0] = s
		done[0] = true
	nc.opponent_fetched.connect(cb, CONNECT_ONE_SHOT)
	nc.fetch_opponent(round_num)

	var i: int = 0
	while not done[0] and i < _FETCH_TIMEOUT_FRAMES:
		await get_tree().process_frame
		i += 1

	if not done[0]:
		# Timeout — Callback noch verbunden, weil ONE_SHOT erst beim Emit löst.
		if nc.opponent_fetched.is_connected(cb):
			nc.opponent_fetched.disconnect(cb)
		return null

	return result[0]


func _generate(round_num: int, current_run_id: int) -> GhostSnapshot:
	return GhostGenerator.generate(round_num, current_run_id * 1000 + round_num)


func _delete_round_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir():
			dir.remove(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(path)


func _load_pool(round_num: int, exclude_run_id: int) -> Array:
	var dir_path: String = base_path + "round_%d/" % round_num
	var pool: Array = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return pool
	# Eigene player_id ermitteln um auch alte Snapshots (anderer run_id, aber
	# selber Account) aus dem Pool zu filtern. Bei nicht-authentifizierten
	# Sessions wird der String leer und das Filter wirkt nicht.
	var own_player_id: String = ""
	var nc: Node = get_node_or_null("/root/NetworkClient")
	if nc != null and nc.is_authenticated():
		own_player_id = nc.get_record_id()
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(".tres"):
			var snap = ResourceLoader.load(dir_path + entry)
			if snap != null and snap.run_id != exclude_run_id:
				if own_player_id == "" or snap.player_id != own_player_id:
					pool.append(snap)
		entry = dir.get_next()
	return pool
