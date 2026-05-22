# Run: godot --headless --script res://scripts/tests/smoke_network_upload.gd
#
# C.3 Smoke-Test gegen Live-PocketBase. Auth + Upload eines Test-Snapshots.
# Nach erfolgreichem Run sollte unter https://auto-chess.de/_/ → Collections
# → snapshots ein neuer Eintrag liegen mit:
#   - round = 5
#   - schema_version = 1
#   - game_version = "0.1.0"
#   - player_id → der frisch angelegte Test-User
#   - data → der komplette Snapshot als JSON
extends SceneTree

const NetworkClient := preload("res://autoloads/network_client.gd")
const PlayerIdentity := preload("res://autoloads/player_identity.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

const TEST_PROFILE := "user://smoke_upload_profile.cfg"
const TIMEOUT_FRAMES: int = 60 * 30

# Smoke-Tests gehen IMMER gegen lokales PocketBase.
const BASE_URL := "http://127.0.0.1:8090"   # IPv4 statt localhost — Godot HTTPRequest probiert sonst IPv6


func _init() -> void:
	print("\n=== M36 NetworkClient Upload Smoke Test ===\n")

	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(TEST_PROFILE)

	var identity: PlayerIdentity = PlayerIdentity.new()
	identity.config_path = TEST_PROFILE
	identity.load_or_create()
	print("  Test-UUID:  " + identity.player_id)
	print("  Test-Name:  " + identity.display_name)

	var net: NetworkClient = NetworkClient.new()
	root.add_child(net)
	await process_frame
	net.base_url = BASE_URL

	# ── Auth ─────────────────────────────────────────────────────────────────
	var auth_done: Array = [false]
	var auth_ok: Array = [false]
	var auth_msg: Array = [""]
	net.authenticated.connect(func(s: bool, m: String) -> void:
		auth_ok[0] = s
		auth_msg[0] = m
		auth_done[0] = true
	)

	print("  Auth ...")
	net.authenticate(identity.player_id, identity.display_name)

	var i: int = 0
	while not auth_done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1

	if not auth_done[0] or not auth_ok[0]:
		print("  ✗ Auth failed: " + auth_msg[0])
		_cleanup(); quit(1); return

	var record_id: String = net.get_record_id()
	print("    record_id: " + record_id)

	# ── Snapshot bauen ───────────────────────────────────────────────────────
	var snapshot := _make_test_snapshot(record_id)
	print("  Upload Snapshot (round=%d, %d units) ..." % [
			snapshot.round, snapshot.board.size()])

	# ── Upload ───────────────────────────────────────────────────────────────
	var upload_done: Array = [false]
	var upload_ok: Array = [false]
	var upload_msg: Array = [""]
	net.snapshot_uploaded.connect(func(s: bool, m: String) -> void:
		upload_ok[0] = s
		upload_msg[0] = m
		upload_done[0] = true
	)

	net.upload_snapshot(snapshot)

	i = 0
	while not upload_done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1

	if not upload_done[0]:
		print("  ✗ Upload TIMEOUT")
		_cleanup(); quit(1); return

	if not upload_ok[0]:
		print("  ✗ Upload failed: " + upload_msg[0])
		_cleanup(); quit(1); return

	print("\n  ✓ Snapshot hochgeladen")
	print("  → Admin-UI: https://auto-chess.de/_/ → Collections > snapshots")
	print("    Es sollte ein neuer Eintrag mit player_id=" + record_id + " liegen.")

	_cleanup()
	quit(0)


func _make_test_snapshot(player_record_id: String) -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = 1
	s.round = 5
	s.player_level = 3
	s.gold_remaining = 12
	s.player_id = player_record_id   # = PocketBase user record ID
	var u1 := GhostUnit.new()
	u1.unit_id = "ironhide"
	u1.instance_id = 100
	u1.unit_level = 1
	u1.board_pos = Vector2i(3, 2)
	var u2 := GhostUnit.new()
	u2.unit_id = "vaultfist"
	u2.instance_id = 101
	u2.unit_level = 2
	u2.board_pos = Vector2i(4, 1)
	s.board.append(u1)
	s.board.append(u2)
	return s


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(TEST_PROFILE)
