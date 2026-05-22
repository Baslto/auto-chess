# Generator for Fey units (M48). 9 units. HEAL-primary. Cross: Beast-Druid (Tiere),
# Punk-Banshee (Memes).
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
const OUT_DIR := "res://data/units/themes/fey/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_pixie(), _phooka(), _dryad(), _punk_banshee(),
		_druid(), _beast_druid(), _banshee(), _unicorn(), _treant(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d Fey units" % units.size())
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Fey"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	return ef


# ── T1 ─────────────────────────────────────────────────────────────────────

func _pixie() -> UnitData:
	# T1 Pure-HEAL Faerie. ON_HEAL_ACTION → +1 Heal-Value.
	var u := _make("pixie", "Pixie", RarityType.COMMON, RoleType.SUPPORT, 1,
			200, 3, 4.0, 4)
	u.keywords = [KW.HEALING]
	u.keyword_values = {KW.HEALING: 15}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _phooka() -> UnitData:
	# T1 DAMAGE+SLOW Trickster Crit Assassin.
	var u := _make("phooka", "Phooka", RarityType.COMMON, RoleType.ASSASSIN, 1,
			240, 1, 3.0, 6)
	u.keywords = [KW.DAMAGE, KW.SLOW]
	u.keyword_values = {KW.DAMAGE: 14, KW.SLOW: 0.8 * TICKS_PER_SEC}
	u.crit_chance = 18
	u.crit_damage_pct = 210
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


# ── T2 ─────────────────────────────────────────────────────────────────────

func _dryad() -> UnitData:
	# T2 HEAL+SHIELD Tree-Tank. ON_HEAL_ACTION → +1 Shield-Value.
	var u := _make("dryad", "Dryad", RarityType.UNCOMMON, RoleType.TANK, 2,
			400, 1, 5.0, 8)
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 18, KW.SHIELD: 16}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "shield", 1)]
	return u


func _punk_banshee() -> UnitData:
	# T2 Fey + Memes cross. DAMAGE+POISON Death-Metal-Carry. ON_ACTION → +1 Damage +1 Poison.
	var u := _make("punk_banshee", "Punk-Banshee", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 240, 3, 4.0, 7,
			PackedStringArray(["Fey", "Memes"]))
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 14, KW.POISON: 2}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 1),
		_ef_stat(T.SELF, "poison", 1),
	]
	return u


# ── T3 ─────────────────────────────────────────────────────────────────────

func _druid() -> UnitData:
	# T3 HEAL+HASTE Nature-Mage Support.
	var u := _make("druid", "Druid", RarityType.RARE, RoleType.SUPPORT, 3,
			320, 3, 5.0, 7)
	u.keywords = [KW.HEALING, KW.HASTE]
	u.keyword_values = {KW.HEALING: 26, KW.HASTE: 1.5 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


func _beast_druid() -> UnitData:
	# T3 Fey + Tiere cross. DAMAGE+HEAL Carry.
	var u := _make("beast_druid", "Beast-Druid", RarityType.RARE, RoleType.CARRY, 3,
			320, 2, 5.0, 7,
			PackedStringArray(["Fey", "Tiere"]))
	u.keywords = [KW.DAMAGE, KW.HEALING]
	u.keyword_values = {KW.DAMAGE: 28, KW.HEALING: 12}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 3)]
	return u


# ── T4 ─────────────────────────────────────────────────────────────────────

func _banshee() -> UnitData:
	# T4 DAMAGE+POISON Wailing-Spirit. ON_ACTION → +1 Damage +1 Poison stacks.
	var u := _make("banshee", "Banshee", RarityType.ULTRA, RoleType.CARRY, 4,
			360, 3, 5.0, 7)
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 30, KW.POISON: 3}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 1),
		_ef_stat(T.SELF, "poison", 1),
	]
	return u


func _unicorn() -> UnitData:
	# T4 Pure-HEAL Mega-Healer. EVERY_N_TICKS → +2 Heal-Value (Sacred-Aura).
	var u := _make("unicorn", "Unicorn", RarityType.ULTRA, RoleType.SUPPORT, 4,
			420, 3, 6.0, 7)
	u.keywords = [KW.HEALING]
	u.keyword_values = {KW.HEALING: 40}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.EVERY_N_TICKS
	u.passive_trigger_param = 2.0
	u.passive_effects = [_ef_stat(T.SELF, "healing", 2)]
	return u


# ── T5 ─────────────────────────────────────────────────────────────────────

func _treant() -> UnitData:
	# T5 SHIELD+SLOW Ancient Tree-Wall.
	var u := _make("treant", "Treant", RarityType.LEGENDARY, RoleType.TANK, 5,
			780, 1, 8.0, 11)
	u.keywords = [KW.SHIELD, KW.SLOW]
	u.keyword_values = {KW.SHIELD: 40, KW.SLOW: 2.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 3)]
	return u
