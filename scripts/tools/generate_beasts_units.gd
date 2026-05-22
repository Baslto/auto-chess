# Generator for Tiere units (M54). 10 units. Wilde-Natur-Beast-Cluster.
# Cross: Wolf (Nordic), Spinne (Yokai), Krake (Piraten).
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
const OUT_DIR := "res://data/units/themes/beasts/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_wolf(), _adler(),
		_spinne(), _krake(),
		_baer(), _schlange(), _tiger(),
		_elefant(), _skorpion(),
		_megalodon(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK: push_error("save failed"); quit(1); return
		print("  ✓ saved %s" % path)
	print("generated %d Tiere units" % units.size())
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Tiere"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS; ef.target = target
	ef.stat = stat; ef.value = value
	return ef


func _wolf() -> UnitData:
	# T1 Tiere + Nordic cross. DAMAGE+HASTE Pack-Hunter.
	var u := _make("wolf", "Wolf", RarityType.COMMON, RoleType.ASSASSIN, 1,
			240, 1, 2.5, 6, PackedStringArray(["Tiere", "Nordic"]))
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 14, KW.HASTE: 0.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _adler() -> UnitData:
	var u := _make("adler", "Adler", RarityType.COMMON, RoleType.CARRY, 1,
			220, 3, 3.0, 6)
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 14, KW.HASTE: 0.5 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _spinne() -> UnitData:
	# T2 Tiere + Yokai cross. POISON+SLOW Web-Trapper.
	var u := _make("spinne", "Spinne", RarityType.UNCOMMON, RoleType.CARRY, 2,
			240, 2, 3.0, 6, PackedStringArray(["Tiere", "Yokai"]))
	u.keywords = [KW.POISON, KW.SLOW]
	u.keyword_values = {KW.POISON: 3, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_POISON_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _krake() -> UnitData:
	# T2 Tiere + Piraten cross. STUN+SLOW Tentacle-Grabber.
	var u := _make("krake", "Krake", RarityType.UNCOMMON, RoleType.CARRY, 2,
			280, 2, 4.0, 7, PackedStringArray(["Tiere", "Piraten"]))
	u.keywords = [KW.STUN, KW.SLOW]
	u.keyword_values = {KW.STUN: 1.0 * TICKS_PER_SEC, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "slow", 4)]
	return u


func _baer() -> UnitData:
	var u := _make("baer", "Bär", RarityType.RARE, RoleType.TANK, 3,
			420, 1, 5.0, 8)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 26, KW.SHIELD: 16}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _schlange() -> UnitData:
	# T3 Pure-POISON Snake-Strike Assassin.
	var u := _make("schlange", "Schlange", RarityType.RARE, RoleType.ASSASSIN, 3,
			260, 1, 3.0, 7)
	u.keywords = [KW.POISON]; u.keyword_values = {KW.POISON: 5}
	u.crit_chance = 20
	u.passive_trigger = AbilityTrigger.ON_POISON_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _tiger() -> UnitData:
	# T3 Pure-DAMAGE Crit Apex.
	var u := _make("tiger", "Tiger", RarityType.RARE, RoleType.CARRY, 3,
			320, 1, 3.0, 7)
	u.keywords = [KW.DAMAGE]; u.keyword_values = {KW.DAMAGE: 28}
	u.crit_chance = 25; u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _elefant() -> UnitData:
	var u := _make("elefant", "Elefant", RarityType.ULTRA, RoleType.TANK, 4,
			620, 1, 6.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 32, KW.STUN: 1.0 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _skorpion() -> UnitData:
	var u := _make("skorpion", "Skorpion", RarityType.ULTRA, RoleType.ASSASSIN, 4,
			340, 1, 3.0, 8)
	u.keywords = [KW.POISON]; u.keyword_values = {KW.POISON: 7}
	u.crit_chance = 25; u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_POISON_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _megalodon() -> UnitData:
	# T5 DAMAGE+POISON Ocean-Apex.
	var u := _make("megalodon", "Megalodon", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			720, 1, 6.0, 11)
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 75, KW.POISON: 4}
	u.crit_chance = 20; u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	return u
