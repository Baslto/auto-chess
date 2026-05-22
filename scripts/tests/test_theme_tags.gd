# Run: godot --headless --script res://scripts/tests/test_theme_tags.gd
#
# M41a — Theme-Tags-System.
# Tests theme tags on UnitData/SimChampion and theme-filter conditions in
# AbilityEffectData target resolution.
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")


func _init() -> void:
	print("\n=== M41a Theme-Tags Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["UnitData has themes field (PackedStringArray)",   _test_unitdata_themes_field],
		["UnitData themes defaults to empty array",         _test_unitdata_themes_default_empty],
		["SimChampion has themes field",                    _test_simchamp_themes_field],
		["SimChampion themes defaults to empty array",      _test_simchamp_themes_default_empty],
		["to_sim_champion() copies themes",                 _test_to_sim_champion_copies_themes],
		["to_sim_champion() duplicates themes (no alias)",  _test_to_sim_champion_duplicates_themes],
		["AbilityEffectData has condition_target_theme",    _test_effectdata_condition_target_theme],
		["AbilityEffectData has condition_ally_theme",      _test_effectdata_condition_ally_theme],
		["Theme-filter drops non-matching ALL_ALLIES",      _test_theme_filter_drops_non_matching_allies],
		["Theme-filter keeps matching ALL_ALLIES",          _test_theme_filter_keeps_matching_allies],
		["Theme-filter drops non-matching ALL_ENEMIES",     _test_theme_filter_drops_non_matching_enemies],
		["Empty condition_target_theme is a no-op",         _test_empty_theme_is_noop],
	]

	for entry in tests:
		total += 1
		var name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + name)
		else:
			failed += 1
			print("  ✗ %s\n      → %s" % [name, err])

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ────────────────────────────────────────────────────────────────

func _make_unit(id: String, themes: PackedStringArray = PackedStringArray()) -> SimChampion:
	var c := SimChampion.new()
	c.id = id
	c.unit_id = id
	c.themes = themes
	c.hp = 100
	c.max_hp = 100
	return c


func _make_stat_bonus_effect_for_allies(theme_filter: String) -> AbilityEffectData:
	var ed := AbilityEffectData.new()
	ed.effect = AbilityEffectData.Effect.STAT_BONUS
	ed.target = AbilityEffectData.Target.ALL_ALLIES
	ed.stat = "hp"
	ed.value = 10
	ed.condition_ally_theme = theme_filter
	return ed


# ── Tests ──────────────────────────────────────────────────────────────────

func _test_unitdata_themes_field() -> String:
	var u := UnitData.new()
	if not ("themes" in u):
		return "UnitData missing 'themes' property"
	if typeof(u.themes) != TYPE_PACKED_STRING_ARRAY:
		return "themes type is %d, expected PackedStringArray" % typeof(u.themes)
	return ""


func _test_unitdata_themes_default_empty() -> String:
	var u := UnitData.new()
	if u.themes.size() != 0:
		return "default themes has %d entries, expected 0" % u.themes.size()
	return ""


func _test_simchamp_themes_field() -> String:
	var c := SimChampion.new()
	if not ("themes" in c):
		return "SimChampion missing 'themes' property"
	if typeof(c.themes) != TYPE_PACKED_STRING_ARRAY:
		return "themes type is %d, expected PackedStringArray" % typeof(c.themes)
	return ""


func _test_simchamp_themes_default_empty() -> String:
	var c := SimChampion.new()
	if c.themes.size() != 0:
		return "default themes has %d entries, expected 0" % c.themes.size()
	return ""


func _test_to_sim_champion_copies_themes() -> String:
	var u := UnitData.new()
	u.unit_id = "test_unit"
	u.themes = PackedStringArray(["Xianxia", "KMR"])
	var c: SimChampion = u.to_sim_champion()
	if c.themes.size() != 2:
		return "expected 2 themes, got %d" % c.themes.size()
	if c.themes[0] != "Xianxia":
		return "themes[0] = %s, expected Xianxia" % c.themes[0]
	if c.themes[1] != "KMR":
		return "themes[1] = %s, expected KMR" % c.themes[1]
	return ""


func _test_to_sim_champion_duplicates_themes() -> String:
	var u := UnitData.new()
	u.themes = PackedStringArray(["Xianxia"])
	var c: SimChampion = u.to_sim_champion()
	# Mutating SimChampion themes must not affect UnitData themes.
	c.themes.append("Memes")
	if u.themes.size() != 1:
		return "UnitData themes mutated via SimChampion alias (size=%d)" % u.themes.size()
	return ""


func _test_effectdata_condition_target_theme() -> String:
	var ed := AbilityEffectData.new()
	if not ("condition_target_theme" in ed):
		return "AbilityEffectData missing 'condition_target_theme'"
	if ed.condition_target_theme != "":
		return "default condition_target_theme = '%s', expected ''" % ed.condition_target_theme
	return ""


func _test_effectdata_condition_ally_theme() -> String:
	var ed := AbilityEffectData.new()
	if not ("condition_ally_theme" in ed):
		return "AbilityEffectData missing 'condition_ally_theme'"
	if ed.condition_ally_theme != "":
		return "default condition_ally_theme = '%s', expected ''" % ed.condition_ally_theme
	return ""


func _test_theme_filter_drops_non_matching_allies() -> String:
	# Setup: 3 allies, 2 with theme "Xianxia", 1 without.
	# Effect ed.condition_ally_theme = "Xianxia" → only the 2 Xianxia get the STAT_BONUS.
	var caster := _make_unit("caster", PackedStringArray(["Xianxia"]))
	var ally_x1 := _make_unit("ally_x1", PackedStringArray(["Xianxia"]))
	var ally_x2 := _make_unit("ally_x2", PackedStringArray(["Xianxia"]))
	var ally_other := _make_unit("ally_other", PackedStringArray(["Memes"]))
	var allies: Array = [caster, ally_x1, ally_x2, ally_other]

	var ed := _make_stat_bonus_effect_for_allies("Xianxia")
	var handler := AbilityHandler.new()
	var _events: Array = handler.fire(
			[ed], "test_ability", caster, allies, [], 1, null)

	# ally_other had no Xianxia tag → should not receive +10 max_hp.
	if ally_other.max_hp != 100:
		return "ally_other received bonus despite missing Xianxia tag (max_hp=%d)" % ally_other.max_hp
	# ally_x1 + ally_x2 + caster all have Xianxia → all should get +10.
	if ally_x1.max_hp != 110:
		return "ally_x1 didn't get bonus (max_hp=%d, expected 110)" % ally_x1.max_hp
	if ally_x2.max_hp != 110:
		return "ally_x2 didn't get bonus (max_hp=%d, expected 110)" % ally_x2.max_hp
	if caster.max_hp != 110:
		return "caster didn't get bonus (max_hp=%d, expected 110)" % caster.max_hp
	return ""


func _test_theme_filter_keeps_matching_allies() -> String:
	var caster := _make_unit("caster", PackedStringArray(["KMR"]))
	var ally_kmr := _make_unit("ally_kmr", PackedStringArray(["KMR"]))
	var allies: Array = [caster, ally_kmr]

	var ed := _make_stat_bonus_effect_for_allies("KMR")
	var handler := AbilityHandler.new()
	var _events: Array = handler.fire(
			[ed], "test_ability", caster, allies, [], 1, null)

	if ally_kmr.max_hp != 110:
		return "ally_kmr didn't get bonus (max_hp=%d, expected 110)" % ally_kmr.max_hp
	if caster.max_hp != 110:
		return "caster didn't get bonus (max_hp=%d, expected 110)" % caster.max_hp
	return ""


func _test_theme_filter_drops_non_matching_enemies() -> String:
	# Same logic for enemies via condition_target_theme.
	var caster := _make_unit("caster")
	var enemy_yokai := _make_unit("e1", PackedStringArray(["Yokai"]))
	var enemy_other := _make_unit("e2", PackedStringArray(["Memes"]))
	var enemies: Array = [enemy_yokai, enemy_other]

	var ed := AbilityEffectData.new()
	ed.effect = AbilityEffectData.Effect.STAT_BONUS
	ed.target = AbilityEffectData.Target.ALL_ENEMIES
	ed.stat = "hp"
	ed.value = -5  # debuff
	ed.condition_target_theme = "Yokai"

	var handler := AbilityHandler.new()
	var _events: Array = handler.fire(
			[ed], "test_ability", caster, [caster], enemies, 1, null)

	if enemy_other.max_hp != 100:
		return "enemy_other received debuff despite missing Yokai (max_hp=%d)" % enemy_other.max_hp
	if enemy_yokai.max_hp != 95:
		return "enemy_yokai didn't get debuff (max_hp=%d, expected 95)" % enemy_yokai.max_hp
	return ""


func _test_empty_theme_is_noop() -> String:
	# Effect with no theme-filter (empty string) should apply to all targets.
	var caster := _make_unit("caster", PackedStringArray(["Xianxia"]))
	var ally1 := _make_unit("ally1", PackedStringArray(["Yokai"]))
	var ally2 := _make_unit("ally2", PackedStringArray(["Memes"]))
	var allies: Array = [caster, ally1, ally2]

	var ed := _make_stat_bonus_effect_for_allies("")
	var handler := AbilityHandler.new()
	var _events: Array = handler.fire(
			[ed], "test_ability", caster, allies, [], 1, null)

	if caster.max_hp != 110 or ally1.max_hp != 110 or ally2.max_hp != 110:
		return "empty filter dropped allies (caster=%d, ally1=%d, ally2=%d)" \
				% [caster.max_hp, ally1.max_hp, ally2.max_hp]
	return ""
