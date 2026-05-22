# Generator for Piraten units (M50). 13 units. POISON+DAMAGE dual-primary.
# Cross: Magical Sailor (Magical-Girls), Pirate-Doge (Memes).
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
const OUT_DIR := "res://data/units/themes/pirates/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_cabin_boy(), _powder_monkey(), _ship_doctor(),
		_navigator(), _magical_sailor(), _pirate_doge(), _cannoneer(),
		_boatswain(), _mei_niang(), _ouyang_feng(),
		_siren(), _dongfang(),
		_captain(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d Piraten units" % units.size())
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["Piraten"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	return ef


# ── T1 (3) ─────────────────────────────────────────────────────────────────

func _cabin_boy() -> UnitData:
	# T1 POISON+DAMAGE Crit Cabin-Boy.
	var u := _make("cabin_boy", "Cabin-Boy", RarityType.COMMON,
			RoleType.ASSASSIN, 1, 220, 1, 2.0, 6)
	u.keywords = [KW.POISON, KW.DAMAGE]
	u.keyword_values = {KW.POISON: 1, KW.DAMAGE: 14}
	u.crit_chance = 20
	u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _powder_monkey() -> UnitData:
	# T1 Pure-BURN Powder-Boy.
	var u := _make("powder_monkey", "Powder-Monkey", RarityType.COMMON,
			RoleType.CARRY, 1, 220, 3, 4.0, 5)
	u.keywords = [KW.BURN]
	u.keyword_values = {KW.BURN: 3}
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "burn", 1)]
	return u


func _ship_doctor() -> UnitData:
	# T1 POISON+HEAL Schiffs-Arzt.
	var u := _make("ship_doctor", "Ship-Doctor", RarityType.COMMON,
			RoleType.SUPPORT, 1, 240, 3, 5.0, 5)
	u.keywords = [KW.POISON, KW.HEALING]
	u.keyword_values = {KW.POISON: 1, KW.HEALING: 18}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


# ── T2 (4) ─────────────────────────────────────────────────────────────────

func _navigator() -> UnitData:
	# T2 Pure-HASTE Stern-Leser.
	var u := _make("navigator", "Navigator", RarityType.UNCOMMON,
			RoleType.SUPPORT, 2, 230, 3, 4.0, 6)
	u.keywords = [KW.HASTE]
	u.keyword_values = {KW.HASTE: 1.5 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_ALLY_HASTED
	u.passive_effects = [_ef_stat(T.TARGET_CONTEXT, "damage", 1)]
	return u


func _magical_sailor() -> UnitData:
	# T2 Piraten + Magical-Girls cross. HEAL+SHIELD with Awakening.
	var u := _make("magical_sailor", "Magical Sailor", RarityType.UNCOMMON,
			RoleType.SUPPORT, 2, 240, 3, 5.0, 6,
			PackedStringArray(["Piraten", "MagicalGirls"]))
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 20, KW.SHIELD: 15}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [
		_ef_stat(T.SELF, "healing", 1),
		_ef_stat(T.SELF, "shield", 1),
	]
	# Extra: ON_ALLY_DEATH once_per_fight → +12 Heal, +10 Shield, +1 Target
	var pd := PassiveData.new()
	pd.trigger = AbilityTrigger.ON_ALLY_DEATH
	pd.once_per_fight = true
	var typed: Array[Resource] = []
	for ef in [
		_ef_stat(T.SELF, "healing", 12),
		_ef_stat(T.SELF, "shield", 10),
		_ef_stat(T.SELF, "action_targets", 1),
	]:
		typed.append(ef as Resource)
	pd.effects = typed
	u.extra_passives = [pd]
	return u


func _pirate_doge() -> UnitData:
	# T2 Piraten + Memes cross. DAMAGE+POISON Crit Doge.
	var u := _make("pirate_doge", "Pirate-Doge", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 260, 1, 3.0, 6,
			PackedStringArray(["Piraten", "Memes"]))
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 14, KW.POISON: 1}
	u.crit_chance = 20
	u.crit_damage_pct = 210
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _cannoneer() -> UnitData:
	# T2 DAMAGE+BURN Kanonen-Spezialist.
	var u := _make("cannoneer", "Cannoneer", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 260, 3, 5.0, 7)
	u.keywords = [KW.DAMAGE, KW.BURN]
	u.keyword_values = {KW.DAMAGE: 20, KW.BURN: 3}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


# ── T3 (3) ─────────────────────────────────────────────────────────────────

func _boatswain() -> UnitData:
	# T3 SHIELD+HASTE Disziplin-Tank.
	var u := _make("boatswain", "Boatswain", RarityType.RARE, RoleType.TANK, 3,
			420, 1, 5.0, 9)
	u.keywords = [KW.SHIELD, KW.HASTE]
	u.keyword_values = {KW.SHIELD: 22, KW.HASTE: 1.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.SELF
	u.passive_trigger = AbilityTrigger.ON_ALLY_DEATH
	u.passive_effects = [_ef_stat(T.SELF, "shield", 5)]
	return u


func _mei_niang() -> UnitData:
	# T3 Pure-POISON ex-Wuxia Femme-Fatale.
	var u := _make("mei_niang", "Mei Niang", RarityType.RARE, RoleType.CARRY, 3,
			280, 1, 4.0, 7)
	u.keywords = [KW.POISON]
	u.keyword_values = {KW.POISON: 4}
	u.passive_trigger = AbilityTrigger.ON_POISON_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _ouyang_feng() -> UnitData:
	# T3 DAMAGE+POISON ex-Wuxia Toad-Master.
	var u := _make("ouyang_feng", "Ouyang Feng", RarityType.RARE,
			RoleType.CARRY, 3, 320, 2, 4.0, 7)
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 28, KW.POISON: 2}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


# ── T4 (2) ─────────────────────────────────────────────────────────────────

func _siren() -> UnitData:
	# T4 POISON+SLOW Mermaid-Charmer.
	var u := _make("siren", "Siren", RarityType.ULTRA, RoleType.CARRY, 4,
			380, 3, 5.0, 8)
	u.keywords = [KW.POISON, KW.SLOW]
	u.keyword_values = {KW.POISON: 4, KW.SLOW: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	return u


func _dongfang() -> UnitData:
	# T4 DAMAGE+POISON ex-Wuxia Sunflower-Master.
	var u := _make("dongfang", "Dongfang", RarityType.ULTRA, RoleType.FIGHTER, 4,
			480, 1, 4.0, 9)
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 42, KW.POISON: 3}
	u.crit_chance = 20
	u.crit_damage_pct = 220
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	return u


# ── T5 (1) ─────────────────────────────────────────────────────────────────

func _captain() -> UnitData:
	# T5 DAMAGE+STUN Pirate-Lord.
	var u := _make("captain", "Captain", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			680, 1, 7.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 95, KW.STUN: 1.0 * TICKS_PER_SEC}
	u.crit_chance = 18
	u.crit_damage_pct = 230
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 6)]
	return u
