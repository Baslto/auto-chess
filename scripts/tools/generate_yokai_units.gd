# Generator for Yokai units (M46, Phase 5). 9 units per
# design/themes/yokai.md. SLOW-primary mythological-Japan-cluster.
# Cross-units: Inugami-Doge (Memes), Pop-Idol-Kitsune (Magical-Girls).
#
# Run: godot --headless --script res://scripts/tools/generate_yokai_units.gd
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const PassiveData := preload("res://scripts/data/passive_data.gd")

const T := AbilityEffectData.Target
const E := AbilityEffectData.Effect
const KW := KeywordType

const OUT_DIR := "res://data/units/themes/yokai/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_build_kappa(),
		_build_inugami_doge(),
		_build_tanuki(),
		_build_pop_idol_kitsune(),
		_build_nure_onna(),
		_build_tengu(),
		_build_yurei(),
		_build_kitsune(),
		_build_oni(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d Yokai units" % units.size())
	quit(0)


# ── Helpers ────────────────────────────────────────────────────────────────

func _make(uid: String, name: String, rarity: int, role: int, cost: int,
		hp: int, range_: int, cd_sec: float, threat: int,
		themes: PackedStringArray = PackedStringArray()) -> UnitData:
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Yokai"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	return ef


func _ef_kw(target: int, kw: int, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.KEYWORD_APPLY
	ef.target = target
	ef.keyword = kw
	ef.value = value
	return ef


func _passive(trigger: int, effects: Array, once: bool = false,
		trigger_param: float = 0.0) -> PassiveData:
	var pd := PassiveData.new()
	pd.trigger = trigger
	pd.trigger_param = trigger_param
	var typed: Array[Resource] = []
	for ef in effects:
		typed.append(ef as Resource)
	pd.effects = typed
	pd.once_per_fight = once
	return pd


# ── T1 (2) ─────────────────────────────────────────────────────────────────

func _build_kappa() -> UnitData:
	# T1 Pure-SLOW Water-Wrestler. Base-Kit: ON_SLOW_APPLIED → +5 HP.
	var u := _make("kappa", "Kappa", RarityType.COMMON, RoleType.TANK, 1,
			380, 1, 5.0, 8)
	u.keywords = [KW.SLOW]
	u.keyword_values = {KW.SLOW: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "hp", 5)]
	return u


func _build_inugami_doge() -> UnitData:
	# T1 Yokai + Memes cross. DAMAGE+POISON Crit-Carry.
	var u := _make("inugami_doge", "Inugami-Doge", RarityType.COMMON,
			RoleType.CARRY, 1, 240, 1, 2.0, 6,
			PackedStringArray(["Yokai", "Memes"]))
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 12, KW.POISON: 1}
	u.crit_chance = 20
	u.crit_damage_pct = 210
	# Base-Kit: ON_CRIT → +1 Poison-Value (Such-Sharp-Teeth)
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


# ── T2 (2) ─────────────────────────────────────────────────────────────────

func _build_tanuki() -> UnitData:
	# T2 SLOW+DAMAGE Crit. ON_CRIT → +1 Damage stacks.
	var u := _make("tanuki", "Tanuki", RarityType.UNCOMMON, RoleType.CARRY, 2,
			260, 2, 3.0, 7)
	u.keywords = [KW.SLOW, KW.DAMAGE]
	u.keyword_values = {KW.SLOW: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 14}
	u.crit_chance = 15
	u.crit_damage_pct = 200
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _build_pop_idol_kitsune() -> UnitData:
	# T2 Yokai + Magical-Girls cross. HASTE+SLOW dual-buff/debuff.
	var u := _make("pop_idol_kitsune", "Pop-Idol-Kitsune",
			RarityType.UNCOMMON, RoleType.SUPPORT, 2, 280, 3, 5.0, 6,
			PackedStringArray(["Yokai", "MagicalGirls"]))
	u.keywords = [KW.HASTE, KW.SLOW]
	u.keyword_values = {KW.HASTE: 1.2 * TICKS_PER_SEC, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	# Base-Kit: ON_SLOW_APPLIED → +6 Ticks Haste-Duration (Encore-Building)
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "haste", 6)]
	return u


# ── T3 (2) ─────────────────────────────────────────────────────────────────

func _build_nure_onna() -> UnitData:
	# T3 POISON+SLOW Snake-Lady. ON_POISON_DEALT → +1 Poison-Value.
	var u := _make("nure_onna", "Nure-onna", RarityType.RARE, RoleType.CARRY, 3,
			320, 2, 4.0, 7)
	u.keywords = [KW.POISON, KW.SLOW]
	u.keyword_values = {KW.POISON: 3, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_POISON_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _build_tengu() -> UnitData:
	# T3 SLOW+DAMAGE Wind-Warrior. Per 5 action_count → +2 Damage.
	var u := _make("tengu", "Tengu", RarityType.RARE, RoleType.FIGHTER, 3,
			440, 1, 4.0, 8)
	u.keywords = [KW.SLOW, KW.DAMAGE]
	u.keyword_values = {KW.SLOW: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 30}
	var ef := _ef_stat(T.SELF, "damage", 2)
	ef.condition_self_counter = "action_count"
	ef.condition_self_counter_min = 5
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [ef]
	return u


# ── T4 (2) ─────────────────────────────────────────────────────────────────

func _build_yurei() -> UnitData:
	# T4 HEAL+SLOW Vengeance-Spirit Support. ON_HEAL_ACTION → +1 Heal-Value.
	var u := _make("yurei", "Yurei", RarityType.ULTRA, RoleType.SUPPORT, 4,
			420, 3, 6.0, 6)
	u.keywords = [KW.HEALING, KW.SLOW]
	u.keyword_values = {KW.HEALING: 28, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _build_kitsune() -> UnitData:
	# T4 SLOW+DAMAGE 9-Tails Assassin Crit. ON_CRIT → +2 Damage +1 Crit.
	var u := _make("kitsune", "Kitsune", RarityType.ULTRA, RoleType.ASSASSIN, 4,
			320, 2, 3.0, 8)
	u.keywords = [KW.SLOW, KW.DAMAGE]
	u.keyword_values = {KW.SLOW: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 35}
	u.crit_chance = 25
	u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 2),
		_ef_stat(T.SELF, "crit_chance", 1),
	]
	return u


# ── T5 (1) ─────────────────────────────────────────────────────────────────

func _build_oni() -> UnitData:
	# T5 DAMAGE+STUN Horned-Demon. ON_KILL → +5 Damage.
	var u := _make("oni", "Oni", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			720, 1, 6.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 90, KW.STUN: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	return u
