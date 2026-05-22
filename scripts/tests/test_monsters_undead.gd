# Run: godot --headless --script res://scripts/tests/test_monsters_undead.gd
#
# Iteration 5 of the M65 Monster-Roster-Rework (Bazaar Phase 6).
# Validates the 7 new Undead monsters across 5 tiers.
# Undead lean on Death-Triggers (ON_ALLY_DEATH stack-buff, ON_KILL Self-HEAL)
# and persistent presence — Tod als Ressource.
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const MONSTER_DIR := "res://data/monsters/"
const THEME := "undead"

const TIER_1_IDS := ["skeleton_thrall"]
const TIER_2_IDS := ["wraith"]
const TIER_3_IDS := ["bone_revenant", "crypt_guardian"]
const TIER_4_IDS := ["necromancer"]
const TIER_5_IDS := ["lich_overlord", "death_warden"]

const VALID_KEYWORDS: Array[int] = [
	KeywordType.DAMAGE, KeywordType.BURN, KeywordType.POISON,
	KeywordType.STUN, KeywordType.SLOW,
	KeywordType.HEALING, KeywordType.HASTE, KeywordType.SHIELD,
]

const DEATH_TRIGGERS: Array[int] = [
	AbilityTrigger.ON_ALLY_DEATH,
	AbilityTrigger.ON_KILL,
	AbilityTrigger.ON_DEATH,
]

const HP_RANGES := {
	1: {RoleType.TANK: [220, 280], RoleType.FIGHTER: [170, 210], RoleType.CARRY: [150, 180], RoleType.SUPPORT: [180, 220], RoleType.ASSASSIN: [155, 195]},
	2: {RoleType.TANK: [440, 520], RoleType.FIGHTER: [350, 420], RoleType.CARRY: [290, 340], RoleType.SUPPORT: [360, 420], RoleType.ASSASSIN: [290, 335]},
	3: {RoleType.TANK: [720, 840], RoleType.FIGHTER: [640, 730], RoleType.CARRY: [540, 610], RoleType.SUPPORT: [660, 720], RoleType.ASSASSIN: [570, 630]},
	4: {RoleType.TANK: [1150, 1380], RoleType.FIGHTER: [920, 1060], RoleType.CARRY: [810, 920], RoleType.SUPPORT: [960, 1060], RoleType.ASSASSIN: [850, 945]},
	5: {RoleType.TANK: [1750, 2100], RoleType.FIGHTER: [1400, 1620], RoleType.CARRY: [1200, 1400], RoleType.SUPPORT: [1450, 1620], RoleType.ASSASSIN: [1280, 1450]},
}


func _init() -> void:
	print("\n=== M65 Iter 5: Undead Roster Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster integrity
		["all 7 undead .tres files load", _test_all_load],
		["roster counts: T1=1, T2=1, T3=2, T4=1, T5=2", _test_tier_counts],
		["unit_id matches filename", _test_unit_id_matches_filename],
		["display_name non-empty", _test_display_name],
		["cost = 0", _test_cost_zero],
		["rarity = -1", _test_rarity_neg_one],
		["level_rewards empty", _test_level_rewards_empty],
		# Theme tags
		["all monsters have 'undead' theme", _test_theme_undead],
		# Stats
		["max_hp within tier × role range", _test_hp_in_range],
		["attack_range, cooldown, base_threat positive", _test_stats_positive],
		["role is valid (0-4)", _test_roles_valid],
		# Keywords
		["keywords array 1-2 entries", _test_keyword_count],
		["keywords are valid enum values", _test_keywords_valid],
		["each keyword has a positive value", _test_keyword_values_complete],
		# Undead identity
		["≥4 monsters use a Death-Trigger (ON_ALLY_DEATH/ON_KILL/ON_DEATH)", _test_death_triggers],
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
		["bone_revenant: T3 ON_ALLY_DEATH stack-buff", _test_spot_bone_revenant],
		["crypt_guardian: T3 ON_KILL Self-HEAL", _test_spot_crypt_guardian],
		["necromancer: T4 ON_ALLY_DEATH multi-effect", _test_spot_necromancer],
		["lich_overlord: T5 ON_ALLY_DEATH ally-theme heal", _test_spot_lich_overlord],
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
	if TIER_1_IDS.size() != 1: return "T1 != 1"
	if TIER_2_IDS.size() != 1: return "T2 != 1"
	if TIER_3_IDS.size() != 2: return "T3 != 2"
	if TIER_4_IDS.size() != 1: return "T4 != 1"
	if TIER_5_IDS.size() != 2: return "T5 != 2"
	if _all_ids().size() != 7: return "total != 7"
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

func _test_theme_undead() -> String:
	for u in _all_monsters():
		if not (THEME in u.themes):
			return "%s missing 'undead' (themes=%s)" % [u.unit_id, str(u.themes)]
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


# ── Undead identity ────────────────────────────────────────────────────────

func _test_death_triggers() -> String:
	var count: int = 0
	for u in _all_monsters():
		if u.passive_trigger in DEATH_TRIGGERS:
			count += 1
	if count < 4:
		return "only %d/7 monsters use Death-Triggers (need ≥ 4)" % count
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

func _test_spot_bone_revenant() -> String:
	var u := _load("bone_revenant")
	if u.role != RoleType.CARRY: return "role != CARRY"
	if u.passive_trigger != AbilityTrigger.ON_ALLY_DEATH:
		return "passive trigger != ON_ALLY_DEATH"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.effect != AbilityEffectData.Effect.STAT_BONUS:
		return "passive effect != STAT_BONUS"
	if ef.target != AbilityEffectData.Target.SELF:
		return "passive target != SELF"
	return ""

func _test_spot_crypt_guardian() -> String:
	var u := _load("crypt_guardian")
	if u.role != RoleType.TANK: return "role != TANK"
	if u.passive_trigger != AbilityTrigger.ON_KILL:
		return "passive trigger != ON_KILL"
	# ON_KILL → HEALING on SELF
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.HEALING:
		return "passive keyword != HEALING"
	if ef.target != AbilityEffectData.Target.SELF:
		return "passive target != SELF"
	return ""

func _test_spot_necromancer() -> String:
	var u := _load("necromancer")
	if u.role != RoleType.CARRY: return "role != CARRY"
	if u.passive_trigger != AbilityTrigger.ON_ALLY_DEATH:
		return "passive trigger != ON_ALLY_DEATH"
	if u.passive_effects.size() < 2:
		return "necromancer passive should have ≥ 2 effects, got %d" \
			% u.passive_effects.size()
	return ""

func _test_spot_lich_overlord() -> String:
	var u := _load("lich_overlord")
	if u.role != RoleType.SUPPORT: return "role != SUPPORT"
	if u.passive_trigger != AbilityTrigger.ON_ALLY_DEATH:
		return "passive trigger != ON_ALLY_DEATH"
	# Passive should heal ally undead
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.HEALING:
		return "passive keyword != HEALING"
	if ef.target != AbilityEffectData.Target.ALL_ALLIES:
		return "passive target != ALL_ALLIES"
	if ef.condition_ally_theme != THEME:
		return "passive should filter ally theme=undead"
	return ""
