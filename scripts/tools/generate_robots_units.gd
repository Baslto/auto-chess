# Generator for Roboter units (M49). 14 units. SHIELD-primary + HASTE-secondary.
# Cross: RUST-BUCKET-666 (Piraten), MAHOU-Δ (Magical-Girls).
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
const OUT_DIR := "res://data/units/themes/robots/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_wart1(), _wache2(), _boost3(),
		_merc7(), _scout5(), _inferno1(), _cryo_x(), _medic12(),
		_emp9(), _rust_bucket(), _mahou_delta(),
		_goliath(), _phantom(),
		_overlord(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d Roboter units" % units.size())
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Roboter"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	return ef


# ── T1 (3) ─────────────────────────────────────────────────────────────────

func _wart1() -> UnitData:
	# T1 Pure-SHIELD Wartungs-Drohne.
	var u := _make("wart_1", "WART-1", RarityType.COMMON, RoleType.SUPPORT, 1,
			200, 3, 4.0, 4)
	u.keywords = [KW.SHIELD]
	u.keyword_values = {KW.SHIELD: 18}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_SHIELD_GIVEN
	u.passive_effects = [_ef_stat(T.SELF, "shield", 1)]
	return u


func _wache2() -> UnitData:
	# T1 Pure-SHIELD Wachposten-Tank.
	var u := _make("wache_2", "WACHE-2", RarityType.COMMON, RoleType.TANK, 1,
			380, 1, 5.0, 8)
	u.keywords = [KW.SHIELD]
	u.keyword_values = {KW.SHIELD: 22}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 2)]
	return u


func _boost3() -> UnitData:
	# T1 HASTE+SHIELD Beschleunigungs-Drohne.
	var u := _make("boost_3", "BOOST-3", RarityType.COMMON, RoleType.SUPPORT, 1,
			220, 3, 4.0, 5)
	u.keywords = [KW.HASTE, KW.SHIELD]
	u.keyword_values = {KW.HASTE: 1.5 * TICKS_PER_SEC, KW.SHIELD: 12}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	# Base-Kit: ON_ALLY_HASTED → +1 Damage to that ally (Haste-Inspiration)
	u.passive_trigger = AbilityTrigger.ON_ALLY_HASTED
	u.passive_effects = [_ef_stat(T.TARGET_CONTEXT, "damage", 1)]
	return u


# ── T2 (5) ─────────────────────────────────────────────────────────────────

func _merc7() -> UnitData:
	# T2 DAMAGE+SHIELD Cyborg-Söldner.
	var u := _make("merc_7", "MERC-7", RarityType.UNCOMMON, RoleType.FIGHTER, 2,
			320, 1, 4.0, 8)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 18, KW.SHIELD: 14}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _scout5() -> UnitData:
	# T2 DAMAGE+HASTE Späh-Drohne Crit.
	var u := _make("scout_5", "SCOUT-5", RarityType.UNCOMMON, RoleType.CARRY, 2,
			230, 3, 3.0, 6)
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 18, KW.HASTE: 0.8 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.crit_damage_pct = 210
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _inferno1() -> UnitData:
	# T2 Pure-BURN Plasma-Geschütz.
	var u := _make("inferno_1", "INFERNO-1", RarityType.UNCOMMON, RoleType.CARRY, 2,
			260, 3, 4.0, 6)
	u.keywords = [KW.BURN]
	u.keyword_values = {KW.BURN: 4}
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "burn", 1)]
	return u


func _cryo_x() -> UnitData:
	# T2 Pure-SLOW Kryo-Bot.
	var u := _make("cryo_x", "CRYO-X", RarityType.UNCOMMON, RoleType.CARRY, 2,
			260, 2, 4.0, 6)
	u.keywords = [KW.SLOW]
	u.keyword_values = {KW.SLOW: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "slow", 5)]
	return u


func _medic12() -> UnitData:
	# T2 HEAL+SHIELD Reparatur-Mech.
	var u := _make("medic_12", "MEDIC-12", RarityType.UNCOMMON, RoleType.SUPPORT, 2,
			260, 3, 5.0, 6)
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 22, KW.SHIELD: 16}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "shield", 1)]
	return u


# ── T3 (3) ─────────────────────────────────────────────────────────────────

func _emp9() -> UnitData:
	# T3 STUN+SHIELD EMP-Bot.
	var u := _make("emp_9", "EMP-9", RarityType.RARE, RoleType.SUPPORT, 3,
			340, 2, 5.0, 7)
	u.keywords = [KW.STUN, KW.SHIELD]
	u.keyword_values = {KW.STUN: 1.0 * TICKS_PER_SEC, KW.SHIELD: 12}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 2)]
	return u


func _rust_bucket() -> UnitData:
	# T3 Roboter + Piraten cross. DAMAGE+POISON Cyber-Pirate.
	var u := _make("rust_bucket_666", "RUST-BUCKET-666", RarityType.RARE,
			RoleType.CARRY, 3, 340, 1, 4.0, 7,
			PackedStringArray(["Roboter", "Piraten"]))
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 26, KW.POISON: 2}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 2),
		_ef_stat(T.SELF, "poison", 1),
	]
	return u


func _mahou_delta() -> UnitData:
	# T3 Roboter + Magical-Girls cross. DAMAGE+HASTE Crit Mech-Idol.
	var u := _make("mahou_delta", "MAHOU-Δ", RarityType.RARE,
			RoleType.CARRY, 3, 320, 3, 3.0, 7,
			PackedStringArray(["Roboter", "MagicalGirls"]))
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 18, KW.HASTE: 0.5 * TICKS_PER_SEC}
	u.crit_chance = 25
	u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 1),
		_ef_stat(T.SELF, "haste", 6),
	]
	return u


# ── T4 (2) ─────────────────────────────────────────────────────────────────

func _goliath() -> UnitData:
	# T4 Pure-SHIELD Heavy-Mech.
	var u := _make("goliath_mk4", "GOLIATH-MK4", RarityType.ULTRA, RoleType.TANK, 4,
			700, 1, 6.0, 10)
	u.keywords = [KW.SHIELD]
	u.keyword_values = {KW.SHIELD: 40}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 4)]
	return u


func _phantom() -> UnitData:
	# T4 DAMAGE+HASTE Stealth-Assassin Crit.
	var u := _make("phantom_delta", "PHANTOM-Δ", RarityType.ULTRA,
			RoleType.ASSASSIN, 4, 380, 1, 3.0, 8)
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 40, KW.HASTE: 0.5 * TICKS_PER_SEC}
	u.crit_chance = 30
	u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 3)]
	return u


# ── T5 (1) ─────────────────────────────────────────────────────────────────

func _overlord() -> UnitData:
	# T5 DAMAGE+SHIELD Master-Combat-AI.
	var u := _make("overlord_omega", "OVERLORD-Ω", RarityType.LEGENDARY,
			RoleType.FIGHTER, 5, 700, 2, 6.0, 10)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 65, KW.SHIELD: 30}
	u.crit_chance = 20
	u.crit_damage_pct = 230
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 2),
		_ef_stat(T.SELF, "shield", 2),
	]
	return u
