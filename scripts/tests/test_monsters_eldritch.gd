# Run: godot --headless --script res://scripts/tests/test_monsters_eldritch.gd
#
# Iteration 4 of the M65 Monster-Roster-Rework (Bazaar Phase 6).
# Validates the 12 new Eldritch monsters across all 5 tiers.
# Eldritch lean POISON + SLOW + LOWEST_HP-Snipe — Mass-Debuff and
# Anti-Carry are signature patterns.
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const MONSTER_DIR := "res://data/monsters/"
const THEME := "eldritch"

const TIER_1_IDS := ["eye_lurker", "void_spawn"]
const TIER_2_IDS := ["mind_leech", "dread_whisperer"]
const TIER_3_IDS := ["eldritch_seer", "dreambinder", "madness_stalker"]
const TIER_4_IDS := ["void_seer", "mind_devourer", "nightmare_warden"]
const TIER_5_IDS := ["nameless_horror", "abyssal_overmind"]

const VALID_KEYWORDS: Array[int] = [
	KeywordType.DAMAGE, KeywordType.BURN, KeywordType.POISON,
	KeywordType.STUN, KeywordType.SLOW,
	KeywordType.HEALING, KeywordType.HASTE, KeywordType.SHIELD,
]

const HP_RANGES := {
	1: {RoleType.TANK: [220, 280], RoleType.FIGHTER: [170, 210], RoleType.CARRY: [150, 180], RoleType.SUPPORT: [180, 220], RoleType.ASSASSIN: [155, 195]},
	2: {RoleType.TANK: [440, 520], RoleType.FIGHTER: [350, 420], RoleType.CARRY: [290, 340], RoleType.SUPPORT: [360, 420], RoleType.ASSASSIN: [290, 335]},
	3: {RoleType.TANK: [720, 840], RoleType.FIGHTER: [640, 730], RoleType.CARRY: [540, 610], RoleType.SUPPORT: [660, 720], RoleType.ASSASSIN: [570, 630]},
	4: {RoleType.TANK: [1150, 1380], RoleType.FIGHTER: [920, 1060], RoleType.CARRY: [810, 920], RoleType.SUPPORT: [960, 1060], RoleType.ASSASSIN: [850, 945]},
	5: {RoleType.TANK: [1750, 2100], RoleType.FIGHTER: [1400, 1620], RoleType.CARRY: [1200, 1400], RoleType.SUPPORT: [1450, 1620], RoleType.ASSASSIN: [1280, 1450]},
}


func _init() -> void:
	print("\n=== M65 Iter 4: Eldritch Roster Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster integrity
		["all 12 eldritch .tres files load", _test_all_load],
		["roster counts: T1=2, T2=2, T3=3, T4=3, T5=2", _test_tier_counts],
		["unit_id matches filename", _test_unit_id_matches_filename],
		["display_name non-empty", _test_display_name],
		["cost = 0", _test_cost_zero],
		["rarity = -1", _test_rarity_neg_one],
		["level_rewards empty", _test_level_rewards_empty],
		# Theme tags
		["all monsters have 'eldritch' theme", _test_theme_eldritch],
		# Stats
		["max_hp within tier × role range", _test_hp_in_range],
		["attack_range, cooldown, base_threat positive", _test_stats_positive],
		["role is valid (0-4)", _test_roles_valid],
		# Keywords
		["keywords array 1-2 entries", _test_keyword_count],
		["keywords are valid enum values", _test_keywords_valid],
		["each keyword has a positive value", _test_keyword_values_complete],
		# Eldritch identity
		["≥8 of 12 monsters carry POISON keyword", _test_poison_prevalence],
		["≥8 of 12 are CARRY or ASSASSIN (anti-carry roles)", _test_carry_assassin_dominance],
		["≥7 of 12 use LOWEST_HP target_mode (Snipe)", _test_lowest_hp_snipe],
		["≥3 monsters have a Mass-Debuff effect (ALL_ENEMIES + POISON/SLOW)", _test_mass_debuff],
		# Abilities by tier
		["T1 monsters have no active (passive optional)", _test_tier1_no_active],
		["T2+ monsters have a passive", _test_tier2plus_have_passive],
		["T3+ monsters have a passive AND an active", _test_tier3plus_have_both],
		["mana_cost invariant (active ⇔ cost > 0)", _test_mana_cost_invariant],
		["passive effects well-formed", _test_passive_well_formed],
		["active effects well-formed", _test_active_well_formed],
		# Tier 5
		["all 2 T5 bosses meet signature thresholds", _test_t5_signatures],
		# Spot checks
		["mind_leech: T2 ASSASSIN ON_ACTION POISON stack", _test_spot_mind_leech],
		["dreambinder: T3 SUPPORT ON_ALLY_DEATH AoE POISON + ally-theme heal", _test_spot_dreambinder],
		["void_seer: T4 COMBAT_START AoE POISON", _test_spot_void_seer],
		["nameless_horror: T5 multi-effect signature", _test_spot_nameless_horror],
		["abyssal_overmind: T5 ally-theme eldritch aura", _test_spot_abyssal_overmind],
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
	if TIER_1_IDS.size() != 2: return "T1 != 2"
	if TIER_2_IDS.size() != 2: return "T2 != 2"
	if TIER_3_IDS.size() != 3: return "T3 != 3"
	if TIER_4_IDS.size() != 3: return "T4 != 3"
	if TIER_5_IDS.size() != 2: return "T5 != 2"
	if _all_ids().size() != 12: return "total != 12"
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

func _test_theme_eldritch() -> String:
	for u in _all_monsters():
		if not (THEME in u.themes):
			return "%s missing 'eldritch' (themes=%s)" % [u.unit_id, str(u.themes)]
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


# ── Eldritch identity ──────────────────────────────────────────────────────

func _test_poison_prevalence() -> String:
	var count: int = 0
	for u in _all_monsters():
		if KeywordType.POISON in u.keywords:
			count += 1
	if count < 8:
		return "only %d/12 carry POISON (need ≥ 8 for Eldritch identity)" % count
	return ""

func _test_carry_assassin_dominance() -> String:
	var count: int = 0
	for u in _all_monsters():
		if u.role == RoleType.CARRY or u.role == RoleType.ASSASSIN:
			count += 1
	if count < 8:
		return "only %d/12 are CARRY/ASSASSIN (need ≥ 8)" % count
	return ""

func _test_lowest_hp_snipe() -> String:
	var count: int = 0
	for u in _all_monsters():
		if u.target_mode == TargetMode.LOWEST_HP:
			count += 1
	if count < 7:
		return "only %d/12 use LOWEST_HP (need ≥ 7 for Snipe identity)" % count
	return ""

func _test_mass_debuff() -> String:
	# Mass-Debuff = effect targeting ALL_ENEMIES with POISON or SLOW
	var count: int = 0
	for u in _all_monsters():
		var has_mass_debuff: bool = false
		for ef_res in u.passive_effects + u.active_effects:
			var ef: AbilityEffectData = ef_res
			if ef.target == AbilityEffectData.Target.ALL_ENEMIES \
					and ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and (ef.keyword == KeywordType.POISON \
						or ef.keyword == KeywordType.SLOW):
				has_mass_debuff = true
				break
		if has_mass_debuff:
			count += 1
	if count < 3:
		return "only %d monsters have Mass-Debuff (need ≥ 3)" % count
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

func _test_t5_signatures() -> String:
	for id in TIER_5_IDS:
		var u := _load(id)
		if u.max_hp < 1200:
			return "%s T5 hp=%d too low" % [id, u.max_hp]
		if u.mana_cost < 100:
			return "%s T5 mana_cost=%d should be ≥ 100" % [id, u.mana_cost]
		if u.active_effects.size() < 2:
			return "%s T5 active should have ≥ 2 effects" % id
	return ""


# ── Spot checks ─────────────────────────────────────────────────────────────

func _test_spot_mind_leech() -> String:
	var u := _load("mind_leech")
	if u.role != RoleType.ASSASSIN: return "role != ASSASSIN"
	if u.target_mode != TargetMode.LOWEST_HP: return "target_mode != LOWEST_HP"
	if u.passive_trigger != AbilityTrigger.ON_ACTION:
		return "passive trigger != ON_ACTION"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.POISON: return "passive keyword != POISON"
	if ef.target != AbilityEffectData.Target.TARGET_CONTEXT:
		return "passive target != TARGET_CONTEXT"
	return ""

func _test_spot_dreambinder() -> String:
	var u := _load("dreambinder")
	if u.role != RoleType.SUPPORT: return "role != SUPPORT"
	if u.passive_trigger != AbilityTrigger.ON_ALLY_DEATH:
		return "passive trigger != ON_ALLY_DEATH"
	# Passive applies POISON to ALL_ENEMIES
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.target != AbilityEffectData.Target.ALL_ENEMIES:
		return "passive target != ALL_ENEMIES"
	if ef.keyword != KeywordType.POISON: return "passive keyword != POISON"
	# Active heals ally eldritch
	var found_ally_heal: bool = false
	for ef_res in u.active_effects:
		var ef2: AbilityEffectData = ef_res
		if ef2.keyword == KeywordType.HEALING \
				and ef2.condition_ally_theme == THEME:
			found_ally_heal = true
	if not found_ally_heal:
		return "active should heal allies filtered by theme=eldritch"
	return ""

func _test_spot_void_seer() -> String:
	var u := _load("void_seer")
	if u.role != RoleType.CARRY: return "role != CARRY"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	# Passive applies POISON to ALL_ENEMIES
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.target != AbilityEffectData.Target.ALL_ENEMIES:
		return "passive target != ALL_ENEMIES"
	if ef.keyword != KeywordType.POISON: return "passive keyword != POISON"
	return ""

func _test_spot_nameless_horror() -> String:
	var u := _load("nameless_horror")
	if u.role != RoleType.CARRY: return "role != CARRY"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	# Passive should have ≥ 2 effects (self-buff + AoE POISON)
	if u.passive_effects.size() < 2:
		return "nameless_horror passive should have ≥ 2 effects, got %d" \
			% u.passive_effects.size()
	# Active should have ≥ 2 effects (DAMAGE + SLOW)
	if u.active_effects.size() < 2:
		return "active should have ≥ 2 effects"
	return ""

func _test_spot_abyssal_overmind() -> String:
	var u := _load("abyssal_overmind")
	if u.role != RoleType.TANK: return "role != TANK"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	# Aura: STAT_BONUS damage on ALL_ALLIES with theme=eldritch
	var found_aura: bool = false
	for ef_res in u.passive_effects:
		var ef: AbilityEffectData = ef_res
		if ef.effect == AbilityEffectData.Effect.STAT_BONUS \
				and ef.target == AbilityEffectData.Target.ALL_ALLIES \
				and ef.condition_ally_theme == THEME:
			found_aura = true
	if not found_aura:
		return "abyssal_overmind should aura-buff allies filtered by theme=eldritch"
	return ""
