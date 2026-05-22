# Run: godot --headless --script res://scripts/tests/smoke_network_fetch.gd
#
# C.4 Smoke-Test gegen Live-PocketBase.
#
# Test-Strategie: ein frischer User (User A) lädt einen Snapshot für Runde 5
# hoch und meldet sich ab. Ein zweiter frischer User (User B) authentifiziert
# und ruft fetch_opponent(5) — sollte den von A hochgeladenen Snapshot
# zurückbekommen, weil die Filter "nicht eigener player_id" eingebaut sind.
extends SceneTree

const NetworkClient := preload("res://autoloads/network_client.gd")
const PlayerIdentity := preload("res://autoloads/player_identity.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

const PROFILE_A := "user://smoke_fetch_a.cfg"
const PROFILE_B := "user://smoke_fetch_b.cfg"
const TIMEOUT_FRAMES: int = 60 * 30

# Smoke-Tests gehen IMMER gegen lokales PocketBase.
const BASE_URL := "http://127.0.0.1:8090"   # IPv4 statt localhost — Godot HTTPRequest probiert sonst IPv6


func _init() -> void:
	print("\n=== M36 NetworkClient Fetch Smoke Test ===\n")
	_cleanup()

	# ── User A: anlegen + Snapshot hochladen ─────────────────────────────────
	var id_a := _make_identity(PROFILE_A)
	print("  User A: " + id_a.display_name + "  (" + id_a.player_id + ")")
	var net_a := NetworkClient.new()
	root.add_child(net_a)
	await process_frame
	net_a.base_url = BASE_URL

	if not await _do_auth(net_a, id_a):
		_cleanup(); quit(1); return
	var record_a: String = net_a.get_record_id()
	print("    record_a: " + record_a)

	var snap_a := _make_snapshot(record_a)
	if not await _do_upload(net_a, snap_a):
		_cleanup(); quit(1); return
	print("    A uploaded snapshot for round=%d" % snap_a.round)

	net_a.queue_free()

	# ── User B: anlegen + fetchen ────────────────────────────────────────────
	var id_b := _make_identity(PROFILE_B)
	print("\n  User B: " + id_b.display_name + "  (" + id_b.player_id + ")")
	var net_b := NetworkClient.new()
	root.add_child(net_b)
	await process_frame
	net_b.base_url = BASE_URL

	if not await _do_auth(net_b, id_b):
		_cleanup(); quit(1); return
	var record_b: String = net_b.get_record_id()
	print("    record_b: " + record_b)
	if record_a == record_b:
		print("  ✗ INTERNAL: A und B haben gleiche record_id — Test ungültig")
		_cleanup(); quit(1); return

	print("  fetch_opponent(round=5) ...")
	var result := await _do_fetch(net_b, 5)
	if not result["ok"]:
		_cleanup(); quit(1); return

	var snap: GhostSnapshot = result["snapshot"]
	if snap == null:
		print("  ⚠ Pool empty for round 5 — vorher kein Snapshot hochgeladen?")
		_cleanup(); quit(1); return

	print("\n  ✓ Snapshot zurückgekommen")
	print("    round:         %d" % snap.round)
	print("    player_id:     " + snap.player_id)
	print("    player_level:  %d" % snap.player_level)
	print("    board.size():  %d" % snap.board.size())
	for u in snap.board:
		print("      - %s L%d @ (%d,%d)" % [u.unit_id, u.unit_level, u.board_pos.x, u.board_pos.y])

	# Sanity-Check: zurückgekommener Snapshot darf NICHT von B sein.
	if snap.player_id == record_b:
		print("\n  ✗ FATAL: fetched own snapshot (filter broken)")
		_cleanup(); quit(1); return

	print("\n  ✓ Eigene player_id korrekt ausgefiltert")
	_cleanup()
	quit(0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func _make_identity(path: String) -> PlayerIdentity:
	var id := PlayerIdentity.new()
	id.config_path = path
	id.load_or_create()
	return id


func _make_snapshot(player_record_id: String) -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = 1
	s.round = 5
	s.player_level = 3
	s.gold_remaining = 12
	s.player_id = player_record_id
	var u := GhostUnit.new()
	u.unit_id = "ironhide"
	u.instance_id = 1
	u.unit_level = 1
	u.board_pos = Vector2i(3, 2)
	s.board.append(u)
	return s


func _do_auth(net: NetworkClient, identity: PlayerIdentity) -> bool:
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
		print("    ✗ auth TIMEOUT")
		return false
	if not ok[0]:
		print("    ✗ auth failed: " + msg[0])
		return false
	return true


func _do_upload(net: NetworkClient, snap: GhostSnapshot) -> bool:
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
		print("    ✗ upload TIMEOUT")
		return false
	if not ok[0]:
		print("    ✗ upload failed: " + msg[0])
		return false
	return true


func _do_fetch(net: NetworkClient, round_num: int) -> Dictionary:
	var done: Array = [false]
	var snap: Array = [null]
	var msg: Array = [""]
	var cb := func(s: GhostSnapshot, m: String) -> void:
		snap[0] = s; msg[0] = m; done[0] = true
	net.opponent_fetched.connect(cb)
	net.fetch_opponent(round_num)

	var i: int = 0
	while not done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1

	net.opponent_fetched.disconnect(cb)
	if not done[0]:
		print("  ✗ fetch TIMEOUT")
		return { "ok": false, "snapshot": null }
	if msg[0] != "" and snap[0] == null:
		print("  ✗ fetch failed: " + msg[0])
		return { "ok": false, "snapshot": null }
	return { "ok": true, "snapshot": snap[0] }


func _cleanup() -> void:
	for p in [PROFILE_A, PROFILE_B]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
