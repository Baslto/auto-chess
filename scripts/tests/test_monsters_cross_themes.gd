# Run: godot --headless --script res://scripts/tests/test_monsters_cross_themes.gd
#
# Iteration 7 of the M65 Monster-Roster-Rework (Bazaar Phase 6).
# Validates the 17 new Cross-Theme monsters across all 5 tiers, covering
# 3 cross-themes that pair Dark monster identities with Spieler-Themes:
#   - Yokai-Spirits (5)  ↔ Spieler-Theme "yokai":  POISON + SLOW curse
#   - Fey-Wild     (5)  ↔ Spieler-Theme "fey":    HEAL + SLOW (Entangle)
#   - Nordic-Frost (7)  ↔ Spieler-Theme "nordic": SLOW-Spam + AoE-Ice
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const MONSTER_DIR := "res://data/monsters/"

# Theme registry: each cross-theme has a primary tag + Spieler-Cross-Tag.
const YOKAI_THEME := "yokai-spirits"
const YOKAI_CROSS := "yokai"
const FEY_THEME := "fey-wild"
const FEY_CROSS := "fey"
const NORDIC_THEME := "nordic-frost"
const NORDIC_CROSS := "nordic"

const YOKAI_T1 := ["spirit_lantern"]
const YOKAI_T2 := ["curse_kappa"]
const YOKAI_T3 := ["kitsune_witch"]
const YOKAI_T4 := ["hannya_revenant"]
const YOKAI_T5 := ["nightmare_oni"]

const FEY_T1 := ["thornling"]
const FEY_T2 := ["bramble_sprite", "feyhound"]
const FEY_T3 := ["ancient_dryad"]
const FEY_T4 := ["corrupted_dryad"]
const FEY_T5: Array = []

const NORDIC_T1 := ["ice_thrall"]
const NORDIC_T2 := ["frost_berserker"]
const NORDIC_T3 := ["frost_jarl"]
const NORDIC_T4 := ["glacial_wyrm"]
const NORDIC_T5 := ["rimebound_jotun", "eternal_winter", "frostfang_dragon"]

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
	print("\n=== M65 Iter 7: Cross-Theme Roster Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster integrity
		["all 17 cross-theme .tres files load", _test_all_load],
		["roster counts per theme/tier", _test_tier_counts],
		["unit_id matches filename", _test_unit_id_matches_filename],
		["display_name non-empty", _test_display_name],
		["cost = 0", _test_cost_zero],
		["rarity = -1", _test_rarity_neg_one],
		["level_rewards empty", _test_level_rewards_empty],
		# Theme tags (cross-tag pattern)
		["Yokai-Spirits all carry both 'yokai-spirits' and 'yokai' tags", _test_yokai_cross_tags],
		["Fey-Wild all carry both 'fey-wild' and 'fey' tags", _test_fey_cross_tags],
		["Nordic-Frost all carry both 'nordic-frost' and 'nordic' tags", _test_nordic_cross_tags],
		# Stats
		["max_hp within tier × role range", _test_hp_in_range],
		["attack_range, cooldown, base_threat positive", _test_stats_positive],
		["role is valid (0-4)", _test_roles_valid],
		# Keywords
		["keywords array 1-2 entries", _test_keyword_count],
		["keywords are valid enum values", _test_keywords_valid],
		["each keyword has a positive value", _test_keyword_values_complete],
		# Per-theme identity
		["Yokai: ≥3 of 5 carry POISON", _test_yokai_poison],
		["Fey-Wild: ≥3 of 5 carry HEALING", _test_fey_healing],
		["Nordic-Frost: all 7 carry SLOW", _test_nordic_slow],
		# Abilities by tier
		["T1 monsters have no active (passive optional)", _test_tier1_no_active],
		["T2+ monsters have a passive", _test_tier2plus_have_passive],
		["T3+ monsters have a passive AND an active", _test_tier3plus_have_both],
		["mana_cost invariant (active ⇔ cost > 0)", _test_mana_cost_invariant],
		["passive effects well-formed", _test_passive_well_formed],
		["active effects well-formed", _test_active_well_formed],
		# Tier 5 (only Yokai + Nordic have T5)
		["T5 bosses meet signature thresholds (4 bosses)", _test_t5_signatures],
		# Spot checks
		["curse_kappa: T2 Yokai SUPPORT POISON+SLOW (no DAMAGE)", _test_spot_curse_kappa],
		["nightmare_oni: T5 Yokai retaliate spread (multi-effect passive)", _test_spot_nightmare_oni],
		["corrupted_dryad: T4 Fey COMBAT_START heal-aura on fey-wild allies", _test_spot_corrupted_dryad],
		["frost_jarl: T3 Nordic ON_HIT_RECEIVED SLOW retaliate", _test_spot_frost_jarl],
		["rimebound_jotun: T5 Nordic COMBAT_START AoE SLOW", _test_spot_rimebound_jotun],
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

func _yokai_ids() -> Array:
	var out: Array = []
	out.append_array(YOKAI_T1)
	out.append_array(YOKAI_T2)
	out.append_array(YOKAI_T3)
	out.append_array(YOKAI_T4)
	out.append_array(YOKAI_T5)
	return out

func _fey_ids() -> Array:
	var out: Array = []
	out.append_array(FEY_T1)
	out.append_array(FEY_T2)
	out.append_array(FEY_T3)
	out.append_array(FEY_T4)
	out.append_array(FEY_T5)
	return out

func _nordic_ids() -> Array:
	var out: Array = []
	out.append_array(NORDIC_T1)
	out.append_array(NORDIC_T2)
	out.append_array(NORDIC_T3)
	out.append_array(NORDIC_T4)
	out.append_array(NORDIC_T5)
	return out

func _all_ids() -> Array:
	var out: Array = []
	out.append_array(_yokai_ids())
	out.append_array(_fey_ids())
	out.append_array(_nordic_ids())
	return out

func _tier_of(id: String) -> int:
	if id in YOKAI_T1 + FEY_T1 + NORDIC_T1: return 1
	if id in YOKAI_T2 + FEY_T2 + NORDIC_T2: return 2
	if id in YOKAI_T3 + FEY_T3 + NORDIC_T3: return 3
	if id in YOKAI_T4 + FEY_T4 + NORDIC_T4: return 4
	if id in YOKAI_T5 + FEY_T5 + NORDIC_T5: return 5
	return -1

func _t5_ids() -> Array:
	var out: Array = []
	out.append_array(YOKAI_T5)
	out.append_array(FEY_T5)
	out.append_array(NORDIC_T5)
	return out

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
	if _yokai_ids().size() != 5: return "Yokai-Spirits != 5"
	if _fey_ids().size() != 5: return "Fey-Wild != 5"
	if _nordic_ids().size() != 7: return "Nordic-Frost != 7"
	if _all_ids().size() != 17: return "total != 17"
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


# ── Theme cross-tags ───────────────────────────────────────────────────────

func _test_yokai_cross_tags() -> String:
	for id in _yokai_ids():
		var u := _load(id)
		if not (YOKAI_THEME in u.themes):
			return "%s missing '%s' (themes=%s)" % [id, YOKAI_THEME, str(u.themes)]
		if not (YOKAI_CROSS in u.themes):
			return "%s missing cross-tag '%s' (themes=%s)" \
				% [id, YOKAI_CROSS, str(u.themes)]
	return ""

func _test_fey_cross_tags() -> String:
	for id in _fey_ids():
		var u := _load(id)
		if not (FEY_THEME in u.themes):
			return "%s missing '%s' (themes=%s)" % [id, FEY_THEME, str(u.themes)]
		if not (FEY_CROSS in u.themes):
			return "%s missing cross-tag '%s' (themes=%s)" \
				% [id, FEY_CROSS, str(u.themes)]
	return ""

func _test_nordic_cross_tags() -> String:
	for id in _nordic_ids():
		var u := _load(id)
		if not (NORDIC_THEME in u.themes):
			return "%s missing '%s' (themes=%s)" % [id, NORDIC_THEME, str(u.themes)]
		if not (NORDIC_CROSS in u.themes):
			return "%s missing cross-tag '%s' (themes=%s)" \
				% [id, NORDIC_CROSS, str(u.themes)]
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


# ── Per-theme identity ─────────────────────────────────────────────────────

func _test_yokai_poison() -> String:
	var count: int = 0
	for id in _yokai_ids():
		var u := _load(id)
		if KeywordType.POISON in u.keywords:
			count += 1
	if count < 3:
		return "only %d/5 Yokai have POISON (need ≥ 3)" % count
	return ""

func _test_fey_healing() -> String:
	var count: int = 0
	for id in _fey_ids():
		var u := _load(id)
		if KeywordType.HEALING in u.keywords:
			count += 1
	if count < 3:
		return "only %d/5 Fey-Wild have HEALING (need ≥ 3)" % count
	return ""

func _test_nordic_slow() -> String:
	for id in _nordic_ids():
		var u := _load(id)
		if not (KeywordType.SLOW in u.keywords):
			return "%s missing SLOW (Nordic-Frost identity)" % id
	return ""


# ── Abilities by tier ───────────────────────────────────────────────────────

func _test_tier1_no_active() -> String:
	var t1: Array = YOKAI_T1 + FEY_T1 + NORDIC_T1
	for id in t1:
		var u := _load(id)
		if not u.active_effects.is_empty():
			return "%s (T1) should have no active" % id
		if u.mana_cost > 0:
			return "%s (T1) mana_cost=%d should be 0" % [id, u.mana_cost]
	return ""

func _test_tier2plus_have_passive() -> String:
	var t2plus: Array = YOKAI_T2 + YOKAI_T3 + YOKAI_T4 + YOKAI_T5 \
		+ FEY_T2 + FEY_T3 + FEY_T4 + FEY_T5 \
		+ NORDIC_T2 + NORDIC_T3 + NORDIC_T4 + NORDIC_T5
	for id in t2plus:
		var u := _load(id)
		if u.passive_effects.is_empty(): return "%s missing passive" % id
		if u.passive_trigger < 0: return "%s missing trigger" % id
	return ""

func _test_tier3plus_have_both() -> String:
	var t3plus: Array = YOKAI_T3 + YOKAI_T4 + YOKAI_T5 \
		+ FEY_T3 + FEY_T4 + FEY_T5 \
		+ NORDIC_T3 + NORDIC_T4 + NORDIC_T5
	for id in t3plus:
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
	var t5: Array = _t5_ids()
	if t5.size() != 4:
		return "expected 4 T5 cross-theme bosses, got %d" % t5.size()
	for id in t5:
		var u := _load(id)
		if u.max_hp < 1200:
			return "%s T5 hp=%d too low" % [id, u.max_hp]
		if u.mana_cost < 100:
			return "%s T5 mana_cost=%d should be ≥ 100" % [id, u.mana_cost]
		if u.active_effects.size() < 2:
			return "%s T5 active should have ≥ 2 effects" % id
	return ""


# ── Spot checks ─────────────────────────────────────────────────────────────

func _test_spot_curse_kappa() -> String:
	var u := _load("curse_kappa")
	if u.role != RoleType.SUPPORT: return "role != SUPPORT"
	if KeywordType.DAMAGE in u.keywords:
		return "curse_kappa should NOT have DAMAGE keyword"
	if not (KeywordType.POISON in u.keywords): return "missing POISON"
	if not (KeywordType.SLOW in u.keywords): return "missing SLOW"
	return ""

func _test_spot_nightmare_oni() -> String:
	var u := _load("nightmare_oni")
	if u.passive_trigger != AbilityTrigger.ON_HIT_RECEIVED:
		return "passive trigger != ON_HIT_RECEIVED"
	if u.passive_effects.size() < 2:
		return "nightmare_oni passive should have ≥ 2 effects (retaliate + spread)"
	return ""

func _test_spot_corrupted_dryad() -> String:
	var u := _load("corrupted_dryad")
	if u.role != RoleType.SUPPORT: return "role != SUPPORT"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	# Passive heals ally fey-wild
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.HEALING: return "passive keyword != HEALING"
	if ef.target != AbilityEffectData.Target.ALL_ALLIES:
		return "passive target != ALL_ALLIES"
	if ef.condition_ally_theme != FEY_THEME:
		return "passive should filter ally theme=fey-wild"
	return ""

func _test_spot_frost_jarl() -> String:
	var u := _load("frost_jarl")
	if u.role != RoleType.TANK: return "role != TANK"
	if u.passive_trigger != AbilityTrigger.ON_HIT_RECEIVED:
		return "passive trigger != ON_HIT_RECEIVED"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.SLOW: return "passive keyword != SLOW"
	if ef.target != AbilityEffectData.Target.TARGET_CONTEXT:
		return "passive target != TARGET_CONTEXT"
	return ""

func _test_spot_rimebound_jotun() -> String:
	var u := _load("rimebound_jotun")
	if u.role != RoleType.TANK: return "role != TANK"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.target != AbilityEffectData.Target.ALL_ENEMIES:
		return "passive target != ALL_ENEMIES"
	if ef.keyword != KeywordType.SLOW: return "passive keyword != SLOW"
	return ""
