# Generator for Xianxia units (M42, Phase 5). All 16 units per
# design/themes/xianxia.md. Built using M41 engine features:
#   • themes field on UnitData (M41a)
#   • condition_ally_theme / condition_target_theme filters (M41a)
#   • Generic counter conditions (M41b)
#   • passive_once_per_fight + PassiveData.once_per_fight (M41c)
#   • BATTLE_END passive trigger (M41d)
#
# Run: godot --headless --script res://scripts/tools/generate_xianxia_units.gd
# Output: data/units/themes/xianxia/*.tres (overwrites existing).
#
# Builder-style compact definitions — focused on core stats + primary
# passives. Level-rewards (Lv 2-8 progressive unlocks) are intentionally
# minimal here; richer reward trees can be added in a follow-up pass.
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const PassiveData := preload("res://scripts/data/passive_data.gd")

const T := AbilityEffectData.Target
const E := AbilityEffectData.Effect
const KW := KeywordType

const OUT_DIR := "res://data/units/themes/xianxia/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		# Per design/themes/xianxia.md post-pyramid-re-tier:
		# T1: 3 (Tie Yi, Fu Yan, Ling Shou)
		# T2: 3 (Su Yi, Mecha-Cultivator, Office-Cultivator)
		# T3: 4 (Gang Shen, Yao Shi, Jian Ling, Fenghuang)
		# T4: 3 (Lei Tian, Bai Mei, Tian Jian)
		# T5: 3 (Long Yan, Tian Mo, Qinglong)
		_build_tie_yi(),
		_build_fu_yan(),
		_build_ling_shou(),
		_build_su_yi(),
		_build_mecha_cultivator(),
		_build_office_cultivator(),
		_build_gang_shen(),
		_build_yao_shi(),
		_build_jian_ling(),
		_build_fenghuang(),
		_build_lei_tian(),
		_build_bai_mei(),
		_build_tian_jian(),
		_build_long_yan(),
		_build_tian_mo(),
		_build_qinglong(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d Xianxia units" % units.size())
	quit(0)


# ── Helpers ────────────────────────────────────────────────────────────────

func _make(uid: String, name: String, rarity: int, role: int, cost: int,
		hp: int, range_: int, cd_sec: float, threat: int) -> UnitData:
	var u := UnitData.new()
	u.unit_id = uid
	u.display_name = name
	u.rarity = rarity
	u.role = role
	u.cost = cost
	u.max_hp = hp
	u.attack_range = range_
	u.action_cooldown_ticks = int(round(cd_sec * TICKS_PER_SEC))
	u.base_threat = threat
	u.themes = PackedStringArray(["Xianxia"])
	return u


func _ef_stat(target: int, stat: String, value: int,
		duration: float = 0.0) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	ef.duration_seconds = duration
	return ef


func _ef_kw(target: int, kw: int, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.KEYWORD_APPLY
	ef.target = target
	ef.keyword = kw
	ef.value = value
	return ef


func _ef_cdr(target: int, ticks: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.CDR_APPLY
	ef.target = target
	ef.value = ticks
	return ef


# Wrap an effect as a single-effect PassiveData (extra_passives entry).
func _passive(trigger: int, effects: Array, once: bool = false,
		trigger_param: float = 0.0) -> PassiveData:
	var pd := PassiveData.new()
	pd.trigger = trigger
	pd.trigger_param = trigger_param
	# PassiveData.effects is typed Array[Resource]; convert here to avoid
	# "Invalid assignment ... Array" errors when callers pass an untyped literal.
	var typed_eff: Array[Resource] = []
	for ef in effects:
		typed_eff.append(ef as Resource)
	pd.effects = typed_eff
	pd.once_per_fight = once
	return pd


# ── T1 Units ───────────────────────────────────────────────────────────────

func _build_tie_yi() -> UnitData:
	var u := _make("tie_yi", "Tie Yi", RarityType.COMMON, RoleType.TANK, 1,
			360, 1, 5.0, 8)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 12, KW.SHIELD: 10}
	u.ally_target_mode = TargetMode.SELF
	# Base-Kit: ON_HIT_RECEIVED → +6 HP for this fight (stacks, Body-Cultivation)
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "hp", 6)]
	return u


func _build_fu_yan() -> UnitData:
	# T1 Phoenix-Sect Apprentice — Pure-BURN, action_count-driven scaling.
	var u := _make("fu_yan", "Fu Yan", RarityType.COMMON, RoleType.CARRY, 1,
			220, 3, 4.0, 6)
	u.keywords = [KW.BURN]
	u.keyword_values = {KW.BURN: 2}
	# Base-Kit: Per 5 action_count → +1 Burn-Value (uses condition_self_counter)
	var ef := _ef_stat(T.SELF, "burn", 1)
	ef.condition_self_counter = "action_count"
	ef.condition_self_counter_min = 5
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [ef]
	return u


func _build_ling_shou() -> UnitData:
	# T1 Beast-Companion — feeds nearest ally with +1 Damage on action.
	var u := _make("ling_shou", "Ling Shou", RarityType.COMMON, RoleType.CARRY, 1,
			260, 1, 3.0, 6)
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 16}
	# Base-Kit: ON_ACTION → +1 Damage for this fight to lowest-hp ally (Beast-Bond)
	var ef := _ef_stat(T.TARGET_ALLY, "damage", 1)
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [ef]
	return u


# ── T2 Units ───────────────────────────────────────────────────────────────

func _build_su_yi() -> UnitData:
	# T2 Crit-Assassin (2s CD). ON_CRIT → +2 Damage (stacks).
	var u := _make("su_yi", "Su Yi", RarityType.UNCOMMON, RoleType.ASSASSIN, 2,
			240, 1, 2.0, 7)
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 10}
	u.crit_chance = 15
	u.crit_damage_pct = 200
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _build_mecha_cultivator() -> UnitData:
	# T2 Cross to Roboter. DAMAGE+SHIELD Fighter. ON_HIT_RECEIVED → +2 Damage +5 HP.
	var u := _make("mecha_cultivator", "Mecha-Cultivator",
			RarityType.UNCOMMON, RoleType.FIGHTER, 2, 380, 1, 5.0, 8)
	u.themes = PackedStringArray(["Xianxia", "Roboter"])
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 30, KW.SHIELD: 18}
	u.ally_target_mode = TargetMode.SELF
	u.mana_cost = 60
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 2),
		_ef_stat(T.SELF, "hp", 5),
	]
	return u


func _build_office_cultivator() -> UnitData:
	# T2 Cross to Memes. Pure-SHIELD, tick-based Shield-Value stacking.
	var u := _make("office_cultivator", "Office-Cultivator",
			RarityType.UNCOMMON, RoleType.SUPPORT, 2, 320, 3, 6.0, 5)
	u.themes = PackedStringArray(["Xianxia", "Memes"])
	u.keywords = [KW.SHIELD]
	u.keyword_values = {KW.SHIELD: 22}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	# Base-Kit: EVERY_60_TICKS (1s) → +2 Shield-Value (Overtime-Grind)
	u.passive_trigger = AbilityTrigger.EVERY_N_TICKS
	u.passive_trigger_param = 1.0
	u.passive_effects = [_ef_stat(T.SELF, "shield", 2)]
	return u


# ── T3 Units ───────────────────────────────────────────────────────────────

func _build_gang_shen() -> UnitData:
	# T3 Body-Cultivator-Tank. ON_HIT_RECEIVED → +8 HP +1 Damage.
	var u := _make("gang_shen", "Gang Shen", RarityType.RARE, RoleType.TANK, 3,
			480, 1, 7.0, 9)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 32, KW.SHIELD: 25}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [
		_ef_stat(T.SELF, "hp", 8),
		_ef_stat(T.SELF, "damage", 1),
	]
	return u


func _build_yao_shi() -> UnitData:
	# T3 ex-Wuxia. HEAL+POISON Support. ON_HEAL_ACTION → +1 Heal-Value.
	var u := _make("yao_shi", "Yao Shi", RarityType.RARE, RoleType.SUPPORT, 3,
			320, 3, 5.0, 6)
	u.keywords = [KW.HEALING, KW.POISON]
	u.keyword_values = {KW.HEALING: 24, KW.POISON: 2}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	# BATTLE_END extra: +1 perm Poison-Value to allies with POISON keyword.
	# (Run-permanent — flagged via is_run_permanent.)
	var ef := _ef_stat(T.ALL_ALLIES, "poison", 1)
	ef.is_run_permanent = true
	ef.condition_keyword = KW.POISON   # only allies with POISON keyword
	ef.condition_value_min = 1
	u.extra_passives = [_passive(AbilityTrigger.BATTLE_END, [ef])]
	return u


func _build_jian_ling() -> UnitData:
	# T3 Sword-Spirit Crit-Carry. ON_CRIT → +2 Damage +1 Crit-Chance.
	var u := _make("jian_ling", "Jian Ling", RarityType.RARE, RoleType.CARRY, 3,
			220, 2, 3.0, 7)
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 25}
	u.crit_chance = 25
	u.crit_damage_pct = 200
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 2),
		_ef_stat(T.SELF, "crit_chance", 1),
	]
	return u


func _build_fenghuang() -> UnitData:
	# T3 ex-ChinMyth Phoenix. Pure-BURN with once_per_fight Rebirth.
	var u := _make("fenghuang", "Fenghuang", RarityType.RARE, RoleType.CARRY, 3,
			400, 3, 6.0, 7)
	u.keywords = [KW.BURN]
	u.keyword_values = {KW.BURN: 5}
	# Primary: ON_BURN_DEALT → +1 own burn-value (stacks)
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "burn", 1)]
	# Extra (once_per_fight): REBIRTH at HP<20%
	var heal_ef := AbilityEffectData.new()
	heal_ef.effect = E.KEYWORD_APPLY
	heal_ef.target = T.SELF
	heal_ef.keyword = KW.HEALING
	heal_ef.value = 0
	heal_ef.value_from_caster_stat = "max_hp"
	heal_ef.value_scale_percent = 50
	heal_ef.condition_self_hp_pct_below = 20
	var buff_ef := _ef_stat(T.SELF, "burn", 2)
	buff_ef.condition_self_hp_pct_below = 20
	u.extra_passives = [_passive(AbilityTrigger.ON_HIT_RECEIVED,
			[heal_ef, buff_ef], true)]
	return u


# ── T4 Units ───────────────────────────────────────────────────────────────

func _build_lei_tian() -> UnitData:
	# T4 DAMAGE+STUN Crit-Carry. ON_STUN_APPLIED → +1 Damage +1 Crit-Chance.
	var u := _make("lei_tian", "Lei Tian", RarityType.ULTRA, RoleType.CARRY, 4,
			320, 3, 4.0, 8)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 28, KW.STUN: 1 * TICKS_PER_SEC}
	u.crit_chance = 10
	u.crit_damage_pct = 250
	# Base-Kit: ON_STUN_APPLIED → +1 Damage +1 Crit-Chance (Donner-Cultivation)
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 1),
		_ef_stat(T.SELF, "crit_chance", 1),
	]
	return u


func _build_bai_mei() -> UnitData:
	# T4 Chain-Hub Support. HEAL+HASTE. ON_ACTION → +5 HP to Xianxia-Allies.
	var u := _make("bai_mei", "Bai Mei", RarityType.ULTRA, RoleType.SUPPORT, 4,
			540, 3, 8.0, 7)
	u.keywords = [KW.HEALING, KW.HASTE]
	u.keyword_values = {KW.HEALING: 38, KW.HASTE: 2 * TICKS_PER_SEC}
	u.mana_cost = 70
	# Base-Kit: ON_ACTION → +5 HP to all Xianxia-Allies (theme-filter)
	var ef := _ef_stat(T.ALL_ALLIES, "hp", 5)
	ef.condition_ally_theme = "Xianxia"
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [ef]
	# Extra Passive: ON_ALLY_ACTION → CDR 6 ticks on random ally (Pattern-B Hub)
	u.extra_passives = [_passive(
			AbilityTrigger.ON_ALLY_HEALED,   # closest existing reaction trigger
			[_ef_cdr(T.RANDOM_ALLIES, 6)])]
	u.extra_passives[0].effects[0].target_param = 1
	return u


func _build_tian_jian() -> UnitData:
	# T4 Pure-Xianxia Anchor — Heaven-Sword-Single-Target. EVERY_N_TICKS → +3 Damage.
	var u := _make("tian_jian", "Tian Jian", RarityType.ULTRA, RoleType.FIGHTER, 4,
			700, 1, 5.0, 9)
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 110}
	u.crit_chance = 25
	u.crit_damage_pct = 250
	u.mana_cost = 90
	u.passive_trigger = AbilityTrigger.EVERY_N_TICKS
	u.passive_trigger_param = 2.0
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 3),
		_ef_stat(T.SELF, "crit_chance", 1),
	]
	return u


# ── T5 Units ───────────────────────────────────────────────────────────────

func _build_long_yan() -> UnitData:
	# T5 Dragon-Fusion Pure-BURN. Per 5 action_count → +1 Burn-Value.
	var u := _make("long_yan", "Long Yan", RarityType.LEGENDARY, RoleType.CARRY, 5,
			620, 2, 6.0, 8)
	u.keywords = [KW.BURN]
	u.keyword_values = {KW.BURN: 5}
	u.mana_cost = 80
	# Base-Kit: ON_ACTION + condition action_count >= 5 → +1 Burn
	var ef := _ef_stat(T.SELF, "burn", 1)
	ef.condition_self_counter = "action_count"
	ef.condition_self_counter_min = 5
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [ef]
	return u


func _build_tian_mo() -> UnitData:
	# T5 Heavenly-Demon-Returner — KMR + Xianxia cross. COMBAT_START Self-Burst.
	var u := _make("tian_mo", "Tian Mo", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			780, 1, 12.0, 10)
	u.themes = PackedStringArray(["Xianxia", "KoreanMurimReturner"])
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 220, KW.STUN: 1 * TICKS_PER_SEC}
	u.crit_chance = 20
	u.crit_damage_pct = 250
	u.mana_cost = 100
	# COMBAT_START once_per_fight: +60 Damage +30 Crit-Chance + lightning-burst
	u.passive_trigger = AbilityTrigger.COMBAT_START
	u.passive_once_per_fight = true
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 60),
		_ef_stat(T.SELF, "crit_chance", 30),
		_ef_kw(T.ALL_ENEMIES, KW.DAMAGE, 150),
		_ef_kw(T.ALL_ENEMIES, KW.STUN, 1 * TICKS_PER_SEC),
	]
	return u


func _build_qinglong() -> UnitData:
	# T5 ex-ChinMyth Azure-Dragon. DAMAGE+BURN compound.
	var u := _make("qinglong", "Qinglong", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			700, 1, 7.0, 10)
	u.keywords = [KW.DAMAGE, KW.BURN]
	u.keyword_values = {KW.DAMAGE: 80, KW.BURN: 3}
	u.crit_chance = 15
	u.crit_damage_pct = 250
	u.mana_cost = 100
	# Base-Kit: ON_BURN_DEALT → +3 Damage (Dragon-Roar)
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 3)]
	# Extra: Per 5 burn_dealt_count → +1 Burn-Value
	var ef := _ef_stat(T.SELF, "burn", 1)
	ef.condition_self_counter = "burn_dealt_count"
	ef.condition_self_counter_min = 5
	u.extra_passives = [_passive(AbilityTrigger.ON_BURN_DEALT, [ef])]
	return u
