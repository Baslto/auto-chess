# Run: godot --headless --script res://scripts/tests/test_monsters_beasts.gd
#
# Iteration 1 of the M65 Monster-Roster-Rework (Bazaar Phase 6).
# Validates the 11 new Beasts monsters across all 5 tiers.
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const MONSTER_DIR := "res://data/monsters/"
const THEME := "beasts"

const TIER_1_IDS := ["dire_wolf", "thornhide_boar", "carrion_crow"]
const TIER_2_IDS := ["alpha_wolf", "spike_boar", "venomfang_serpent"]
const TIER_3_IDS := ["pack_alpha", "direhorn"]
const TIER_4_IDS := ["bone_devourer", "forest_warden"]
const TIER_5_IDS := ["primal_titan"]

const VALID_KEYWORDS: Array[int] = [
	KeywordType.DAMAGE, KeywordType.BURN, KeywordType.POISON,
	KeywordType.STUN, KeywordType.SLOW,
	KeywordType.HEALING, KeywordType.HASTE, KeywordType.SHIELD,
]

# Tier stat ranges (per design/monsters.md §Stat-Richtwerte).
# Loose bounds — exact stats are tuning constants.
const HP_RANGES := {
	1: {RoleType.TANK: [220, 280], RoleType.FIGHTER: [170, 210], RoleType.CARRY: [150, 180], RoleType.SUPPORT: [180, 220], RoleType.ASSASSIN: [155, 195]},
	2: {RoleType.TANK: [440, 520], RoleType.FIGHTER: [350, 420], RoleType.CARRY: [290, 340], RoleType.SUPPORT: [360, 420], RoleType.ASSASSIN: [290, 335]},
	3: {RoleType.TANK: [720, 840], RoleType.FIGHTER: [640, 730], RoleType.CARRY: [540, 610], RoleType.SUPPORT: [660, 720], RoleType.ASSASSIN: [570, 630]},
	4: {RoleType.TANK: [1150, 1380], RoleType.FIGHTER: [920, 1060], RoleType.CARRY: [810, 920], RoleType.SUPPORT: [960, 1060], RoleType.ASSASSIN: [850, 945]},
	5: {RoleType.TANK: [1750, 2100], RoleType.FIGHTER: [1400, 1620], RoleType.CARRY: [1200, 1400], RoleType.SUPPORT: [1450, 1620], RoleType.ASSASSIN: [1280, 1450]},
}


func _init() -> void:
	print("\n=== M65 Iter 1: Beasts Roster Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster integrity
		["all 11 beast .tres files load", _test_all_load],
		["roster counts: T1=3, T2=3, T3=2, T4=2, T5=1", _test_tier_counts],
		["unit_id matches filename", _test_unit_id_matches_filename],
		["display_name non-empty", _test_display_name],
		["cost = 0", _test_cost_zero],
		["rarity = -1", _test_rarity_neg_one],
		["level_rewards empty", _test_level_rewards_empty],
		# Theme tags
		["all monsters have 'beasts' theme", _test_theme_beasts],
		# Stats
		["max_hp within tier × role range", _test_hp_in_range],
		["attack_range, cooldown, base_threat positive", _test_stats_positive],
		["role is valid (0-4)", _test_roles_valid],
		# Keywords
		["keywords array 1-2 entries", _test_keyword_count],
		["keywords are valid enum values", _test_keywords_valid],
		["each keyword has a positive value", _test_keyword_values_complete],
		# Abilities by tier
		["T1 monsters have no abilities", _test_tier1_no_abilities],
		["T2+ monsters have a passive", _test_tier2plus_have_passive],
		["T3+ monsters have a passive AND an active", _test_tier3plus_have_both],
		["mana_cost invariant (active non-empty ⇔ cost > 0)", _test_mana_cost_invariant],
		["passive effects well-formed", _test_passive_well_formed],
		["active effects well-formed", _test_active_well_formed],
		# Tier 5 signature
		["primal_titan stats + signature", _test_primal_titan_signature],
		# Spot checks
		["dire_wolf: T1 FIGHTER baseline", _test_spot_dire_wolf],
		["alpha_wolf: T2 ON_KILL self-buff", _test_spot_alpha_wolf],
		["spike_boar: T2 ON_HIT_RECEIVED retaliate STUN", _test_spot_spike_boar],
		["venomfang_serpent: T2 cross-tag eldritch + POISON", _test_spot_venomfang],
		["pack_alpha: T3 ally-theme buff via active", _test_spot_pack_alpha],
		["bone_devourer: T4 multi-effect passive", _test_spot_bone_devourer],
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


# ── Helpers ─────────────────────────────────────────────────────────────────

func _all_ids() -> Array:
	var out: Array = []
	out.append_array(TIER_1_IDS)
	out.append_array(TIER_2_IDS)
	out.append_array(TIER_3_IDS)
	out.append_array(TIER_4_IDS)
	out.append_array(TIER_5_IDS)
	return out

func _tier_of(id: String) -> int:
	if id in TIER_1_IDS: return 1
	if id in TIER_2_IDS: return 2
	if id in TIER_3_IDS: return 3
	if id in TIER_4_IDS: return 4
	if id in TIER_5_IDS: return 5
	return -1

func _load(id: String) -> UnitData:
	return ResourceLoader.load(MONSTER_DIR + id + ".tres")

func _all_monsters() -> Array:
	var out: Array = []
	for id in _all_ids():
		var u := _load(id)
		if u != null:
			out.append(u)
	return out


# ── Roster integrity ────────────────────────────────────────────────────────

func _test_all_load() -> String:
	for id in _all_ids():
		var u := _load(id)
		if u == null:
			return "%s did not load" % id
	return ""

func _test_tier_counts() -> String:
	if TIER_1_IDS.size() != 3: return "T1 size %d != 3" % TIER_1_IDS.size()
	if TIER_2_IDS.size() != 3: return "T2 size %d != 3" % TIER_2_IDS.size()
	if TIER_3_IDS.size() != 2: return "T3 size %d != 2" % TIER_3_IDS.size()
	if TIER_4_IDS.size() != 2: return "T4 size %d != 2" % TIER_4_IDS.size()
	if TIER_5_IDS.size() != 1: return "T5 size %d != 1" % TIER_5_IDS.size()
	if _all_ids().size() != 11: return "total %d != 11" % _all_ids().size()
	return ""

func _test_unit_id_matches_filename() -> String:
	for id in _all_ids():
		var u := _load(id)
		if u.unit_id != id:
			return "%s: unit_id is '%s'" % [id, u.unit_id]
	return ""

func _test_display_name() -> String:
	for u in _all_monsters():
		if u.display_name.is_empty():
			return "%s has empty display_name" % u.unit_id
	return ""

func _test_cost_zero() -> String:
	for u in _all_monsters():
		if u.cost != 0:
			return "%s cost=%d" % [u.unit_id, u.cost]
	return ""

func _test_rarity_neg_one() -> String:
	for u in _all_monsters():
		if u.rarity != -1:
			return "%s rarity=%d" % [u.unit_id, u.rarity]
	return ""

func _test_level_rewards_empty() -> String:
	for u in _all_monsters():
		if not u.level_rewards.is_empty():
			return "%s has %d level_rewards" % [u.unit_id, u.level_rewards.size()]
	return ""


# ── Theme tags ──────────────────────────────────────────────────────────────

func _test_theme_beasts() -> String:
	for u in _all_monsters():
		var themes: PackedStringArray = u.themes
		if not (THEME in themes):
			return "%s missing 'beasts' theme (themes=%s)" % [u.unit_id, str(themes)]
	return ""


# ── Stats ───────────────────────────────────────────────────────────────────

func _test_hp_in_range() -> String:
	for u in _all_monsters():
		var tier: int = _tier_of(u.unit_id)
		var role: int = u.role
		var rng: Array = HP_RANGES[tier][role]
		if u.max_hp < rng[0] or u.max_hp > rng[1]:
			return "%s (T%d %s): hp=%d outside [%d, %d]" \
				% [u.unit_id, tier, _role_name(role), u.max_hp, rng[0], rng[1]]
	return ""

func _role_name(r: int) -> String:
	match r:
		RoleType.TANK: return "TANK"
		RoleType.FIGHTER: return "FIGHTER"
		RoleType.CARRY: return "CARRY"
		RoleType.SUPPORT: return "SUPPORT"
		RoleType.ASSASSIN: return "ASSASSIN"
	return "?"

func _test_stats_positive() -> String:
	for u in _all_monsters():
		if u.max_hp <= 0:
			return "%s: max_hp=%d ≤ 0" % [u.unit_id, u.max_hp]
		if u.attack_range < 1:
			return "%s: attack_range=%d < 1" % [u.unit_id, u.attack_range]
		var cd_eff: int = u.effective_cooldown_ticks()
		if cd_eff <= 0:
			return "%s: cd=%d ≤ 0" % [u.unit_id, cd_eff]
		if u.base_threat <= 0:
			return "%s: base_threat=%d ≤ 0" % [u.unit_id, u.base_threat]
	return ""

func _test_roles_valid() -> String:
	for u in _all_monsters():
		if u.role < RoleType.TANK or u.role > RoleType.ASSASSIN:
			return "%s: role=%d out of range" % [u.unit_id, u.role]
	return ""


# ── Keywords ────────────────────────────────────────────────────────────────

func _test_keyword_count() -> String:
	for u in _all_monsters():
		if u.keywords.is_empty() or u.keywords.size() > 2:
			return "%s has %d keywords" % [u.unit_id, u.keywords.size()]
	return ""

func _test_keywords_valid() -> String:
	for u in _all_monsters():
		for kw in u.keywords:
			if not (kw in VALID_KEYWORDS):
				return "%s: keyword %d not in valid enum" % [u.unit_id, kw]
	return ""

func _test_keyword_values_complete() -> String:
	for u in _all_monsters():
		for kw in u.keywords:
			if not u.keyword_values.has(kw):
				return "%s: keyword %d missing value" % [u.unit_id, kw]
			if int(u.keyword_values[kw]) <= 0:
				return "%s: keyword %d value=%d ≤ 0" \
					% [u.unit_id, kw, u.keyword_values[kw]]
	return ""


# ── Abilities by tier ───────────────────────────────────────────────────────

func _test_tier1_no_abilities() -> String:
	for id in TIER_1_IDS:
		var u := _load(id)
		if not u.passive_effects.is_empty():
			return "%s (T1) should have no passive" % id
		if not u.active_effects.is_empty():
			return "%s (T1) should have no active" % id
	return ""

func _test_tier2plus_have_passive() -> String:
	for id in TIER_2_IDS + TIER_3_IDS + TIER_4_IDS + TIER_5_IDS:
		var u := _load(id)
		if u.passive_effects.is_empty():
			return "%s should have a passive" % id
		if u.passive_trigger < 0:
			return "%s has passive_effects but no trigger" % id
	return ""

func _test_tier3plus_have_both() -> String:
	for id in TIER_3_IDS + TIER_4_IDS + TIER_5_IDS:
		var u := _load(id)
		if u.passive_effects.is_empty():
			return "%s should have a passive" % id
		if u.active_effects.is_empty():
			return "%s should have an active" % id
		if u.mana_cost <= 0:
			return "%s has active but mana_cost=%d" % [id, u.mana_cost]
	return ""

func _test_mana_cost_invariant() -> String:
	for u in _all_monsters():
		var has_active: bool = not u.active_effects.is_empty()
		var has_cost: bool = u.mana_cost > 0
		if has_active != has_cost:
			return "%s: active=%s, mana_cost=%d" \
				% [u.unit_id, str(has_active), u.mana_cost]
	return ""

func _test_passive_well_formed() -> String:
	for u in _all_monsters():
		if u.passive_effects.is_empty():
			continue
		for ef_res in u.passive_effects:
			var ef: AbilityEffectData = ef_res
			if ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and ef.keyword < 0:
				return "%s passive KEYWORD_APPLY missing keyword" % u.unit_id
	return ""

func _test_active_well_formed() -> String:
	for u in _all_monsters():
		if u.active_effects.is_empty():
			continue
		for ef_res in u.active_effects:
			var ef: AbilityEffectData = ef_res
			if ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and ef.keyword < 0:
				return "%s active KEYWORD_APPLY missing keyword" % u.unit_id
	return ""


# ── Tier 5 signature ────────────────────────────────────────────────────────

func _test_primal_titan_signature() -> String:
	var u := _load("primal_titan")
	if u == null: return "primal_titan did not load"
	if u.max_hp < 1750: return "T5 boss should have hp ≥ 1750, got %d" % u.max_hp
	if u.role != RoleType.TANK: return "primal_titan role != TANK"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "primal_titan passive trigger != COMBAT_START"
	# Active mass-stomp should have ≥ 2 effects (DAMAGE + STUN)
	if u.active_effects.size() < 2:
		return "primal_titan active should have ≥ 2 effects"
	if u.mana_cost < 100:
		return "primal_titan mana_cost should be ≥ 100, got %d" % u.mana_cost
	return ""


# ── Spot checks ─────────────────────────────────────────────────────────────

func _test_spot_dire_wolf() -> String:
	var u := _load("dire_wolf")
	if u.role != RoleType.FIGHTER: return "role != FIGHTER"
	if not (KeywordType.DAMAGE in u.keywords): return "missing DAMAGE"
	if u.target_mode != TargetMode.NEAREST: return "target_mode != NEAREST"
	if not u.passive_effects.is_empty(): return "T1 should have no passive"
	return ""

func _test_spot_alpha_wolf() -> String:
	var u := _load("alpha_wolf")
	if u.passive_trigger != AbilityTrigger.ON_KILL:
		return "passive trigger != ON_KILL"
	if u.passive_effects.is_empty(): return "missing passive effect"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.effect != AbilityEffectData.Effect.STAT_BONUS:
		return "passive effect != STAT_BONUS"
	if ef.stat != "damage": return "passive stat != damage"
	if not ef.stat_is_percent: return "passive should be percent"
	if ef.target != AbilityEffectData.Target.SELF: return "passive target != SELF"
	return ""

func _test_spot_spike_boar() -> String:
	var u := _load("spike_boar")
	if u.passive_trigger != AbilityTrigger.ON_HIT_RECEIVED:
		return "passive trigger != ON_HIT_RECEIVED"
	if u.passive_effects.is_empty(): return "missing passive"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.effect != AbilityEffectData.Effect.KEYWORD_APPLY:
		return "passive effect != KEYWORD_APPLY"
	if ef.keyword != KeywordType.STUN: return "passive keyword != STUN"
	if ef.target != AbilityEffectData.Target.TARGET_CONTEXT:
		return "passive target != TARGET_CONTEXT"
	return ""

func _test_spot_venomfang() -> String:
	var u := _load("venomfang_serpent")
	if u.role != RoleType.ASSASSIN: return "role != ASSASSIN"
	if u.target_mode != TargetMode.LOWEST_HP: return "target_mode != LOWEST_HP"
	if not (KeywordType.DAMAGE in u.keywords): return "missing DAMAGE"
	if not (KeywordType.POISON in u.keywords): return "missing POISON"
	if not ("eldritch" in u.themes):
		return "venomfang should have cross-tag 'eldritch'"
	if u.passive_trigger != AbilityTrigger.ON_ACTION:
		return "passive trigger != ON_ACTION"
	return ""

func _test_spot_pack_alpha() -> String:
	var u := _load("pack_alpha")
	if u.role != RoleType.FIGHTER: return "role != FIGHTER"
	if u.passive_trigger != AbilityTrigger.ON_KILL:
		return "passive trigger != ON_KILL"
	# Passive should target ally beasts (ally-theme filter)
	var passive_ef: AbilityEffectData = u.passive_effects[0]
	if passive_ef.target != AbilityEffectData.Target.ALL_ALLIES:
		return "passive target != ALL_ALLIES"
	if passive_ef.condition_ally_theme != THEME:
		return "passive should filter ally theme=beasts, got '%s'" \
			% passive_ef.condition_ally_theme
	# Active also targets allies
	if u.active_effects.is_empty(): return "missing active"
	return ""

func _test_spot_bone_devourer() -> String:
	var u := _load("bone_devourer")
	if u.passive_trigger != AbilityTrigger.ON_KILL:
		return "passive trigger != ON_KILL"
	# Should have ≥ 2 passive effects (DAMAGE + POISON spread)
	if u.passive_effects.size() < 2:
		return "bone_devourer passive should have ≥ 2 effects, got %d" \
			% u.passive_effects.size()
	if u.active_effects.size() < 2:
		return "bone_devourer active should have ≥ 2 effects"
	return ""
