class_name RolledEvent
extends RefCounted

# Runtime instance of a rolled event option (M61).
# Holds the resolved theme/keyword tag chosen at sub-roll time + the sub-RNG
# seed for downstream rolling (e.g. ShopController re-rolls slot units with
# this seed for determinism). See design/events.md §RolledEvent + §Save-Snapshot.

var event_id: String = ""        # Reference into EventRegistry
var resolved_tag: String = ""    # Filled for THEME / KEYWORD filter_modes
var seed: int = 0                # Sub-RNG seed for downstream operations
var consumed: bool = false       # true once EventHandler.execute() completed


func to_snap() -> Dictionary:
	return {
		"event_id": event_id,
		"resolved_tag": resolved_tag,
		"seed": seed,
		"consumed": consumed,
	}


static func from_snap(d: Dictionary) -> RolledEvent:
	var re := RolledEvent.new()
	re.event_id = String(d.get("event_id", ""))
	re.resolved_tag = String(d.get("resolved_tag", ""))
	re.seed = int(d.get("seed", 0))
	re.consumed = bool(d.get("consumed", false))
	return re
