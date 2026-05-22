# Generator for Magical-Girls units (M51). 9 units. Transformation-Awakening.
# Cross: Cure Muscle (Nordic), Cure Cyber (Roboter).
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
const OUT_DIR := "res://data/units/themes/magical_girls/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		_sparkle(), _bloom(),
		_aqua(), _frost(),
		_inferno(),
		_muscle(), _cyber(),
		_heart(), _eclipse(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err]); quit(1); return
		print("  ✓ saved %s" % path)
	print("generated %d Magical-Girls units" % units.size())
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
	u.themes = themes if not themes.is_empty() else PackedStringArray(["MagicalGirls"])
	return u


func _ef_stat(target: int, stat: String, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS; ef.target = target
	ef.stat = stat; ef.value = value
	return ef


func _awakening_passive(trigger: int, hp_pct: int, effects: Array) -> PassiveData:
	var pd := PassiveData.new()
	pd.trigger = trigger
	pd.once_per_fight = true
	var typed: Array[Resource] = []
	for ef in effects:
		if hp_pct > 0:
			ef.condition_self_hp_pct_below = hp_pct
		typed.append(ef as Resource)
	pd.effects = typed
	return pd


# ── T1 (2) ─────────────────────────────────────────────────────────────────

func _sparkle() -> UnitData:
	# T1 HASTE+DAMAGE Yellow-Cure.
	var u := _make("cure_sparkle", "Cure Sparkle", RarityType.COMMON,
			RoleType.CARRY, 1, 220, 3, 3.0, 6)
	u.keywords = [KW.HASTE, KW.DAMAGE]
	u.keyword_values = {KW.HASTE: 1.0 * TICKS_PER_SEC, KW.DAMAGE: 14}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [_ef_stat(T.SELF, "damage", 1)]
	return u


func _bloom() -> UnitData:
	# T1 HEAL+SHIELD Green-Cure.
	var u := _make("cure_bloom", "Cure Bloom", RarityType.COMMON,
			RoleType.SUPPORT, 1, 220, 3, 4.0, 5)
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 16, KW.SHIELD: 12}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	return u


# ── T2 (2) ─────────────────────────────────────────────────────────────────

func _aqua() -> UnitData:
	# T2 Pure-SLOW Blue-Cure.
	var u := _make("cure_aqua", "Cure Aqua", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 240, 3, 4.0, 6)
	u.keywords = [KW.SLOW]; u.keyword_values = {KW.SLOW: 1.5 * TICKS_PER_SEC}
	u.passive_trigger = AbilityTrigger.ON_SLOW_APPLIED
	u.passive_effects = [_ef_stat(T.SELF, "slow", 4)]
	return u


func _frost() -> UnitData:
	# T2 Pure-HEAL White-Cure.
	var u := _make("cure_frost", "Cure Frost", RarityType.UNCOMMON,
			RoleType.SUPPORT, 2, 260, 3, 4.0, 6)
	u.keywords = [KW.HEALING]; u.keyword_values = {KW.HEALING: 28}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 2)]
	return u


# ── T3 (1) ─────────────────────────────────────────────────────────────────

func _inferno() -> UnitData:
	# T3 Pure-BURN Red-Cure.
	var u := _make("cure_inferno", "Cure Inferno", RarityType.RARE,
			RoleType.CARRY, 3, 300, 3, 5.0, 7)
	u.keywords = [KW.BURN]; u.keyword_values = {KW.BURN: 5}
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "burn", 1)]
	return u


# ── T4 (2) — Both Cross-Units ──────────────────────────────────────────────

func _muscle() -> UnitData:
	# T4 MG + Nordic cross. DAMAGE+STUN Brawler-Cure with ON_KILL Awakening.
	var u := _make("cure_muscle", "Cure Muscle", RarityType.ULTRA,
			RoleType.FIGHTER, 4, 460, 1, 4.0, 9,
			PackedStringArray(["MagicalGirls", "Nordic"]))
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 36, KW.STUN: 0.8 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	# Awakening once_per_fight: ON_KILL → +25 Damage, +30 Ticks Stun-Duration, +1 Target
	u.extra_passives = [_awakening_passive(AbilityTrigger.ON_KILL, 0, [
		_ef_stat(T.SELF, "damage", 25),
		_ef_stat(T.SELF, "stun", 30),
		_ef_stat(T.SELF, "action_targets", 1),
	])]
	return u


func _cyber() -> UnitData:
	# T4 MG + Roboter cross. SHIELD+HASTE Cyborg-Cure Tank.
	var u := _make("cure_cyber", "Cure Cyber", RarityType.ULTRA,
			RoleType.TANK, 4, 500, 2, 4.0, 9,
			PackedStringArray(["MagicalGirls", "Roboter"]))
	u.keywords = [KW.SHIELD, KW.HASTE]
	u.keyword_values = {KW.SHIELD: 25, KW.HASTE: 1.0 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 1)]
	# Awakening: HP<50% → +15 Shield, +1 Target
	u.extra_passives = [_awakening_passive(AbilityTrigger.ON_HIT_RECEIVED, 50, [
		_ef_stat(T.SELF, "shield", 15),
		_ef_stat(T.SELF, "action_targets", 1),
	])]
	return u


# ── T5 (2) ─────────────────────────────────────────────────────────────────

func _heart() -> UnitData:
	# T5 DAMAGE+HEAL Leader-Cure.
	var u := _make("cure_heart", "Cure Heart", RarityType.LEGENDARY,
			RoleType.FIGHTER, 5, 480, 2, 5.0, 9)
	u.keywords = [KW.DAMAGE, KW.HEALING]
	u.keyword_values = {KW.DAMAGE: 50, KW.HEALING: 22}
	u.crit_chance = 18
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "damage", 2)]
	# Awakening: HP<50% → +20 Damage, +12 Heal, +1 Target
	u.extra_passives = [_awakening_passive(AbilityTrigger.ON_HIT_RECEIVED, 50, [
		_ef_stat(T.SELF, "damage", 20),
		_ef_stat(T.SELF, "healing", 12),
		_ef_stat(T.SELF, "action_targets", 1),
	])]
	return u


func _eclipse() -> UnitData:
	# T5 DAMAGE+POISON Dark-Cure.
	var u := _make("cure_eclipse", "Cure Eclipse", RarityType.LEGENDARY,
			RoleType.CARRY, 5, 540, 3, 5.0, 9)
	u.keywords = [KW.DAMAGE, KW.POISON]
	u.keyword_values = {KW.DAMAGE: 50, KW.POISON: 4}
	u.crit_chance = 25; u.crit_damage_pct = 240
	u.passive_trigger = AbilityTrigger.ON_CRIT
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 2),
		_ef_stat(T.SELF, "poison", 1),
	]
	return u
