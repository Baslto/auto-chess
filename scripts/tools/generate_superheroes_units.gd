# Generator for Superhelden units (M52). 10 units. Hero-League with Plus-Ultra-Moment.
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
const OUT_DIR := "res://data/units/themes/superheroes/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_streamer(), _dr_recovery(),
		_inkblot(), _knight_watch(),
		_oma_garn(), _blur(), _plus_ultra(),
		_tech_mogul(), _mindbender(),
		_apex(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err]); quit(1); return
		print("  ✓ saved %s" % path)
	print("generated %d Superhelden units" % units.size())
	quit(0)


func _make(uid: String, name: String, rarity: int, role: int, cost: int,
		hp: int, range_: int, cd_sec: float, threat: int) -> UnitData:
	var u := UnitData.new()
	u.unit_id = uid; u.display_name = name
	u.rarity = rarity; u.role = role; u.cost = cost
	u.max_hp = hp; u.attack_range = range_
	u.action_cooldown_ticks = int(round(cd_sec * TICKS_PER_SEC))
	u.base_threat = threat
	u.themes = PackedStringArray(["Superheroes"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS; ef.target = target
	ef.stat = stat; ef.value = value
	return ef


func _streamer() -> UnitData:
	# T1 HASTE+DAMAGE Modern-Streamer-Hero.
	var u := _make("streamer_x", "STREAMER-X", RarityType.COMMON, RoleType.CARRY, 1,
			220, 3, 3.0, 5)
	u.keywords = [KW.HASTE, KW.DAMAGE]
	u.keyword_values = {KW.HASTE: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 14}
	u.passive_trigger = AbilityTrigger.ON_ALLY_HASTED
	u.passive_effects = [_ef_stat(T.TARGET_CONTEXT, "damage", 1)]
	return u


func _dr_recovery() -> UnitData:
	# T1 Pure-HEAL Anime-Healer.
	var u := _make("dr_recovery", "Dr. Recovery", RarityType.COMMON,
			RoleType.SUPPORT, 1, 220, 3, 5.0, 5)
	u.keywords = [KW.HEALING]; u.keyword_values = {KW.HEALING: 18}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _inkblot() -> UnitData:
	# T2 Pure-DAMAGE Crit Vigilante.
	var u := _make("inkblot", "Inkblot", RarityType.UNCOMMON, RoleType.ASSASSIN, 2,
			230, 1, 3.0, 6)
	u.keywords = [KW.DAMAGE]; u.keyword_values = {KW.DAMAGE: 18}
	u.crit_chance = 25; u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	# Awakening once_per_fight: ON_KILL → +15 Damage, +10 Crit
	var pd := PassiveData.new()
	pd.trigger = AbilityTrigger.ON_KILL
	pd.once_per_fight = true
	var typed: Array[Resource] = []
	for ef in [_ef_stat(T.SELF, "damage", 15), _ef_stat(T.SELF, "crit_chance", 10)]:
		typed.append(ef as Resource)
	pd.effects = typed
	u.extra_passives = [pd]
	return u


func _knight_watch() -> UnitData:
	# T2 DAMAGE+SLOW Batman-Detective.
	var u := _make("knight_watch", "Knight-Watch", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 250, 2, 4.0, 7)
	u.keywords = [KW.DAMAGE, KW.SLOW]
	u.keyword_values = {KW.DAMAGE: 18, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _oma_garn() -> UnitData:
	# T3 Pure-SHIELD Knit-Oma Tank.
	var u := _make("oma_garn", "Oma Garn", RarityType.RARE, RoleType.TANK, 3,
			440, 1, 5.0, 8)
	u.keywords = [KW.SHIELD]; u.keyword_values = {KW.SHIELD: 28}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 3)]
	return u


func _blur() -> UnitData:
	# T3 Pure-HASTE Speedster-Support.
	var u := _make("blur", "Blur", RarityType.RARE, RoleType.SUPPORT, 3,
			280, 3, 4.0, 7)
	u.keywords = [KW.HASTE]; u.keyword_values = {KW.HASTE: 2.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_ALLY_HASTED
	u.passive_effects = [_ef_stat(T.TARGET_CONTEXT, "damage", 2)]
	return u


func _plus_ultra() -> UnitData:
	# T3 DAMAGE BNHA-Hero with HP<50% Awakening.
	var u := _make("plus_ultra", "Plus-Ultra", RarityType.RARE, RoleType.FIGHTER, 3,
			420, 1, 4.0, 8)
	u.keywords = [KW.DAMAGE]; u.keyword_values = {KW.DAMAGE: 30}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 3)]
	var pd := PassiveData.new()
	pd.trigger = AbilityTrigger.ON_HIT_RECEIVED
	pd.once_per_fight = true
	var typed: Array[Resource] = []
	for ef in [_ef_stat(T.SELF, "damage", 30), _ef_stat(T.SELF, "action_targets", 1)]:
		ef.condition_self_hp_pct_below = 50
		typed.append(ef as Resource)
	pd.effects = typed
	u.extra_passives = [pd]
	return u


func _tech_mogul() -> UnitData:
	# T4 DAMAGE+SHIELD Iron-Man-Style.
	var u := _make("tech_mogul", "Tech-Mogul", RarityType.ULTRA, RoleType.CARRY, 4,
			480, 2, 4.0, 9)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 38, KW.SHIELD: 20}
	u.crit_chance = 18
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _mindbender() -> UnitData:
	# T4 STUN+DAMAGE Psychic-Hero.
	var u := _make("mindbender", "Mindbender", RarityType.ULTRA, RoleType.CARRY, 4,
			380, 3, 5.0, 8)
	u.keywords = [KW.STUN, KW.DAMAGE]
	u.keyword_values = {KW.STUN: 1.5 * TICKS_PER_SEC, KW.DAMAGE: 32}
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "stun", 6)]
	return u


func _apex() -> UnitData:
	# T5 DAMAGE+STUN All-Might-Style with Plus-Ultra Awakening.
	var u := _make("apex", "Apex", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			700, 1, 5.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 80, KW.STUN: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 20; u.crit_damage_pct = 240
	u.passive_trigger = AbilityTrigger.COMBAT_START
	u.passive_once_per_fight = true
	var typed: Array[Resource] = []
	for ef in [_ef_stat(T.SELF, "damage", 30), _ef_stat(T.SELF, "crit_chance", 15)]:
		typed.append(ef as Resource)
	u.passive_effects = typed
	return u
