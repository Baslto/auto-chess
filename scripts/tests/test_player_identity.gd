# Run: godot --headless --script res://scripts/tests/test_player_identity.gd
extends SceneTree

const PlayerIdentity := preload("res://autoloads/player_identity.gd")

const TEST_PATH := "user://test_profile.cfg"


func _init() -> void:
	print("\n=== M36 PlayerIdentity Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["fresh profile has no credentials",              _test_fresh_no_credentials],
		["has_credentials false on fresh load",           _test_has_credentials_false],
		["save_credentials persists username + password", _test_save_persists],
		["save_credentials sets has_credentials true",    _test_save_sets_has_credentials],
		["existing profile loads stored credentials",     _test_existing_loads],
		["clear_credentials wipes username + password",   _test_clear_wipes],
		["corrupted profile loads empty (no crash)",      _test_corrupted_recovers],
		["display_name mirrors username",                 _test_display_name_mirror],
		["player_id mirrors username",                    _test_player_id_mirror],
		["validate_username rejects too short",           _test_validate_too_short],
		["validate_username rejects invalid chars",       _test_validate_invalid_chars],
		["validate_username accepts alphanumeric + _",    _test_validate_valid_chars],
		["validate_password rejects too short",           _test_validate_pwd_short],
		["validate_password accepts 6+ chars",            _test_validate_pwd_valid],
	]

	_cleanup()

	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + test_name)
		else:
			failed += 1
			print("  ✗ " + test_name + "\n      → " + err)
		_cleanup()

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)


func _make_instance() -> PlayerIdentity:
	var p: PlayerIdentity = PlayerIdentity.new()
	p.config_path = TEST_PATH
	p.load_or_create()
	return p


# ── Tests ────────────────────────────────────────────────────────────────────

func _test_fresh_no_credentials() -> String:
	var p := _make_instance()
	if p.username != "":
		return "username should be empty on fresh load, got '%s'" % p.username
	if p.password != "":
		return "password should be empty on fresh load"
	return ""

func _test_has_credentials_false() -> String:
	var p := _make_instance()
	if p.has_credentials():
		return "has_credentials should be false on fresh load"
	return ""

func _test_save_persists() -> String:
	var p := _make_instance()
	p.save_credentials("tobi", "secret123")
	# Second instance with same path must load the saved values.
	var q := PlayerIdentity.new()
	q.config_path = TEST_PATH
	q.load_or_create()
	if q.username != "tobi":
		return "username mismatch: got '%s'" % q.username
	if q.password != "secret123":
		return "password mismatch: got '%s'" % q.password
	return ""

func _test_save_sets_has_credentials() -> String:
	var p := _make_instance()
	p.save_credentials("tobi", "secret123")
	if not p.has_credentials():
		return "has_credentials should be true after save"
	return ""

func _test_existing_loads() -> String:
	var p := _make_instance()
	p.save_credentials("alice", "passw0rd")
	var q := PlayerIdentity.new()
	q.config_path = TEST_PATH
	q.load_or_create()
	if q.username != "alice" or q.password != "passw0rd":
		return "credentials not restored"
	return ""

func _test_clear_wipes() -> String:
	var p := _make_instance()
	p.save_credentials("tobi", "secret123")
	p.clear_credentials()
	if p.has_credentials():
		return "has_credentials still true after clear"
	# Persisted state too.
	var q := PlayerIdentity.new()
	q.config_path = TEST_PATH
	q.load_or_create()
	if q.has_credentials():
		return "persisted state not cleared"
	return ""

func _test_corrupted_recovers() -> String:
	# Write garbage to the config path — load_or_create must NOT crash and
	# must leave the instance in an empty / no-credentials state.
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("this is not valid ini content {{{{")
	f.close()

	var p: PlayerIdentity = PlayerIdentity.new()
	p.config_path = TEST_PATH
	p.load_or_create()
	if p.has_credentials():
		return "should have empty credentials after corrupted load"
	return ""

func _test_display_name_mirror() -> String:
	var p := _make_instance()
	p.save_credentials("tobi", "secret123")
	if p.display_name != "tobi":
		return "display_name should mirror username, got '%s'" % p.display_name
	return ""

func _test_player_id_mirror() -> String:
	var p := _make_instance()
	p.save_credentials("tobi", "secret123")
	if p.player_id != "tobi":
		return "player_id should mirror username, got '%s'" % p.player_id
	return ""

func _test_validate_too_short() -> String:
	if PlayerIdentity.validate_username("ab") == "":
		return "should reject 2-char username"
	return ""

func _test_validate_invalid_chars() -> String:
	if PlayerIdentity.validate_username("hello-world") == "":
		return "should reject hyphen"
	if PlayerIdentity.validate_username("a b") == "":
		return "should reject space"
	if PlayerIdentity.validate_username("foo@bar") == "":
		return "should reject @"
	return ""

func _test_validate_valid_chars() -> String:
	var samples := ["tobi", "Player_42", "abc_DEF_123"]
	for s in samples:
		var err := PlayerIdentity.validate_username(s)
		if err != "":
			return "rejected valid username '%s': %s" % [s, err]
	return ""

func _test_validate_pwd_short() -> String:
	if PlayerIdentity.validate_password("12345") == "":
		return "should reject 5-char password"
	return ""

func _test_validate_pwd_valid() -> String:
	if PlayerIdentity.validate_password("secret123") != "":
		return "should accept 9-char password"
	return ""
