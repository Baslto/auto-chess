# One-shot generator for PvE reward + board .tres data per design/pve.md.
# Run: godot --headless --script res://scripts/tools/generate_pve_data.gd
#
# Bazaar Phase 6 (M65 + M66): 5 difficulty tiers (Common..Legendary) with
# reward curve 2/4/6/8/10. Boards reference the new 75-monster roster.
extends SceneTree

const PveBoard := preload("res://scripts/data/pve_board.gd")
const PveRewardData := preload("res://scripts/data/pve_reward_data.gd")
const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

func _init() -> void:
	_generate_rewards()
	_generate_boards()
	print("PvE data generated")
	quit(0)


# ── Rewards (M64) ───────────────────────────────────────────────────────────

func _generate_rewards() -> void:
	# [difficulty, gold, xp, min_level] per design/pve.md §Reward-Kurve.
	var rewards: Array = [
		[1, 2, 2, 1],
		[2, 4, 4, 2],
		[3, 6, 6, 4],
		[4, 8, 8, 6],
		[5, 10, 10, 8],
	]
	_ensure_dir("res://data/pve/rewards/")
	for entry in rewards:
		var r := PveRewardData.new()
		r.difficulty = entry[0]
		r.gold = entry[1]
		r.player_xp = entry[2]
		r.min_level = entry[3]
		var path: String = "res://data/pve/rewards/difficulty_%d.tres" % r.difficulty
		var err := ResourceSaver.save(r, path)
		if err != OK:
			push_error("save reward %d: %d" % [r.difficulty, err])


# ── Boards (M66) ────────────────────────────────────────────────────────────

func _generate_boards() -> void:
	# Each entry: [round, difficulty, board_index, [[unit_id, level, col, row], ...]]
	# Rows: 0 = deep backline, 3 = frontline (closest to player).
	# Convention: TANKs row 3, SUPPORTs row 2, CARRY/ASSASSIN row 1, BOSSES row 1.
	var boards: Array = _board_specs()
	for spec in boards:
		var round_num: int = spec[0]
		var diff: int = spec[1]
		var idx: int = spec[2]
		var units_spec: Array = spec[3]

		var b := PveBoard.new()
		b.round = round_num
		b.difficulty = diff

		var units: Array = []
		for u in units_spec:
			var gu := GhostUnit.new()
			gu.unit_id = u[0]
			gu.unit_level = u[1]
			gu.board_pos = Vector2i(u[2], u[3])
			gu.instance_id = 0
			units.append(gu)
		b.units.assign(units)

		var dir_path: String = "res://data/pve/round_%d/difficulty_%d/" % [round_num, diff]
		_ensure_dir(dir_path)
		var path: String = dir_path + "board_%d.tres" % idx
		var err := ResourceSaver.save(b, path)
		if err != OK:
			push_error("save board %s: %d" % [path, err])


func _ensure_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		DirAccess.make_dir_recursive_absolute(path)


# ── Board specs ──────────────────────────────────────────────────────────────
# Scaling philosophy:
#   - Round group determines baseline tier: R1-2 = T1, R6-9 = T1-T2,
#     R12-15 = T2-T3, R18-21 = T3-T4, R24-27 = T4-T5.
#   - Difficulty determines roster size + apex tier:
#     D1=baseline (smallest), D2=+1 monster, D3=+T+1,
#     D4=+T+1 boss + helpers, D5=apex (T+2 if available).
#   - Themes alternate between board_0 / board_1 for variety.

func _board_specs() -> Array:
	return [
		# ──────── Round 1 (T1 baseline) ────────
		[1, 1, 0, [["dire_wolf", 1, 3, 3]]],
		[1, 1, 1, [["thornhide_boar", 1, 3, 3]]],
		[1, 2, 0, [["dire_wolf", 1, 2, 3], ["carrion_crow", 1, 4, 1]]],
		[1, 2, 1, [["rust_sentinel", 1, 3, 3], ["clank_drone", 1, 4, 3]]],
		[1, 3, 0, [["dire_wolf", 1, 2, 3], ["alpha_wolf", 1, 3, 3], ["carrion_crow", 1, 4, 1]]],
		[1, 3, 1, [["imp_brand", 1, 3, 3], ["brimstone_hound", 1, 4, 3], ["ash_imp", 1, 3, 1]]],
		[1, 4, 0, [["dire_wolf", 1, 2, 3], ["alpha_wolf", 1, 4, 3], ["pack_alpha", 1, 3, 3], ["carrion_crow", 1, 3, 1]]],
		[1, 4, 1, [["eye_lurker", 1, 2, 3], ["mind_leech", 1, 4, 3], ["eldritch_seer", 1, 3, 1], ["void_spawn", 1, 4, 1]]],
		[1, 5, 0, [["bone_devourer", 1, 3, 3], ["pack_alpha", 1, 2, 3], ["alpha_wolf", 1, 4, 3], ["dire_wolf", 1, 5, 3], ["carrion_crow", 1, 3, 1]]],
		[1, 5, 1, [["demon_lord", 1, 3, 3], ["hellforge_smith", 1, 2, 3], ["brimstone_hound", 1, 4, 3], ["imp_brand", 1, 5, 3], ["ember_witch", 1, 3, 1]]],

		# ──────── Round 2 (T1 L2 + T2 hint) ────────
		[2, 1, 0, [["dire_wolf", 2, 2, 3], ["carrion_crow", 1, 4, 1]]],
		[2, 1, 1, [["thornhide_boar", 2, 3, 3], ["rust_sentinel", 1, 4, 3]]],
		[2, 2, 0, [["dire_wolf", 2, 2, 3], ["thornhide_boar", 1, 4, 3], ["carrion_crow", 1, 3, 1]]],
		[2, 2, 1, [["imp_brand", 2, 3, 3], ["brimstone_hound", 1, 4, 3], ["ash_imp", 1, 3, 1]]],
		[2, 3, 0, [["alpha_wolf", 1, 3, 3], ["spike_boar", 1, 2, 3], ["dire_wolf", 2, 4, 3], ["carrion_crow", 1, 3, 1]]],
		[2, 3, 1, [["mind_leech", 1, 3, 3], ["curse_kappa", 1, 3, 2], ["spirit_lantern", 1, 4, 1], ["eye_lurker", 1, 2, 3]]],
		[2, 4, 0, [["pack_alpha", 1, 3, 3], ["alpha_wolf", 2, 2, 3], ["spike_boar", 1, 4, 3], ["venomfang_serpent", 1, 3, 1], ["carrion_crow", 1, 2, 1]]],
		[2, 4, 1, [["hellforge_smith", 1, 3, 3], ["brimstone_hound", 2, 2, 3], ["ember_witch", 1, 3, 1], ["blood_cultist", 1, 4, 2], ["imp_brand", 2, 4, 3]]],
		[2, 5, 0, [["forest_warden", 1, 3, 3], ["pack_alpha", 1, 2, 3], ["alpha_wolf", 2, 4, 3], ["spike_boar", 1, 5, 3], ["venomfang_serpent", 1, 3, 1]]],
		[2, 5, 1, [["demon_lord", 1, 3, 3], ["soul_render", 1, 2, 3], ["ember_witch", 1, 3, 1], ["brimstone_hound", 1, 4, 3], ["blood_cultist", 1, 4, 2]]],

		# ──────── Round 6 (T1 L2-3 + T2 mix) ────────
		[6, 1, 0, [["alpha_wolf", 2, 3, 3], ["thornhide_boar", 2, 2, 3], ["carrion_crow", 2, 4, 1]]],
		[6, 1, 1, [["brimstone_hound", 2, 3, 3], ["imp_brand", 2, 2, 3], ["ash_imp", 2, 4, 1]]],
		[6, 2, 0, [["alpha_wolf", 2, 3, 3], ["spike_boar", 1, 2, 3], ["thornhide_boar", 2, 4, 3], ["carrion_crow", 2, 3, 1]]],
		[6, 2, 1, [["brimstone_hound", 2, 3, 3], ["blood_cultist", 1, 3, 2], ["imp_brand", 2, 4, 3], ["ash_imp", 2, 2, 1]]],
		[6, 3, 0, [["pack_alpha", 1, 3, 3], ["alpha_wolf", 2, 2, 3], ["spike_boar", 1, 4, 3], ["venomfang_serpent", 1, 3, 1], ["carrion_crow", 2, 2, 1]]],
		[6, 3, 1, [["hellforge_smith", 1, 3, 3], ["ember_witch", 1, 3, 1], ["brimstone_hound", 2, 2, 3], ["blood_cultist", 1, 4, 2], ["imp_brand", 2, 4, 3]]],
		[6, 4, 0, [["bone_devourer", 1, 3, 3], ["pack_alpha", 1, 2, 3], ["alpha_wolf", 2, 4, 3], ["spike_boar", 1, 5, 3], ["venomfang_serpent", 1, 3, 1], ["carrion_crow", 2, 2, 1]]],
		[6, 4, 1, [["demon_lord", 1, 3, 3], ["hellforge_smith", 1, 2, 3], ["ember_witch", 1, 4, 1], ["brimstone_hound", 2, 4, 3], ["blood_cultist", 1, 3, 2]]],
		[6, 5, 0, [["primal_titan", 1, 3, 3], ["bone_devourer", 1, 2, 3], ["pack_alpha", 1, 4, 3], ["alpha_wolf", 2, 5, 3], ["spike_boar", 1, 3, 1]]],
		[6, 5, 1, [["doom_archon", 1, 3, 3], ["demon_lord", 1, 2, 3], ["hellforge_smith", 1, 4, 3], ["ember_witch", 1, 3, 1], ["brimstone_hound", 2, 5, 3]]],

		# ──────── Round 9 (T2 L1-2 baseline) ────────
		[9, 1, 0, [["pack_alpha", 1, 3, 3], ["alpha_wolf", 3, 2, 3], ["thornhide_boar", 3, 4, 3], ["carrion_crow", 3, 3, 1]]],
		[9, 1, 1, [["hellforge_smith", 1, 3, 3], ["brimstone_hound", 3, 2, 3], ["imp_brand", 3, 4, 3], ["ash_imp", 3, 3, 1]]],
		[9, 2, 0, [["direhorn", 1, 3, 3], ["pack_alpha", 1, 2, 3], ["alpha_wolf", 3, 4, 3], ["spike_boar", 1, 5, 3], ["carrion_crow", 3, 3, 1]]],
		[9, 2, 1, [["ember_witch", 1, 3, 1], ["hellforge_smith", 1, 3, 3], ["brimstone_hound", 3, 2, 3], ["blood_cultist", 2, 4, 2], ["imp_brand", 3, 4, 3]]],
		[9, 3, 0, [["bone_devourer", 1, 3, 3], ["direhorn", 1, 2, 3], ["pack_alpha", 1, 4, 3], ["alpha_wolf", 3, 5, 3], ["spike_boar", 1, 3, 1]]],
		[9, 3, 1, [["demon_lord", 1, 3, 3], ["ember_witch", 1, 4, 1], ["hellforge_smith", 1, 2, 3], ["brimstone_hound", 3, 4, 3], ["blood_cultist", 2, 3, 2]]],
		[9, 4, 0, [["forest_warden", 1, 3, 3], ["bone_devourer", 1, 2, 3], ["pack_alpha", 1, 4, 3], ["alpha_wolf", 3, 5, 3], ["spike_boar", 1, 1, 3], ["venomfang_serpent", 1, 3, 1]]],
		[9, 4, 1, [["soul_render", 1, 3, 3], ["demon_lord", 1, 2, 3], ["ember_witch", 1, 4, 1], ["hellforge_smith", 1, 4, 3], ["blood_cultist", 2, 3, 2]]],
		[9, 5, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 1, 2, 3], ["bone_devourer", 1, 4, 3], ["pack_alpha", 1, 5, 3], ["alpha_wolf", 3, 1, 3], ["venomfang_serpent", 1, 3, 1]]],
		[9, 5, 1, [["doom_archon", 1, 3, 3], ["soul_render", 1, 2, 3], ["demon_lord", 1, 4, 3], ["ember_witch", 1, 3, 1], ["blood_cultist", 2, 4, 2]]],

		# ──────── Round 12 (T2 L2-3 + T3 mix) ────────
		[12, 1, 0, [["pack_alpha", 2, 3, 3], ["direhorn", 1, 2, 3], ["alpha_wolf", 3, 4, 3], ["spike_boar", 2, 5, 3]]],
		[12, 1, 1, [["hellforge_smith", 2, 3, 3], ["ember_witch", 2, 3, 1], ["brimstone_hound", 3, 2, 3], ["blood_cultist", 2, 4, 2]]],
		[12, 2, 0, [["bone_devourer", 1, 3, 3], ["pack_alpha", 2, 2, 3], ["direhorn", 1, 4, 3], ["alpha_wolf", 3, 5, 3], ["spike_boar", 2, 1, 3]]],
		[12, 2, 1, [["demon_lord", 1, 3, 3], ["hellforge_smith", 2, 2, 3], ["ember_witch", 2, 4, 1], ["blood_cultist", 2, 3, 2], ["brimstone_hound", 3, 4, 3]]],
		[12, 3, 0, [["forest_warden", 1, 3, 3], ["bone_devourer", 1, 2, 3], ["pack_alpha", 2, 4, 3], ["direhorn", 1, 5, 3], ["alpha_wolf", 3, 1, 3]]],
		[12, 3, 1, [["soul_render", 1, 3, 3], ["demon_lord", 1, 2, 3], ["hellforge_smith", 2, 4, 3], ["ember_witch", 2, 3, 1], ["blood_cultist", 2, 4, 2]]],
		[12, 4, 0, [["primal_titan", 1, 3, 3], ["forest_warden", 1, 2, 3], ["bone_devourer", 1, 4, 3], ["pack_alpha", 2, 5, 3], ["direhorn", 1, 1, 3]]],
		[12, 4, 1, [["doom_archon", 1, 3, 3], ["soul_render", 1, 2, 3], ["demon_lord", 1, 4, 3], ["hellforge_smith", 2, 5, 3], ["blood_cultist", 2, 3, 2]]],
		[12, 5, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 1, 4, 3], ["direhorn", 1, 5, 3], ["pack_alpha", 2, 1, 3], ["alpha_wolf", 3, 3, 1]]],
		[12, 5, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 1, 2, 3], ["soul_render", 1, 4, 3], ["demon_lord", 1, 5, 3], ["hellforge_smith", 2, 1, 3], ["ember_witch", 2, 3, 1]]],

		# ──────── Round 15 (T3 L2 + T4 L1) ────────
		[15, 1, 0, [["bone_devourer", 1, 3, 3], ["pack_alpha", 2, 2, 3], ["direhorn", 2, 4, 3], ["alpha_wolf", 3, 5, 3]]],
		[15, 1, 1, [["demon_lord", 1, 3, 3], ["hellforge_smith", 2, 2, 3], ["ember_witch", 2, 4, 1], ["brimstone_hound", 3, 4, 3]]],
		[15, 2, 0, [["forest_warden", 1, 3, 3], ["bone_devourer", 1, 2, 3], ["pack_alpha", 2, 4, 3], ["direhorn", 2, 5, 3], ["alpha_wolf", 3, 1, 3]]],
		[15, 2, 1, [["soul_render", 1, 3, 3], ["demon_lord", 1, 2, 3], ["hellforge_smith", 2, 4, 3], ["ember_witch", 2, 3, 1], ["blood_cultist", 2, 4, 2]]],
		[15, 3, 0, [["primal_titan", 1, 3, 3], ["forest_warden", 1, 2, 3], ["bone_devourer", 1, 4, 3], ["pack_alpha", 2, 5, 3], ["direhorn", 2, 1, 3]]],
		[15, 3, 1, [["doom_archon", 1, 3, 3], ["soul_render", 1, 2, 3], ["demon_lord", 1, 4, 3], ["hellforge_smith", 2, 5, 3], ["ember_witch", 2, 3, 1]]],
		[15, 4, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 1, 2, 3], ["bone_devourer", 1, 4, 3], ["direhorn", 2, 5, 3], ["pack_alpha", 2, 1, 3]]],
		[15, 4, 1, [["doom_archon", 2, 3, 3], ["soul_render", 1, 2, 3], ["demon_lord", 1, 4, 3], ["hellforge_smith", 2, 5, 3], ["blood_cultist", 2, 3, 2]]],
		[15, 5, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["direhorn", 2, 5, 3], ["pack_alpha", 2, 1, 3], ["alpha_wolf", 3, 3, 1]]],
		[15, 5, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 2, 2, 3], ["soul_render", 2, 4, 3], ["demon_lord", 1, 5, 3], ["ember_witch", 2, 1, 3], ["blood_cultist", 2, 3, 1]]],

		# ──────── Round 18 (T3 L3 + T4 L1-2) ────────
		[18, 1, 0, [["bone_devourer", 1, 3, 3], ["forest_warden", 1, 2, 3], ["pack_alpha", 3, 4, 3], ["direhorn", 3, 5, 3]]],
		[18, 1, 1, [["demon_lord", 1, 3, 3], ["soul_render", 1, 2, 3], ["hellforge_smith", 3, 4, 3], ["ember_witch", 3, 4, 1]]],
		[18, 2, 0, [["primal_titan", 1, 3, 3], ["forest_warden", 1, 2, 3], ["bone_devourer", 1, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[18, 2, 1, [["doom_archon", 1, 3, 3], ["soul_render", 1, 2, 3], ["demon_lord", 1, 4, 3], ["hellforge_smith", 3, 5, 3], ["blood_cultist", 3, 3, 2]]],
		[18, 3, 0, [["primal_titan", 1, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[18, 3, 1, [["doom_archon", 1, 3, 3], ["abyssal_warlord", 1, 2, 3], ["soul_render", 1, 4, 3], ["demon_lord", 1, 5, 3], ["hellforge_smith", 3, 1, 3]]],
		[18, 4, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[18, 4, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 2, 2, 3], ["soul_render", 2, 4, 3], ["demon_lord", 2, 5, 3], ["ember_witch", 3, 1, 3]]],
		[18, 5, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["venomfang_serpent", 3, 3, 1]]],
		[18, 5, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 2, 2, 3], ["cinder_seraph", 1, 4, 1], ["soul_render", 2, 4, 3], ["demon_lord", 2, 5, 3], ["ember_witch", 3, 1, 3]]],

		# ──────── Round 21 (T4 L1-2 + T5 hint) ────────
		[21, 1, 0, [["primal_titan", 1, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["pack_alpha", 3, 5, 3]]],
		[21, 1, 1, [["doom_archon", 1, 3, 3], ["soul_render", 2, 2, 3], ["demon_lord", 1, 4, 3], ["hellforge_smith", 3, 5, 3]]],
		[21, 2, 0, [["primal_titan", 1, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[21, 2, 1, [["doom_archon", 1, 3, 3], ["abyssal_warlord", 1, 2, 3], ["soul_render", 2, 4, 3], ["demon_lord", 1, 5, 3], ["ember_witch", 3, 1, 3]]],
		[21, 3, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[21, 3, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 1, 2, 3], ["soul_render", 2, 4, 3], ["demon_lord", 2, 5, 3], ["ember_witch", 3, 1, 3]]],
		[21, 4, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["pack_alpha", 3, 5, 3], ["venomfang_serpent", 3, 3, 1], ["direhorn", 3, 1, 3]]],
		[21, 4, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 2, 2, 3], ["soul_render", 3, 4, 3], ["demon_lord", 2, 5, 3], ["cinder_seraph", 1, 3, 1], ["hellforge_smith", 3, 1, 3]]],
		[21, 5, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["venomfang_serpent", 3, 3, 1]]],
		[21, 5, 1, [["doom_archon", 3, 3, 3], ["abyssal_warlord", 3, 2, 3], ["soul_render", 3, 4, 3], ["demon_lord", 3, 5, 3], ["cinder_seraph", 1, 3, 1], ["hellforge_smith", 3, 1, 3]]],

		# ──────── Round 24 (T4 L2-3 + T5 L1-2) ────────
		[24, 1, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 2, 4, 3], ["pack_alpha", 3, 5, 3]]],
		[24, 1, 1, [["doom_archon", 1, 3, 3], ["soul_render", 2, 2, 3], ["demon_lord", 2, 4, 3], ["hellforge_smith", 3, 5, 3]]],
		[24, 2, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 2, 2, 3], ["bone_devourer", 3, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[24, 2, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 1, 2, 3], ["soul_render", 2, 4, 3], ["demon_lord", 2, 5, 3], ["ember_witch", 3, 1, 3]]],
		[24, 3, 0, [["primal_titan", 2, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["pack_alpha", 3, 5, 3], ["venomfang_serpent", 3, 3, 1]]],
		[24, 3, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 2, 2, 3], ["soul_render", 3, 4, 3], ["demon_lord", 2, 5, 3], ["cinder_seraph", 1, 3, 1]]],
		[24, 4, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["venomfang_serpent", 3, 3, 1]]],
		[24, 4, 1, [["doom_archon", 3, 3, 3], ["abyssal_warlord", 2, 2, 3], ["soul_render", 3, 4, 3], ["demon_lord", 3, 5, 3], ["cinder_seraph", 1, 1, 3], ["ember_witch", 3, 3, 1]]],
		[24, 5, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["alpha_wolf", 3, 3, 1], ["spike_boar", 3, 0, 3]]],
		[24, 5, 1, [["doom_archon", 3, 3, 3], ["abyssal_warlord", 3, 2, 3], ["cinder_seraph", 2, 4, 1], ["soul_render", 3, 4, 3], ["demon_lord", 3, 5, 3], ["hellforge_smith", 3, 1, 3], ["ember_witch", 3, 0, 3]]],

		# ──────── Round 27 (Endgame — T4 L3 + multiple T5) ────────
		[27, 1, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["pack_alpha", 3, 5, 3]]],
		[27, 1, 1, [["doom_archon", 2, 3, 3], ["soul_render", 3, 2, 3], ["demon_lord", 2, 4, 3], ["hellforge_smith", 3, 5, 3]]],
		[27, 2, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["pack_alpha", 3, 5, 3], ["direhorn", 3, 1, 3]]],
		[27, 2, 1, [["doom_archon", 2, 3, 3], ["abyssal_warlord", 2, 2, 3], ["soul_render", 3, 4, 3], ["demon_lord", 3, 5, 3], ["ember_witch", 3, 1, 3]]],
		[27, 3, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["venomfang_serpent", 3, 3, 1]]],
		[27, 3, 1, [["doom_archon", 3, 3, 3], ["abyssal_warlord", 2, 2, 3], ["cinder_seraph", 1, 4, 1], ["soul_render", 3, 4, 3], ["demon_lord", 3, 5, 3], ["hellforge_smith", 3, 1, 3]]],
		[27, 4, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["venomfang_serpent", 3, 3, 1], ["alpha_wolf", 3, 0, 3]]],
		[27, 4, 1, [["doom_archon", 3, 3, 3], ["abyssal_warlord", 3, 2, 3], ["cinder_seraph", 2, 4, 1], ["soul_render", 3, 4, 3], ["demon_lord", 3, 5, 3], ["hellforge_smith", 3, 1, 3], ["ember_witch", 3, 0, 3]]],
		[27, 5, 0, [["primal_titan", 3, 3, 3], ["forest_warden", 3, 2, 3], ["bone_devourer", 3, 4, 3], ["direhorn", 3, 5, 3], ["pack_alpha", 3, 1, 3], ["alpha_wolf", 3, 3, 1], ["spike_boar", 3, 0, 3], ["venomfang_serpent", 3, 6, 3]]],
		[27, 5, 1, [["doom_archon", 3, 3, 3], ["abyssal_warlord", 3, 2, 3], ["cinder_seraph", 3, 4, 1], ["nightmare_oni", 2, 4, 3], ["soul_render", 3, 5, 3], ["demon_lord", 3, 1, 3], ["hellforge_smith", 3, 0, 3]]],
	]
