# Generator for Memes units (M55). 9 units. Internet-Meme cluster.
# Cross: Doge (Tiere).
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
const OUT_DIR := "res://data/units/themes/memes/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_npc(), _doge(), _trollface(), _sad_pepe(),
		_stonks_man(), _karen(), _this_is_fine(), _gigachad(), _nyan_cat(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err]); quit(1); return
		print("  ✓ saved %s" % path)
	print("generated %d Memes units" % units.size())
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Memes"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS; ef.target = target
	ef.stat = stat; ef.value = value
	return ef


func _npc() -> UnitData:
	# T1 Pure-DAMAGE Generic NPC.
	var u := _make("npc", "NPC", RarityType.COMMON, RoleType.FIGHTER, 1, 280, 1, 4.0, 6)
	u.keywords = [KW.DAMAGE]; u.keyword_values = {KW.DAMAGE: 16}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _doge() -> UnitData:
	# T1 Memes + Tiere cross. DAMAGE+HASTE Wow-Speed.
	var u := _make("doge", "Doge", RarityType.COMMON, RoleType.CARRY, 1,
			220, 1, 2.0, 6, PackedStringArray(["Memes", "Tiere"]))
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 12, KW.HASTE: 0.5 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _trollface() -> UnitData:
	# T2 DAMAGE Crit Trolling-Carry.
	var u := _make("trollface", "Trollface", RarityType.UNCOMMON, RoleType.CARRY, 2,
			250, 2, 3.0, 7)
	u.keywords = [KW.DAMAGE]; u.keyword_values = {KW.DAMAGE: 20}
	u.crit_chance = 25; u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "crit_chance", 2)]
	return u


func _sad_pepe() -> UnitData:
	# T2 HEAL+SLOW Sad-Support.
	var u := _make("sad_pepe", "Sad Pepe", RarityType.UNCOMMON, RoleType.SUPPORT, 2,
			240, 3, 5.0, 6)
	u.keywords = [KW.HEALING, KW.SLOW]
	u.keyword_values = {KW.HEALING: 20, KW.SLOW: 1.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _stonks_man() -> UnitData:
	# T3 HASTE+SHIELD Stonks-Buff Support.
	var u := _make("stonks_man", "Stonks-Man", RarityType.RARE, RoleType.SUPPORT, 3,
			320, 3, 5.0, 6)
	u.keywords = [KW.HASTE, KW.SHIELD]
	u.keyword_values = {KW.HASTE: 1.5 * TICKS_PER_SEC, KW.SHIELD: 15}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_ALLY_HASTED
	u.passive_effects = [_ef_stat(T.TARGET_CONTEXT, "damage", 1)]
	return u


func _karen() -> UnitData:
	# T4 STUN+DAMAGE Karen-Demand Carry.
	var u := _make("karen", "Karen", RarityType.ULTRA, RoleType.CARRY, 4,
			420, 2, 5.0, 8)
	u.keywords = [KW.STUN, KW.DAMAGE]
	u.keyword_values = {KW.STUN: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 32}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_STUN_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


func _this_is_fine() -> UnitData:
	# T4 Pure-SHIELD Denial-Tank.
	var u := _make("this_is_fine", "This-is-Fine", RarityType.ULTRA, RoleType.TANK, 4,
			580, 1, 6.0, 9)
	u.keywords = [KW.SHIELD]; u.keyword_values = {KW.SHIELD: 35}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 3)]
	return u


func _gigachad() -> UnitData:
	# T5 DAMAGE+STUN Sigma-Fighter.
	var u := _make("gigachad", "Gigachad", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			700, 1, 6.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 90, KW.STUN: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 20; u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	return u


func _nyan_cat() -> UnitData:
	# T5 HASTE-fast Carry. ON_ACTION → +1 Damage stacks (Rainbow-Streak).
	var u := _make("nyan_cat", "Nyan Cat", RarityType.LEGENDARY, RoleType.CARRY, 5,
			520, 3, 2.0, 9)
	u.keywords = [KW.DAMAGE, KW.HASTE]
	u.keyword_values = {KW.DAMAGE: 55, KW.HASTE: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 20
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u
