# Run: godot --headless --script res://scripts/tests/test_monsters_elemental.gd
#
# Iteration 6 of the M65 Monster-Roster-Rework (Bazaar Phase 6).
# Validates the 5 new Elemental monsters (1 per tier).
# Elemental lean on Burst-Damage CARRY role with element-specific keywords
# (Fire=BURN, Frost=SLOW, Storm=STUN). storm_archon T5 has Chain-Lightning
# via action_targets=3 (Multi-Target Signature).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const MONSTER_DIR := "res://data/monsters/"
const THEME := "elemental"

const TIER_1_IDS := ["spark_wisp"]
const TIER_2_IDS := ["flame_djinn"]
const TIER_3_IDS := ["frost_elemental"]
const TIER_4_IDS := ["inferno_phoenix"]
const TIER_5_IDS := ["storm_archon"]

const VALID_KEYWORDS: Array[int] = [
	KeywordType.DAMAGE, KeywordType.BURN, KeywordType.POISON,
	KeywordType.STUN, KeywordType.SLOW,
	KeywordType.HEALING, KeywordType.HASTE, KeywordType.SHIELD,
]

const ELEMENTAL_KEYWORDS: Array[int] = [
	KeywordType.BURN, KeywordType.SLOW, KeywordType.STUN,
]

const HP_RANGES := {
	1: {RoleType.TANK: [220, 280], RoleType.FIGHTER: [170, 210], RoleType.CARRY: [150, 180], RoleType.SUPPORT: [180, 220], RoleType.ASSASSIN: [155, 195]},
	2: {RoleType.TANK: [440, 520], RoleType.FIGHTER: [350, 420], RoleType.CARRY: [290, 340], RoleType.SUPPORT: [360, 420], RoleType.ASSASSIN: [290, 335]},
	3: {RoleType.TANK: [720, 840], RoleType.FIGHTER: [640, 730], RoleType.CARRY: [540, 610], RoleType.SUPPORT: [660, 720], RoleType.ASSASSIN: [570, 630]},
	4: {RoleType.TANK: [1150, 1380], RoleType.FIGHTER: [920, 1060], RoleType.CARRY: [810, 920], RoleType.SUPPORT: [960, 1060], RoleType.ASSASSIN: [850, 945]},
	5: {RoleType.TANK: [1750, 2100], RoleType.FIGHTER: [1400, 1620], RoleType.CARRY: [1200, 1400], RoleType.SUPPORT: [1450, 1620], RoleType.ASSASSIN: [1280, 1450]},
}


func _init() -> void:
	print("\n=== M65 Iter 6: Elemental Roster Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster integrity
		["all 5 elemental .tres files load", _test_all_load],
		["roster counts: 1 per tier (T1..T5)", _test_tier_counts],
		["unit_id matches filename", _test_unit_id_matches_filename],
		["display_name non-empty", _test_display_name],
		["cost = 0", _test_cost_zero],
		["rarity = -1", _test_rarity_neg_one],
		["level_rewards empty", _test_level_rewards_empty],
		# Theme tags
		["all monsters have 'elemental' theme", _test_theme_elemental],
		# Stats
		["max_hp within tier × role range", _test_hp_in_range],
		["attack_range, cooldown, base_threat positive", _test_stats_positive],
		["role is valid (0-4)", _test_roles_valid],
		# Keywords
		["keywords array 1-2 entries", _test_keyword_count],
		["keywords are valid enum values", _test_keywords_valid],
		["each keyword has a positive value", _test_keyword_values_complete],
		# Elemental identity
		["all 5 monsters are CARRY role", _test_carry_dominance],
		["all 5 monsters carry DAMAGE", _test_damage_prevalence],
		["all 5 monsters carry an elemental keyword (BURN/SLOW/STUN)", _test_element_keyword],
		# Abilities by tier
		["T1 monsters have no active", _test_tier1_no_active],
		["T2+ monsters have a passive", _test_tier2plus_have_passive],
		["T3+ monsters have a passive AND an active", _test_tier3plus_have_both],
		["mana_cost invariant (active ⇔ cost > 0)", _test_mana_cost_invariant],
		["passive effects well-formed", _test_passive_well_formed],
		["active effects well-formed", _test_active_well_formed],
		# Tier 5
		["storm_archon: T5 signature thresholds", _test_t5_signature_stats],
		["storm_archon: Chain-Lightning (action_targets ≥ 3)", _test_storm_chain_lightning],
		# Spot checks
		["flame_djinn: T2 Fire (BURN keyword)", _test_spot_flame_djinn],
		["frost_elemental: T3 Frost (SLOW keyword + AoE passive)", _test_spot_frost_elemental],
		["inferno_phoenix: T4 Fire (BURN + ON_KILL spread)", _test_spot_inferno_phoenix],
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

func _role_name(r: int) -> String:
	match r:
		RoleType.TANK: return "TANK"
		RoleType.FIGHTER: return "FIGHTER"
		RoleType.CARRY: return "CARRY"
		RoleType.SUPPORT: return "SUPPORT"
		RoleType.ASSASSIN: return "ASSASSIN"
	return "?"


# ── Roster integrity ────────────────────────────────────────────────────────

func _test_all_load() -> String:
	for id in _all_ids():
		var u := _load(id)
		if u == null: return "%s did not load" % id
	return ""

func _test_tier_counts() -> String:
	for size in [TIER_1_IDS.size(), TIER_2_IDS.size(), TIER_3_IDS.size(), TIER_4_IDS.size(), TIER_5_IDS.size()]:
		if size != 1: return "expected 1 per tier"
	if _all_ids().size() != 5: return "total != 5"
	return ""

func _test_unit_id_matches_filename() -> String:
	for id in _all_ids():
		var u := _load(id)
		if u.unit_id != id: return "%s: unit_id='%s'" % [id, u.unit_id]
	return ""

func _test_display_name() -> String:
	for u in _all_monsters():
		if u.display_name.is_empty():
			return "%s empty display_name" % u.unit_id
	return ""

func _test_cost_zero() -> String:
	for u in _all_monsters():
		if u.cost != 0: return "%s cost=%d" % [u.unit_id, u.cost]
	return ""

func _test_rarity_neg_one() -> String:
	for u in _all_monsters():
		if u.rarity != -1: return "%s rarity=%d" % [u.unit_id, u.rarity]
	return ""

func _test_level_rewards_empty() -> String:
	for u in _all_monsters():
		if not u.level_rewards.is_empty():
			return "%s has level_rewards" % u.unit_id
	return ""


# ── Theme tags ──────────────────────────────────────────────────────────────

func _test_theme_elemental() -> String:
	for u in _all_monsters():
		if not (THEME in u.themes):
			return "%s missing 'elemental' (themes=%s)" % [u.unit_id, str(u.themes)]
	return ""


# ── Stats ───────────────────────────────────────────────────────────────────

func _test_hp_in_range() -> String:
	for u in _all_monsters():
		var tier: int = _tier_of(u.unit_id)
		var rng: Array = HP_RANGES[tier][u.role]
		if u.max_hp < rng[0] or u.max_hp > rng[1]:
			return "%s (T%d %s): hp=%d outside [%d, %d]" \
				% [u.unit_id, tier, _role_name(u.role), u.max_hp, rng[0], rng[1]]
	return ""

func _test_stats_positive() -> String:
	for u in _all_monsters():
		if u.max_hp <= 0: return "%s hp ≤ 0" % u.unit_id
		if u.attack_range < 1: return "%s range < 1" % u.unit_id
		if u.effective_cooldown_ticks() <= 0: return "%s cd ≤ 0" % u.unit_id
		if u.base_threat <= 0: return "%s threat ≤ 0" % u.unit_id
	return ""

func _test_roles_valid() -> String:
	for u in _all_monsters():
		if u.role < RoleType.TANK or u.role > RoleType.ASSASSIN:
			return "%s role=%d invalid" % [u.unit_id, u.role]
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
				return "%s: keyword %d invalid" % [u.unit_id, kw]
	return ""

func _test_keyword_values_complete() -> String:
	for u in _all_monsters():
		for kw in u.keywords:
			if not u.keyword_values.has(kw):
				return "%s missing value for keyword %d" % [u.unit_id, kw]
			if int(u.keyword_values[kw]) <= 0:
				return "%s: keyword %d value ≤ 0" % [u.unit_id, kw]
	return ""


# ── Elemental identity ─────────────────────────────────────────────────────

func _test_carry_dominance() -> String:
	for u in _all_monsters():
		if u.role != RoleType.CARRY:
			return "%s should be CARRY (Elemental are pure damage casters)" % u.unit_id
	return ""

func _test_damage_prevalence() -> String:
	for u in _all_monsters():
		if not (KeywordType.DAMAGE in u.keywords):
			return "%s missing DAMAGE keyword" % u.unit_id
	return ""

func _test_element_keyword() -> String:
	for u in _all_monsters():
		var has_element: bool = false
		for kw in u.keywords:
			if kw in ELEMENTAL_KEYWORDS:
				has_element = true
				break
		if not has_element:
			return "%s missing elemental keyword (BURN/SLOW/STUN)" % u.unit_id
	return ""


# ── Abilities by tier ───────────────────────────────────────────────────────

func _test_tier1_no_active() -> String:
	for id in TIER_1_IDS:
		var u := _load(id)
		if not u.active_effects.is_empty():
			return "%s (T1) should have no active" % id
		if u.mana_cost > 0:
			return "%s (T1) mana_cost=%d should be 0" % [id, u.mana_cost]
	return ""

func _test_tier2plus_have_passive() -> String:
	for id in TIER_2_IDS + TIER_3_IDS + TIER_4_IDS + TIER_5_IDS:
		var u := _load(id)
		if u.passive_effects.is_empty(): return "%s missing passive" % id
		if u.passive_trigger < 0: return "%s missing trigger" % id
	return ""

func _test_tier3plus_have_both() -> String:
	for id in TIER_3_IDS + TIER_4_IDS + TIER_5_IDS:
		var u := _load(id)
		if u.active_effects.is_empty(): return "%s missing active" % id
		if u.mana_cost <= 0: return "%s mana_cost=%d" % [id, u.mana_cost]
	return ""

func _test_mana_cost_invariant() -> String:
	for u in _all_monsters():
		var has_active: bool = not u.active_effects.is_empty()
		var has_cost: bool = u.mana_cost > 0
		if has_active != has_cost:
			return "%s: active=%s cost=%d" \
				% [u.unit_id, str(has_active), u.mana_cost]
	return ""

func _test_passive_well_formed() -> String:
	for u in _all_monsters():
		for ef_res in u.passive_effects:
			var ef: AbilityEffectData = ef_res
			if ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and ef.keyword < 0:
				return "%s passive KEYWORD_APPLY missing keyword" % u.unit_id
	return ""

func _test_active_well_formed() -> String:
	for u in _all_monsters():
		for ef_res in u.active_effects:
			var ef: AbilityEffectData = ef_res
			if ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and ef.keyword < 0:
				return "%s active KEYWORD_APPLY missing keyword" % u.unit_id
	return ""


# ── Tier 5 ──────────────────────────────────────────────────────────────────

func _test_t5_signature_stats() -> String:
	var u := _load("storm_archon")
	if u.max_hp < 1200: return "storm_archon hp=%d too low" % u.max_hp
	if u.mana_cost < 100: return "storm_archon mana_cost=%d should be ≥ 100" % u.mana_cost
	if u.active_effects.size() < 2:
		return "storm_archon active should have ≥ 2 effects"
	return ""

func _test_storm_chain_lightning() -> String:
	var u := _load("storm_archon")
	if u.action_targets < 3:
		return "storm_archon action_targets=%d (Chain-Lightning needs ≥ 3)" % u.action_targets
	return ""


# ── Spot checks ─────────────────────────────────────────────────────────────

func _test_spot_flame_djinn() -> String:
	var u := _load("flame_djinn")
	if not (KeywordType.BURN in u.keywords): return "flame_djinn missing BURN"
	return ""

func _test_spot_frost_elemental() -> String:
	var u := _load("frost_elemental")
	if not (KeywordType.SLOW in u.keywords): return "frost_elemental missing SLOW"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	# Passive applies SLOW to ALL_ENEMIES
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.target != AbilityEffectData.Target.ALL_ENEMIES:
		return "passive target != ALL_ENEMIES"
	if ef.keyword != KeywordType.SLOW: return "passive keyword != SLOW"
	return ""

func _test_spot_inferno_phoenix() -> String:
	var u := _load("inferno_phoenix")
	if not (KeywordType.BURN in u.keywords): return "missing BURN"
	if u.passive_trigger != AbilityTrigger.ON_KILL:
		return "passive trigger != ON_KILL"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.BURN: return "passive keyword != BURN"
	if ef.target != AbilityEffectData.Target.NEAREST_N:
		return "passive target != NEAREST_N"
	return ""
