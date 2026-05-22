# One-shot generator for the initial EventData .tres roster.
# Run: godot --headless --script res://scripts/tools/generate_events_data.gd
#
# Bazaar Phase 6 (M61): Initial event variants per design/events.md §Event-Typen
# + §Level-Gating. Source-of-truth for the data/events/ directory.
extends SceneTree

const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

const EVENT_DIR := "res://data/events/"


func _init() -> void:
	_ensure_dir(EVENT_DIR)
	var specs: Array = _event_specs()
	var saved: int = 0
	for spec in specs:
		var e := EventData.new()
		e.event_id = spec["event_id"]
		e.event_type = spec["event_type"]
		e.display_name = spec["display_name"]
		e.description = spec.get("description", "")
		e.weight = int(spec.get("weight", 100))
		e.min_level = int(spec["min_level"])
		e.max_per_run = int(spec.get("max_per_run", -1))
		e.filter_mode = int(spec.get("filter_mode", FilterMode.NONE))
		var fp: Array = spec.get("filter_pool", [])
		if not fp.is_empty():
			e.filter_pool = PackedStringArray(fp)
		e.rarity_focus = int(spec.get("rarity_focus", -1))
		e.payload = spec.get("payload", {})

		var path: String = EVENT_DIR + e.event_id + ".tres"
		var err := ResourceSaver.save(e, path)
		if err != OK:
			push_error("save event %s: %d" % [e.event_id, err])
		else:
			saved += 1

	print("Events generated: %d / %d" % [saved, specs.size()])
	quit(0)


func _ensure_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		DirAccess.make_dir_recursive_absolute(path)


# ── Event specs ─────────────────────────────────────────────────────────────

func _event_specs() -> Array:
	return [
		# ── Shop variants ─────────────────────────────────────────────────────
		{
			"event_id": "shop_standard",
			"event_type": EventType.SHOP,
			"display_name": "Standard-Shop",
			"description": "Regulärer 6-Slot-Shop mit der gewohnten Rarity-Verteilung.",
			"weight": 200,
			"min_level": 1,
			"filter_mode": FilterMode.NONE,
		},
		{
			"event_id": "shop_keyword",
			"event_type": EventType.SHOP,
			"display_name": "Keyword-Shop",
			"description": "Alle 6 Slots tragen ein gemeinsames Keyword (DAMAGE / SHIELD / …).",
			"weight": 120,
			"min_level": 2,
			"filter_mode": FilterMode.KEYWORD,
		},
		{
			"event_id": "shop_theme",
			"event_type": EventType.SHOP,
			"display_name": "Theme-Shop",
			"description": "Alle 6 Slots stammen aus einem gemeinsamen Theme.",
			"weight": 100,
			"min_level": 3,
			"filter_mode": FilterMode.THEME,
		},
		{
			"event_id": "shop_ultra_focus",
			"event_type": EventType.SHOP,
			"display_name": "Ultra-Focus-Shop",
			"description": "Standard-Pool mit +40% Ultra-Chance.",
			"weight": 80,
			"min_level": 5,
			"filter_mode": FilterMode.RARITY,
			"rarity_focus": RarityType.ULTRA,
			"payload": {"boost": 0.4},
		},
		{
			"event_id": "shop_legendary_focus",
			"event_type": EventType.SHOP,
			"display_name": "Legendary-Focus-Shop",
			"description": "Standard-Pool mit +40% Legendary-Chance.",
			"weight": 60,
			"min_level": 7,
			"filter_mode": FilterMode.RARITY,
			"rarity_focus": RarityType.LEGENDARY,
			"payload": {"boost": 0.4},
		},
		# ── Gold variants ─────────────────────────────────────────────────────
		{
			"event_id": "gold_small",
			"event_type": EventType.GOLD,
			"display_name": "Goldbeutel",
			"description": "+5 Gold sofort.",
			"weight": 100,
			"min_level": 1,
			"payload": {"gold": 5},
		},
		{
			"event_id": "gold_large",
			"event_type": EventType.GOLD,
			"display_name": "Goldsack",
			"description": "+10 Gold sofort.",
			"weight": 80,
			"min_level": 4,
			"payload": {"gold": 10},
		},
		{
			"event_id": "gold_interest_doubler",
			"event_type": EventType.GOLD,
			"display_name": "Zinsen-Verdoppler",
			"description": "Verdoppelt die Zinsen in dieser Pre-Runde. One-shot pro Run.",
			"weight": 50,
			"min_level": 6,
			"max_per_run": 1,
			"payload": {"interest_mult": 2.0, "this_round": true},
		},
		# ── XP variant ────────────────────────────────────────────────────────
		{
			"event_id": "xp_boost",
			"event_type": EventType.XP,
			"display_name": "Erfahrungs-Schub",
			"description": "+4 Spieler-XP sofort.",
			"weight": 80,
			"min_level": 1,
			"payload": {"xp": 4},
		},
		# ── Extra-PvE variants ────────────────────────────────────────────────
		{
			"event_id": "extra_pve_common",
			"event_type": EventType.EXTRA_PVE,
			"display_name": "Banditen-Überfall",
			"description": "Schnelles Common-Gefecht. Sieg: +1 Gold.",
			"weight": 100,
			"min_level": 1,
			"payload": {"difficulty": 1, "reward_gold": 1, "reward_xp": 0},
		},
		{
			"event_id": "extra_pve_uncommon",
			"event_type": EventType.EXTRA_PVE,
			"display_name": "Bestien-Patrouille",
			"description": "Uncommon-Gefecht. Sieg: +2 Gold / +1 XP.",
			"weight": 80,
			"min_level": 3,
			"payload": {"difficulty": 2, "reward_gold": 2, "reward_xp": 1},
		},
		{
			"event_id": "extra_pve_rare",
			"event_type": EventType.EXTRA_PVE,
			"display_name": "Vorhut-Trupp",
			"description": "Rare-Gefecht. Sieg: +3 Gold / +2 XP.",
			"weight": 60,
			"min_level": 5,
			"payload": {"difficulty": 3, "reward_gold": 3, "reward_xp": 2},
		},
		{
			"event_id": "extra_pve_ultra",
			"event_type": EventType.EXTRA_PVE,
			"display_name": "Ultra-Heimsuchung",
			"description": "Ultra-Gefecht. Sieg: +5 Gold / +3 XP.",
			"weight": 40,
			"min_level": 7,
			"payload": {"difficulty": 4, "reward_gold": 5, "reward_xp": 3},
		},
		{
			"event_id": "extra_pve_legendary",
			"event_type": EventType.EXTRA_PVE,
			"display_name": "Legendäre Konfrontation",
			"description": "Legendary-Gefecht. Sieg: +7 Gold / +4 XP.",
			"weight": 30,
			"min_level": 8,
			"payload": {"difficulty": 5, "reward_gold": 7, "reward_xp": 4},
		},
	]
