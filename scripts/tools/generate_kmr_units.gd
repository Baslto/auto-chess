# Generator for Korean Murim Returner (KMR) units (M43, Phase 5). All 14
# KMR-primary units per design/themes/korean_murim_returner.md. Tian Mo is
# shared with Xianxia and lives in data/units/themes/xianxia/ — KMR rosters
# reference that path. Built using M41 engine features:
#   • themes field on UnitData (M41a) — broad-spectrum, all 8 keywords represented
#   • once_per_fight + ON_ALLY_ONCE_PER_FIGHT_FIRED cascade (M41c)
#   • condition_self_counter thresholds for Awakening (M41b)
#   • Theme-Filter for Returner-Aura (M41a)
#
# Run: godot --headless --script res://scripts/tools/generate_kmr_units.gd
# Output: data/units/themes/kmr/*.tres (overwrites existing).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const LevelReward := preload("res://scripts/data/unit_level_data.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const PassiveData := preload("res://scripts/data/passive_data.gd")

const T := AbilityEffectData.Target
const E := AbilityEffectData.Effect
const KW := KeywordType

const OUT_DIR := "res://data/units/themes/kmr/"
const TICKS_PER_SEC := 20


func _init() -> void:
	if not DirAccess.dir_exists_absolute(OUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var units: Array = [
		# T1 (3) — Awakening primary
		_build_joo_hee(),
		_build_hyun_sung(),
		_build_shadow_soldier(),
		# T2 (4) — Follower + DoT-Caster
		_build_soo_yeon(),
		_build_tae_kyung(),
		_build_hwa_yeon(),
		_build_cure_returner(),
		# T3 (3) — Mid-Tier
		_build_slime_returner(),
		_build_han_bin(),
		_build_eruhaben(),
		# T4 (2) — Chain-Hubs
		_build_rok_soo(),
		_build_jin_yong(),
		# T5 (2 KMR-primary; Tian Mo lives in xianxia/)
		_build_jin_woo(),
		_build_choi_han(),
	]
	for u in units:
		var path: String = OUT_DIR + u.unit_id + ".tres"
		var err: int = ResourceSaver.save(u, path)
		if err != OK:
			push_error("save failed for %s: %d" % [u.unit_id, err])
			quit(1)
			return
		print("  ✓ saved %s" % path)
	print("generated %d KMR units (Tian Mo shared via xianxia/)" % units.size())
	quit(0)


# ── Helpers ────────────────────────────────────────────────────────────────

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
	if themes.is_empty():
		u.themes = PackedStringArray(["KoreanMurimReturner"])
	else:
		u.themes = themes
	return u


func _ef_stat(target: int, stat: String, value: int,
		duration: float = 0.0) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.STAT_BONUS
	ef.target = target
	ef.stat = stat
	ef.value = value
	ef.duration_seconds = duration
	return ef


func _ef_kw(target: int, kw: int, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = E.KEYWORD_APPLY
	ef.target = target
	ef.keyword = kw
	ef.value = value
	return ef


func _passive(trigger: int, effects: Array, once: bool = false,
		trigger_param: float = 0.0) -> PassiveData:
	var pd := PassiveData.new()
	pd.trigger = trigger
	pd.trigger_param = trigger_param
	var typed_eff: Array[Resource] = []
	for ef in effects:
		typed_eff.append(ef as Resource)
	pd.effects = typed_eff
	pd.once_per_fight = once
	return pd


# Add condition_self_hp_pct_below to all effects (in-place).
func _gate_hp_below(effects: Array, hp_pct: int) -> Array:
	for ef in effects:
		ef.condition_self_hp_pct_below = hp_pct
	return effects


# Add condition_self_counter + min to all effects (in-place).
func _gate_counter(effects: Array, counter: String, min_val: int) -> Array:
	for ef in effects:
		ef.condition_self_counter = counter
		ef.condition_self_counter_min = min_val
	return effects


# Assign typed Array[Resource] to UnitData.passive_effects — bypasses the
# "Invalid assignment ... Array" error when caller passes an untyped Array
# (e.g., from _gate_counter() helpers).
func _set_primary_passive(u: UnitData, trigger: int, effects: Array,
		once: bool = false, trigger_param: float = 0.0) -> void:
	u.passive_trigger = trigger
	u.passive_trigger_param = trigger_param
	u.passive_once_per_fight = once
	var typed: Array[Resource] = []
	for ef in effects:
		typed.append(ef as Resource)
	u.passive_effects = typed


# ── T1 Units ───────────────────────────────────────────────────────────────

func _build_joo_hee() -> UnitData:
	# T1 Pure-HEAL Support with HP<50% Awakening.
	var u := _make("joo_hee", "Joo-Hee", RarityType.COMMON, RoleType.SUPPORT, 1,
			220, 3, 5.0, 5)
	u.keywords = [KW.HEALING]
	u.keyword_values = {KW.HEALING: 18}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	# Base-Kit: ON_HEAL_ACTION → +1 Heal-Value (Devotion-Growth)
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [_ef_stat(T.SELF, "healing", 1)]
	# Awakening once_per_fight: HP<50% on hit → +12 Heal +1 Action Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "healing", 12),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	_gate_hp_below(awaken_effects, 50)
	u.extra_passives = [_passive(
			AbilityTrigger.ON_HIT_RECEIVED, awaken_effects, true)]
	return u


func _build_hyun_sung() -> UnitData:
	# T1 Pure-SHIELD Paladin-Tank with HP<50% Awakening.
	var u := _make("hyun_sung", "Hyun-Sung", RarityType.COMMON, RoleType.TANK, 1,
			380, 1, 5.0, 8)
	u.keywords = [KW.SHIELD]
	u.keyword_values = {KW.SHIELD: 20}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	# Base-Kit: ON_HIT_RECEIVED → +1 Shield-Value (Paladin's Vow)
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "shield", 1)]
	# Awakening: HP<50% → +50 HP, +8 Shield, +1 Action Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "hp", 50),
		_ef_stat(T.SELF, "shield", 8),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	_gate_hp_below(awaken_effects, 50)
	u.extra_passives = [_passive(
			AbilityTrigger.ON_HIT_RECEIVED, awaken_effects, true)]
	return u


func _build_shadow_soldier() -> UnitData:
	# T1 DAMAGE Fighter with Monarch's-Call follower-cascade.
	var u := _make("shadow_soldier", "Shadow Soldier", RarityType.COMMON,
			RoleType.FIGHTER, 1, 280, 1, 4.0, 7)
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 18}
	# Base-Kit: ON_ALLY_ONCE_PER_FIGHT_FIRED → +5 Damage (Monarch's Call)
	u.passive_trigger = AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED
	u.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	# Extra (once_per_fight): ON_DEATH → +3 perm damage to random ally
	var death_ef := _ef_stat(T.RANDOM_ALLIES, "damage", 3)
	death_ef.target_param = 1
	death_ef.is_run_permanent = true
	u.extra_passives = [_passive(AbilityTrigger.ON_DEATH, [death_ef], true)]
	return u


# ── T2 Units ───────────────────────────────────────────────────────────────

func _build_soo_yeon() -> UnitData:
	# T2 HEAL+HASTE Support — Follower-Awakening on ally-cascade.
	var u := _make("soo_yeon", "Soo-Yeon", RarityType.UNCOMMON,
			RoleType.SUPPORT, 2, 240, 3, 5.0, 6)
	u.keywords = [KW.HEALING, KW.HASTE]
	u.keyword_values = {KW.HEALING: 25, KW.HASTE: 1.5 * TICKS_PER_SEC}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	# Awakening once_per_fight: ON_ALLY_ONCE_PER_FIGHT_FIRED → +15 Heal +1 Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "healing", 15),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	_set_primary_passive(u, AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED,
			awaken_effects, true)
	return u


func _build_tae_kyung() -> UnitData:
	# T2 Pure-POISON Carry with ON_KILL Awakening.
	var u := _make("tae_kyung", "Tae-Kyung", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 230, 3, 5.0, 6)
	u.keywords = [KW.POISON]
	u.keyword_values = {KW.POISON: 2}
	# Base-Kit: ON_POISON_DEALT → +1 Poison-Value (Outcast-Mastery)
	u.passive_trigger = AbilityTrigger.ON_POISON_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "poison", 1)]
	# Awakening once_per_fight: ON_KILL → +2 Poison Stack on Action
	var awaken_effects: Array = [_ef_stat(T.SELF, "poison", 2)]
	u.extra_passives = [_passive(
			AbilityTrigger.ON_KILL, awaken_effects, true)]
	return u


func _build_hwa_yeon() -> UnitData:
	# T2 BURN+POISON Dual-DoT with 10-DoT-Stacks-Applied threshold Awakening.
	var u := _make("hwa_yeon", "Hwa-Yeon", RarityType.UNCOMMON,
			RoleType.CARRY, 2, 230, 3, 5.0, 7)
	u.keywords = [KW.BURN, KW.POISON]
	u.keyword_values = {KW.BURN: 2, KW.POISON: 1}
	# Awakening once_per_fight: condition dot_stacks_applied ≥ 10 → +1 Burn +1 Poison
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "burn", 1),
		_ef_stat(T.SELF, "poison", 1),
	]
	_gate_counter(awaken_effects, "dot_stacks_applied_count", 10)
	u.extra_passives = [_passive(
			AbilityTrigger.ON_BURN_DEALT, awaken_effects, true)]
	return u


func _build_cure_returner() -> UnitData:
	# T2 Cross to Magical-Girls. HEAL+HASTE Support with ON_ALLY_DEATH Awakening.
	var u := _make("cure_returner", "Cure Returner", RarityType.UNCOMMON,
			RoleType.SUPPORT, 2, 240, 3, 5.0, 6,
			PackedStringArray(["KoreanMurimReturner", "MagicalGirls"]))
	u.keywords = [KW.HEALING, KW.HASTE]
	u.keyword_values = {KW.HEALING: 22, KW.HASTE: 1.5 * TICKS_PER_SEC}
	# Base-Kit: ON_HEAL_ACTION → +1 Heal +6 Ticks Haste-Duration
	u.passive_trigger = AbilityTrigger.ON_HEAL_ACTION
	u.passive_effects = [
		_ef_stat(T.SELF, "healing", 1),
		_ef_stat(T.SELF, "haste", 6),
	]
	# Awakening: ON_ALLY_DEATH → +15 Heal, +1 Action Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "healing", 15),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	u.extra_passives = [_passive(
			AbilityTrigger.ON_ALLY_DEATH, awaken_effects, true)]
	return u


# ── T3 Units ───────────────────────────────────────────────────────────────

func _build_slime_returner() -> UnitData:
	# T3 Cross to Memes. DAMAGE+SLOW with 3rd-slow-applied Awakening.
	var u := _make("slime_returner", "Slime-Returner", RarityType.RARE,
			RoleType.CARRY, 3, 320, 2, 4.0, 7,
			PackedStringArray(["KoreanMurimReturner", "Memes"]))
	u.keywords = [KW.DAMAGE, KW.SLOW]
	u.keyword_values = {KW.DAMAGE: 12, KW.SLOW: 1.5 * TICKS_PER_SEC}
	# Base-Kit: ON_HIT_RECEIVED → +1 HP (Slime-Absorb)
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_ef_stat(T.SELF, "hp", 1)]
	# Awakening: 3rd Slow applied → +30 HP, +6 Damage, +1 Action Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "hp", 30),
		_ef_stat(T.SELF, "damage", 6),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	_gate_counter(awaken_effects, "slow_applied_count", 3)
	u.extra_passives = [_passive(
			AbilityTrigger.ON_SLOW_APPLIED, awaken_effects, true)]
	return u


func _build_han_bin() -> UnitData:
	# T3 DAMAGE+SHIELD Tank with ON_ALLY_DEATH Awakening.
	var u := _make("han_bin", "Han-Bin", RarityType.RARE, RoleType.TANK, 3,
			480, 1, 6.0, 9)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 24, KW.SHIELD: 18}
	u.ally_target_mode = TargetMode.SELF
	# Awakening: ON_ALLY_DEATH → +18 Damage, +12 Shield
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "damage", 18),
		_ef_stat(T.SELF, "shield", 12),
	]
	u.extra_passives = [_passive(
			AbilityTrigger.ON_ALLY_DEATH, awaken_effects, true)]
	return u


func _build_eruhaben() -> UnitData:
	# T3 Gold-Dragon Pure-BURN Carry.
	var u := _make("eruhaben", "Eruhaben", RarityType.RARE, RoleType.CARRY, 3,
			360, 3, 6.0, 7)
	u.keywords = [KW.BURN]
	u.keyword_values = {KW.BURN: 5}
	u.mana_cost = 80
	# Base-Kit: ON_BURN_DEALT → +1 Burn (Dragon-Flame growth)
	u.passive_trigger = AbilityTrigger.ON_BURN_DEALT
	u.passive_effects = [_ef_stat(T.SELF, "burn", 1)]
	# Awakening once_per_fight: EVERY_N_TICKS 360 ≈ 6s → +2 Burn, +1 Action Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "burn", 2),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	u.extra_passives = [_passive(
			AbilityTrigger.EVERY_N_TICKS, awaken_effects, true, 6.0)]
	return u


# ── T4 Units ───────────────────────────────────────────────────────────────

func _build_rok_soo() -> UnitData:
	# T4 BURN+SHIELD Chain-Hub. Tick-300 Awakening + Cascade-Hub.
	var u := _make("rok_soo", "Rok-Soo", RarityType.ULTRA, RoleType.TANK, 4,
			480, 2, 6.0, 9)
	u.keywords = [KW.BURN, KW.SHIELD]
	u.keyword_values = {KW.BURN: 3, KW.SHIELD: 25}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.mana_cost = 70
	# Awakening once_per_fight: tick 300 (5s) → +2 Burn-Value, +15 Shield-Value, +1 Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "burn", 2),
		_ef_stat(T.SELF, "shield", 15),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	_set_primary_passive(u, AbilityTrigger.EVERY_N_TICKS,
			awaken_effects, true, 5.0)
	# Extra: ON_ALLY_ONCE_PER_FIGHT_FIRED → +5 Damage to all Xianxia-Allies (cross-theme Hub)
	var hub_ef := _ef_stat(T.ALL_ALLIES, "damage", 5)
	hub_ef.condition_ally_theme = "Xianxia"
	u.extra_passives = [_passive(
			AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED, [hub_ef])]
	return u


func _build_jin_yong() -> UnitData:
	# T4 HEAL+SHIELD Support. KMR+Xianxia cross. 3rd-ally-death Awakening.
	var u := _make("jin_yong", "Jin-Yong", RarityType.ULTRA, RoleType.SUPPORT, 4,
			500, 3, 7.0, 7,
			PackedStringArray(["KoreanMurimReturner", "Xianxia"]))
	u.keywords = [KW.HEALING, KW.SHIELD]
	u.keyword_values = {KW.HEALING: 30, KW.SHIELD: 20}
	u.ally_target_mode = TargetMode.LOWEST_HP_PCT
	u.mana_cost = 70
	# Awakening once_per_fight: ally_death_count ≥ 3 → +15 Heal, +15 Shield, +1 Target
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "healing", 15),
		_ef_stat(T.SELF, "shield", 15),
		_ef_stat(T.SELF, "action_targets", 1),
	]
	_gate_counter(awaken_effects, "ally_death_count", 3)
	u.extra_passives = [_passive(
			AbilityTrigger.ON_ALLY_DEATH, awaken_effects, true)]
	return u


# ── T5 Units (Tian Mo lives in xianxia/) ──────────────────────────────────

func _build_jin_woo() -> UnitData:
	# T5 DAMAGE+STUN Monarch. ON_KILL once_per_fight → massive buff.
	var u := _make("jin_woo", "Jin-Woo", RarityType.LEGENDARY, RoleType.FIGHTER, 5,
			700, 1, 5.0, 10)
	u.keywords = [KW.DAMAGE, KW.STUN]
	u.keyword_values = {KW.DAMAGE: 60, KW.STUN: 0.5 * TICKS_PER_SEC}
	u.crit_chance = 15
	u.crit_damage_pct = 250
	u.mana_cost = 90
	# Base-Kit: ON_KILL → +5 Damage (Monarch's Hunger)
	u.passive_trigger = AbilityTrigger.ON_KILL
	u.passive_effects = [_ef_stat(T.SELF, "damage", 5)]
	# Awakening once_per_fight: ON_KILL → +40 Damage, +15 Crit, +30 Ticks Stun
	var awaken_effects: Array = [
		_ef_stat(T.SELF, "damage", 40),
		_ef_stat(T.SELF, "crit_chance", 15),
		_ef_stat(T.SELF, "stun", 30),
	]
	u.extra_passives = [_passive(
			AbilityTrigger.ON_KILL, awaken_effects, true)]
	return u


func _build_choi_han() -> UnitData:
	# T5 DAMAGE+SHIELD Tank. COMBAT_START once_per_fight always-awakened.
	var u := _make("choi_han", "Choi Han", RarityType.LEGENDARY, RoleType.TANK, 5,
			720, 1, 5.0, 10)
	u.keywords = [KW.DAMAGE, KW.SHIELD]
	u.keyword_values = {KW.DAMAGE: 55, KW.SHIELD: 30}
	u.crit_chance = 15
	u.crit_damage_pct = 250
	u.ally_target_mode = TargetMode.SELF
	u.mana_cost = 90
	# COMBAT_START once_per_fight: +20 Damage, +15 Shield (Always-Awakened)
	u.passive_trigger = AbilityTrigger.COMBAT_START
	u.passive_once_per_fight = true
	u.passive_effects = [
		_ef_stat(T.SELF, "damage", 20),
		_ef_stat(T.SELF, "shield", 15),
	]
	# Extra: ON_SHIELD_BREAK → ACTION_TRIGGER would be ideal but Effect.ACTION_TRIGGER
	# doesn't exist as an effect type in our engine. Skip for POC.
	return u
