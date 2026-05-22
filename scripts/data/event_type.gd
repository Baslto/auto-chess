class_name EventType
extends RefCounted

# Bazaar-Style Event categories (M61). The EventHandler dispatches per type
# to type-specific logic; new types extend this enum + one branch in
# EventHandler.execute. See design/events.md §Event-Typen.
enum {
	SHOP,          # Opens a Shop modal (filter_mode = NONE/KEYWORD/THEME/RARITY)
	GOLD,          # Grants gold or applies an income modifier (payload.gold / interest_mult)
	XP,            # Grants player XP (payload.xp)
	EXTRA_PVE,     # Sofort-PvE-Kampf gegen ein Bonus-Board (payload.difficulty / board_pool)
}
