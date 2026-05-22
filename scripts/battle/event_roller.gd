class_name EventRoller
extends RefCounted

# Schicht 1, RefCounted — deterministic roller for Pre-Round event slots (M61).
# Pure static API: no Node, no Autoload references. The caller supplies the
# eligible pool (from EventRegistry.get_eligible) + a seeded RandomNumberGenerator.
# See design/events.md §Roll-Logik.

const EventData := preload("res://scripts/data/event_data.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")

const OPTIONS_MIN := 2
const OPTIONS_MAX := 3


# Rolls one slot of options from `eligible`.
#
# Parameters:
#   eligible       : Array[EventData] — pool from EventRegistry.get_eligible
#   excluded_ids   : Array[String]    — event_ids to skip (slot 2 excludes slot 1)
#   rng            : RandomNumberGenerator (already seeded)
#   available_tags : Dictionary{filter_mode: Array[String]} — themes/keywords
#                    available in the current roster for THEME/KEYWORD sub-roll.
#                    When an EventData has a non-empty filter_pool, that takes
#                    precedence over this fallback list.
#
# Returns Array[RolledEvent] of size up to OPTIONS_MAX. If the (post-exclusion)
# pool has fewer than OPTIONS_MIN entries, returns the smaller pool — never
# duplicates an event_id within one slot.
static func roll_slot(
		eligible: Array,
		excluded_ids: Array,
		rng: RandomNumberGenerator,
		available_tags: Dictionary = {}) -> Array:
	# 1. Apply exclusion filter.
	var pool: Array = []
	for ed in eligible:
		if not (ed.event_id in excluded_ids):
			pool.append(ed)
	if pool.is_empty():
		return []

	# 2. Decide target option count.
	var target_n: int = OPTIONS_MAX
	if pool.size() < OPTIONS_MAX:
		target_n = pool.size()
	# (If pool.size() < OPTIONS_MIN, target_n = pool.size() — fewer is fine.)

	# 3. Weighted sampling without replacement.
	var picks: Array = _weighted_sample(pool, target_n, rng)

	# 4. Wrap each pick in a RolledEvent + sub-roll tag if relevant.
	var out: Array = []
	for ed in picks:
		var re := RolledEvent.new()
		re.event_id = ed.event_id
		re.seed = rng.randi()
		re.resolved_tag = _resolve_tag(ed, rng, available_tags)
		out.append(re)
	return out


# ── Internal ────────────────────────────────────────────────────────────────

static func _weighted_sample(pool: Array, n: int, rng: RandomNumberGenerator) -> Array:
	# Returns up to `n` distinct items from `pool`, picked weighted by EventData.weight.
	var available: Array = pool.duplicate()
	var picks: Array = []
	for i in range(n):
		if available.is_empty():
			break
		var total_w: int = 0
		for ed in available:
			total_w += max(1, ed.weight)
		var roll: int = rng.randi() % total_w
		var acc: int = 0
		var picked_idx: int = available.size() - 1
		for j in range(available.size()):
			acc += max(1, available[j].weight)
			if roll < acc:
				picked_idx = j
				break
		picks.append(available[picked_idx])
		available.remove_at(picked_idx)
	return picks


static func _resolve_tag(
		ed: EventData,
		rng: RandomNumberGenerator,
		available_tags: Dictionary) -> String:
	# Only THEME / KEYWORD filter_modes need a tag sub-roll.
	if ed.filter_mode != FilterMode.THEME and ed.filter_mode != FilterMode.KEYWORD:
		return ""
	# Per-EventData filter_pool takes precedence over the registry-wide list.
	var candidates: Array = []
	if ed.filter_pool.size() > 0:
		candidates = Array(ed.filter_pool)
	else:
		candidates = available_tags.get(ed.filter_mode, []).duplicate()
	if candidates.is_empty():
		# No tags available — event still rolls, but with no resolved_tag.
		# The downstream handler (ShopController) is expected to fall back to
		# the standard pool when resolved_tag is empty.
		return ""
	var idx: int = rng.randi() % candidates.size()
	return String(candidates[idx])
