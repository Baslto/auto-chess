# Run: godot --headless --script res://scripts/tests/test_monsters_constructs.gd
#
# Iteration 2 of the M65 Monster-Roster-Rework (Bazaar Phase 6).
# Validates the 11 new Construct monsters across all 5 tiers.
# Constructs lean SHIELD + Engineering — rust_sentinel (T1) has a passive
# as "selten Passive" example per design/monsters.md.
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const MONSTER_DIR := "res://data/monsters/"
const THEME := "constructs"

const TIER_1_IDS := ["rust_sentinel", "cogworker", "clank_drone"]
const TIER_2_IDS := ["armored_servitor", "repair_unit"]
const TIER_3_IDS := ["siege_walker", "plasma_drone"]
const TIER_4_IDS := ["siege_juggernaut", "autocannon"]
const TIER_5_IDS := ["titan_engine", "apocalypse_engine"]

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
	print("\n=== M65 Iter 2: Constructs Roster Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster integrity
		["all 11 construct .tres files load", _test_all_load],
		["roster counts: T1=3, T2=2, T3=2, T4=2, T5=2", _test_tier_counts],
		["unit_id matches filename", _test_unit_id_matches_filename],
		["display_name non-empty", _test_display_name],
		["cost = 0", _test_cost_zero],
		["rarity = -1", _test_rarity_neg_one],
		["level_rewards empty", _test_level_rewards_empty],
		# Theme tags
		["all monsters have 'constructs' theme", _test_theme_constructs],
		# Stats
		["max_hp within tier × role range", _test_hp_in_range],
		["attack_range, cooldown, base_threat positive", _test_stats_positive],
		["role is valid (0-4)", _test_roles_valid],
		# Keywords
		["keywords array 1-2 entries", _test_keyword_count],
		["keywords are valid enum values", _test_keywords_valid],
		["each keyword has a positive value", _test_keyword_values_complete],
		# Construct identity: SHIELD-heavy
		["≥7 of 11 monsters carry SHIELD keyword", _test_shield_prevalence],
		# Abilities by tier
		["T1 monsters have no active (passive optional)", _test_tier1_no_active],
		["T2+ monsters have a passive", _test_tier2plus_have_passive],
		["T3+ monsters have a passive AND an active", _test_tier3plus_have_both],
		["mana_cost invariant (active non-empty ⇔ cost > 0)", _test_mana_cost_invariant],
		["passive effects well-formed", _test_passive_well_formed],
		["active effects well-formed", _test_active_well_formed],
		# Tier 5 signature
		["titan_engine + apocalypse_engine signature", _test_t5_signatures],
		# Spot checks
		["rust_sentinel: T1 SHIELD retaliate passive", _test_spot_rust_sentinel],
		["cogworker: T1 SUPPORT with HEALING (no DAMAGE)", _test_spot_cogworker],
		["repair_unit: T2 EVERY_N_TICKS heal on Constructs", _test_spot_repair_unit],
		["siege_juggernaut: T4 ally-theme shield + AoE STUN", _test_spot_siege_juggernaut],
		["titan_engine: T5 self+team SHIELD on COMBAT_START", _test_spot_titan_engine],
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
		if u == null:
			return "%s did not load" % id
	return ""

func _test_tier_counts() -> String:
	if TIER_1_IDS.size() != 3: return "T1 != 3"
	if TIER_2_IDS.size() != 2: return "T2 != 2"
	if TIER_3_IDS.size() != 2: return "T3 != 2"
	if TIER_4_IDS.size() != 2: return "T4 != 2"
	if TIER_5_IDS.size() != 2: return "T5 != 2"
	if _all_ids().size() != 11: return "total != 11"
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

func _test_theme_constructs() -> String:
	for u in _all_monsters():
		if not (THEME in u.themes):
			return "%s missing 'constructs' theme (themes=%s)" \
				% [u.unit_id, str(u.themes)]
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
		if u.max_hp <= 0:
			return "%s: max_hp ≤ 0" % u.unit_id
		if u.attack_range < 1:
			return "%s: range < 1" % u.unit_id
		if u.effective_cooldown_ticks() <= 0:
			return "%s: cd ≤ 0" % u.unit_id
		if u.base_threat <= 0:
			return "%s: threat ≤ 0" % u.unit_id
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


# ── Construct identity ─────────────────────────────────────────────────────

func _test_shield_prevalence() -> String:
	var with_shield: int = 0
	for u in _all_monsters():
		if KeywordType.SHIELD in u.keywords:
			with_shield += 1
	if with_shield < 7:
		return "Constructs are SHIELD-heavy: only %d/11 have SHIELD" % with_shield
	return ""


# ── Abilities by tier ───────────────────────────────────────────────────────

func _test_tier1_no_active() -> String:
	# T1 may optionally have a passive (rust_sentinel does), but never an active.
	for id in TIER_1_IDS:
		var u := _load(id)
		if not u.active_effects.is_empty():
			return "%s (T1) should have no active" % id
		if u.mana_cost > 0:
			return "%s (T1) should have mana_cost=0" % id
	return ""

func _test_tier2plus_have_passive() -> String:
	for id in TIER_2_IDS + TIER_3_IDS + TIER_4_IDS + TIER_5_IDS:
		var u := _load(id)
		if u.passive_effects.is_empty():
			return "%s missing passive" % id
		if u.passive_trigger < 0:
			return "%s missing passive_trigger" % id
	return ""

func _test_tier3plus_have_both() -> String:
	for id in TIER_3_IDS + TIER_4_IDS + TIER_5_IDS:
		var u := _load(id)
		if u.active_effects.is_empty():
			return "%s missing active" % id
		if u.mana_cost <= 0:
			return "%s has active but mana_cost=%d" % [id, u.mana_cost]
	return ""

func _test_mana_cost_invariant() -> String:
	for u in _all_monsters():
		var has_active: bool = not u.active_effects.is_empty()
		var has_cost: bool = u.mana_cost > 0
		if has_active != has_cost:
			return "%s: active=%s, cost=%d" \
				% [u.unit_id, str(has_active), u.mana_cost]
	return ""

func _test_passive_well_formed() -> String:
	for u in _all_monsters():
		if u.passive_effects.is_empty(): continue
		for ef_res in u.passive_effects:
			var ef: AbilityEffectData = ef_res
			if ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and ef.keyword < 0:
				return "%s passive KEYWORD_APPLY missing keyword" % u.unit_id
	return ""

func _test_active_well_formed() -> String:
	for u in _all_monsters():
		if u.active_effects.is_empty(): continue
		for ef_res in u.active_effects:
			var ef: AbilityEffectData = ef_res
			if ef.effect == AbilityEffectData.Effect.KEYWORD_APPLY \
					and ef.keyword < 0:
				return "%s active KEYWORD_APPLY missing keyword" % u.unit_id
	return ""


# ── Tier 5 signature ────────────────────────────────────────────────────────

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

func _test_spot_rust_sentinel() -> String:
	var u := _load("rust_sentinel")
	if u.role != RoleType.TANK: return "role != TANK"
	if not (KeywordType.SHIELD in u.keywords): return "missing SHIELD"
	if u.passive_trigger != AbilityTrigger.ON_HIT_RECEIVED:
		return "passive trigger != ON_HIT_RECEIVED"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.keyword != KeywordType.SHIELD: return "passive keyword != SHIELD"
	if ef.target != AbilityEffectData.Target.SELF: return "passive target != SELF"
	return ""

func _test_spot_cogworker() -> String:
	var u := _load("cogworker")
	if u.role != RoleType.SUPPORT: return "role != SUPPORT"
	if KeywordType.DAMAGE in u.keywords:
		return "cogworker should not have DAMAGE keyword"
	if not (KeywordType.HEALING in u.keywords): return "missing HEALING"
	return ""

func _test_spot_repair_unit() -> String:
	var u := _load("repair_unit")
	if u.passive_trigger != AbilityTrigger.EVERY_N_TICKS:
		return "passive trigger != EVERY_N_TICKS"
	if u.passive_trigger_param <= 0:
		return "passive_trigger_param should be positive (tick interval)"
	var ef: AbilityEffectData = u.passive_effects[0]
	if ef.target != AbilityEffectData.Target.ALL_ALLIES:
		return "passive target != ALL_ALLIES"
	if ef.condition_ally_theme != THEME:
		return "passive should filter ally theme=constructs, got '%s'" \
			% ef.condition_ally_theme
	return ""

func _test_spot_siege_juggernaut() -> String:
	var u := _load("siege_juggernaut")
	if u.role != RoleType.TANK: return "role != TANK"
	# Active should have 2 effects: SHIELD on Construct allies + STUN on all enemies
	if u.active_effects.size() != 2:
		return "expected 2 active effects, got %d" % u.active_effects.size()
	var found_shield_filter: bool = false
	var found_stun: bool = false
	for ef_res in u.active_effects:
		var ef: AbilityEffectData = ef_res
		if ef.keyword == KeywordType.SHIELD and ef.condition_ally_theme == THEME:
			found_shield_filter = true
		if ef.keyword == KeywordType.STUN \
				and ef.target == AbilityEffectData.Target.ALL_ENEMIES:
			found_stun = true
	if not found_shield_filter:
		return "missing SHIELD effect filtered by ally_theme=constructs"
	if not found_stun:
		return "missing STUN on ALL_ENEMIES"
	return ""

func _test_spot_titan_engine() -> String:
	var u := _load("titan_engine")
	if u.role != RoleType.TANK: return "role != TANK"
	if u.passive_trigger != AbilityTrigger.COMBAT_START:
		return "passive trigger != COMBAT_START"
	# Passive should have ≥ 2 effects (self SHIELD + team SHIELD)
	if u.passive_effects.size() < 2:
		return "expected ≥ 2 passive effects, got %d" % u.passive_effects.size()
	var has_self_shield: bool = false
	var has_team_shield: bool = false
	for ef_res in u.passive_effects:
		var ef: AbilityEffectData = ef_res
		if ef.keyword == KeywordType.SHIELD \
				and ef.target == AbilityEffectData.Target.SELF:
			has_self_shield = true
		if ef.keyword == KeywordType.SHIELD \
				and ef.target == AbilityEffectData.Target.ALL_ALLIES \
				and ef.condition_ally_theme == THEME:
			has_team_shield = true
	if not has_self_shield: return "missing self SHIELD"
	if not has_team_shield: return "missing ally-theme team SHIELD"
	return ""
