# Generator for Fahrzeuge units (M53). 12 units. Funky-Mix Vehicle-Cluster.
# Cross: Wizard-Broom (Fey), UFO (Roboter), Drachen-Bus (Xianxia).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

const T := AbilityEffectData.Target
const E := AbilityEffectData.Effect
const KW := KeywordType
const OUT_DIR := "res://data/units/themes/vehicles/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_escooter(), _ambulance(), _bumper_car(),
		_police_car(), _wizard_broom(), _apache(),
		_race_car(), _fire_truck(), _ice_cream_truck(),
		_tank(), _ufo(),
		_drachen_bus(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed: %s" % u.unit_id); quit(1); return
		print("  ✓ saved %s" % path)
	print("generated %d Fahrzeuge units" % units.size())
	quit(0)


func _make(uid: String, name: String, rarity: int, role: int, cost: int,
		hp: int, range_: int, cd_sec: float, threat: int,
		themes: PackedStringArray = PackedStringArray()) -> UnitData:
	var u := UnitData.new()
	u.unit_id = uid; u.display_name = name
	u.rarity = rarity; u.role = role; u.cost = cost
	u.max_hp = hp; u.attack_range = range_
	u.action_cooldown_ticks = int(round(cd_sec * TICKS_PER_SEC))
	u.base_threat = threat
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Fahrzeuge"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS; ef.target = target
	ef.stat = stat; ef.value = value
	return ef


# ── T1 (3) ─────────────────────────────────────────────────────────────────

func _escooter() -> UnitData:
	var u := _make("e_scooter", "E-Scooter", RarityType.COMMON, RoleType.CARRY, 1,
			220, 1, 2.0, 5)
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 10, KW.HASTE: 0.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _ambulance() -> UnitData:
	var u := _make("ambulance", "Ambulance", RarityType.COMMON, RoleType.SUPPORT, 1,
			240, 3, 5.0, 5)
	u.keywords = [KW.HEALING]; u.keyword_values = {KW.HEALING: 18}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _bumper_car() -> UnitData:
	var u := _make("bumper_car", "Bumper-Car", RarityType.COMMON, RoleType.TANK, 1,
			320, 1, 4.0, 7)
	u.keywords = [KW.STUN, KW.SHIELD]
	u.keyword_values = {KW.STUN: 0.5 * TICKS_PER_SEC, KW.SHIELD: 12}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 2)]
	return u


# ── T2 (3) ─────────────────────────────────────────────────────────────────

func _police_car() -> UnitData:
	var u := _make("police_car", "Police-Car", RarityType.UNCOMMON, RoleType.CARRY, 2,
			260, 2, 4.0, 6)
	u.keywords = [KW.SLOW]; u.keyword_values = {KW.SLOW: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "slow", 4)]
	return u


func _wizard_broom() -> UnitData:
	# T2 Fahrzeuge + Fey cross.
	var u := _make("wizard_broom", "Wizard-Broom", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 240, 2, 3.0, 7,
			PackedStringArray(["Fahrzeuge", "Fey"]))
	u.keywords = [KW.DAMAGE]; u.keyword_values = {KW.DAMAGE: 20}
	u.crit_chance = 25; u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _apache() -> UnitData:
	var u := _make("apache", "Apache", RarityType.UNCOMMON, RoleType.CARRY, 2,
			280, 3, 4.0, 7)
	u.keywords = [KW.DAMAGE, KW.SLOW]
	u.keyword_values = {KW.DAMAGE: 18, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


# ── T3 (3) ─────────────────────────────────────────────────────────────────

func _race_car() -> UnitData:
	var u := _make("race_car", "Race-Car", RarityType.RARE, RoleType.CARRY, 3,
			280, 2, 2.0, 7)
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 22, KW.HASTE: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 20
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _fire_truck() -> UnitData:
	var u := _make("fire_truck", "Fire-Truck", RarityType.RARE, RoleType.SUPPORT, 3,
			380, 3, 5.0, 7)
	u.keywords = [KW.HEALING, KW.BURN]
	u.keyword_values = {KW.HEALING: 26, KW.BURN: 3}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _ice_cream_truck() -> UnitData:
	var u := _make("ice_cream_truck", "Ice-Cream-Truck", RarityType.RARE,
			RoleType.SUPPORT, 3, 360, 3, 6.0, 6)
	u.keywords = [KW.HEALING, KW.HASTE]
	u.keyword_values = {KW.HEALING: 24, KW.HASTE: 1.5 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "haste", 6)]
	return u


# ── T4 (2) ─────────────────────────────────────────────────────────────────

func _tank() -> UnitData:
	var u := _make("tank", "Tank", RarityType.ULTRA, RoleType.TANK, 4,
			720, 2, 7.0, 11)
	u.keywords = [KW.SHIELD, KW.DAMAGE]
	u.keyword_values = {KW.SHIELD: 35, KW.DAMAGE: 38}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 3)]
	return u


func _ufo() -> UnitData:
	# T4 Fahrzeuge + Roboter cross.
	var u := _make("ufo", "UFO", RarityType.ULTRA, RoleType.CARRY, 4,
			380, 3, 4.0, 8,
			PackedStringArray(["Fahrzeuge", "Roboter"]))
	u.keywords = [KW.STUN, KW.DAMAGE]
	u.keyword_values = {KW.STUN: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 36}
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


# ── T5 (1) ─────────────────────────────────────────────────────────────────

func _drachen_bus() -> UnitData:
	# T5 Fahrzeuge + Xianxia cross.
	var u := _make("drachen_bus", "Drachen-Bus", RarityType.LEGENDARY,
			RoleType.FIGHTER, 5, 720, 2, 8.0, 11,
			PackedStringArray(["Fahrzeuge", "Xianxia"]))
	u.keywords = [KW.DAMAGE, KW.BURN]
	u.keyword_values = {KW.DAMAGE: 60, KW.BURN: 4}
	u.crit_chance = 15
	u.mana_cost = 100
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u
