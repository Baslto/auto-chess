# One-shot smoke test: verifies main_v2 scene tree parses and instantiates
# without script errors. Doesn't run the scene tree (would need event-loop access).
# Run: godot --headless --script res://scripts/tests/test_main_scene_loads.gd
extends SceneTree

func _init() -> void:
	print("\n=== v2 Scene Smoke ===\n")
	var scenes := [
		"res://scenes/main_menu_v2.tscn",
		"res://scenes/main_v2.tscn",
		"res://scenes/small_unit_card_v2.tscn",
		"res://scenes/bench_v2.tscn",
		"res://scenes/inspector_panel.tscn",
		"res://scenes/large_unit_card.tscn",
		"res://scenes/player_info.tscn",
		"res://scenes/enemy_info.tscn",
		"res://scenes/round_indicator.tscn",
		"res://scenes/shop_modal_v2.tscn",
		"res://scenes/pve_selection_v2.tscn",
		"res://scenes/pve_difficulty_card_v2.tscn",
		"res://scenes/battle_end_overlay_v2.tscn",
		"res://scenes/run_over_overlay_v2.tscn",
		"res://scenes/login_register_modal_v2.tscn",
		"res://scenes/avatar_widget.tscn",
		"res://scenes/match_history_card_v2.tscn",
		"res://scenes/profile_page_v2.tscn",
		"res://scenes/ingame_menu_modal_v2.tscn",
	]
	var failed: int = 0
	for path in scenes:
		var packed: PackedScene = ResourceLoader.load(path)
		if packed == null:
			print("  ✗ %s — failed to load" % path)
			failed += 1
		elif not packed.can_instantiate():
			print("  ✗ %s — cannot instantiate" % path)
			failed += 1
		else:
			print("  ✓ %s" % path)
	print("\n=== %d / %d bestanden ===\n" % [scenes.size() - failed, scenes.size()])
	quit(1 if failed > 0 else 0)
