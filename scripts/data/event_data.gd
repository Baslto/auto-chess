class_name EventData
extends Resource

# Template resource for a Bazaar-Style event (M61). Each `.tres` in data/events/
# describes one event variant. Runtime instances (with resolved theme/keyword
# tags, Sub-RNG seed) are RolledEvent objects, which reference back to this
# template via `event_id`. See design/events.md §Event-Architektur.

const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")

# Stable string ID, e.g. "shop_keyword", "gold_small", "extra_pve_common".
# Used as the registry key and as the persisted save snapshot reference.
@export var event_id: String = ""

# Event-Typ aus EventType-Enum. SHOP / GOLD / XP / EXTRA_PVE.
@export var event_type: int = EventType.SHOP

# UI fields.
@export var display_name: String = ""
@export var description: String = ""
@export var icon: Texture2D = null

# Roll weight inside the eligible pool. Higher = more likely to appear.
@export var weight: int = 100

# Min player level required for this event to appear in roll options.
@export var min_level: int = 1

# Max occurrences in a single run. -1 = unlimited.
@export var max_per_run: int = -1

# Filter-Konfiguration (typspezifisch interpretiert; meist nur SHOP).
@export var filter_mode: int = FilterMode.NONE
# Empty = roll any tag. Non-empty = restrict the random sub-roll to this subset
# (e.g. ["yokai", "robots"] = pick one of these two themes).
@export var filter_pool: PackedStringArray = []
# RARITY filter: -1 = standard odds, otherwise boost this rarity by `payload.boost`.
@export var rarity_focus: int = -1

# Type-specific payload (tuning without schema churn).
# Examples:
#   GOLD:        {gold: 5} | {interest_mult: 2.0, this_round: true}
#   XP:          {xp: 4}
#   SHOP RARITY: {boost: 0.4}
#   EXTRA_PVE:   {difficulty: 1, board_pool: "extra/round_n/diff_1", reward_gold: 1, reward_xp: 0}
@export var payload: Dictionary = {}
