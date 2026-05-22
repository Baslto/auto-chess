class_name RoundIndicatorV2
extends PanelContainer

# Dynamischer Round-Indicator. Baut die Dots aus `total_rounds` und
# `current_round` zusammen — Form folgt dem Spiel-Pattern aus
# RoundType.for_round (PvP = Kreis, PvE = Quadrat).
#
# Setter-API:
#   set_total_rounds(n)
#   set_current_round(n)
#   set_time_left(seconds)

const RoundType := preload("res://scripts/data/round_type.gd")

const _COL_PAST    := Color(0.5, 0.45, 0.4, 0.55)
const _COL_CURRENT := Color(1, 1, 1, 1)
const _COL_BORDER  := Color(0.55, 0.5, 0.45, 0.7)

const _SIZE_NORMAL  := Vector2(11, 11)
const _SIZE_CURRENT := Vector2(16, 16)

@export var total_rounds: int = 8:
	set(value):
		total_rounds = max(1, value)
		if is_inside_tree():
			_rebuild_dots()

@export var current_round: int = 3:
	set(value):
		current_round = clampi(value, 1, max(1, total_rounds))
		if is_inside_tree():
			_apply_round_label()
			_apply_dot_styles()

@onready var _round_label: Label          = $VBox/HeaderRow/RoundLabel
@onready var _timer:       Label          = $VBox/HeaderRow/Timer
@onready var _dots:        HBoxContainer  = $VBox/Dots


func _ready() -> void:
	_rebuild_dots()
	_apply_round_label()


func set_total_rounds(n: int) -> void:
	total_rounds = n


func set_current_round(n: int) -> void:
	current_round = n


func set_time_left(seconds: float) -> void:
	var secs_total: int = int(maxf(0.0, seconds))
	var mins: int = secs_total / 60
	var secs: int = secs_total % 60
	_timer.text = "%d:%02d" % [mins, secs]
	_timer.modulate = Color.WHITE


# Vom BattleVisualizer pro Tick aufgerufen. Sim-Rate = 20 ticks/sec
# (BattleSimulation._TICK_DURATION = 0.05s).
#   Pre-Sturm  → Countdown bis Sturmstart, weiß.
#   Im Sturm   → "Sturm + elapsed", rot.
const _STORM_START_TICK: int = 700  # entspricht BattleSimulation.STORM_START_TICK
const _SIM_TICKS_PER_SEC: float = 20.0


func set_battle_tick(tick: int) -> void:
	if _timer == null:
		return
	if tick < _STORM_START_TICK:
		var sec_left: float = float(_STORM_START_TICK - tick) / _SIM_TICKS_PER_SEC
		var secs_total: int = int(ceilf(sec_left))
		var mins: int = secs_total / 60
		var secs: int = secs_total % 60
		_timer.text = "%d:%02d" % [mins, secs]
		_timer.modulate = Color.WHITE
	else:
		var elapsed_sec: float = float(tick - _STORM_START_TICK) / _SIM_TICKS_PER_SEC
		var elapsed_total: int = int(elapsed_sec)
		var em: int = elapsed_total / 60
		var es: int = elapsed_total % 60
		_timer.text = "%d:%02d Sturm" % [em, es]
		_timer.modulate = Color(1, 0.35, 0.35, 1)


# Pre-Round / nach Kampfende: Timer-Anzeige auf neutralen "—" zurücksetzen.
func clear_battle_timer() -> void:
	if _timer == null:
		return
	_timer.text = "—"
	_timer.modulate = Color.WHITE


# ── Internal ─────────────────────────────────────────────────────────────────


func _apply_round_label() -> void:
	if _round_label != null:
		_round_label.text = "Runde %d" % current_round


func _rebuild_dots() -> void:
	if _dots == null:
		return
	for child in _dots.get_children():
		_dots.remove_child(child)
		child.queue_free()
	for i in range(1, total_rounds + 1):
		var dot := PanelContainer.new()
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dots.add_child(dot)
	_apply_dot_styles()


func _apply_dot_styles() -> void:
	if _dots == null:
		return
	for i in range(_dots.get_child_count()):
		var round_num: int = i + 1
		var dot: PanelContainer = _dots.get_child(i)
		var is_pvp: bool = RoundType.for_round(round_num) == RoundType.PVP
		var state: String
		if round_num < current_round:
			state = "past"
		elif round_num == current_round:
			state = "current"
		else:
			state = "future"
		dot.add_theme_stylebox_override("panel", _build_sb(state, is_pvp))
		dot.custom_minimum_size = _SIZE_CURRENT if state == "current" else _SIZE_NORMAL


func _build_sb(state: String, is_pvp: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var radius: int = 0
	if is_pvp:
		radius = 8 if state == "current" else 6
	match state:
		"past":
			sb.bg_color = _COL_PAST
		"current":
			sb.bg_color = _COL_CURRENT
		"future":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = _COL_BORDER
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	return sb
