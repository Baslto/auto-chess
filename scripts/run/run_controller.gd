class_name RunController
extends Node

const RoundPhase := preload("res://scripts/data/round_phase.gd")
const RoundType := preload("res://scripts/data/round_type.gd")
const _LevelManager := preload("res://autoloads/level_manager.gd")
const _StreakManager := preload("res://autoloads/streak_manager.gd")
const _UnitXpManager := preload("res://autoloads/unit_xp_manager.gd")

# RunController stays decoupled from concrete UI: it emits these signals and
# expects external listeners (board, shop modal, battle visualizer) to react.
# `first_shop = true` on the very first pre-round so the shop can apply
# rarity-constrained starter odds (Common-Uncommon-Rare).
signal shop_should_open(first_shop: bool)
signal shop_should_close
signal battle_should_start(round_type: int)
signal run_won
signal run_lost

@onready var _gm: Node = get_node("/root/GameManager")
@onready var _gold: Node = get_node("/root/GoldManager")
@onready var _level: Node = get_node("/root/LevelManager")
@onready var _prestige: Node = get_node("/root/PrestigeManager")
@onready var _streak: Node = get_node("/root/StreakManager")
@onready var _xp: Node = get_node("/root/UnitXpManager")
@onready var _pve: Node = get_node("/root/PveManager")
@onready var _run_mods: Node = get_node("/root/RunModifierManager")

# Set by the PvE selection screen before the player confirms a difficulty;
# consumed (and reset) by report_battle_result on PvE wins.
var _pending_pve_difficulty: int = 0


func _ready() -> void:
	_gm.phase_started.connect(_on_phase_started)
	_gm.run_won.connect(_on_run_won)
	_prestige.run_lost.connect(_on_run_lost)


# ── Public API ──────────────────────────────────────────────────────────────

func start_run() -> void:
	_gold.reset_for_new_run()
	_level.reset_for_new_run()
	_prestige.reset_for_new_run()
	_streak.reset_for_new_run()
	_xp.reset_for_new_run()
	_run_mods.reset_for_new_run()
	_gm.reset_for_new_run()
	_pending_pve_difficulty = 0
	# force=true so phase_started fires even though the reset already left us
	# in PRE_ROUND_SPECIAL.
	_gm.enter_phase(RoundPhase.PRE_ROUND_SPECIAL, true)


# Player finished placing units (Fight button) — start the round's combat.
# Accepts both PRE_ROUND_SPECIAL (round 1) and PRE_ROUND (round 2+) so the
# starter unit can be placed before the very first battle.
func confirm_pre_round() -> void:
	var phase: int = _gm.current_phase
	if phase != RoundPhase.PRE_ROUND and phase != RoundPhase.PRE_ROUND_SPECIAL:
		return
	_enter_combat_phase()


# Called by the PvE selection screen before the player confirms a difficulty.
# The choice is consumed inside report_battle_result and then cleared.
func set_pve_difficulty(difficulty: int) -> void:
	_pending_pve_difficulty = difficulty


# Writes run-permanent stat grants collected during a fight to the
# RunModifierManager so they apply to subsequent battles of this run.
# `grants` is BattleResult.permanent_grants: an Array of
# {instance_id, stat, value} dictionaries.
func commit_permanent_grants(grants: Array) -> void:
	if grants.is_empty():
		return
	for g in grants:
		_run_mods.add_modifier(
				int(g.get("instance_id", -1)),
				String(g.get("stat", "")),
				int(g.get("value", 0)))


# External battle harness reports the outcome.
# `deployed_iids` lists the instance_ids that were on the player board this
# combat — each gains XP_PER_ROUND XP regardless of win/loss (per design).
func report_battle_result(won: bool, deployed_iids: Array = []) -> void:
	var phase: int = _gm.current_phase
	if phase != RoundPhase.PVE_ROUND and phase != RoundPhase.PVP_ROUND:
		return
	var rt: int = _gm.get_round_type(_gm.current_round)
	var pvp_win: bool = (rt == RoundType.PVP and won)

	# 1. Streak update (PvP only — PvE doesn't break or extend it).
	var streak_bonus: int = 0
	if rt == RoundType.PVP:
		_streak.record_pvp_result(won)
		streak_bonus = _StreakManager.bonus_for_streak(_streak.current_streak)

	# 2. Per-unit XP for everyone deployed (win-agnostic).
	for iid in deployed_iids:
		_xp.add_xp(iid, _UnitXpManager.XP_PER_ROUND)

	# 3. Wins / Prestige (PvP only).
	if rt == RoundType.PVP:
		if won:
			_gm.record_win()
		else:
			_prestige.lose_prestige(_gm.current_round)

	# 4. Gold income — interest, base, PvP-win bonus, streak bonus.
	_gold.award_round_income(pvp_win, streak_bonus)

	# 5. PvE reward on win only — needs a difficulty set via set_pve_difficulty.
	if rt == RoundType.PVE and won and _pending_pve_difficulty > 0:
		_pve.award_rewards(_pending_pve_difficulty)
	_pending_pve_difficulty = 0

	if _prestige.is_run_lost() or _gm.is_run_won():
		return
	_gm.advance_round()
	_gm.enter_phase(RoundPhase.PRE_ROUND)


# ── Internal ────────────────────────────────────────────────────────────────

func _enter_combat_phase() -> void:
	var rt: int = _gm.get_round_type(_gm.current_round)
	if rt == RoundType.PVE:
		_gm.enter_phase(RoundPhase.PVE_ROUND)
	else:
		_gm.enter_phase(RoundPhase.PVP_ROUND)


func _on_phase_started(phase: int) -> void:
	match phase:
		RoundPhase.PRE_ROUND_SPECIAL:
			# Run start: open the shop with first-shop odds instead of granting
			# a random starter — the player makes the opening buy themselves.
			shop_should_open.emit(true)
		RoundPhase.PRE_ROUND:
			_level.add_xp(_LevelManager.XP_PER_ROUND)
			shop_should_open.emit(false)
		RoundPhase.PVE_ROUND, RoundPhase.PVP_ROUND:
			shop_should_close.emit()
			battle_should_start.emit(_gm.get_round_type(_gm.current_round))


func _on_run_won() -> void:
	run_won.emit()


func _on_run_lost() -> void:
	run_lost.emit()
