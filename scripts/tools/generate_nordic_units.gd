# Generator for Nordic units (M47, Phase 5). 9 units. STUN-primary.
# Cross-units: Magical Valkyrie (Magical-Girls), Cyber-Viking (Roboter).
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
const OUT_DIR := "res://data/units/themes/nordic/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_einherjar(), _skald(), _berserker(), _magical_valkyrie(),
		_cyber_viking(), _voelva(), _valkyrie(), _jotunn(), _thor(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d Nordic units" % units.size())
	quit(0)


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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Nordic"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	return ef


func _passive(trigger: int, effects: Array, once: bool = false) -> PassiveData:
	var pd := PassiveData.new()
	pd.trigger = trigger
	var typed: Array[Resource] = []
	for ef in effects:
		typed.append(ef as Resource)
	pd.effects = typed
	pd.once_per_fight = once
	return pd


# ── T1 ─────────────────────────────────────────────────────────────────────

func _einherjar() -> UnitData:
	# T1 Pure-SHIELD Shield-Wall Tank. ON_HIT_RECEIVED → +2 Shield-Value.
	var u := _make("einherjar", "Einherjar", RarityType.COMMON, RoleType.TANK, 1,
			360, 1, 5.0, 8)
	u.keywords = [KW.SHIELD]
	u.keyword_values = {KW.SHIELD: 22}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 2)]
	return u


func _skald() -> UnitData:
	# T1 HEAL+HASTE Bard. ON_HEAL_ACTION → +1 Heal-Value.
	var u := _make("skald", "Skald", RarityType.COMMON, RoleType.SUPPORT, 1,
			220, 3, 5.0, 5)
	u.keywords = [KW.HEALING, KW.HASTE]
	u.keyword_values = {KW.HEALING: 16, KW.HASTE: 1.5 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


# ── T2 ─────────────────────────────────────────────────────────────────────

func _berserker() -> UnitData:
	# T2 DAMAGE+STUN Crit Assassin. ON_CRIT → +2 Damage.
	var u := _make("berserker", "Berserker", RarityType.UNCOMMON,
			RoleType.ASSASSIN, 2, 250, 1, 3.0, 7)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 18, KW.STUN: 0.5 * TICKS_PER_SEC}
	u.crit_chance = 20
	u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _magical_valkyrie() -> UnitData:
	# T2 Nordic + Magical-Girls cross. HEAL+SHIELD Support.
	var u := _make("magical_valkyrie", "Magical Valkyrie",
			RarityType.UNCOMMON, RoleType.SUPPORT, 2, 280, 3, 5.0, 6,
			PackedStringArray(["Nordic", "MagicalGirls"]))
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 22, KW.SHIELD: 18}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [
		_ef_stat(T.SELF, "shield", 1),
		_ef_stat(T.SELF, "healing", 1),
	]
	# Awakening: ON_ALLY_DEATH once_per_fight → +15 Heal, +12 Shield, +1 Target
	var awaken: Array = [
		_ef_stat(T.SELF, "healing", 15),
		_ef_stat(T.SELF, "shield", 12),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	u.extra_passives = [_passive(AbilityTrigger.ON_ALLY_DEATH, awaken, true)]
	return u


# ── T3 ─────────────────────────────────────────────────────────────────────

func _cyber_viking() -> UnitData:
	# T3 Nordic + Roboter cross. STUN+SHIELD Tank with EMP-Discharge.
	var u := _make("cyber_viking", "Cyber-Viking", RarityType.RARE,
			RoleType.TANK, 3, 460, 1, 5.0, 9,
			PackedStringArray(["Nordic", "Roboter"]))
	u.keywords = [KW.STUN, KW.SHIELD]
	u.keyword_values = {KW.STUN: 1.0 * TICKS_PER_SEC, KW.SHIELD: 12}
	u.ally_target_mode = TargetMode.SELF
	# Base-Kit: ON_HIT_RECEIVED → +2 Shield-Value (Holo-Reinforcement)
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 2)]
	return u


func _voelva() -> UnitData:
	# T3 STUN+SLOW Seiðr-Witch Support.
	var u := _make("voelva", "Völva", RarityType.RARE, RoleType.SUPPORT, 3,
			280, 3, 6.0, 6)
	u.keywords = [KW.STUN, KW.SLOW]
	u.keyword_values = {KW.STUN: 0.8 * TICKS_PER_SEC, KW.SLOW: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "stun", 4)]
	return u


# ── T4 ─────────────────────────────────────────────────────────────────────

func _valkyrie() -> UnitData:
	# T4 HEAL+SHIELD Battle-Maiden. ON_ALLY_DEATH → +5 Shield to nearest.
	var u := _make("valkyrie", "Valkyrie", RarityType.ULTRA, RoleType.SUPPORT, 4,
			480, 3, 6.0, 7)
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 30, KW.SHIELD: 22}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_ALLY_DEATH
	u.passive_effects = [_ef_stat(T.SELF, "healing", 3)]
	return u


func _jotunn() -> UnitData:
	# T4 Pure-STUN Frost-Giant Tank. ON_HIT_RECEIVED → +3 HP.
	var u := _make("jotunn", "Jötunn", RarityType.ULTRA, RoleType.TANK, 4,
			620, 1, 7.0, 9)
	u.keywords = [KW.STUN]
	u.keyword_values = {KW.STUN: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "hp", 3)]
	return u


# ── T5 ─────────────────────────────────────────────────────────────────────

func _thor() -> UnitData:
	# T5 DAMAGE+STUN Thunder-God. ON_KILL → +5 Damage.
	var u := _make("thor", "Thor", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			700, 1, 6.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 85, KW.STUN: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	return u
