# Run: godot --headless --script res://scripts/tests/test_pb_request_builder.gd
#
# Schicht-1-Tests für PbRequestBuilder — die statische Helper-Klasse die alle
# PocketBase-HTTP-Requests (Auth, Upload, Fetch) als reines (URL, Body, Headers)
# Tripel aufbaut. Der NetworkClient in Schicht 2 nimmt diese Tripel und füttert
# sie in HTTPRequest. So bleibt die ganze Request-Bau-Logik testbar ohne
# Netzwerk oder Node.
extends SceneTree

const PbRequestBuilder := preload("res://scripts/network/pb_request_builder.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const RunRecord := preload("res://scripts/data/run_record.gd")
const SavedRunState := preload("res://scripts/data/saved_run_state.gd")

const BASE_URL := "https://auto-chess.de"
const TEST_USERNAME := "tobi"
const TEST_PASSWORD := "secret123"
const TEST_TOKEN := "eyJ0eXAi.foo.bar"
const TEST_RECORD_ID := "abc123def456789"


func _init() -> void:
	print("\n=== M36 PbRequestBuilder Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Auth — Login
		["login URL points to auth-with-password",         _test_login_url],
		["login body has identity + password",             _test_login_body_keys],
		["login identity equals username",                 _test_login_identity_format],
		["login password is forwarded",                    _test_login_password],
		["login content-type header",                      _test_login_content_type],

		# Auth — Create User
		["create_user URL points to users/records",        _test_create_url],
		["create_user body matches login derivation",      _test_create_body_consistency],
		["create_user uses username as display_name",      _test_create_display_name],
		["create_user includes username (no derivation)",  _test_create_username_format],
		["create_user passwordConfirm matches password",   _test_create_password_confirm],
		["create_user email derived from username",        _test_create_email_format],

		# Upload
		["upload URL points to snapshots/records",         _test_upload_url],
		["upload sends Authorization Bearer token",        _test_upload_auth_header],
		["upload body has player_id, round, versions, data", _test_upload_body_shape],
		["upload body.data is the snapshot dict",          _test_upload_body_data_payload],
		["upload uses caller record_id",                   _test_upload_player_id_is_record],

		# Fetch
		["fetch URL points to snapshots/records",          _test_fetch_url],
		["fetch URL includes filter for round + game_version", _test_fetch_filter_round],
		["fetch URL excludes own player_id",               _test_fetch_filter_exclude_self],
		["fetch URL has perPage limit",                    _test_fetch_per_page],
		["fetch URL sorts by created DESC for freshness",  _test_fetch_sort],
		["fetch sends Authorization header",               _test_fetch_auth_header],

		# Fetch-Runs (M39)
		["fetch_runs URL points to runs/records",          _test_fetch_runs_url],
		["fetch_runs URL has filter for player_id",        _test_fetch_runs_filter],
		["fetch_runs URL sorts by -created",               _test_fetch_runs_sort],
		["fetch_runs URL has perPage parameter",           _test_fetch_runs_per_page],
		["fetch_runs respects custom per_page",            _test_fetch_runs_per_page_custom],
		["fetch_runs sends Authorization Bearer token",    _test_fetch_runs_auth_header],
		["fetch_runs body is empty (GET)",                 _test_fetch_runs_body_empty],

		# Upload-Run (M38)
		["upload_run URL points to runs/records",          _test_upload_run_url],
		["upload_run sends Authorization Bearer token",    _test_upload_run_auth_header],
		["upload_run body has all top-level fields",       _test_upload_run_body_shape],
		["upload_run body.player_id is caller record_id",  _test_upload_run_player_id],
		["upload_run body.final_board is Array of dicts",  _test_upload_run_board_array],
		["upload_run preserves scalar fields",             _test_upload_run_scalars],
		["upload_run includes schema_version + game_version", _test_upload_run_versions],

		# Saved-Run (M40)
		["create_saved_run URL points to saved_runs/records", _test_create_saved_run_url],
		["create_saved_run body has player_id + state + versions", _test_create_saved_run_body],
		["create_saved_run sends Authorization header",       _test_create_saved_run_auth],
		["update_saved_run URL uses record id (PATCH)",       _test_update_saved_run_url],
		["update_saved_run body has state + versions",        _test_update_saved_run_body],
		["fetch_saved_run URL filters by player_id",          _test_fetch_saved_run_filter],
		["fetch_saved_run URL perPage = 1",                   _test_fetch_saved_run_per_page],
		["delete_saved_run URL uses record id",               _test_delete_saved_run_url],

		# Helpers
		["username_to_email appends @anon.local",          _test_username_to_email],
	]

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

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func _make_snapshot() -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = 42
	s.round = 5
	s.player_level = 3
	s.gold_remaining = 12
	s.player_id = TEST_RECORD_ID
	var u := GhostUnit.new()
	u.unit_id = "ironhide"
	u.instance_id = 1
	u.unit_level = 1
	u.board_pos = Vector2i(3, 2)
	s.board.append(u)
	return s


# ── Auth: Login ──────────────────────────────────────────────────────────────

func _test_login_url() -> String:
	var req: Dictionary = PbRequestBuilder.login(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	if req["url"] != BASE_URL + "/api/collections/users/auth-with-password":
		return "url: " + str(req["url"])
	return ""

func _test_login_body_keys() -> String:
	var req: Dictionary = PbRequestBuilder.login(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	for k in ["identity", "password"]:
		if not body.has(k): return "missing %s" % k
	return ""

func _test_login_identity_format() -> String:
	var req: Dictionary = PbRequestBuilder.login(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	# PocketBase accepts username as identity directly.
	if body["identity"] != TEST_USERNAME:
		return "identity: %s" % body["identity"]
	return ""

func _test_login_password() -> String:
	var req: Dictionary = PbRequestBuilder.login(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["password"] != TEST_PASSWORD:
		return "password: %s" % body["password"]
	return ""

func _test_login_content_type() -> String:
	var req: Dictionary = PbRequestBuilder.login(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var headers: Array = req["headers"]
	for h in headers:
		if String(h).to_lower().begins_with("content-type:") and "application/json" in String(h).to_lower():
			return ""
	return "missing Content-Type: application/json"


# ── Auth: Create User ────────────────────────────────────────────────────────

func _test_create_url() -> String:
	var req: Dictionary = PbRequestBuilder.create_user(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	if req["url"] != BASE_URL + "/api/collections/users/records":
		return "url: " + str(req["url"])
	return ""

func _test_create_body_consistency() -> String:
	# create_user must use the same password as login. The follow-up login
	# right after registration would fail otherwise.
	var login_req: Dictionary = PbRequestBuilder.login(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var login_body: Dictionary = JSON.parse_string(login_req["body"])
	var create_req: Dictionary = PbRequestBuilder.create_user(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var create_body: Dictionary = JSON.parse_string(create_req["body"])
	if create_body["password"] != login_body["password"]: return "password mismatch"
	if create_body["username"] != login_body["identity"]:
		return "create username (%s) != login identity (%s)" % [
				create_body["username"], login_body["identity"]]
	return ""

func _test_create_display_name() -> String:
	var req: Dictionary = PbRequestBuilder.create_user(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["display_name"] != TEST_USERNAME:
		return "display_name: %s" % body["display_name"]
	return ""

func _test_create_username_format() -> String:
	var req: Dictionary = PbRequestBuilder.create_user(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["username"] != TEST_USERNAME:
		return "username: %s" % body["username"]
	return ""

func _test_create_password_confirm() -> String:
	var req: Dictionary = PbRequestBuilder.create_user(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["passwordConfirm"] != body["password"]:
		return "passwordConfirm != password"
	return ""

func _test_create_email_format() -> String:
	var req: Dictionary = PbRequestBuilder.create_user(BASE_URL, TEST_USERNAME, TEST_PASSWORD)
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["email"] != TEST_USERNAME + "@anon.local":
		return "email: %s" % body["email"]
	return ""


# ── Upload ───────────────────────────────────────────────────────────────────

func _test_upload_url() -> String:
	var req: Dictionary = PbRequestBuilder.upload_snapshot(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_snapshot())
	if req["url"] != BASE_URL + "/api/collections/snapshots/records":
		return "url: " + str(req["url"])
	return ""

func _test_upload_auth_header() -> String:
	var req: Dictionary = PbRequestBuilder.upload_snapshot(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_snapshot())
	var found: bool = false
	for h in req["headers"]:
		if String(h) == "Authorization: Bearer " + TEST_TOKEN:
			found = true
	if not found: return "missing Authorization: Bearer header"
	return ""

func _test_upload_body_shape() -> String:
	var req: Dictionary = PbRequestBuilder.upload_snapshot(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_snapshot())
	var body: Dictionary = JSON.parse_string(req["body"])
	for k in ["player_id", "round", "schema_version", "game_version", "data"]:
		if not body.has(k): return "missing field: %s" % k
	return ""

func _test_upload_body_data_payload() -> String:
	# body.data must be the full snapshot.to_dict() (parseable as a dict
	# matching our schema). PocketBase JSON columns accept any JSON.
	var snap := _make_snapshot()
	var req: Dictionary = PbRequestBuilder.upload_snapshot(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, snap)
	var body: Dictionary = JSON.parse_string(req["body"])
	var data = body["data"]
	if not (data is Dictionary): return "data not a dict, is %s" % typeof(data)
	if data["run_id"] != snap.run_id: return "data.run_id mismatch"
	if data["board"].size() != 1: return "data.board not preserved"
	return ""

func _test_upload_player_id_is_record() -> String:
	# player_id in the upload body is the PocketBase RECORD ID. The relation
	# column in `snapshots` only accepts valid user record ids.
	var req: Dictionary = PbRequestBuilder.upload_snapshot(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_snapshot())
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["player_id"] != TEST_RECORD_ID:
		return "player_id: %s, expected %s" % [body["player_id"], TEST_RECORD_ID]
	return ""


# ── Fetch ────────────────────────────────────────────────────────────────────

func _test_fetch_url() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_opponent(
		BASE_URL, TEST_TOKEN, 5, TEST_RECORD_ID)
	# URL is GET with query params; just check the path prefix.
	if not req["url"].begins_with(BASE_URL + "/api/collections/snapshots/records?"):
		return "url: " + str(req["url"])
	return ""

func _test_fetch_filter_round() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_opponent(
		BASE_URL, TEST_TOKEN, 5, TEST_RECORD_ID)
	# The filter expression should contain "round=5" and a game_version clause.
	if not ("round=5" in req["url"] or "round%3D5" in req["url"]):
		return "filter missing round=5: " + req["url"]
	if not ("game_version" in req["url"]):
		return "filter missing game_version clause"
	return ""

func _test_fetch_filter_exclude_self() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_opponent(
		BASE_URL, TEST_TOKEN, 5, TEST_RECORD_ID)
	# Filter must exclude our own player_id.
	if not (TEST_RECORD_ID in req["url"]):
		return "TEST_RECORD_ID not in filter: " + req["url"]
	if not ("player_id" in req["url"]):
		return "player_id not in filter"
	return ""

func _test_fetch_per_page() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_opponent(
		BASE_URL, TEST_TOKEN, 5, TEST_RECORD_ID)
	if not ("perPage=" in req["url"]):
		return "perPage missing"
	return ""

func _test_fetch_sort() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_opponent(
		BASE_URL, TEST_TOKEN, 5, TEST_RECORD_ID)
	# Newest first (sort=-created) so the fetch_cache stays fresh.
	if not ("sort=" in req["url"]):
		return "no sort param"
	if not ("-created" in req["url"] or "%2Dcreated" in req["url"]):
		return "expected sort by -created"
	return ""

func _test_fetch_auth_header() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_opponent(
		BASE_URL, TEST_TOKEN, 5, TEST_RECORD_ID)
	var found: bool = false
	for h in req["headers"]:
		if String(h) == "Authorization: Bearer " + TEST_TOKEN:
			found = true
	if not found: return "missing Authorization header"
	return ""


# ── Fetch-Runs (M39) ─────────────────────────────────────────────────────────

func _test_fetch_runs_url() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	if not req["url"].begins_with(BASE_URL + "/api/collections/runs/records?"):
		return "url: " + str(req["url"])
	return ""

func _test_fetch_runs_filter() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	# Filter muss player_id = TEST_RECORD_ID enthalten (URL-encoded möglich).
	if not ("player_id" in req["url"]):
		return "player_id missing from filter: " + req["url"]
	if not (TEST_RECORD_ID in req["url"]):
		return "TEST_RECORD_ID missing from filter: " + req["url"]
	return ""

func _test_fetch_runs_sort() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	if not ("sort=" in req["url"]):
		return "no sort param"
	if not ("-created" in req["url"] or "%2Dcreated" in req["url"]):
		return "expected sort by -created"
	return ""

func _test_fetch_runs_per_page() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	if not ("perPage=500" in req["url"]):
		return "expected default perPage=500: " + req["url"]
	return ""

func _test_fetch_runs_per_page_custom() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID, 50)
	if not ("perPage=50" in req["url"]):
		return "expected perPage=50: " + req["url"]
	return ""

func _test_fetch_runs_auth_header() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	for h in req["headers"]:
		if String(h) == "Authorization: Bearer " + TEST_TOKEN:
			return ""
	return "missing Authorization header"

func _test_fetch_runs_body_empty() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_runs(BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	if req["body"] != "":
		return "expected empty body for GET, got: " + req["body"]
	return ""


# ── Upload-Run ───────────────────────────────────────────────────────────────

func _make_run_record() -> RunRecord:
	var r := RunRecord.new()
	r.player_id = TEST_RECORD_ID
	r.run_id = 42
	r.final_round = 30
	r.result = "victory"
	r.wins = 8
	r.player_level = 7
	r.gold_remaining = 23
	r.prestige = 11
	var u := GhostUnit.new()
	u.unit_id = "vitalfist"
	u.instance_id = 5
	u.unit_level = 3
	u.board_pos = Vector2i(3, 2)
	u.modifiers = {"hp": 1230, "damage": 240}
	r.final_board.append(u)
	return r


func _test_upload_run_url() -> String:
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_run_record())
	if req["url"] != BASE_URL + "/api/collections/runs/records":
		return "url: " + str(req["url"])
	return ""

func _test_upload_run_auth_header() -> String:
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_run_record())
	for h in req["headers"]:
		if String(h) == "Authorization: Bearer " + TEST_TOKEN:
			return ""
	return "missing Authorization: Bearer header"

func _test_upload_run_body_shape() -> String:
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_run_record())
	var body: Dictionary = JSON.parse_string(req["body"])
	for k in ["player_id", "run_id", "final_round", "result", "wins",
			"player_level", "gold_remaining", "prestige", "final_board",
			"game_version", "schema_version"]:
		if not body.has(k): return "missing field: %s" % k
	return ""

func _test_upload_run_player_id() -> String:
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_run_record())
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["player_id"] != TEST_RECORD_ID:
		return "player_id: %s" % body["player_id"]
	return ""

func _test_upload_run_board_array() -> String:
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_run_record())
	var body: Dictionary = JSON.parse_string(req["body"])
	var board = body["final_board"]
	if not (board is Array): return "final_board not Array, is %s" % typeof(board)
	if board.size() != 1: return "expected 1 unit, got %d" % board.size()
	var first = board[0]
	if not (first is Dictionary): return "board[0] not Dictionary"
	if first["unit_id"] != "vitalfist": return "board[0].unit_id"
	if not (first["modifiers"] is Dictionary): return "modifiers not Dict in serialized board"
	return ""

func _test_upload_run_scalars() -> String:
	var rec := _make_run_record()
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, rec)
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["run_id"] != rec.run_id: return "run_id"
	if body["final_round"] != rec.final_round: return "final_round"
	if body["result"] != rec.result: return "result"
	if body["wins"] != rec.wins: return "wins"
	if body["player_level"] != rec.player_level: return "player_level"
	if body["gold_remaining"] != rec.gold_remaining: return "gold_remaining"
	if body["prestige"] != rec.prestige: return "prestige"
	return ""

func _test_upload_run_versions() -> String:
	var req: Dictionary = PbRequestBuilder.upload_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_run_record())
	var body: Dictionary = JSON.parse_string(req["body"])
	if body["schema_version"] != RunRecord.SCHEMA_VERSION:
		return "schema_version mismatch"
	if body["game_version"] != RunRecord.GAME_VERSION:
		return "game_version mismatch"
	return ""


# ── Saved-Run (M40) ──────────────────────────────────────────────────────────

func _make_saved_state() -> SavedRunState:
	var s := SavedRunState.new()
	s.run_id = 7
	s.current_round = 4
	s.gold = 30
	return s


func _test_create_saved_run_url() -> String:
	var req: Dictionary = PbRequestBuilder.create_saved_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_saved_state())
	if req["url"] != BASE_URL + "/api/collections/saved_runs/records":
		return "url: " + str(req["url"])
	return ""

func _test_create_saved_run_body() -> String:
	var req: Dictionary = PbRequestBuilder.create_saved_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_saved_state())
	var body: Dictionary = JSON.parse_string(req["body"])
	for k in ["player_id", "state", "game_version", "schema_version"]:
		if not body.has(k): return "missing %s" % k
	if body["player_id"] != TEST_RECORD_ID: return "player_id"
	if not (body["state"] is Dictionary): return "state not dict"
	if body["state"]["run_id"] != 7: return "state.run_id"
	return ""

func _test_create_saved_run_auth() -> String:
	var req: Dictionary = PbRequestBuilder.create_saved_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID, _make_saved_state())
	for h in req["headers"]:
		if String(h) == "Authorization: Bearer " + TEST_TOKEN:
			return ""
	return "missing Authorization header"

func _test_update_saved_run_url() -> String:
	var rec_id := "saved123"
	var req: Dictionary = PbRequestBuilder.update_saved_run(
		BASE_URL, TEST_TOKEN, rec_id, _make_saved_state())
	if req["url"] != BASE_URL + "/api/collections/saved_runs/records/" + rec_id:
		return "url: " + str(req["url"])
	return ""

func _test_update_saved_run_body() -> String:
	var req: Dictionary = PbRequestBuilder.update_saved_run(
		BASE_URL, TEST_TOKEN, "saved123", _make_saved_state())
	var body: Dictionary = JSON.parse_string(req["body"])
	for k in ["state", "game_version", "schema_version"]:
		if not body.has(k): return "missing %s" % k
	return ""

func _test_fetch_saved_run_filter() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_saved_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	if not req["url"].begins_with(BASE_URL + "/api/collections/saved_runs/records?"):
		return "url prefix: " + str(req["url"])
	if not ("player_id" in req["url"]) or not (TEST_RECORD_ID in req["url"]):
		return "filter missing player_id: " + req["url"]
	return ""

func _test_fetch_saved_run_per_page() -> String:
	var req: Dictionary = PbRequestBuilder.fetch_saved_run(
		BASE_URL, TEST_TOKEN, TEST_RECORD_ID)
	if not ("perPage=1" in req["url"]):
		return "expected perPage=1: " + req["url"]
	return ""

func _test_delete_saved_run_url() -> String:
	var req: Dictionary = PbRequestBuilder.delete_saved_run(
		BASE_URL, TEST_TOKEN, "saved123")
	if req["url"] != BASE_URL + "/api/collections/saved_runs/records/saved123":
		return "url: " + str(req["url"])
	return ""


# ── Helpers ──────────────────────────────────────────────────────────────────

func _test_username_to_email() -> String:
	var got: String = PbRequestBuilder.username_to_email(TEST_USERNAME)
	if got != TEST_USERNAME + "@anon.local":
		return "got: %s" % got
	return ""
