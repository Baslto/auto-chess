extends Node

# EventRegistry (M61) — Schicht 2.
# Lazy-loads all `data/events/*.tres` once and exposes lookup + eligibility
# queries. Theme-agnostic: any .tres in the dir is picked up automatically.
# See design/events.md §EventRegistry / §Roll-Logik.

const EventData := preload("res://scripts/data/event_data.gd")

const _EVENT_DIR := "res://data/events/"

var _all: Dictionary = {}  # event_id (String) → EventData


# Lazy-loads on first access. Called automatically by every public method.
func _ensure_loaded() -> void:
	if not _all.is_empty():
		return
	_load_all()


func _load_all() -> void:
	_all.clear()
	var dir := DirAccess.open(_EVENT_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".tres"):
			var ed: EventData = ResourceLoader.load(_EVENT_DIR + fname)
			if ed != null and not ed.event_id.is_empty():
				_all[ed.event_id] = ed
		fname = dir.get_next()
	dir.list_dir_end()


# Returns the EventData for the given id, or null if unknown.
func get_data(event_id: String) -> EventData:
	_ensure_loaded()
	return _all.get(event_id)


# Returns all event_ids loaded by the registry (no filter applied).
func all_ids() -> Array:
	_ensure_loaded()
	return _all.keys()


# Returns the number of loaded events.
func count() -> int:
	_ensure_loaded()
	return _all.size()


# Returns an Array of EventData eligible for the given player level. Filters:
#   - min_level > player_level → dropped
#   - max_per_run >= 0 AND usage_counts[event_id] >= max_per_run → dropped
# Pass `usage_counts: Dictionary{event_id → int}` to enforce per-run caps.
# Empty dict = no usage-cap filtering (everything passes min_level).
func get_eligible(player_level: int, usage_counts: Dictionary = {}) -> Array:
	_ensure_loaded()
	var out: Array = []
	for ed in _all.values():
		if ed.min_level > player_level:
			continue
		if ed.max_per_run >= 0:
			var used: int = int(usage_counts.get(ed.event_id, 0))
			if used >= ed.max_per_run:
				continue
		out.append(ed)
	return out


# Force-reload from disk. Intended for tests / hot-reload scenarios.
func reload() -> void:
	_all.clear()
	_load_all()
