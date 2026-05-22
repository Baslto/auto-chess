extends Node

# Lightweight crash-context recorder. Maintains an append-only event log at
# `user://crash_log.txt` covering phase/round transitions, fight start/end,
# manual `log_event` calls, and an explicit CLEAN_EXIT marker on shutdown.
# On startup, if the previous session's log lacks the marker, it is preserved
# as `user://crash_log_prev.txt` for inspection.
#
# To inspect on Windows:
#   %APPDATA%\Godot\app_userdata\auto-chess\crash_log.txt
#   %APPDATA%\Godot\app_userdata\auto-chess\crash_log_prev.txt

const _LOG_PATH: String = "user://crash_log.txt"
const _PREV_PATH: String = "user://crash_log_prev.txt"
const _CLEAN_MARKER: String = "==== CLEAN_EXIT ===="

var _file: FileAccess = null
var _wired_run_controller: bool = false


func _ready() -> void:
	_rotate_previous()
	_open_fresh()
	log_event("session", "session_start  godot=%s  os=%s" % [
		Engine.get_version_info()["string"], OS.get_name()])

	var gm: Node = get_node_or_null("/root/GameManager")
	if gm != null:
		gm.phase_started.connect(_on_phase_started)
		gm.round_started.connect(_on_round_started)
		gm.wins_changed.connect(_on_wins_changed)


# ── Public API ───────────────────────────────────────────────────────────────

# Log a free-form event. Safe to call from anywhere.
func log_event(category: String, message: String) -> void:
	if _file == null:
		return
	_file.store_line("[%s] %-10s %s" % [_now(), category, message])
	_file.flush()


# Attach to a RunController once the scene's loaded it.
func wire_run_controller(rc: Node) -> void:
	if _wired_run_controller or rc == null:
		return
	_wired_run_controller = true
	if rc.has_signal("battle_should_start"):
		rc.battle_should_start.connect(func(rt: int):
			log_event("battle", "battle_should_start  round_type=%d" % rt))
	if rc.has_signal("run_won"):
		rc.run_won.connect(func(): log_event("run", "run_won"))
	if rc.has_signal("run_lost"):
		rc.run_lost.connect(func(): log_event("run", "run_lost"))


# Attach to a BattleVisualizer to bracket each fight.
func wire_battle_visualizer(bv: Node) -> void:
	if bv == null:
		return
	if bv.has_signal("battle_finished"):
		bv.battle_finished.connect(func(winner: int):
			log_event("battle", "battle_finished  winner_team=%d" % winner))


# Dump a state snapshot (call manually from suspect code paths).
func dump_state(label: String, payload: Dictionary) -> void:
	var parts: PackedStringArray = []
	for k in payload.keys():
		parts.append("%s=%s" % [k, str(payload[k])])
	log_event("state", "%s  {%s}" % [label, ", ".join(parts)])


# ── Internals ────────────────────────────────────────────────────────────────

func _on_phase_started(phase: int) -> void:
	log_event("phase", "phase_started=%d" % phase)


func _on_round_started(round_num: int, round_type: int) -> void:
	log_event("round", "round=%d  type=%d" % [round_num, round_type])


func _on_wins_changed(wins: int) -> void:
	log_event("run", "wins=%d" % wins)


func _now() -> String:
	var t: Dictionary = Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d %02d:%02d:%02d" % [
		t["year"], t["month"], t["day"], t["hour"], t["minute"], t["second"]
	]


func _open_fresh() -> void:
	_file = FileAccess.open(_LOG_PATH, FileAccess.WRITE)


# If the previous session ended without a CLEAN_EXIT marker, preserve its log
# at _PREV_PATH and surface a console warning.
func _rotate_previous() -> void:
	if not FileAccess.file_exists(_LOG_PATH):
		return
	var prev: FileAccess = FileAccess.open(_LOG_PATH, FileAccess.READ)
	if prev == null:
		return
	var content: String = prev.get_as_text()
	prev.close()
	if content.contains(_CLEAN_MARKER):
		return
	var out: FileAccess = FileAccess.open(_PREV_PATH, FileAccess.WRITE)
	if out != null:
		out.store_string(content)
		out.close()
	print("[CrashLogger] Previous session did NOT exit cleanly. ",
		"Context preserved at %s" % _PREV_PATH)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST and what != NOTIFICATION_PREDELETE:
		return
	if _file == null:
		return
	_file.store_line("[%s] session    %s" % [_now(), _CLEAN_MARKER])
	_file.flush()
	_file.close()
	_file = null
