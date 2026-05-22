class_name FilterMode
extends RefCounted

# Filter modes for SHOP events (M61). Determines how the 6 shop slots are
# constrained. See design/events.md §Filter-Modi.
enum {
	NONE,      # Standard pool, no filter (uses SHOP_ODDS[level] as-is)
	KEYWORD,   # All slots only units with a specific keyword (rolled at event-roll time)
	THEME,     # All slots only units with a specific theme tag (rolled at event-roll time)
	RARITY,    # Standard pool, but payload.boost adds to payload.rarity_focus probability
}
