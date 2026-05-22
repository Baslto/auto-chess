# Run: godot --headless --script res://scripts/tests/smoke_network_auth.gd
#
# Smoke-Test gegen das LIVE-PocketBase auf https://auto-chess.de — kein Unit-
# Test. Authentifiziert einen frisch generierten anonymen Test-User und prüft
# dass record_id + token zurückkommen. Erzeugt einen echten User-Record im
# Backend; nach dem Test im Admin-UI löschbar (oder ignorieren — er stört
# nichts).
#
# Erwartung:
#   1. Auf 'live' authentifiziert → success=true, record_id non-empty
#   2. Im Admin-UI sichtbar unter Collections > users
extends SceneTree

const NetworkClient := preload("res://autoloads/network_client.gd")
const PlayerIdentity := preload("res://autoloads/player_identity.gd")

const TEST_PROFILE := "user://smoke_test_profile.cfg"
const TIMEOUT_FRAMES: int = 60 * 30   # ~30 Sekunden bei 60 fps

# Smoke-Tests laufen IMMER gegen lokales PocketBase (server/pocketbase/local/),
# nie gegen Production. Wenn du explizit gegen Production testen willst, ändere
# den Wert hier — und räum hinterher auf.
# Achtung: 127.0.0.1 statt localhost — Godot HTTPRequest probiert sonst IPv6
# (::1) zuerst und hängt, weil PocketBase nur auf IPv4 lauscht.
const BASE_URL := "http://127.0.0.1:8090"


func _init() -> void:
	print("\n=== M36 NetworkClient Auth Smoke Test ===\n")

	# Frisches Test-Profil, damit jeder Lauf gegen einen neuen User testet.
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(TEST_PROFILE)

	var identity: PlayerIdentity = PlayerIdentity.new()
	identity.config_path = TEST_PROFILE
	identity.load_or_create()
	print("  Test-UUID:         " + identity.player_id)
	print("  Test display_name: " + identity.display_name)

	var net: NetworkClient = NetworkClient.new()
	root.add_child(net)
	# add_child queued _ready für den nächsten Frame — warten bis HTTPRequest steht.
	await process_frame
	net.base_url = BASE_URL

	var done: Array = [false]
	var success: Array = [false]
	var msg: Array = [""]
	net.authenticated.connect(func(s: bool, m: String) -> void:
		success[0] = s
		msg[0] = m
		done[0] = true
	)

	print("  Authenticating against " + net.base_url + " ...")
	net.authenticate(identity.player_id, identity.display_name)

	var i: int = 0
	while not done[0] and i < TIMEOUT_FRAMES:
		await process_frame
		i += 1

	if not done[0]:
		print("\n  ✗ TIMEOUT after %d frames" % TIMEOUT_FRAMES)
		_cleanup()
		quit(1)
		return

	if not success[0]:
		print("\n  ✗ Auth failed: " + msg[0])
		_cleanup()
		quit(1)
		return

	var record_id: String = net.get_record_id()
	var token: String = net.get_auth_token()

	if record_id.is_empty():
		print("\n  ✗ record_id ist leer trotz success=true")
		_cleanup()
		quit(1)
		return

	if token.is_empty():
		print("\n  ✗ auth_token ist leer trotz success=true")
		_cleanup()
		quit(1)
		return

	print("\n  ✓ Auth erfolgreich")
	print("    record_id: " + record_id)
	print("    token:     " + token.substr(0, 24) + "... (Länge %d)" % token.length())
	print("\n  → Admin-UI: https://auto-chess.de/_/ → Collections > users")
	print("    Dort sollte ein neuer Datensatz mit display_name '%s' liegen." % identity.display_name)

	_cleanup()
	quit(0)


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_PROFILE):
		DirAccess.remove_absolute(TEST_PROFILE)
