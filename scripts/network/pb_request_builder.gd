class_name PbRequestBuilder
extends RefCounted

# Schicht 1 — baut HTTP-Request-Tripel (url, body, headers) für alle PocketBase-
# Operationen die NetworkClient ausführt. Reine Datentransformation, keine I/O.
#
# Pattern für alle Builder-Methoden:
#   return {
#       "url":     String,         # vollständige URL inkl. Query-String wenn nötig
#       "body":    String,         # JSON-Body (leer "" bei GETs)
#       "headers": Array[String],  # Header-Zeilen wie "Authorization: Bearer ..."
#   }

const _USERS_PATH:       String = "/api/collections/users/records"
const _LOGIN_PATH:       String = "/api/collections/users/auth-with-password"
const _SNAPSHOTS_PATH:   String = "/api/collections/snapshots/records"
const _RUNS_PATH:        String = "/api/collections/runs/records"
const _SAVED_RUNS_PATH:  String = "/api/collections/saved_runs/records"
const _FETCH_PER_PAGE:   int    = 20

const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const RunRecord := preload("res://scripts/data/run_record.gd")
const SavedRunState := preload("res://scripts/data/saved_run_state.gd")


# ── Auth ─────────────────────────────────────────────────────────────────────

static func login(base_url: String, username: String, password: String) -> Dictionary:
	# Die Users-Collection auf auto-chess.de ist mit `identity_fields = [display_name]`
	# konfiguriert (siehe PB-Admin → Users → Options → Auth methods).
	# create_user setzt `display_name = username`, deshalb senden wir den
	# Username 1:1 als identity. Email ist nur ein PB-Pflichtfeld auf dem
	# Record, wird aber nicht für Auth genutzt.
	var body: Dictionary = {
		"identity": username,
		"password": password,
	}
	return {
		"url":     base_url + _LOGIN_PATH,
		"body":    JSON.stringify(body),
		"headers": _json_headers(),
	}


static func create_user(base_url: String, username: String, password: String) -> Dictionary:
	# Email wird aus dem Username abgeleitet — User-facing nicht nötig, aber
	# PocketBase erwartet ein email-Feld auf dem users-Collection-Schema.
	var body: Dictionary = {
		"email":           username_to_email(username),
		"emailVisibility": false,
		"password":        password,
		"passwordConfirm": password,
		"username":        username,
		"display_name":    username,
	}
	return {
		"url":     base_url + _USERS_PATH,
		"body":    JSON.stringify(body),
		"headers": _json_headers(),
	}


# ── Snapshots ────────────────────────────────────────────────────────────────

static func upload_snapshot(base_url: String, auth_token: String,
		player_record_id: String, snapshot: GhostSnapshot) -> Dictionary:
	var body: Dictionary = {
		"player_id":      player_record_id,
		"round":          snapshot.round,
		"schema_version": GhostSnapshot.SCHEMA_VERSION,
		"game_version":   GhostSnapshot.GAME_VERSION,
		"data":           snapshot.to_dict(),
	}
	return {
		"url":     base_url + _SNAPSHOTS_PATH,
		"body":    JSON.stringify(body),
		"headers": _auth_headers(auth_token),
	}


static func fetch_opponent(base_url: String, auth_token: String,
		round_num: int, exclude_player_record_id: String) -> Dictionary:
	# Filter: aktuelle game_version, gewünschte Runde, eigene player_id raus.
	# URL-encoded weil PocketBase Query-Filter mit Sonderzeichen sonst nicht
	# durchkommen.
	var filter_expr: String = 'round=%d && game_version="%s" && player_id!="%s"' % [
		round_num,
		GhostSnapshot.GAME_VERSION,
		exclude_player_record_id,
	]
	var query: String = "filter=" + filter_expr.uri_encode() \
			+ "&perPage=" + str(_FETCH_PER_PAGE) \
			+ "&sort=" + "-created".uri_encode()
	return {
		"url":     base_url + _SNAPSHOTS_PATH + "?" + query,
		"body":    "",
		"headers": _auth_headers(auth_token),
	}


# ── Runs (M38) ───────────────────────────────────────────────────────────────

static func fetch_runs(base_url: String, auth_token: String,
		player_record_id: String, per_page: int = 500) -> Dictionary:
	# Eigene Runs chronologisch absteigend. Filter über player_id, kein
	# game_version-Filter — Records aus älteren Versionen werden ohnehin
	# vom Cleanup-Hook gelöscht, was übrig ist gilt.
	var filter_expr: String = 'player_id="%s"' % player_record_id
	var query: String = "filter=" + filter_expr.uri_encode() \
			+ "&sort=" + "-created".uri_encode() \
			+ "&perPage=" + str(per_page)
	return {
		"url":     base_url + _RUNS_PATH + "?" + query,
		"body":    "",
		"headers": _auth_headers(auth_token),
	}


static func upload_run(base_url: String, auth_token: String,
		player_record_id: String, record: RunRecord) -> Dictionary:
	# Felder werden flat (nicht als gewrapptes data-Feld wie bei snapshots)
	# direkt auf der runs-Collection abgelegt — erlaubt Server-Sortierung &
	# Filter pro Spalte (prestige DESC, wins DESC, created DESC etc.).
	var board_dicts: Array = []
	for gu in record.final_board:
		board_dicts.append(gu.to_dict())
	var body: Dictionary = {
		"player_id":      player_record_id,
		"run_id":         record.run_id,
		"final_round":    record.final_round,
		"result":         record.result,
		"wins":           record.wins,
		"player_level":   record.player_level,
		"gold_remaining": record.gold_remaining,
		"prestige":       record.prestige,
		"final_board":    board_dicts,
		"game_version":   RunRecord.GAME_VERSION,
		"schema_version": RunRecord.SCHEMA_VERSION,
	}
	return {
		"url":     base_url + _RUNS_PATH,
		"body":    JSON.stringify(body),
		"headers": _auth_headers(auth_token),
	}


# ── Saved-Run (M40) ──────────────────────────────────────────────────────────

# Erst-Save eines Run-States. Server erstellt einen neuen Record und gibt die
# pb_id zurück, die der Client für nachfolgende update_saved_run-Calls hält.
static func create_saved_run(base_url: String, auth_token: String,
		player_record_id: String, state: SavedRunState) -> Dictionary:
	var body: Dictionary = {
		"player_id":      player_record_id,
		"state":          state.to_dict(),
		"game_version":   SavedRunState.GAME_VERSION,
		"schema_version": SavedRunState.SCHEMA_VERSION,
	}
	return {
		"url":     base_url + _SAVED_RUNS_PATH,
		"body":    JSON.stringify(body),
		"headers": _auth_headers(auth_token),
	}


# Update eines bestehenden Save-Records via PATCH.
static func update_saved_run(base_url: String, auth_token: String,
		record_id: String, state: SavedRunState) -> Dictionary:
	# Bei PATCH dürfen wir player_id NICHT mitsenden — PB würde 400 für
	# Versuch player_id zu ändern werfen (Foreign Key + Auth-Match).
	var body: Dictionary = {
		"state":          state.to_dict(),
		"game_version":   SavedRunState.GAME_VERSION,
		"schema_version": SavedRunState.SCHEMA_VERSION,
	}
	return {
		"url":     base_url + _SAVED_RUNS_PATH + "/" + record_id,
		"body":    JSON.stringify(body),
		"headers": _auth_headers(auth_token),
	}


# Fetch des eigenen Save-Records (max 1 — unique-Constraint). Returnt
# `items: []` wenn kein Save existiert.
static func fetch_saved_run(base_url: String, auth_token: String,
		player_record_id: String) -> Dictionary:
	var filter_expr: String = 'player_id="%s"' % player_record_id
	var query: String = "filter=" + filter_expr.uri_encode() \
			+ "&perPage=1"
	return {
		"url":     base_url + _SAVED_RUNS_PATH + "?" + query,
		"body":    "",
		"headers": _auth_headers(auth_token),
	}


# Löscht den Save-Record bei Run-Ende. record_id kommt aus dem Fetch oder
# vom letzten create_saved_run-Response.
static func delete_saved_run(base_url: String, auth_token: String,
		record_id: String) -> Dictionary:
	return {
		"url":     base_url + _SAVED_RUNS_PATH + "/" + record_id,
		"body":    "",
		"headers": _auth_headers(auth_token),
	}


# ── Email-Derivation ─────────────────────────────────────────────────────────

# Pseudo-Email aus Username — wird vom PocketBase-Email-Validator akzeptiert.
# Domain "anon.local" ist nicht öffentlich auflösbar — kein DNS-Risiko.
# Lowercase damit Create- und Login-Email-Strings byte-identisch sind
# (PocketBase normalisiert Emails beim Speichern teilweise auf lowercase).
static func username_to_email(username: String) -> String:
	return username.to_lower() + "@anon.local"


# ── Header-Helfer ────────────────────────────────────────────────────────────

static func _json_headers() -> Array:
	return [
		"Content-Type: application/json",
		"Accept: application/json",
	]


static func _auth_headers(token: String) -> Array:
	return [
		"Content-Type: application/json",
		"Accept: application/json",
		"Authorization: Bearer " + token,
	]
