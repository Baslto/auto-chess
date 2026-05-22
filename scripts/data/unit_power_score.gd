class_name UnitPowerScore
extends RefCounted

# Simulation-based power score per unit. Three components:
#
#   solo_dps(unit)         — damage/tick vs. a tank dummy (10k+ HP, no DMG)
#   solo_survival(unit)    — ticks survived vs. a damage-spam dummy
#   amp_contribution(unit) — ΔDPS of a standard carry when the unit is added
#                            (captures Support-AMPs invisible to solo_dps)
#
# composite(unit) returns a weighted linear combination — defaults give
# DPS most weight, survival a small additive, AMP half-weight because
# raw solo_dps already covers the unit's own damage in mixed setups.
#
# All values come out of the deterministic BattleSimulation, capped at
# SIM_TICKS (= STORM_START − 1) so the storm doesn't bias results.

const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const KW := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")

const SIM_TICKS: int = 600                 # cut off before storm (tick 600+)

# Test-unit HP override so storm ticks (which tag every unit ≥ tick 600 — but
# we cut at 600 anyway) and stray damage don't end the sim before the cutoff.
const TEST_HP_OVERRIDE: int = 50000

const TANK_DUMMY_HP: int = 50000

const DMG_DUMMY_HP: int = 50000
const DMG_DUMMY_DAMAGE: int = 12
const DMG_DUMMY_CD: int = 20

const STD_CARRY_HP: int = 300
const STD_CARRY_DMG: int = 50
const STD_CARRY_CD: int = 100
const STD_CARRY_RANGE: int = 3

# Composite weights — components are scaled to roughly the same magnitude
# (DPS typical 0–2, survival_ratio 0–1, amp 0–2) so weights are direct
# importance ratios. A "great" unit lands around 100–200; a flat unit ~50.
const W_DPS_DEFAULT: float = 100.0
const W_SURVIVAL_DEFAULT: float = 50.0
const W_AMP_DEFAULT: float = 100.0


# ── Public API ──────────────────────────────────────────────────────────────

static func solo_dps(unit_data, level: int = 1) -> float:
	var unit: SimChampion = _build_test_subject(unit_data, level)
	unit.max_hp = TEST_HP_OVERRIDE
	unit.hp = TEST_HP_OVERRIDE
	unit.col = 3
	unit.row = 3
	var dummy: SimChampion = _make_tank_dummy()
	dummy.col = 3
	dummy.row = 2
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [unit]
	var team1: Array[SimChampion] = [dummy]
	var result = sim.run(team0, team1)
	# Use target-based filter: KEYWORD_TICK events for DoT carry the *target's*
	# id in actor_id, not the caster's. Since the dummy is the only thing
	# being damaged, summing all damage events with target_id == dummy is
	# correct and DoT-aware.
	return _sum_damage_to(result, "tank_dummy") / float(SIM_TICKS)


static func solo_survival(unit_data, level: int = 1) -> int:
	var unit: SimChampion = _build_test_subject(unit_data, level)
	unit.col = 3
	unit.row = 3
	var dummy: SimChampion = _make_dmg_dummy()
	dummy.col = 3
	dummy.row = 2
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [unit]
	var team1: Array[SimChampion] = [dummy]
	var result = sim.run(team0, team1)
	return _ticks_until_death(result, "test_subject")


static func amp_contribution(unit_data, level: int = 1) -> float:
	var baseline: float = _carry_dps_with([], 1)
	var with_unit: float = _carry_dps_with([unit_data], level)
	return with_unit - baseline


static func composite(unit_data, level: int = 1,
		w_dps: float = W_DPS_DEFAULT,
		w_survival: float = W_SURVIVAL_DEFAULT,
		w_amp: float = W_AMP_DEFAULT) -> float:
	var surv_ratio: float = float(solo_survival(unit_data, level)) / float(SIM_TICKS)
	return w_dps * solo_dps(unit_data, level) \
			+ w_survival * surv_ratio \
			+ w_amp * amp_contribution(unit_data, level)


# Build a SimChampion already advanced to `level` by applying every
# LevelReward up to that level. Used by every public test so the score
# reflects the unit's state at the requested level (default 1 = freshly bought).
static func _build_test_subject(unit_data, level: int) -> SimChampion:
	var c: SimChampion = unit_data.to_sim_champion()
	c.id = "test_subject"
	_apply_levels_up_to(c, unit_data, level)
	return c


static func _apply_levels_up_to(champion: SimChampion, unit_data,
		target_level: int) -> void:
	if target_level <= 1:
		return
	# Walk levels 2..target_level, applying any LevelRewardEntry for each.
	for lvl in range(2, target_level + 1):
		for entry: LevelRewardEntry in unit_data.level_rewards:
			if entry.level != lvl:
				continue
			for r in entry.rewards:
				UnitLevelHandler.apply_reward(r, champion)


# ── Dummies ─────────────────────────────────────────────────────────────────

static func _make_tank_dummy() -> SimChampion:
	var c := SimChampion.new()
	c.id = "tank_dummy"
	c.unit_id = "tank_dummy"
	c.max_hp = TANK_DUMMY_HP
	c.hp = TANK_DUMMY_HP
	c.attack_range = 1
	c.action_cooldown_ticks = 1000
	c.base_threat = 1
	c.keywords = [KW.DAMAGE]
	c.keyword_values = {KW.DAMAGE: 0}
	c.target_mode = TargetMode.HIGHEST_THREAT
	return c


static func _make_dmg_dummy() -> SimChampion:
	var c := SimChampion.new()
	c.id = "dmg_dummy"
	c.unit_id = "dmg_dummy"
	c.max_hp = DMG_DUMMY_HP
	c.hp = DMG_DUMMY_HP
	c.attack_range = 1
	c.action_cooldown_ticks = DMG_DUMMY_CD
	c.base_threat = 1
	c.keywords = [KW.DAMAGE]
	c.keyword_values = {KW.DAMAGE: DMG_DUMMY_DAMAGE}
	c.target_mode = TargetMode.HIGHEST_THREAT
	return c


static func _make_std_carry() -> SimChampion:
	var c := SimChampion.new()
	c.id = "std_carry"
	c.unit_id = "std_carry"
	c.max_hp = STD_CARRY_HP
	c.hp = STD_CARRY_HP
	c.attack_range = STD_CARRY_RANGE
	c.allow_diagonal_attacks = true
	c.action_cooldown_ticks = STD_CARRY_CD
	c.base_threat = 5
	c.keywords = [KW.DAMAGE]
	c.keyword_values = {KW.DAMAGE: STD_CARRY_DMG}
	c.target_mode = TargetMode.HIGHEST_THREAT
	return c


# ── AMP test ────────────────────────────────────────────────────────────────

static func _carry_dps_with(extra_units: Array, level: int) -> float:
	var carry: SimChampion = _make_std_carry()
	carry.col = 3
	carry.row = 4
	var team0: Array[SimChampion] = [carry]
	for ud in extra_units:
		var ec: SimChampion = ud.to_sim_champion()
		ec.id = "amp_unit"
		_apply_levels_up_to(ec, ud, level)
		ec.max_hp = TEST_HP_OVERRIDE
		ec.hp = TEST_HP_OVERRIDE
		ec.col = 2
		ec.row = 5
		team0.append(ec)
	var dummy: SimChampion = _make_tank_dummy()
	dummy.col = 3
	dummy.row = 2
	var team1: Array[SimChampion] = [dummy]
	var sim := BattleSimulation.new()
	var result = sim.run(team0, team1)
	# Total damage to dummy from team0 (carry + optional amp_unit).
	# To isolate the carry's contribution we'd need actor-based filtering, but
	# DoT events are caster-agnostic. For AMP measurement we want the *team*
	# DPS difference anyway — Δ(team_dps) captures both direct DMG from the
	# amp_unit and any buffs propagated to the carry.
	return _sum_damage_to(result, "tank_dummy") / float(SIM_TICKS)


# ── Result analysis ─────────────────────────────────────────────────────────

static func _sum_damage_to(result, target_id: String) -> float:
	var total: float = 0.0
	for event: BattleEvent in result.events:
		if event.tick > SIM_TICKS:
			break
		if event.target_id != target_id:
			continue
		if event.type != BattleEvent.Type.KEYWORD_APPLY \
				and event.type != BattleEvent.Type.KEYWORD_TICK:
			continue
		if event.damage <= 0:
			continue
		total += float(event.damage)
	return total


static func _ticks_until_death(result, actor_id: String) -> int:
	for event: BattleEvent in result.events:
		if event.tick > SIM_TICKS:
			break
		if event.type == BattleEvent.Type.DEATH and event.actor_id == actor_id:
			return event.tick
	return SIM_TICKS
