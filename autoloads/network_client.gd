extends Node

# Schicht 2 — Multiplayer-Backend-Adapter (PocketBase). Einzige Stelle im
# Spiel, die HTTP spricht. Schicht 1 (GhostSnapshot, GhostPoolManager-Logik)
# darf hier nicht reinrufen — Verkehr läuft umgekehrt.
#
# Architektur-Entscheidung: pro Operation eine FRISCHE HTTPRequest-Instanz,
# danach queue_free. Eine gemeinsame HTTPRequest mehrfach zu reusen war auf
# Windows + Vulkan (Godot 4.6.2) Quelle von C++-Segfaults nach mehreren
# HTTP-Calls — vermutlich engine-interner Use-After-Free. Mit per-Op-Instanz
# kein Shared-State zwischen Requests.

const PbRequestBuilder := preload("res://scripts/network/pb_request_builder.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const RunRecord := preload("res://scripts/data/run_record.gd")
const SavedRunState := preload("res://scripts/data/saved_run_state.gd")

signal connection_state_changed(connected: bool)
signal authenticated(success: bool, error_msg: String)
signal snapshot_uploaded(success: bool, error_msg: String)
signal run_uploaded(success: bool, error_msg: String)
# records: Array[RunRecord]. Bei Erfolg leere msg, bei Fehler msg = "<reason>" und records = [].
signal runs_fetched(records: Array, error_msg: String)
# state: SavedRunState oder null (kein Save vorhanden). Bei Fehler state=null, msg="<reason>".
signal saved_run_fetched(state: SavedRunState, error_msg: String)
signal saved_run_uploaded(success: bool, error_msg: String)
signal saved_run_deleted(success: bool, error_msg: String)
# Bei Erfolg: snapshot != null, error_msg = "". Pool leer: snapshot = null, error_msg = "".
# Bei Fehler: snapshot = null, error_msg = "<reason>".
signal opponent_fetched(snapshot: GhostSnapshot, error_msg: String)

const _DEFAULT_BASE_URL: String = "https://auto-chess.de"
const _CONFIG_PATH: String = "user://network.cfg"

var base_url: String = _DEFAULT_BASE_URL

var _auth_token: String = ""
var _record_id: String = ""
var _connected: bool = false
var _cached_username: String = ""
var _cached_password: String = ""

# M40 — Server-pb_id des aktuellen Save-Records. Wird beim Fetch oder Create
# gesetzt, beim Delete gecleart. Entscheidet ob upload_saved_run einen POST
# (kein Record) oder PATCH (Record da) macht.
var _saved_run_pb_id: String = ""

# M40 — Transient: gefetchter Save-State der noch nicht konsumiert wurde
# (vom Continue-Klick im Hauptmenü). MainScreen liest beim _ready und cleart.
var pending_saved_state: SavedRunState = null

enum {
	OP_NONE,
	OP_LOGIN,
	OP_CREATE_USER,
	OP_LOGIN_AFTER_CREATE,
	OP_UPLOAD,
	OP_FETCH,
	OP_UPLOAD_RUN,
	OP_FETCH_RUNS,
	OP_FETCH_SAVED_RUN,
	OP_CREATE_SAVED_RUN,
	OP_UPDATE_SAVED_RUN,
	OP_DELETE_SAVED_RUN,
}
var _pending_op: int = OP_NONE


func _ready() -> void:
	_load_config()


# Public API ──────────────────────────────────────────────────────────────────

func is_authenticated() -> bool:
	return _connected


func get_record_id() -> String:
	return _record_id


func get_auth_token() -> String:
	return _auth_token


# M40 — Saved-Run-State pb_id getter (für externe Cleanup nach Run-Ende).
func get_saved_run_pb_id() -> String:
	return _saved_run_pb_id


# Setzt den Client zurück in den nicht-authentifizierten Zustand. Pending
# HTTP-Ops bleiben unangetastet (sind kurzlebig, queue_free läuft eh).
# Emittiert connection_state_changed(false) damit UI Bescheid weiß.
func logout() -> void:
	if not _connected and _auth_token == "":
		return
	_auth_token = ""
	_record_id = ""
	_cached_username = ""
	_cached_password = ""
	_saved_run_pb_id = ""
	pending_saved_state = null
	_connected = false
	connection_state_changed.emit(false)


# Strikter Login — schlägt fehl wenn der User nicht existiert oder das
# Passwort falsch ist. Emittiert `authenticated(success, msg)`.
func login(username: String, password: String) -> void:
	if _pending_op != OP_NONE:
		return
	if username.is_empty() or password.is_empty():
		_fail_auth("login() called with empty username/password")
		return
	_cached_username = username
	_cached_password = password
	_send_login(OP_LOGIN)


# Registrieren: User anlegen, dann automatisch einloggen. Schlägt fehl wenn
# der Username bereits vergeben ist. Emittiert `authenticated(success, msg)`.
func register(username: String, password: String) -> void:
	if _pending_op != OP_NONE:
		return
	if username.is_empty() or password.is_empty():
		_fail_auth("register() called with empty username/password")
		return
	_cached_username = username
	_cached_password = password
	_send_create_user()


# Backward-compat — alte Caller. Delegiert auf strikten Login.
func authenticate(username: String, password: String) -> void:
	login(username, password)


# Fire-and-forget Fetch eines Gegner-Snapshots aus dem Pool der gewünschten
# Runde. Emittiert `opponent_fetched(snapshot, msg)`:
#   - Erfolg, Snapshot da:   snapshot ≠ null, msg = ""
#   - Erfolg, Pool leer:     snapshot = null, msg = ""
#   - Fehler:                snapshot = null, msg = "<reason>"
# Eigene Snapshots werden serverseitig per filter ausgeschlossen.
func fetch_opponent(round_num: int) -> void:
	if not _connected:
		_emit_fetch_result(null, "not authenticated")
		return
	if _pending_op != OP_NONE:
		_emit_fetch_result(null, "request in flight (op=%d)" % _pending_op)
		return

	var req: Dictionary = PbRequestBuilder.fetch_opponent(
			base_url, _auth_token, round_num, _record_id)
	_dispatch_request(OP_FETCH, req, HTTPClient.METHOD_GET)


# Fire-and-forget Snapshot-Upload. Emittiert `snapshot_uploaded(success, msg)`.
func upload_snapshot(snapshot: GhostSnapshot) -> void:
	if not _connected:
		_emit_upload_result(false, "not authenticated")
		return
	if _pending_op != OP_NONE:
		_emit_upload_result(false, "request in flight (op=%d)" % _pending_op)
		return
	if snapshot == null or snapshot.board.is_empty():
		_emit_upload_result(false, "empty/null snapshot")
		return

	var req: Dictionary = PbRequestBuilder.upload_snapshot(
			base_url, _auth_token, _record_id, snapshot)
	_dispatch_request(OP_UPLOAD, req, HTTPClient.METHOD_POST)


# Fire-and-forget Fetch der eigenen Run-History. Emittiert `runs_fetched(records, msg)`.
# Bei Erfolg: records = Array[RunRecord] sortiert chronologisch absteigend, msg = "".
# Bei Fehler: records = [], msg = "<reason>".
func fetch_runs(per_page: int = 500) -> void:
	if not _connected:
		_emit_fetch_runs_result([], "not authenticated")
		return
	if _pending_op != OP_NONE:
		_emit_fetch_runs_result([], "request in flight (op=%d)" % _pending_op)
		return

	var req: Dictionary = PbRequestBuilder.fetch_runs(
			base_url, _auth_token, _record_id, per_page)
	_dispatch_request(OP_FETCH_RUNS, req, HTTPClient.METHOD_GET)


# Fire-and-forget Run-History-Upload. Emittiert `run_uploaded(success, msg)`.
# Anders als upload_snapshot wird ein leeres final_board nicht abgewiesen —
# Defeats können mit Empty-Board enden (alle Units verkauft kurz vor Game-Over).
func upload_run(record: RunRecord) -> void:
	if not _connected:
		_emit_run_upload_result(false, "not authenticated")
		return
	if _pending_op != OP_NONE:
		_emit_run_upload_result(false, "request in flight (op=%d)" % _pending_op)
		return
	if record == null:
		_emit_run_upload_result(false, "null record")
		return

	var req: Dictionary = PbRequestBuilder.upload_run(
			base_url, _auth_token, _record_id, record)
	_dispatch_request(OP_UPLOAD_RUN, req, HTTPClient.METHOD_POST)


# M40 — Saved-Run API ────────────────────────────────────────────────────────

# Holt den Save-Record des authentifizierten Spielers. Emittiert
# `saved_run_fetched(state, msg)`:
#   - Save vorhanden: state = SavedRunState (mit pb_id gesetzt), msg = ""
#   - Kein Save:      state = null, msg = ""
#   - Inkompatibel:   state = null, msg = "incompatible schema/game version"
#   - Fehler:         state = null, msg = "<reason>"
func fetch_saved_run() -> void:
	if not _connected:
		_emit_saved_run_fetched(null, "not authenticated")
		return
	if _pending_op != OP_NONE:
		_emit_saved_run_fetched(null, "request in flight (op=%d)" % _pending_op)
		return

	var req: Dictionary = PbRequestBuilder.fetch_saved_run(
			base_url, _auth_token, _record_id)
	_dispatch_request(OP_FETCH_SAVED_RUN, req, HTTPClient.METHOD_GET)


# Upload eines Save-States. Erstmaliger Upload macht POST, danach PATCH auf
# die gemerkte _saved_run_pb_id. Wenn unsicher wo wir stehen (z.B. Restart
# nach Crash) erst `fetch_saved_run` um die pb_id zu refreshen.
func upload_saved_run(state: SavedRunState) -> void:
	if not _connected:
		_emit_saved_run_uploaded(false, "not authenticated")
		return
	if _pending_op != OP_NONE:
		_emit_saved_run_uploaded(false, "request in flight (op=%d)" % _pending_op)
		return
	if state == null:
		_emit_saved_run_uploaded(false, "null state")
		return

	if _saved_run_pb_id == "":
		var req: Dictionary = PbRequestBuilder.create_saved_run(
				base_url, _auth_token, _record_id, state)
		_dispatch_request(OP_CREATE_SAVED_RUN, req, HTTPClient.METHOD_POST)
	else:
		var req: Dictionary = PbRequestBuilder.update_saved_run(
				base_url, _auth_token, _saved_run_pb_id, state)
		_dispatch_request(OP_UPDATE_SAVED_RUN, req, HTTPClient.METHOD_PATCH)


# Löscht den aktuellen Save-Record bei Run-Ende. No-op wenn kein pb_id bekannt.
func delete_saved_run() -> void:
	if not _connected:
		_emit_saved_run_deleted(false, "not authenticated")
		return
	if _saved_run_pb_id == "":
		_emit_saved_run_deleted(true, "")
		return
	if _pending_op != OP_NONE:
		_emit_saved_run_deleted(false, "request in flight (op=%d)" % _pending_op)
		return

	var req: Dictionary = PbRequestBuilder.delete_saved_run(
			base_url, _auth_token, _saved_run_pb_id)
	_dispatch_request(OP_DELETE_SAVED_RUN, req, HTTPClient.METHOD_DELETE)


# Internals ───────────────────────────────────────────────────────────────────

func _send_login(state: int) -> void:
	var req: Dictionary = PbRequestBuilder.login(
			base_url, _cached_username, _cached_password)
	_dispatch_request(state, req, HTTPClient.METHOD_POST)


func _send_create_user() -> void:
	var req: Dictionary = PbRequestBuilder.create_user(base_url,
			_cached_username, _cached_password)
	_dispatch_request(OP_CREATE_USER, req, HTTPClient.METHOD_POST)


# Spawnt eine frische HTTPRequest-Instanz, dispatched den Request,
# räumt nach der Antwort auf.
func _dispatch_request(op: int, req: Dictionary, method: int) -> void:
	_pending_op = op
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_response.bind(http, op))
	var body: String = req.get("body", "")
	var err: int = http.request(req["url"], req["headers"], method, body)
	if err != OK:
		_pending_op = OP_NONE
		http.queue_free()
		_fail_op_with_error(op, "HTTPRequest.request failed: err=%d" % err)


func _on_response(result: int, response_code: int,
		_headers: PackedStringArray, body: PackedByteArray,
		http: HTTPRequest, op: int) -> void:
	# HTTPRequest-Instanz dieses Calls aus dem Tree nehmen — eine Sekunde
	# call_deferred reicht damit der laufende Signal-Handler stack-frei ist
	# bevor das Objekt freigegeben wird.
	http.queue_free()
	_pending_op = OP_NONE

	if result != HTTPRequest.RESULT_SUCCESS:
		_fail_op_with_error(op, "HTTP transport failed: result=%d code=%d" % [result, response_code])
		return

	var body_text: String = body.get_string_from_utf8()

	match op:
		OP_LOGIN, OP_LOGIN_AFTER_CREATE:
			_handle_login_response(op, response_code, body_text)
		OP_CREATE_USER:
			_handle_create_response(response_code, body_text)
		OP_UPLOAD:
			_handle_upload_response(response_code, body_text)
		OP_FETCH:
			_handle_fetch_response(response_code, body_text)
		OP_UPLOAD_RUN:
			_handle_run_upload_response(response_code, body_text)
		OP_FETCH_RUNS:
			_handle_fetch_runs_response(response_code, body_text)
		OP_FETCH_SAVED_RUN:
			_handle_fetch_saved_run_response(response_code, body_text)
		OP_CREATE_SAVED_RUN:
			_handle_create_saved_run_response(response_code, body_text)
		OP_UPDATE_SAVED_RUN:
			_handle_update_saved_run_response(response_code, body_text)
		OP_DELETE_SAVED_RUN:
			_handle_delete_saved_run_response(response_code, body_text)
		_:
			_fail_auth("unexpected response (no pending op)")


func _fail_op_with_error(op: int, msg: String) -> void:
	match op:
		OP_LOGIN, OP_LOGIN_AFTER_CREATE, OP_CREATE_USER:
			_fail_auth(msg)
		OP_UPLOAD:
			_emit_upload_result(false, msg)
		OP_FETCH:
			_emit_fetch_result(null, msg)
		OP_UPLOAD_RUN:
			_emit_run_upload_result(false, msg)
		OP_FETCH_RUNS:
			_emit_fetch_runs_result([], msg)
		OP_FETCH_SAVED_RUN:
			_emit_saved_run_fetched(null, msg)
		OP_CREATE_SAVED_RUN, OP_UPDATE_SAVED_RUN:
			_emit_saved_run_uploaded(false, msg)
		OP_DELETE_SAVED_RUN:
			_emit_saved_run_deleted(false, msg)


func _handle_login_response(op: int, code: int, body_text: String) -> void:
	if code == 200:
		var data = JSON.parse_string(body_text)
		if not (data is Dictionary) or not data.has("token") or not data.has("record"):
			_fail_auth("Login-Response ungültig")
			return
		_auth_token = String(data["token"])
		var record = data["record"]
		if not (record is Dictionary) or not record.has("id"):
			_fail_auth("Login-Response ohne Record-ID")
			return
		_record_id = String(record["id"])
		_connected = true
		connection_state_changed.emit(true)
		authenticated.emit(true, "")
		return

	# OP_LOGIN_AFTER_CREATE-Fehler bedeuten: User wurde angelegt, Login danach
	# scheitert — meist Backend-State-Issue oder Email-Verification erforderlich.
	# Klare Trennung von "normaler" Login-Fehler.
	if op == OP_LOGIN_AFTER_CREATE:
		print("[NetworkClient] login-after-create body: ", body_text)
		_fail_auth("Account angelegt, aber Login fehlgeschlagen (Code %d)" % code)
		return

	print("[NetworkClient] login body: ", body_text)
	if code == 400:
		_fail_auth("Falscher Username oder Passwort")
		return

	_fail_auth("Login fehlgeschlagen (Code %d)" % code)


func _handle_create_response(code: int, body_text: String) -> void:
	if code == 200 or code == 201:
		_send_login(OP_LOGIN_AFTER_CREATE)
		return
	print("[NetworkClient] create_user body: ", body_text)
	if code == 400:
		# PocketBase liefert 400 wenn Username schon vergeben oder Validation
		# fehlschlägt (zu kurz, etc.).
		_fail_auth("Username bereits vergeben oder ungültig")
		return
	_fail_auth("Registrierung fehlgeschlagen (Code %d)" % code)


func _handle_upload_response(code: int, body_text: String) -> void:
	if code == 200 or code == 201:
		_emit_upload_result(true, "")
		return
	_emit_upload_result(false, "upload failed: code=%d body=%s" % [code, body_text])


func _emit_upload_result(success: bool, msg: String) -> void:
	snapshot_uploaded.emit(success, msg)
	if not success:
		push_warning("NetworkClient upload: " + msg)


func _handle_run_upload_response(code: int, body_text: String) -> void:
	if code == 200 or code == 201:
		_emit_run_upload_result(true, "")
		return
	_emit_run_upload_result(false, "run upload failed: code=%d body=%s" % [code, body_text])


func _emit_run_upload_result(success: bool, msg: String) -> void:
	run_uploaded.emit(success, msg)
	if not success:
		push_warning("NetworkClient run upload: " + msg)


func _handle_fetch_runs_response(code: int, body_text: String) -> void:
	if code != 200:
		_emit_fetch_runs_result([], "fetch_runs failed: code=%d body=%s" % [code, body_text])
		return

	var parsed = JSON.parse_string(body_text)
	if not (parsed is Dictionary) or not parsed.has("items"):
		_emit_fetch_runs_result([], "fetch_runs response malformed")
		return

	var items = parsed["items"]
	if not (items is Array):
		_emit_fetch_runs_result([], "fetch_runs items not Array")
		return

	# PB legt jeden Run als flaches Record-Dict zurück (mit player_id, run_id,
	# final_round, ...). RunRecord.from_dict erwartet exakt diese Top-Level-
	# Felder, kein gewrapptes data-Feld wie bei Snapshots.
	var records: Array = []
	for item in items:
		if not (item is Dictionary):
			continue
		records.append(RunRecord.from_dict(item))
	_emit_fetch_runs_result(records, "")


func _emit_fetch_runs_result(records: Array, msg: String) -> void:
	runs_fetched.emit(records, msg)
	if msg != "":
		push_warning("NetworkClient fetch_runs: " + msg)


# ── Saved-Run Handler (M40) ──────────────────────────────────────────────────

func _handle_fetch_saved_run_response(code: int, body_text: String) -> void:
	if code != 200:
		_emit_saved_run_fetched(null, "fetch_saved_run failed: code=%d body=%s" % [code, body_text])
		return

	var parsed = JSON.parse_string(body_text)
	if not (parsed is Dictionary) or not parsed.has("items"):
		_emit_saved_run_fetched(null, "fetch_saved_run response malformed")
		return

	var items = parsed["items"]
	if not (items is Array) or items.is_empty():
		# Kein Save vorhanden — kein Fehler.
		_saved_run_pb_id = ""
		_emit_saved_run_fetched(null, "")
		return

	var rec = items[0]
	if not (rec is Dictionary):
		_emit_saved_run_fetched(null, "saved_run item not Dictionary")
		return

	var inner = rec.get("state", null)
	if not (inner is Dictionary):
		_emit_saved_run_fetched(null, "saved_run state field missing/malformed")
		return

	if not SavedRunState.is_compatible(inner):
		# Save aus alter Game-Version — verwerfen aber pb_id merken,
		# damit nächster Save den Record überschreibt.
		_saved_run_pb_id = String(rec.get("id", ""))
		_emit_saved_run_fetched(null, "incompatible schema/game version")
		return

	var state: SavedRunState = SavedRunState.from_dict(inner)
	state.pb_id = String(rec.get("id", ""))
	_saved_run_pb_id = state.pb_id
	_emit_saved_run_fetched(state, "")


func _handle_create_saved_run_response(code: int, body_text: String) -> void:
	if code == 200 or code == 201:
		var parsed = JSON.parse_string(body_text)
		if parsed is Dictionary and parsed.has("id"):
			_saved_run_pb_id = String(parsed["id"])
		_emit_saved_run_uploaded(true, "")
		return
	# 400 mit dem unique-Constraint-Hinweis kann auftreten wenn der Record
	# zwischendurch schon vom Server angelegt wurde (z.B. Race nach Re-Login).
	# In dem Fall ein Fetch und Update-Retry wäre korrekt, für v1 loggen wir.
	_emit_saved_run_uploaded(false, "create_saved_run failed: code=%d body=%s" % [code, body_text])


func _handle_update_saved_run_response(code: int, body_text: String) -> void:
	if code == 200 or code == 201:
		_emit_saved_run_uploaded(true, "")
		return
	# 404 → Record wurde gelöscht (z.B. durch Cleanup-Cron) — pb_id wegwerfen,
	# nächster Save macht POST.
	if code == 404:
		_saved_run_pb_id = ""
	_emit_saved_run_uploaded(false, "update_saved_run failed: code=%d body=%s" % [code, body_text])


func _handle_delete_saved_run_response(code: int, body_text: String) -> void:
	if code == 204 or code == 200 or code == 404:
		# 204 = success, 404 = already gone — beides als Erfolg werten.
		_saved_run_pb_id = ""
		_emit_saved_run_deleted(true, "")
		return
	_emit_saved_run_deleted(false, "delete_saved_run failed: code=%d body=%s" % [code, body_text])


func _emit_saved_run_fetched(state: SavedRunState, msg: String) -> void:
	saved_run_fetched.emit(state, msg)
	if msg != "":
		push_warning("NetworkClient saved_run_fetch: " + msg)


func _emit_saved_run_uploaded(success: bool, msg: String) -> void:
	saved_run_uploaded.emit(success, msg)
	if not success:
		push_warning("NetworkClient saved_run_upload: " + msg)


func _emit_saved_run_deleted(success: bool, msg: String) -> void:
	saved_run_deleted.emit(success, msg)
	if not success:
		push_warning("NetworkClient saved_run_delete: " + msg)


func _handle_fetch_response(code: int, body_text: String) -> void:
	if code != 200:
		_emit_fetch_result(null, "fetch failed: code=%d body=%s" % [code, body_text])
		return

	var parsed = JSON.parse_string(body_text)
	if not (parsed is Dictionary) or not parsed.has("items"):
		_emit_fetch_result(null, "fetch response malformed")
		return

	var items = parsed["items"]
	if not (items is Array):
		_emit_fetch_result(null, "fetch response items not Array")
		return

	if items.is_empty():
		_emit_fetch_result(null, "")
		return

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var pick = items[rng.randi() % items.size()]
	if not (pick is Dictionary) or not pick.has("data"):
		_emit_fetch_result(null, "item missing data field")
		return

	var data_field = pick["data"]
	if not (data_field is Dictionary):
		_emit_fetch_result(null, "data field not a dict")
		return

	if not GhostSnapshot.is_compatible(data_field):
		_emit_fetch_result(null, "incompatible schema/game version")
		return

	var snapshot: GhostSnapshot = GhostSnapshot.from_dict(data_field)
	_emit_fetch_result(snapshot, "")


func _emit_fetch_result(snapshot: GhostSnapshot, msg: String) -> void:
	opponent_fetched.emit(snapshot, msg)
	if msg != "":
		push_warning("NetworkClient fetch: " + msg)


func _fail_auth(msg: String) -> void:
	_pending_op = OP_NONE
	_connected = false
	connection_state_changed.emit(false)
	authenticated.emit(false, msg)
	push_warning("NetworkClient: " + msg)


# Config — backend.url aus user://network.cfg, sonst Default.
func _load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_CONFIG_PATH) != OK:
		return
	base_url = String(cfg.get_value("backend", "url", _DEFAULT_BASE_URL))
