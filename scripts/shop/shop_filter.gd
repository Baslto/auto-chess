class_name ShopFilter
extends RefCounted

# Schicht-1 filter + odds-boost helpers for Bazaar-Style Shop events (M61).
# Pure functions; takes EventData + RolledEvent + a base pool/odds and returns
# the filtered / modified versions. ShopModalV2 (Schicht 3) calls these in
# `open_for_event()`. See design/shop.md §Shop-Varianten + design/events.md §SHOP.

const UnitData := preload("res://scripts/data/unit_data.gd")
const EventData := preload("res://scripts/data/event_data.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")


# Returns the subset of `pool` that matches the event's filter. NONE/RARITY
# pass through unchanged; KEYWORD/THEME apply the rolled tag.
# An empty resolved_tag means the sub-roll found no candidates — the filter
# silently passes the full pool through (caller is expected to handle UI
# fallback-marker).
static func filter_pool(pool: Array, event_data: EventData,
		rolled: RolledEvent) -> Array:
	if event_data == null:
		return pool
	match event_data.filter_mode:
		FilterMode.NONE, FilterMode.RARITY:
			return pool
		FilterMode.KEYWORD:
			return _filter_by_keyword(pool, _tag_of(rolled))
		FilterMode.THEME:
			return _filter_by_theme(pool, _tag_of(rolled))
	return pool


# Returns modified rarity odds (Array[float] of size = num rarities) with the
# RARITY-focus event's boost applied. The boosted rarity gets `payload.boost`
# added; the result is normalized to sum 1.0.
# NONE/KEYWORD/THEME events pass the odds through unchanged.
static func apply_rarity_boost(base_odds: Array, event_data: EventData) -> Array:
	if event_data == null or event_data.filter_mode != FilterMode.RARITY:
		return base_odds.duplicate()
	if event_data.rarity_focus < 0 or event_data.rarity_focus >= base_odds.size():
		return base_odds.duplicate()
	var boost: float = float(event_data.payload.get("boost", 0.0))
	if boost <= 0.0:
		return base_odds.duplicate()
	var out: Array = base_odds.duplicate()
	out[event_data.rarity_focus] = float(out[event_data.rarity_focus]) + boost
	var total: float = 0.0
	for x in out:
		total += float(x)
	if total > 0.0:
		for i in range(out.size()):
			out[i] = float(out[i]) / total
	return out


# ── Internal ────────────────────────────────────────────────────────────────

static func _tag_of(rolled: RolledEvent) -> String:
	if rolled == null:
		return ""
	return rolled.resolved_tag


static func _filter_by_keyword(pool: Array, kw_name: String) -> Array:
	if kw_name == "":
		return pool
	var kw_idx: int = _keyword_name_to_idx(kw_name)
	if kw_idx < 0:
		return pool
	var out: Array = []
	for u in pool:
		if u != null and kw_idx in u.keywords:
			out.append(u)
	return out


static func _filter_by_theme(pool: Array, theme: String) -> Array:
	if theme == "":
		return pool
	var out: Array = []
	for u in pool:
		if u != null and theme in u.themes:
			out.append(u)
	return out


# Maps the resolved KEYWORD tag (e.g. "DAMAGE", case-insensitive) to the
# integer KeywordType constant. Unknown names return -1.
static func _keyword_name_to_idx(name: String) -> int:
	match name.to_upper():
		"DAMAGE":  return KeywordType.DAMAGE
		"BURN":    return KeywordType.BURN
		"POISON":  return KeywordType.POISON
		"STUN":    return KeywordType.STUN
		"SLOW":    return KeywordType.SLOW
		"HEALING": return KeywordType.HEALING
		"HASTE":   return KeywordType.HASTE
		"SHIELD":  return KeywordType.SHIELD
	return -1
