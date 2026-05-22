# Run: godot --headless --script res://scripts/tests/smoke_pool_integration.gd
#
# C.6 Integration-Smoke gegen Live-PocketBase.
# Testet die volle Fallback-Kette: Cloud → lokal → Generator über den
# GhostPoolManager — exakt wie main_screen.gd es zur Laufzeit aufruft.
#
# Wichtig: project.godot registriert NetworkClient + GhostPoolManager als
# Autoloads. Die existieren beim Test-Start bereits in /root/. Für die
# eigentliche Verifikation MÜSSEN diese Autoload-Instanzen genutzt werden,
# weil GhostPoolManager intern via `get_node("/root/NetworkClient")` lookupt.
#
# Setup-Phase (User A lädt Snapshot hoch) nutzt einen separaten NetworkClient
# mit eigenem Namen — kein Tree-Path-Konflikt.
extends SceneTree

const NetworkClient := preload("res://autoloads/network_client.gd")
const PlayerIdentity := preload("res://autoloads/player_identity.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

const PROFILE_A := "user://smoke_pool_a.cfg"
const PROFILE_B := "user://smoke_pool_b.cfg"
const POOL_PATH  := "user://ghosts_pool_smoke/"
const TIMEOUT_FRAMES: int = 60 * 30

# Smoke-Tests gehen IMMER gegen lokales PocketBase. Achtung: für Phase 2
# überschreiben wir auch die base_url des AUTOLOAD-NetworkClient — der ist
# global, also setzen wir ihn nach dem Test wieder zurück.
const BASE_URL := "http://127.0.0.1:8090"   # IPv4 statt localhost — Godot HTTPRequest probiert sonst IPv6


func _init() -> void:
	print("\n=== M36 Pool Integration Smoke Test ===\n")
	_cleanup()

	# ── Phase 1: User A — separater NetworkClient, lädt R7-Snapshot hoch ─────
	print("  [A] Setup: User anlegen, Snapshot R7 hochladen")
	var id_a := _make_identity(PROFILE_A)
	var net_a := NetworkClient.new()
	net_a.name = "NetClientA"
	root.add_child(net_a)
	await process_frame
	net_a.base_url = BASE_URL

	if not await _do_auth(net_a, id_a):
		_cleanup(); quit(1); return
	var record_a: String = net_a.get_record_id()
	print("       record_a: " + record_a)

	var snap_a := _make_snapshot(record_a, 7, "ironhide")
	if not await _do_upload(net_a, snap_a):
		_cleanup(); quit(1); return
	print("       A uploaded R7 snapshot")

	net_a.queue_free()
	await process_frame

	# ── Phase 2: Autoload-Instanzen für User B ───────────────────────────────
	print("\n  [B] Autoload-NetworkClient + Autoload-GhostPoolManager")
	var net_b: Node = root.get_node("NetworkClient")
	var pool: Node = root.get_node("GhostPoolManager")
	if net_b == null or pool == null:
		print("       ✗ Autoloads nicht gefunden — project.godot prüfen")
		_cleanup(); quit(1); return

	# Autoload-NetworkClient auf localhost umbiegen — Original-URL merken um
	# nach dem Test wieder zurückzusetzen.
	var original_url: String = net_b.base_url
	net_b.base_url = BASE_URL
	pool.base_path = POOL_PATH

	var id_b := _make_identity(PROFILE_B)
	if not await _do_auth(net_b, id_b):
		_cleanup(); quit(1); return
	var record_b: String = net_b.get_record_id()
	print("       record_b: " + record_b)

	if record_a == record_b:
		print("       ✗ INTERNAL: A und B haben gleiche record_id")
		_cleanup(); quit(1); return

	# ── Phase 3: get_ghost_for_round_async — soll Cloud-Snapshot ziehen ──────
	print("\n  [B] get_ghost_for_round_async(round=7) ...")
	var fetched: GhostSnapshot = await pool.get_ghost_for_round_async(7, 99)
	if fetched == null:
		print("       ✗ FATAL: nil — get_ghost_for_round_async garantiert Snapshot")
		_cleanup(); quit(1); return

	print("       run_id=%d  player_id=%s  board.size=%d" % [
			fetched.run_id, fetched.player_id, fetched.board.size()])
	if fetched.run_id == -1:
		print("       ✗ Ghost ist vom Generator (run_id=-1), Cloud-Fetch hat nicht geklappt")
		_cleanup(); quit(1); return
	if fetched.player_id == record_b:
		print("       ✗ FATAL: eigener Snapshot zurückgekommen (Filter broken)")
		_cleanup(); quit(1); return
	print("       ✓ Cloud-Snapshot von Spieler " + fetched.player_id)

	# ── Phase 4: save_snapshot — lokal + Cloud-Upload ────────────────────────
	print("\n  [B] save_snapshot() — lokales File + Cloud-Upload")

	var upload_done: Array = [false]
	var upload_ok: Array = [false]
	net_b.snapshot_uploaded.connect(func(s: bool, _m: String) -> void:
		upload_ok[0] = s; upload_done[0] = true
	)

	var snap_b := _make_snapshot("", 7, "vaultfist")
	snap_b.run_id = 42
	pool.save_snapshot(snap_b)

	var expected_local := POOL_PATH + "round_7/run_42.tres"
	if not FileAccess.file_exists(expected_local):
		print("       ✗ Lokales Snapshot-File fehlt: " + expected_local)
		_cleanup(); quit(1); return
	print("       ✓ Lokal gespeichert: " + expected_local)

	var i: int = 0
	while not upload_done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1
	if not upload_done[0]:
		print("       ✗ snapshot_uploaded Signal kam nicht (TIMEOUT)")
		_cleanup(); quit(1); return
	if not upload_ok[0]:
		print("       ✗ Cloud-Upload schlug fehl")
		_cleanup(); quit(1); return
	print("       ✓ Cloud-Upload erfolgreich")

	if snap_b.player_id != record_b:
		print("       ✗ snapshot.player_id wurde nicht gesetzt: '" + snap_b.player_id + "'")
		_cleanup(); quit(1); return
	print("       ✓ snapshot.player_id auto-gesetzt auf " + record_b)

	print("\n=== Alle Phasen OK ===\n")
	net_b.base_url = original_url   # Autoload-Zustand wiederherstellen
	_cleanup()
	quit(0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func _make_identity(path: String) -> PlayerIdentity:
	var id := PlayerIdentity.new()
	id.config_path = path
	id.load_or_create()
	return id


func _make_snapshot(player_record_id: String, round_num: int, unit_id: String) -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = 1
	s.round = round_num
	s.player_level = 3
	s.gold_remaining = 10
	s.player_id = player_record_id
	var u := GhostUnit.new()
	u.unit_id = unit_id
	u.instance_id = 1
	u.unit_level = 1
	u.board_pos = Vector2i(3, 2)
	s.board.append(u)
	return s


func _do_auth(net: Node, identity: PlayerIdentity) -> bool:
	var done: Array = [false]
	var ok: Array = [false]
	var msg: Array = [""]
	var cb := func(s: bool, m: String) -> void:
		ok[0] = s; msg[0] = m; done[0] = true
	net.authenticated.connect(cb)
	net.authenticate(identity.player_id, identity.display_name)

	var i: int = 0
	while not done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1
	net.authenticated.disconnect(cb)
	if not done[0]:
		print("       ✗ auth TIMEOUT"); return false
	if not ok[0]:
		print("       ✗ auth failed: " + msg[0]); return false
	return true


func _do_upload(net: Node, snap: GhostSnapshot) -> bool:
	var done: Array = [false]
	var ok: Array = [false]
	var msg: Array = [""]
	var cb := func(s: bool, m: String) -> void:
		ok[0] = s; msg[0] = m; done[0] = true
	net.snapshot_uploaded.connect(cb)
	net.upload_snapshot(snap)

	var i: int = 0
	while not done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1
	net.snapshot_uploaded.disconnect(cb)
	if not done[0]:
		print("       ✗ upload TIMEOUT"); return false
	if not ok[0]:
		print("       ✗ upload failed: " + msg[0]); return false
	return true


func _cleanup() -> void:
	for p in [PROFILE_A, PROFILE_B]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_remove_recursive(POOL_PATH)


func _remove_recursive(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if d.current_is_dir():
			_remove_recursive(dir_path + name + "/")
		else:
			DirAccess.remove_absolute(dir_path + name)
		name = d.get_next()
	DirAccess.remove_absolute(dir_path)
