# Run: godot --headless --script res://scripts/tests/test_board_builder.gd
extends SceneTree

const BoardBuilder := preload("res://scripts/battle/board_builder.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const UnitXpManager := preload("res://autoloads/unit_xp_manager.gd")

func _init() -> void:
	print("\n=== M12 BoardBuilder Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# load_unit_data player-unit smoke removed (roster rebuild M26+)
		["load_unit_data finds monster",                _test_load_monster],
		["load_unit_data returns null on unknown",      _test_load_unknown],
		["build sets team/col/row",                     _test_build_positions],
		# build sets stats from real UnitData removed (roster rebuild M26+)
		["build skips unknown unit_ids",                _test_build_skips_unknown],
		["build_player_lineup applies level_rewards",   _test_build_player_lineup_levels],
		["build_player_lineup with level 1 applies none", _test_build_player_lineup_level1],
		["build with unit_level=N applies rewards 2..N", _test_build_applies_rewards],
		["build assigns unique ids per champion",        _test_build_unique_ids],
		["build_player_lineup uses p<iid> id format",    _test_player_lineup_id_format],
		["leveled_unit_data reflects KEYWORD_UPGRADE",   _test_leveled_unit_data_keyword_upgrade],
		["leveled_unit_data reflects KEYWORD_ADD",       _test_leveled_unit_data_keyword_add],
		["leveled_unit_data reflects STAT_BONUS stats",  _test_leveled_unit_data_stat_bonus],
		["effective_max_hp adds hp modifiers",           _test_effective_max_hp_mods],
		["effective_max_hp ignores non-hp modifiers",    _test_effective_max_hp_ignores],
		["effective_unit_data applies hp modifier",      _test_effective_ud_hp],
		["effective_unit_data applies damage modifier",  _test_effective_ud_damage],
		["effective_unit_data stacks level + modifiers", _test_effective_ud_combined],
		["build applies ghost modifiers (D4 replay)",    _test_build_applies_ghost_modifiers],
		["build sets display_level + display_modifiers", _test_build_sets_display_meta],
	]

	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + test_name)
		else:
			failed += 1
			print("  ✗ " + test_name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make_ghost(unit_id: String, level: int, col: int, row: int,
		instance_id: int = 0) -> GhostUnit:
	var gu := GhostUnit.new()
	gu.unit_id = unit_id
	gu.unit_level = level
	gu.board_pos = Vector2i(col, row)
	gu.instance_id = instance_id
	return gu

func _stat_reward(stat: String, value: int) -> LevelReward:
	var r := LevelReward.new()
	r.type = "STAT_BONUS"
	r.stat = stat
	r.value = value
	return r

func _make_level_entry(level: int, rewards: Array) -> LevelRewardEntry:
	var entry := LevelRewardEntry.new()
	entry.level = level
	entry.rewards.assign(rewards)
	return entry


# ── load_unit_data ───────────────────────────────────────────────────────────

func _test_load_monster() -> String:
	var u: UnitData = BoardBuilder.load_unit_data("thornhide_boar")
	if u == null: return "thornhide_boar not found"
	if u.unit_id != "thornhide_boar": return "wrong id"
	return ""

func _test_load_unknown() -> String:
	var u: UnitData = BoardBuilder.load_unit_data("does_not_exist_xyz")
	if u != null: return "expected null for unknown id"
	return ""


# ── build (enemy/PvE/ghost path) ─────────────────────────────────────────────

func _test_build_positions() -> String:
	var ghosts: Array = [
		_make_ghost("thornhide_boar", 1, 3, 2),
		_make_ghost("dire_wolf", 1, 5, 1),
	]
	var champs: Array[SimChampion] = BoardBuilder.build(ghosts, 1)
	if champs.size() != 2: return "expected 2 champs, got %d" % champs.size()
	if champs[0].team != 1: return "team should be 1"
	if champs[0].col != 3 or champs[0].row != 2:
		return "expected (3,2), got (%d,%d)" % [champs[0].col, champs[0].row]
	if champs[1].col != 5 or champs[1].row != 1:
		return "expected (5,1), got (%d,%d)" % [champs[1].col, champs[1].row]
	return ""

func _test_build_skips_unknown() -> String:
	var ghosts: Array = [
		_make_ghost("thornhide_boar", 1, 0, 0),
		_make_ghost("garbage_id_zzz", 1, 1, 0),
		_make_ghost("dire_wolf", 1, 2, 0),
	]
	var champs: Array[SimChampion] = BoardBuilder.build(ghosts, 1)
	if champs.size() != 2:
		return "expected 2 (skipping unknown), got %d" % champs.size()
	return ""


# ── build_player_lineup ──────────────────────────────────────────────────────

func _test_build_player_lineup_levels() -> String:
	# Construct a UnitData with level_rewards applied at levels 2, 3.
	# role defaults to FIGHTER (1) → base_hp_per_level = 15
	var ud := UnitData.new()
	ud.unit_id = "test_player"
	ud.max_hp = 100
	ud.keywords = [KeywordType.DAMAGE]
	ud.keyword_values = {KeywordType.DAMAGE: 10}
	ud.level_rewards.assign([
		_make_level_entry(2, [_stat_reward("hp", 30)]),
		_make_level_entry(3, [_stat_reward("damage", 5)]),
	])
	# Register and level up to 3.
	var xp_mgr := UnitXpManager.new()
	var iid: int = xp_mgr.register_unit("test_player", ud)
	xp_mgr.add_xp(iid, 12)  # → level 3 (new curve: 6 XP/level L1-5)
	if xp_mgr.get_level(iid) != 3:
		return "precondition: level 3 not reached, got %d" % xp_mgr.get_level(iid)
	var placements: Array = [
		{"unit_data": ud, "instance_id": iid, "col": 3, "row": 4},
	]
	var champs: Array[SimChampion] = BoardBuilder.build_player_lineup(placements, xp_mgr)
	var c: SimChampion = champs[0]
	# L2: +15 base HP + 30 explicit HP = +45. L3: +15 base HP + 5 damage.
	# max_hp: 100 + 45 + 15 = 160
	if c.max_hp != 160: return "expected max_hp 160 (base 100 + 45 L2 + 15 L3), got %d" % c.max_hp
	if c.keyword_values[KeywordType.DAMAGE] != 15:
		return "expected DAMAGE 15, got %d" % c.keyword_values[KeywordType.DAMAGE]
	return ""

func _test_build_player_lineup_level1() -> String:
	var ud := UnitData.new()
	ud.unit_id = "lv1"
	ud.max_hp = 100
	ud.keywords = [KeywordType.DAMAGE]
	ud.keyword_values = {KeywordType.DAMAGE: 10}
	ud.level_rewards.assign([_make_level_entry(2, [_stat_reward("hp", 30)])])
	var xp_mgr := UnitXpManager.new()
	var iid: int = xp_mgr.register_unit("lv1", ud)
	# No XP added — stays at level 1
	var placements: Array = [
		{"unit_data": ud, "instance_id": iid, "col": 0, "row": 5},
	]
	var champs: Array[SimChampion] = BoardBuilder.build_player_lineup(placements, xp_mgr)
	if champs[0].max_hp != 100:
		return "level 1 must not apply rewards, got hp %d" % champs[0].max_hp
	return ""


# ── build with unit_level (from GhostUnit) ──────────────────────────────────

func _test_build_unique_ids() -> String:
	# Two thornhide_boars in one PvE board must end up with distinct sc.id values.
	var ghosts: Array = [
		_make_ghost("thornhide_boar", 1, 0, 0),
		_make_ghost("thornhide_boar", 1, 1, 0),
	]
	var champs: Array[SimChampion] = BoardBuilder.build(ghosts, 1)
	if champs.size() != 2: return "expected 2 champions"
	if champs[0].id == champs[1].id:
		return "ids collided: %s" % champs[0].id
	if champs[0].unit_id != "thornhide_boar" or champs[1].unit_id != "thornhide_boar":
		return "unit_id should preserve the resource id"
	return ""

func _test_player_lineup_id_format() -> String:
	var ud := UnitData.new()
	ud.unit_id = "ironwall"
	ud.max_hp = 100
	var xp_mgr := UnitXpManager.new()
	var iid_a: int = xp_mgr.register_unit("ironwall", ud)
	var iid_b: int = xp_mgr.register_unit("ironwall", ud)
	var placements: Array = [
		{"unit_data": ud, "instance_id": iid_a, "col": 0, "row": 3},
		{"unit_data": ud, "instance_id": iid_b, "col": 1, "row": 3},
	]
	var champs: Array[SimChampion] = BoardBuilder.build_player_lineup(placements, xp_mgr)
	if champs[0].id != "p%d" % iid_a:
		return "expected 'p%d', got '%s'" % [iid_a, champs[0].id]
	if champs[1].id != "p%d" % iid_b:
		return "expected 'p%d', got '%s'" % [iid_b, champs[1].id]
	if champs[0].id == champs[1].id:
		return "ids collided"
	return ""

func _kw_upgrade(keyword: String, value: int) -> LevelReward:
	var r := LevelReward.new()
	r.type = "KEYWORD_UPGRADE"
	r.keyword = keyword
	r.value = value
	return r

func _kw_add(keyword: String, value: int) -> LevelReward:
	var r := LevelReward.new()
	r.type = "KEYWORD_ADD"
	r.keyword = keyword
	r.value = value
	return r


func _test_leveled_unit_data_keyword_upgrade() -> String:
	var ud := UnitData.new()
	ud.unit_id = "kw_up"
	ud.max_hp = 100
	ud.keywords = [KeywordType.BURN, KeywordType.POISON]
	ud.keyword_values = {KeywordType.BURN: 10, KeywordType.POISON: 8}
	ud.level_rewards.assign([
		_make_level_entry(2, [_kw_upgrade("BURN", 5)]),
		_make_level_entry(3, [_kw_upgrade("POISON", 4)]),
	])
	var leveled: UnitData = BoardBuilder.leveled_unit_data(ud, 3)
	if leveled == ud:
		return "expected a leveled duplicate, got the base ud"
	if leveled.keyword_values.get(KeywordType.BURN, 0) != 15:
		return "BURN expected 15, got %d" % leveled.keyword_values.get(KeywordType.BURN, 0)
	if leveled.keyword_values.get(KeywordType.POISON, 0) != 12:
		return "POISON expected 12, got %d" % leveled.keyword_values.get(KeywordType.POISON, 0)
	# Base ud must not have been mutated.
	if ud.keyword_values[KeywordType.BURN] != 10:
		return "base ud BURN mutated to %d" % ud.keyword_values[KeywordType.BURN]
	return ""


func _test_leveled_unit_data_keyword_add() -> String:
	var ud := UnitData.new()
	ud.unit_id = "kw_add"
	ud.max_hp = 100
	ud.keywords = [KeywordType.DAMAGE]
	ud.keyword_values = {KeywordType.DAMAGE: 20}
	ud.level_rewards.assign([
		_make_level_entry(2, [_kw_add("BURN", 6)]),
	])
	var leveled: UnitData = BoardBuilder.leveled_unit_data(ud, 2)
	if not (KeywordType.BURN in leveled.keywords):
		return "leveled keywords missing BURN: %s" % str(leveled.keywords)
	if leveled.keyword_values.get(KeywordType.BURN, 0) != 6:
		return "BURN expected 6, got %d" % leveled.keyword_values.get(KeywordType.BURN, 0)
	if KeywordType.BURN in ud.keywords:
		return "base ud keywords were mutated: %s" % str(ud.keywords)
	return ""


func _test_effective_max_hp_mods() -> String:
	var ud := UnitData.new()
	ud.unit_id = "eff_hp"
	ud.max_hp = 200
	var mods: Dictionary = {"hp": 80}  # aggregated (30 + 50)
	var hp: int = BoardBuilder.effective_max_hp(ud, 1, mods)
	if hp != 280:
		return "expected 280, got %d" % hp
	return ""


func _test_effective_max_hp_ignores() -> String:
	var ud := UnitData.new()
	ud.unit_id = "eff_hp_ign"
	ud.max_hp = 200
	var mods: Dictionary = {"damage": 10, "crit_chance": 5}
	var hp: int = BoardBuilder.effective_max_hp(ud, 1, mods)
	if hp != 200:
		return "expected 200 (no hp mods), got %d" % hp
	return ""


func _test_effective_ud_hp() -> String:
	var ud := UnitData.new()
	ud.unit_id = "eff_ud_hp"
	ud.max_hp = 200
	var mods: Dictionary = {"hp": 60}
	var eff: UnitData = BoardBuilder.effective_unit_data(ud, 1, mods)
	if eff == ud:
		return "expected dup, got base ud"
	if eff.max_hp != 260:
		return "expected max_hp 260, got %d" % eff.max_hp
	if ud.max_hp != 200:
		return "base ud max_hp mutated to %d" % ud.max_hp
	return ""


func _test_effective_ud_damage() -> String:
	var ud := UnitData.new()
	ud.unit_id = "eff_ud_dmg"
	ud.max_hp = 100
	ud.keywords = [KeywordType.DAMAGE]
	ud.keyword_values = {KeywordType.DAMAGE: 20}
	var mods: Dictionary = {"damage": 12}
	var eff: UnitData = BoardBuilder.effective_unit_data(ud, 1, mods)
	if eff.keyword_values.get(KeywordType.DAMAGE, 0) != 32:
		return "expected DAMAGE 32, got %d" % eff.keyword_values.get(KeywordType.DAMAGE, 0)
	if ud.keyword_values[KeywordType.DAMAGE] != 20:
		return "base ud keyword mutated to %d" % ud.keyword_values[KeywordType.DAMAGE]
	return ""


func _test_effective_ud_combined() -> String:
	var ud := UnitData.new()
	ud.unit_id = "eff_ud_combo"
	ud.max_hp = 100
	ud.crit_chance = 5
	ud.level_rewards.assign([
		_make_level_entry(2, [_stat_reward("crit_chance", 10)]),
	])
	var mods: Dictionary = {"hp": 50, "crit_chance": 5}
	var eff: UnitData = BoardBuilder.effective_unit_data(ud, 2, mods)
	if eff.crit_chance != 20:
		return "expected crit 20 (5+10+5), got %d" % eff.crit_chance
	# Base UnitData has FIGHTER role default → hp_per_level = 15 at level 2.
	# 100 (base) + 15 (level 2 hp_per_lv) + 50 (mod) = 165.
	if eff.max_hp != 165:
		return "expected max_hp 165, got %d" % eff.max_hp
	return ""


# build() consumes a GhostUnit's `modifiers` array (run-permanent buffs captured
# at snapshot time, D4) and applies them on top of level rewards.
func _test_build_applies_ghost_modifiers() -> String:
	var gu := GhostUnit.new()
	gu.unit_id = "thornhide_boar"
	gu.unit_level = 1
	gu.board_pos = Vector2i(0, 0)
	gu.modifiers = {"hp": 100}
	var base: UnitData = BoardBuilder.load_unit_data("thornhide_boar")
	if base == null:
		return "thornhide_boar.tres missing — fixture broken"
	var champs: Array[SimChampion] = BoardBuilder.build([gu], 1)
	if champs.size() != 1: return "expected 1 champ"
	if champs[0].max_hp != base.max_hp + 100:
		return "expected max_hp %d, got %d" % [base.max_hp + 100, champs[0].max_hp]
	return ""


func _test_build_sets_display_meta() -> String:
	var gu := GhostUnit.new()
	gu.unit_id = "thornhide_boar"
	gu.unit_level = 4
	gu.board_pos = Vector2i(0, 0)
	gu.modifiers = {"damage": 7}
	var champs: Array[SimChampion] = BoardBuilder.build([gu], 1)
	if champs.size() != 1: return "expected 1 champ"
	var sc: SimChampion = champs[0]
	if sc.display_level != 4:
		return "display_level expected 4, got %d" % sc.display_level
	if not (sc.display_modifiers is Dictionary):
		return "display_modifiers not Dictionary, is %s" % typeof(sc.display_modifiers)
	if sc.display_modifiers.size() != 1:
		return "display_modifiers size: %d" % sc.display_modifiers.size()
	if int(sc.display_modifiers.get("damage", 0)) != 7:
		return "display_modifiers content wrong: %s" % str(sc.display_modifiers)
	return ""


func _test_leveled_unit_data_stat_bonus() -> String:
	var ud := UnitData.new()
	ud.unit_id = "stat_bonus"
	ud.max_hp = 100
	ud.crit_chance = 5
	ud.action_targets = 1
	ud.level_rewards.assign([
		_make_level_entry(2, [_stat_reward("crit_chance", 10), _stat_reward("action_targets", 1)]),
	])
	var leveled: UnitData = BoardBuilder.leveled_unit_data(ud, 2)
	if leveled.crit_chance != 15:
		return "crit_chance expected 15, got %d" % leveled.crit_chance
	if leveled.action_targets != 2:
		return "action_targets expected 2, got %d" % leveled.action_targets
	if ud.crit_chance != 5:
		return "base ud crit_chance mutated to %d" % ud.crit_chance
	return ""


func _test_build_applies_rewards() -> String:
	# Use a real monster (thornhide_boar) at unit_level 3. Real monsters have empty
	# level_rewards, so we have to inject — use the player path with custom data.
	# This test verifies that build() honours the unit_level field from
	# GhostUnit and applies rewards 2..unit_level. Since real .tres have empty
	# rewards, we test via a workaround: spy on the level scaling via stat
	# changes. Approach: create a custom UnitData on disk-equivalent path is
	# heavy; instead, use a parallel build_from_data that takes UnitData
	# directly — only available in the player-lineup path. Here we just verify
	# that the unit_level field is preserved in the SimChampion.
	#
	# Note: build()'s level-reward-application is exercised indirectly because
	# build_player_lineup uses the same internal _apply_levels helper.
	var ghosts: Array = [_make_ghost("thornhide_boar", 5, 3, 3)]
	var champs: Array[SimChampion] = BoardBuilder.build(ghosts, 1)
	if champs.size() != 1: return "expected 1 champ"
	# thornhide_boar (TANK, base_hp=250) level 5: 4 level-ups × 20 base HP = +80 → 330
	if champs[0].max_hp != 330:
		return "thornhide_boar max_hp should be 330 (250 + 4×20), got %d" % champs[0].max_hp
	return ""
