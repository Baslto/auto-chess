# One-shot generator for the 25 monster roster per design/monsters.md.
# Run: godot --headless --script res://scripts/tools/generate_monsters.gd
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")

const T := AbilityEffectData.Target
const OUT_DIR := "res://data/monsters/"

func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var count := 0
	for builder in _all_builders():
		var unit: UnitData = builder.call()
		var path := OUT_DIR + unit.unit_id + ".tres"
		var err := ResourceSaver.save(unit, path)
		if err != OK:
			push_error("save failed for %s: %d" % [unit.unit_id, err])
			quit(1)
			return
		count += 1
	print("generated %d monsters in %s" % [count, OUT_DIR])
	quit(0)


# ── Helpers ─────────────────────────────────────────────────────────────────

func _make(unit_id: String, name: String, role: int,
		hp: int, range_: int, cd: int, threat: int) -> UnitData:
	var u := UnitData.new()
	u.unit_id = unit_id
	u.display_name = name
	u.rarity = -1
	u.role = role
	u.cost = 0
	u.max_hp = hp
	u.attack_range = range_
	u.action_cooldown_ticks = cd
	u.base_threat = threat
	return u

func _ef_kw(target: int, kw: int, value: int, target_param: int = 0,
		condition_kw: int = -1, condition_min: int = 0) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = target
	ef.keyword = kw
	ef.value = value
	ef.target_param = target_param
	ef.condition_keyword = condition_kw
	ef.condition_value_min = condition_min
	return ef

func _ef_stat(target: int, stat: String, value: int, duration_seconds: float = 0.0,
		is_percent: bool = false) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	ef.duration_seconds = duration_seconds
	ef.stat_is_percent = is_percent
	return ef


func _all_builders() -> Array:
	return [
		# Tier 1 (8) — no abilities
		_b_mudcrawler, _b_wolfpup, _b_swarmspider, _b_embersprite,
		_b_stoneling, _b_thornbeast, _b_plagerat, _b_boghealer,
		# Tier 2 (9) — passive only
		_b_ironhide_boar, _b_venomcoil, _b_flamesoul, _b_stone_colossus,
		_b_shadow_stalker, _b_frost_wyvern, _b_ancient_treant,
		_b_blazing_golem, _b_plague_wraith,
		# Tier 3 (8) — passive + active
		_b_magma_titan, _b_plague_abomination, _b_storm_drake, _b_void_horror,
		_b_elder_treant, _b_cinder_dragon, _b_iron_sentinel, _b_shadow_archon,
	]


# ── Tier 1 ──────────────────────────────────────────────────────────────────

func _b_mudcrawler() -> UnitData:
	var u := _make("mudcrawler", "Mudcrawler", RoleType.TANK, 230, 1, 20, 7)
	u.keywords = [KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.DAMAGE: 22}
	return u

func _b_wolfpup() -> UnitData:
	var u := _make("wolfpup", "Wolfpup", RoleType.FIGHTER, 170, 1, 18, 6)
	u.keywords = [KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.DAMAGE: 30}
	u.target_mode = TargetMode.NEAREST
	return u

func _b_swarmspider() -> UnitData:
	var u := _make("swarmspider", "Swarmspider", RoleType.FIGHTER, 165, 1, 20, 5)
	u.keywords = [KeywordType.POISON]
	u.keyword_values = {KeywordType.POISON: 2}
	u.target_mode = TargetMode.LOWEST_HP
	return u

func _b_embersprite() -> UnitData:
	var u := _make("embersprite", "Embersprite", RoleType.CARRY, 145, 3, 20, 5)
	u.keywords = [KeywordType.BURN]
	u.keyword_values = {KeywordType.BURN: 2}
	return u

func _b_stoneling() -> UnitData:
	var u := _make("stoneling", "Stoneling", RoleType.TANK, 240, 1, 22, 6)
	u.keywords = [KeywordType.SHIELD]
	u.keyword_values = {KeywordType.SHIELD: 20}
	return u

func _b_thornbeast() -> UnitData:
	var u := _make("thornbeast", "Thornbeast", RoleType.FIGHTER, 185, 1, 20, 6)
	u.keywords = [KeywordType.DAMAGE, KeywordType.SLOW]
	u.keyword_values = {KeywordType.DAMAGE: 28, KeywordType.SLOW: 8}
	return u

func _b_plagerat() -> UnitData:
	var u := _make("plagerat", "Plagerat", RoleType.FIGHTER, 178, 1, 20, 5)
	u.keywords = [KeywordType.POISON, KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.POISON: 1, KeywordType.DAMAGE: 24}
	return u

func _b_boghealer() -> UnitData:
	var u := _make("boghealer", "Boghealer", RoleType.SUPPORT, 180, 2, 20, 4)
	u.keywords = [KeywordType.HEALING]
	u.keyword_values = {KeywordType.HEALING: 20}
	return u


# ── Tier 2 ──────────────────────────────────────────────────────────────────

func _b_ironhide_boar() -> UnitData:
	var u := _make("ironhide_boar", "Ironhide Boar", RoleType.TANK, 420, 1, 18, 9)
	u.keywords = [KeywordType.DAMAGE, KeywordType.STUN]
	u.keyword_values = {KeywordType.DAMAGE: 45, KeywordType.STUN: 5}
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_kw(T.TARGET_CONTEXT, KeywordType.STUN, 5)]
	return u

func _b_venomcoil() -> UnitData:
	var u := _make("venomcoil", "Venomcoil", RoleType.CARRY, 290, 3, 18, 6)
	u.keywords = [KeywordType.POISON, KeywordType.SLOW]
	u.keyword_values = {KeywordType.POISON: 3, KeywordType.SLOW: 10}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_kw(T.TARGET_CONTEXT, KeywordType.POISON, 1)]
	return u

func _b_flamesoul() -> UnitData:
	var u := _make("flamesoul", "Flamesoul", RoleType.FIGHTER, 350, 1, 18, 7)
	u.keywords = [KeywordType.BURN, KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.BURN: 3, KeywordType.DAMAGE: 58}
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_kw(T.NEAREST_N, KeywordType.BURN, 4, 2)]
	return u

func _b_stone_colossus() -> UnitData:
	var u := _make("stone_colossus", "Stone Colossus", RoleType.TANK, 450, 1, 22, 9)
	u.keywords = [KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.DAMAGE: 40}
	u.passive_trigger = AbilityTrigger.COMBAT_START
	u.passive_effects = [_ef_kw(T.SELF, KeywordType.SHIELD, 60)]
	return u

func _b_shadow_stalker() -> UnitData:
	var u := _make("shadow_stalker", "Shadow Stalker", RoleType.ASSASSIN, 285, 1, 16, 5)
	u.keywords = [KeywordType.DAMAGE, KeywordType.POISON]
	u.keyword_values = {KeywordType.DAMAGE: 72, KeywordType.POISON: 2}
	u.target_mode = TargetMode.LOWEST_HP
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_kw(T.TARGET_CONTEXT, KeywordType.POISON, 1)]
	return u

func _b_frost_wyvern() -> UnitData:
	var u := _make("frost_wyvern", "Frost Wyvern", RoleType.CARRY, 300, 3, 18, 6)
	u.keywords = [KeywordType.DAMAGE, KeywordType.SLOW]
	u.keyword_values = {KeywordType.DAMAGE: 62, KeywordType.SLOW: 12}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_kw(T.ENEMIES_IN_RANGE, KeywordType.SLOW, 12, 1)]
	return u

func _b_ancient_treant() -> UnitData:
	var u := _make("ancient_treant", "Ancient Treant", RoleType.SUPPORT, 360, 2, 18, 5)
	u.keywords = [KeywordType.HEALING, KeywordType.SHIELD]
	u.keyword_values = {KeywordType.HEALING: 35, KeywordType.SHIELD: 30}
	u.passive_trigger = AbilityTrigger.EVERY_N_TICKS
	u.passive_trigger_param = 9.0
	u.passive_effects = [_ef_kw(T.ALL_ALLIES, KeywordType.HEALING, 20)]
	return u

func _b_blazing_golem() -> UnitData:
	var u := _make("blazing_golem", "Blazing Golem", RoleType.FIGHTER, 340, 1, 18, 7)
	u.keywords = [KeywordType.BURN, KeywordType.STUN]
	u.keyword_values = {KeywordType.BURN: 4, KeywordType.STUN: 8}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_kw(T.TARGET_CONTEXT, KeywordType.STUN, 8, 0, KeywordType.BURN, 3)]
	return u

func _b_plague_wraith() -> UnitData:
	var u := _make("plague_wraith", "Plague Wraith", RoleType.CARRY, 295, 2, 18, 5)
	u.keywords = [KeywordType.POISON, KeywordType.STUN]
	u.keyword_values = {KeywordType.POISON: 3, KeywordType.STUN: 6}
	u.passive_trigger = AbilityTrigger.ON_ALLY_DEATH
	u.passive_effects = [_ef_kw(T.ALL_ENEMIES, KeywordType.POISON, 2)]
	return u


# ── Tier 3 ──────────────────────────────────────────────────────────────────

func _b_magma_titan() -> UnitData:
	var u := _make("magma_titan", "Magma Titan", RoleType.TANK, 680, 1, 16, 11)
	u.keywords = [KeywordType.DAMAGE, KeywordType.BURN]
	u.keyword_values = {KeywordType.DAMAGE: 82, KeywordType.BURN: 4}
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_kw(T.TARGET_CONTEXT, KeywordType.BURN, 4)]
	u.mana_cost = 80
	u.active_effects = [_ef_kw(T.ALL_ENEMIES, KeywordType.BURN, 8)]
	return u

func _b_plague_abomination() -> UnitData:
	var u := _make("plague_abomination", "Plague Abomination", RoleType.FIGHTER, 600, 1, 16, 9)
	u.keywords = [KeywordType.POISON, KeywordType.SLOW]
	u.keyword_values = {KeywordType.POISON: 5, KeywordType.SLOW: 15}
	u.passive_trigger = AbilityTrigger.EVERY_N_TICKS
	u.passive_trigger_param = 7.0
	u.passive_effects = [_ef_kw(T.ALL_ENEMIES, KeywordType.POISON, 2)]
	u.mana_cost = 90
	u.active_effects = [_ef_kw(T.ALL_ENEMIES, KeywordType.POISON, 6)]
	return u

func _b_storm_drake() -> UnitData:
	var u := _make("storm_drake", "Storm Drake", RoleType.CARRY, 520, 3, 14, 8)
	u.keywords = [KeywordType.DAMAGE, KeywordType.STUN]
	u.keyword_values = {KeywordType.DAMAGE: 115, KeywordType.STUN: 10}
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_kw(T.NEAREST_N, KeywordType.STUN, 12, 3)]
	u.mana_cost = 75
	u.active_effects = [_ef_kw(T.ALL_ENEMIES, KeywordType.STUN, 15)]
	return u

func _b_void_horror() -> UnitData:
	var u := _make("void_horror", "Void Horror", RoleType.ASSASSIN, 545, 1, 12, 7)
	u.keywords = [KeywordType.DAMAGE, KeywordType.POISON]
	u.keyword_values = {KeywordType.DAMAGE: 130, KeywordType.POISON: 4}
	u.target_mode = TargetMode.LOWEST_HP
	u.passive_trigger = AbilityTrigger.COMBAT_START
	u.passive_effects = [_ef_stat(T.SELF, "damage", 25, 0.0, true)]
	u.mana_cost = 70
	u.active_effects = [
		_ef_kw(T.ALL_ENEMIES, KeywordType.POISON, 6),
		_ef_kw(T.ALL_ENEMIES, KeywordType.SLOW, 20),
	]
	return u

func _b_elder_treant() -> UnitData:
	var u := _make("elder_treant", "Elder Treant", RoleType.SUPPORT, 620, 2, 16, 6)
	u.keywords = [KeywordType.HEALING, KeywordType.SHIELD]
	u.keyword_values = {KeywordType.HEALING: 60, KeywordType.SHIELD: 50}
	u.passive_trigger = AbilityTrigger.ON_ALLY_DEATH
	u.passive_effects = [_ef_kw(T.ALL_ALLIES, KeywordType.HEALING, 100)]
	u.mana_cost = 100
	u.active_effects = [
		_ef_kw(T.ALL_ALLIES, KeywordType.HEALING, 50),
		_ef_kw(T.ALL_ALLIES, KeywordType.SHIELD, 60),
	]
	return u

func _b_cinder_dragon() -> UnitData:
	var u := _make("cinder_dragon", "Cinder Dragon", RoleType.FIGHTER, 635, 1, 15, 9)
	u.keywords = [KeywordType.BURN, KeywordType.POISON]
	u.keyword_values = {KeywordType.BURN: 5, KeywordType.POISON: 3}
	u.passive_trigger = AbilityTrigger.ON_ACTION
	u.passive_effects = [_ef_kw(T.TARGET_CONTEXT, KeywordType.BURN, 3, 0, KeywordType.POISON, 1)]
	u.mana_cost = 85
	u.active_effects = [
		_ef_kw(T.NEAREST_N, KeywordType.BURN, 6, 3),
		_ef_kw(T.NEAREST_N, KeywordType.POISON, 4, 3),
	]
	return u

func _b_iron_sentinel() -> UnitData:
	var u := _make("iron_sentinel", "Iron Sentinel", RoleType.TANK, 720, 1, 18, 11)
	u.keywords = [KeywordType.DAMAGE, KeywordType.SHIELD]
	u.keyword_values = {KeywordType.DAMAGE: 78, KeywordType.SHIELD: 40}
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_kw(T.SELF, KeywordType.SHIELD, 40)]
	u.mana_cost = 70
	u.active_effects = [
		_ef_kw(T.ALL_ALLIES, KeywordType.SHIELD, 80),
		_ef_kw(T.ALL_ENEMIES, KeywordType.SLOW, 15),
	]
	return u

func _b_shadow_archon() -> UnitData:
	var u := _make("shadow_archon", "Shadow Archon", RoleType.ASSASSIN, 560, 1, 12, 7)
	u.keywords = [KeywordType.DAMAGE, KeywordType.STUN]
	u.keyword_values = {KeywordType.DAMAGE: 138, KeywordType.STUN: 12}
	u.target_mode = TargetMode.LOWEST_THREAT
	u.passive_trigger = AbilityTrigger.COMBAT_START
	u.passive_effects = [_ef_stat(T.SELF, "damage", 30, 0.0, true)]
	u.mana_cost = 80
	u.active_effects = [
		_ef_kw(T.NEAREST_N, KeywordType.STUN, 20, 3),
		_ef_kw(T.ALL_ENEMIES, KeywordType.SLOW, 15),
	]
	return u
