extends Node

const PveBoard := preload("res://scripts/data/pve_board.gd")
const PveRewardData := preload("res://scripts/data/pve_reward_data.gd")

const _BOARD_PATH: String = "res://data/pve/round_%d/difficulty_%d/board_%d.tres"
const _REWARD_PATH: String = "res://data/pve/rewards/difficulty_%d.tres"
const _BOARDS_PER_SLOT: int = 2


# Returns a deterministic PveBoard for the given (round, difficulty) chosen
# from the 2-board pool by seed = run_id + round*10 + difficulty.
func get_board(round_num: int, difficulty: int, run_id: int) -> PveBoard:
	var pool: Array = _load_pool(round_num, difficulty)
	if pool.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = run_id + round_num * 10 + difficulty
	return pool[rng.randi() % pool.size()]


# Returns the reward resource for a given difficulty, or null if missing.
func get_rewards(difficulty: int) -> PveRewardData:
	var path: String = _REWARD_PATH % difficulty
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path)


# Pays out the difficulty's rewards. The two manager refs are injectable so
# tests can verify state without instantiating the autoload tree; production
# falls back to /root/GoldManager and /root/LevelManager.
func award_rewards(difficulty: int, gold_mgr: Node = null,
		level_mgr: Node = null) -> void:
	var r: PveRewardData = get_rewards(difficulty)
	if r == null:
		return
	if gold_mgr == null:
		gold_mgr = get_node("/root/GoldManager")
	if level_mgr == null:
		level_mgr = get_node("/root/LevelManager")
	gold_mgr.add(r.gold)
	level_mgr.add_xp(r.player_xp)


# ── Internal ────────────────────────────────────────────────────────────────

func _load_pool(round_num: int, difficulty: int) -> Array:
	var pool: Array = []
	for i in range(_BOARDS_PER_SLOT):
		var path: String = _BOARD_PATH % [round_num, difficulty, i]
		if ResourceLoader.exists(path):
			pool.append(ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE))
	return pool
