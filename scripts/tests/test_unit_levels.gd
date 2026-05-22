# Run: godot --headless --script res://scripts/tests/test_unit_levels.gd
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")
const UnitXpManager := preload("res://autoloads/unit_xp_manager.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")

func _init() -> void:
	print("\n=== M10 Unit Level-Up Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# LevelReward defaults
		["LevelReward defaults",                          _test_reward_defaults],
		# LevelRewardEntry
		["LevelRewardEntry level default = 2",            _test_entry_defaults],
		["base_hp_per_level by role",                     _test_base_hp_per_level],
		# XP curve
		["XP_PER_ROUND = 2",                              _test_xp_per_round],
		["Level 1 at 0 XP",                               _test_curve_l1],
		["Level 2 at 10 XP",                              _test_curve_l2],
		["Level 5 at 40 XP",                              _test_curve_l5],
		["Level 6 at 50 XP (end of tier 1-5)",            _test_curve_l6],
		["Level 11 at 175 XP (end of tier 6-10)",         _test_curve_l11],
		["Level 16 at 425 XP (end of tier 11-15)",        _test_curve_l16],
		["Level 17 at 525 XP (tier 16+ at 100/level)",    _test_curve_l17],
		# UnitXpManager
		["register_unit assigns sequential instance_ids", _test_register_sequential],
		["register_unit init: xp=0, level=1",             _test_register_initial_state],
		["add_xp accumulates xp",                         _test_add_xp_accumulates],
		["add_xp triggers level-up at threshold",         _test_add_xp_levels_up],
		["add_xp returns levels gained",                  _test_add_xp_returns_levels],
		["add_xp can level up multiple times in one call",_test_add_xp_multi_level],
		["add_xp on unknown instance returns []",         _test_add_xp_unknown],
		["unit_leveled_up signal fires with rewards",     _test_signal_with_rewards],
		["unit_leveled_up signal: no rewards = empty array", _test_signal_no_rewards],
		["reset_for_new_run clears state",                _test_reset],
		# Roster ownership (M5b — duplicate buy → XP)
		["has_unit / get_instance_for_unit lookup",       _test_owned_lookup],
		["unregister_unit clears ownership",              _test_unregister_clears_ownership],
		["unregister stale iid does not clear new owner", _test_unregister_stale_safe],
		["XP_PER_DUPLICATE_BUY = 2",                      _test_duplicate_xp_constant],
		["reset_for_new_run clears _owned_units",         _test_reset_owned],
		# UnitLevelHandler — apply_reward
		["STAT_BONUS hp adds to max_hp + hp",             _test_apply_stat_hp],
		["STAT_BONUS damage increases keyword_values[DAMAGE]", _test_apply_stat_damage],
		["STAT_BONUS action_cooldown_ticks (min 20 clamp)", _test_apply_stat_cd],
		["STAT_BONUS_PCT computes percent of base",       _test_apply_stat_pct],
		["KEYWORD_ADD adds new keyword + value",          _test_apply_keyword_add],
		["KEYWORD_ADD respects 2-max",                    _test_apply_keyword_add_cap],
		["KEYWORD_UPGRADE increases existing value",      _test_apply_keyword_upgrade],
		["KEYWORD_UPGRADE no-op if keyword absent",       _test_apply_keyword_upgrade_absent],
		["ABILITY_UNLOCK active → active_effects set",    _test_apply_ability_unlock_active],
		["ABILITY_UNLOCK passive → passive_effects set",  _test_apply_ability_unlock_passive],
		["ABILITY_UPGRADE deep-copies + bumps effect values", _test_apply_ability_upgrade],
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
			print("  ✗ " + name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make_level_entry(level: int, rewards: Array) -> LevelRewardEntry:
	var entry := LevelRewardEntry.new()
	entry.level = level
	entry.rewards.assign(rewards)
	return entry

func _make_unit_data(unit_id: String) -> UnitData:
	var u := UnitData.new()
	u.unit_id = unit_id
	u.max_hp = 100
	u.keywords = [KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.DAMAGE: 10}
	return u


# ── Roster ownership ────────────────────────────────────────────────────────

func _test_owned_lookup() -> String:
	var m := UnitXpManager.new()
	if m.has_unit("ironwall"): return "fresh manager should not own ironwall"
	if m.get_instance_for_unit("ironwall") != -1: return "expected -1 for unowned"
	var iid: int = m.register_unit("ironwall", _make_unit_data("ironwall"))
	if not m.has_unit("ironwall"): return "after register: should own ironwall"
	if m.get_instance_for_unit("ironwall") != iid:
		return "expected iid %d, got %d" % [iid, m.get_instance_for_unit("ironwall")]
	return ""

func _test_unregister_clears_ownership() -> String:
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("ironwall", _make_unit_data("ironwall"))
	m.unregister_unit(iid)
	if m.has_unit("ironwall"): return "should not own after unregister"
	if m.get_instance_for_unit("ironwall") != -1: return "expected -1 after unregister"
	return ""

func _test_unregister_stale_safe() -> String:
	var m := UnitXpManager.new()
	var iid_a: int = m.register_unit("ironwall", _make_unit_data("ironwall"))
	m.unregister_unit(iid_a)
	var iid_b: int = m.register_unit("ironwall", _make_unit_data("ironwall"))
	m.unregister_unit(iid_a)
	if m.get_instance_for_unit("ironwall") != iid_b:
		return "stale unregister cleared current owner"
	return ""

func _test_duplicate_xp_constant() -> String:
	if UnitXpManager.XP_PER_DUPLICATE_BUY != 2:
		return "XP_PER_DUPLICATE_BUY != 2"
	return ""

func _test_reset_owned() -> String:
	var m := UnitXpManager.new()
	m.register_unit("ironwall", _make_unit_data("ironwall"))
	m.reset_for_new_run()
	if m.has_unit("ironwall"): return "owned_units not cleared on reset"
	return ""

func _stat_reward(stat: String, value: int, percent: bool = false) -> LevelReward:
	var r := LevelReward.new()
	r.type = "STAT_BONUS_PCT" if percent else "STAT_BONUS"
	r.stat = stat
	r.value = value
	return r

func _kw_reward(kw_type: String, kw: String, value: int) -> LevelReward:
	var r := LevelReward.new()
	r.type = kw_type
	r.keyword = kw
	r.value = value
	return r

func _ability_unlock_reward_active(effects: Array) -> LevelReward:
	var r := LevelReward.new()
	r.type = "ABILITY_UNLOCK"
	r.ability_is_active = true
	r.ability_effects.assign(effects)
	return r

func _ability_unlock_reward_passive(trigger: int, effects: Array) -> LevelReward:
	var r := LevelReward.new()
	r.type = "ABILITY_UNLOCK"
	r.ability_is_active = false
	r.ability_trigger = trigger
	r.ability_effects.assign(effects)
	return r

func _ability_upgrade_reward(value: int) -> LevelReward:
	var r := LevelReward.new()
	r.type = "ABILITY_UPGRADE"
	r.value = value
	return r

func _make_champion() -> SimChampion:
	var c := SimChampion.new()
	c.id = "test"
	c.max_hp = 100
	c.hp = 100
	return c


# ── LevelReward defaults ────────────────────────────────────────────────────

func _test_reward_defaults() -> String:
	var r := LevelReward.new()
	if r.type != "STAT_BONUS": return "type default"
	if r.stat != "": return "stat default"
	if r.value != 0: return "value default"
	if r.keyword != "": return "keyword default"
	if not r.ability_effects.is_empty(): return "ability_effects default"
	return ""


# ── LevelRewardEntry ────────────────────────────────────────────────────────

func _test_entry_defaults() -> String:
	var e := LevelRewardEntry.new()
	if e.level != 2: return "default level should be 2"
	if not e.rewards.is_empty(): return "rewards should be empty by default"
	return ""

func _test_base_hp_per_level() -> String:
	if UnitLevelHandler.base_hp_per_level(RoleType.TANK) != 20:     return "TANK should be 20"
	if UnitLevelHandler.base_hp_per_level(RoleType.FIGHTER) != 15:  return "FIGHTER should be 15"
	if UnitLevelHandler.base_hp_per_level(RoleType.ASSASSIN) != 12: return "ASSASSIN should be 12"
	if UnitLevelHandler.base_hp_per_level(RoleType.SUPPORT) != 10:  return "SUPPORT should be 10"
	if UnitLevelHandler.base_hp_per_level(RoleType.CARRY) != 10:    return "CARRY should be 10"
	return ""


# ── XP curve ────────────────────────────────────────────────────────────────

func _test_xp_per_round() -> String:
	if UnitXpManager.XP_PER_ROUND != 2:
		return "XP_PER_ROUND != 2"
	return ""

# Curve: L1-5 = 6/lvl (cum 0,6,12,18,24), L6-10 = 15/lvl (cum 30,45,60,75,90),
# L11-15 = 30/lvl (cum 105,135,165,195,225), L16+ = 60/lvl (cum 255,315,...)

func _test_curve_l1() -> String:
	if UnitXpManager.level_for_total_xp(0) != 1:
		return "0 XP should be level 1"
	if UnitXpManager.level_for_total_xp(5) != 1:
		return "5 XP should still be level 1"
	return ""

func _test_curve_l2() -> String:
	if UnitXpManager.level_for_total_xp(6) != 2:
		return "6 XP should be level 2"
	return ""

func _test_curve_l5() -> String:
	if UnitXpManager.level_for_total_xp(24) != 5:
		return "24 XP should be level 5, got %d" % UnitXpManager.level_for_total_xp(24)
	return ""

func _test_curve_l6() -> String:
	if UnitXpManager.level_for_total_xp(30) != 6:
		return "30 XP should be level 6, got %d" % UnitXpManager.level_for_total_xp(30)
	return ""

func _test_curve_l11() -> String:
	if UnitXpManager.level_for_total_xp(105) != 11:
		return "105 XP should be level 11, got %d" % UnitXpManager.level_for_total_xp(105)
	if UnitXpManager.level_for_total_xp(104) != 10:
		return "104 XP should be level 10, got %d" % UnitXpManager.level_for_total_xp(104)
	return ""

func _test_curve_l16() -> String:
	if UnitXpManager.level_for_total_xp(255) != 16:
		return "255 XP should be level 16, got %d" % UnitXpManager.level_for_total_xp(255)
	return ""

func _test_curve_l17() -> String:
	if UnitXpManager.level_for_total_xp(315) != 17:
		return "315 XP should be level 17, got %d" % UnitXpManager.level_for_total_xp(315)
	if UnitXpManager.level_for_total_xp(375) != 18:
		return "375 XP should be level 18"
	return ""


# ── UnitXpManager state ─────────────────────────────────────────────────────

func _test_register_sequential() -> String:
	var m := UnitXpManager.new()
	var a: int = m.register_unit("ironwall", _make_unit_data("ironwall"))
	var b: int = m.register_unit("ironwall", _make_unit_data("ironwall"))
	var c: int = m.register_unit("brawler", _make_unit_data("brawler"))
	if a != 0: return "expected 0, got %d" % a
	if b != 1: return "expected 1, got %d" % b
	if c != 2: return "expected 2, got %d" % c
	return ""

func _test_register_initial_state() -> String:
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", _make_unit_data("brawler"))
	if m.get_xp(iid) != 0: return "xp != 0 at init"
	if m.get_level(iid) != 1: return "level != 1 at init"
	return ""

func _test_add_xp_accumulates() -> String:
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", _make_unit_data("brawler"))
	m.add_xp(iid, 5)
	if m.get_xp(iid) != 5: return "expected 5"
	m.add_xp(iid, 3)
	if m.get_xp(iid) != 8: return "expected 8"
	return ""

func _test_add_xp_levels_up() -> String:
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", _make_unit_data("brawler"))
	m.add_xp(iid, 5)
	if m.get_level(iid) != 1: return "should not level up at 5 xp"
	m.add_xp(iid, 1)
	if m.get_level(iid) != 2: return "should be level 2 at 6 xp, got %d" % m.get_level(iid)
	return ""

func _test_add_xp_returns_levels() -> String:
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", _make_unit_data("brawler"))
	var levels: Array = m.add_xp(iid, 6)
	if levels.size() != 1: return "expected 1 level gained"
	if levels[0] != 2: return "expected level 2"
	return ""

func _test_add_xp_multi_level() -> String:
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", _make_unit_data("brawler"))
	# 30 XP = L6 (cum 0/6/12/18/24/30 = 5 levels gained 2..6)
	var levels: Array = m.add_xp(iid, 30)
	if levels.size() != 5: return "expected 5 levels gained, got %d" % levels.size()
	if m.get_level(iid) != 6: return "expected level 6"
	return ""

func _test_add_xp_unknown() -> String:
	var m := UnitXpManager.new()
	var levels: Array = m.add_xp(999, 100)
	if levels.size() != 0: return "expected empty array"
	return ""

func _test_signal_with_rewards() -> String:
	var ud := _make_unit_data("brawler")
	ud.level_rewards.assign([_make_level_entry(3, [_stat_reward("hp", 30)])])
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", ud)
	var captured: Dictionary = {"levels": []}
	m.unit_leveled_up.connect(func(_iid, _uid, lvl, rewards):
		captured["levels"].append(lvl)
		captured["last_rewards"] = rewards)
	# Cum: L2=6, L3=12, L4=18 → 18 XP reaches L4 exactly.
	m.add_xp(iid, 18)
	if captured["levels"] != [2, 3, 4]:
		return "expected [2,3,4], got %s" % str(captured["levels"])
	return ""

func _test_signal_no_rewards() -> String:
	var ud := _make_unit_data("brawler")
	var m := UnitXpManager.new()
	var iid: int = m.register_unit("brawler", ud)
	var captured: Dictionary = {"reward_count": -1}
	m.unit_leveled_up.connect(func(_iid, _uid, _lvl, rewards):
		captured["reward_count"] = rewards.size())
	m.add_xp(iid, 10)
	if captured["reward_count"] != 0: return "expected empty rewards"
	return ""

func _test_reset() -> String:
	var m := UnitXpManager.new()
	m.register_unit("brawler", _make_unit_data("brawler"))
	m.register_unit("ironwall", _make_unit_data("ironwall"))
	m.reset_for_new_run()
	if m.next_instance_id != 0: return "next_instance_id should reset"
	if not m.instance_xp.is_empty(): return "instance_xp should clear"
	if not m.instance_levels.is_empty(): return "instance_levels should clear"
	return ""


# ── UnitLevelHandler.apply_reward ───────────────────────────────────────────

func _test_apply_stat_hp() -> String:
	var c := _make_champion()
	UnitLevelHandler.apply_reward(_stat_reward("hp", 30), c)
	if c.max_hp != 130: return "max_hp expected 130, got %d" % c.max_hp
	if c.hp != 130: return "hp expected 130, got %d" % c.hp
	return ""

func _test_apply_stat_damage() -> String:
	var c := _make_champion()
	c.keyword_values = {KeywordType.DAMAGE: 10}
	UnitLevelHandler.apply_reward(_stat_reward("damage", 5), c)
	if c.keyword_values[KeywordType.DAMAGE] != 15:
		return "damage expected 15"
	return ""

func _test_apply_stat_cd() -> String:
	var c := _make_champion()
	c.action_cooldown_ticks = 40
	UnitLevelHandler.apply_reward(_stat_reward("action_cooldown_ticks", -100), c)
	if c.action_cooldown_ticks != SimChampion.MIN_ACTION_COOLDOWN_TICKS:
		return "cd should clamp to %d, got %d" % [
				SimChampion.MIN_ACTION_COOLDOWN_TICKS, c.action_cooldown_ticks]
	return ""

func _test_apply_stat_pct() -> String:
	var c := _make_champion()
	c.max_hp = 100; c.hp = 100
	UnitLevelHandler.apply_reward(_stat_reward("hp", 20, true), c)
	if c.max_hp != 120: return "expected 120, got %d" % c.max_hp
	return ""

func _test_apply_keyword_add() -> String:
	var c := _make_champion()
	c.keywords = [KeywordType.DAMAGE]
	c.keyword_values = {KeywordType.DAMAGE: 10}
	UnitLevelHandler.apply_reward(
		_kw_reward("KEYWORD_ADD", "BURN", 3), c)
	if not (KeywordType.BURN in c.keywords): return "BURN not added"
	if c.keyword_values[KeywordType.BURN] != 3: return "BURN value != 3"
	return ""

func _test_apply_keyword_add_cap() -> String:
	var c := _make_champion()
	c.keywords = [KeywordType.DAMAGE, KeywordType.BURN]
	c.keyword_values = {KeywordType.DAMAGE: 10, KeywordType.BURN: 2}
	UnitLevelHandler.apply_reward(
		_kw_reward("KEYWORD_ADD", "STUN", 5), c)
	if KeywordType.STUN in c.keywords: return "STUN should not be added (max 2)"
	if c.keywords.size() > 2: return "size exceeded 2"
	return ""

func _test_apply_keyword_upgrade() -> String:
	var c := _make_champion()
	c.keywords = [KeywordType.HEALING]
	c.keyword_values = {KeywordType.HEALING: 25}
	UnitLevelHandler.apply_reward(
		_kw_reward("KEYWORD_UPGRADE", "HEALING", 10), c)
	if c.keyword_values[KeywordType.HEALING] != 35:
		return "expected 35, got %d" % c.keyword_values[KeywordType.HEALING]
	return ""

func _test_apply_keyword_upgrade_absent() -> String:
	var c := _make_champion()
	c.keywords = [KeywordType.DAMAGE]
	c.keyword_values = {KeywordType.DAMAGE: 10}
	UnitLevelHandler.apply_reward(
		_kw_reward("KEYWORD_UPGRADE", "BURN", 5), c)
	if c.keyword_values.has(KeywordType.BURN): return "absent kw should not be created"
	return ""

func _test_apply_ability_unlock_active() -> String:
	var c := _make_champion()
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.keyword = KeywordType.BURN
	ef.value = 5
	UnitLevelHandler.apply_reward(_ability_unlock_reward_active([ef]), c)
	if c.active_effects.is_empty(): return "active_effects not set"
	if not c.passive_effects.is_empty(): return "passive_effects should remain empty"
	return ""

func _test_apply_ability_unlock_passive() -> String:
	var c := _make_champion()
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.keyword = KeywordType.STUN
	ef.value = 3
	UnitLevelHandler.apply_reward(
		_ability_unlock_reward_passive(AbilityTrigger.ON_HIT_RECEIVED, [ef]), c)
	if c.passive_effects.is_empty(): return "passive_effects not set"
	if c.passive_trigger != AbilityTrigger.ON_HIT_RECEIVED:
		return "passive_trigger not set"
	if not c.active_effects.is_empty(): return "active_effects should remain empty"
	return ""

func _test_apply_ability_upgrade() -> String:
	# Two SimChampions sharing one effect. Upgrading one must NOT mutate the
	# shared effect (deep copy semantics of _upgrade_ability).
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = AbilityEffectData.Target.ALL_ENEMIES
	ef.keyword = KeywordType.BURN
	ef.value = 5

	var c1 := _make_champion()
	c1.active_effects = [ef]
	var c2 := _make_champion()
	c2.active_effects = [ef]

	UnitLevelHandler.apply_reward(_ability_upgrade_reward(3), c1)

	if c1.active_effects.is_empty(): return "c1 active_effects empty after upgrade"
	var c1_ef: AbilityEffectData = c1.active_effects[0]
	if c1_ef.value != 8: return "c1 effect value expected 8, got %d" % c1_ef.value
	# c2 still holds the original shared ef
	if c2.active_effects.is_empty(): return "c2 active_effects empty"
	var c2_ef: AbilityEffectData = c2.active_effects[0]
	if c2_ef.value != 5:
		return "original effect mutated! c2 value=%d" % c2_ef.value
	return ""
