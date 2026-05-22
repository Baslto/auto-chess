extends SceneTree

const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const BoardBuilder := preload("res://scripts/battle/board_builder.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const UnitLevelHandler := preload("res://scripts/battle/unit_level_handler.gd")


func _init() -> void:
	var pool: Array = UnitPool.load_all()
	print("=== ROSTER STATS (n=%d) ===" % pool.size())
	_print_hp_stats(pool)
	_print_damage_stats(pool)
	_print_dot_stats(pool)
	_print_action_cooldown_stats(pool)
	print("")
	_print_hp_scaling_examples(pool)
	print("")
	_run_battle_diagnose(pool)
	quit()


func _print_hp_stats(pool: Array) -> void:
	var by_rarity: Dictionary = {}
	for ud in pool:
		var r: int = ud.rarity
		if not by_rarity.has(r):
			by_rarity[r] = []
		by_rarity[r].append(ud.max_hp)
	print("\n-- Max-HP by rarity (Level 1) --")
	var rarity_names := ["COMMON", "UNCOMMON", "RARE", "ULTRA", "LEGENDARY"]
	for r in [0, 1, 2, 3, 4]:
		if not by_rarity.has(r):
			continue
		var arr: Array = by_rarity[r]
		print("  %-9s n=%2d  min=%4d  max=%4d  avg=%4d" % [
			rarity_names[r], arr.size(), _min(arr), _max(arr), _avg(arr)])


func _print_damage_stats(pool: Array) -> void:
	var damages: Array = []
	for ud in pool:
		if ud.keywords.has(KeywordType.DAMAGE):
			damages.append(int(ud.keyword_values.get(KeywordType.DAMAGE, 0)))
	if damages.is_empty():
		return
	print("\n-- DAMAGE keyword value (units with DAMAGE only, n=%d) --" % damages.size())
	print("  min=%d  max=%d  avg=%d" % [_min(damages), _max(damages), _avg(damages)])
	# Distribution of HP / DAMAGE — "how many actions to kill an avg unit?"
	# Use mean DAMAGE vs mean HP.
	var avg_hp: int = _avg_field(pool, "max_hp")
	print("  avg_HP=%d  avg_DMG=%d  ratio HP/DMG=%.1f" % [
		avg_hp, _avg(damages), float(avg_hp) / float(_avg(damages))])


func _print_dot_stats(pool: Array) -> void:
	var by_kw: Dictionary = {
		KeywordType.BURN: [],
		KeywordType.POISON: [],
		KeywordType.HEALING: [],
		KeywordType.SHIELD: [],
	}
	var names := {
		KeywordType.BURN: "BURN",
		KeywordType.POISON: "POISON",
		KeywordType.HEALING: "HEALING",
		KeywordType.SHIELD: "SHIELD",
	}
	for ud in pool:
		for kw in by_kw.keys():
			if ud.keywords.has(kw):
				by_kw[kw].append(int(ud.keyword_values.get(kw, 0)))
	for kw in by_kw.keys():
		var arr: Array = by_kw[kw]
		if arr.is_empty():
			continue
		print("\n-- %s value per action (n=%d) --" % [names[kw], arr.size()])
		print("  min=%d  max=%d  avg=%d" % [_min(arr), _max(arr), _avg(arr)])


func _print_action_cooldown_stats(pool: Array) -> void:
	var cds: Array = []
	for ud in pool:
		cds.append(ud.effective_cooldown_ticks())
	print("\n-- Effective action cooldown (ticks) --")
	print("  min=%d  max=%d  avg=%d" % [_min(cds), _max(cds), _avg(cds)])
	print("  (in seconds: min=%.1fs  max=%.1fs  avg=%.1fs)" % [
		float(_min(cds))/20.0, float(_max(cds))/20.0, float(_avg(cds))/20.0])


# Predicted level-8 HP per role assuming only +HP/level (no STAT_BONUS HP rewards).
func _print_hp_scaling_examples(pool: Array) -> void:
	print("-- HP scaling Lv1 → Lv8 (base only, role HP/lvl) --")
	for role in [RoleType.TANK, RoleType.FIGHTER, RoleType.ASSASSIN, RoleType.SUPPORT, RoleType.CARRY]:
		var hp_per_lv: int = UnitLevelHandler.base_hp_per_level(role)
		# Take avg HP for that role.
		var hps: Array = []
		for ud in pool:
			if ud.role == role:
				hps.append(ud.max_hp)
		if hps.is_empty():
			continue
		var avg1: int = _avg(hps)
		# Level 8 = 7 increments
		var avg8: int = avg1 + 7 * hp_per_lv
		print("  %-8s  HP/lvl=%2d  avg L1=%4d  base L8≈%4d" % [
			_role_name(role), hp_per_lv, avg1, avg8])


# Builds a roster of N random units, splits into 2 teams of board_slots, runs
# the sim, classifies the outcome.
func _run_battle_diagnose(pool: Array) -> void:
	print("-- Battle outcome classification --")
	var seeds: Array = []
	for i in range(200):
		seeds.append(i)
	# Run at 3 different "tiers" (player level 3, 5, 8) since board size scales.
	for tier in [{"lvl": 3, "n": 3}, {"lvl": 5, "n": 5}, {"lvl": 8, "n": 7}]:
		_run_tier(pool, seeds, int(tier["lvl"]), int(tier["n"]))


func _run_tier(pool: Array, seeds: Array, unit_level: int, board_size: int) -> void:
	var by_storm: int = 0
	var by_combat: int = 0
	var draws: int = 0
	var total_ticks: int = 0
	var storm_kills: int = 0
	for s in seeds:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var team0_raw: Array = _pick_random_units(pool, rng, board_size, unit_level, 0)
		var team1_raw: Array = _pick_random_units(pool, rng, board_size, unit_level, 1)
		var team0: Array[SimChampion] = []
		var team1: Array[SimChampion] = []
		team0.assign(team0_raw)
		team1.assign(team1_raw)
		var sim := BattleSimulation.new()
		var result = sim.run(team0, team1)
		total_ticks += result.ticks_elapsed
		if result.winner_team == -1:
			draws += 1
		# Count storm-kills: how many DEATH events fall after the storm start?
		var late_deaths: int = 0
		var early_deaths: int = 0
		for ev in result.events:
			if ev.type == BattleEvent.Type.DEATH:
				if ev.tick >= 700:
					late_deaths += 1
				else:
					early_deaths += 1
		if late_deaths > early_deaths:
			by_storm += 1
		else:
			by_combat += 1
		storm_kills += late_deaths
	print("  Tier Lv=%d  size=%dvs%d  (n=%d):" % [unit_level, board_size, board_size, seeds.size()])
	print("    storm-decided=%3d (%.0f%%)  combat-decided=%3d (%.0f%%)  draws=%d" % [
		by_storm, 100.0 * by_storm / seeds.size(),
		by_combat, 100.0 * by_combat / seeds.size(),
		draws])
	print("    avg ticks/fight=%.0f  (storm starts @700)  total storm-kills=%d" % [
		float(total_ticks) / seeds.size(), storm_kills])


func _pick_random_units(pool: Array, rng: RandomNumberGenerator, count: int,
		level: int, team: int) -> Array:
	var result: Array = []
	# Team 0 = player frontline row 3. Team 1 = enemy frontline row 2.
	var row: int = 3 if team == 0 else 2
	for i in range(count):
		var ud: UnitData = pool[rng.randi() % pool.size()]
		var sc: SimChampion = BoardBuilder.effective_unit_data(ud, level, []).to_sim_champion()
		sc.instance_id = team * 10000 + i
		sc.team = team
		sc.col = i
		sc.row = row
		result.append(sc)
	return result


# Helpers
func _min(arr: Array) -> int:
	var m: int = arr[0]
	for v in arr:
		if v < m:
			m = v
	return m
func _max(arr: Array) -> int:
	var m: int = arr[0]
	for v in arr:
		if v > m:
			m = v
	return m
func _avg(arr: Array) -> int:
	var s: int = 0
	for v in arr:
		s += v
	return s / arr.size()
func _avg_field(pool: Array, field: String) -> int:
	var arr: Array = []
	for ud in pool:
		arr.append(int(ud.get(field)))
	return _avg(arr)
func _role_name(role: int) -> String:
	match role:
		RoleType.TANK: return "TANK"
		RoleType.FIGHTER: return "FIGHTER"
		RoleType.ASSASSIN: return "ASSASSIN"
		RoleType.SUPPORT: return "SUPPORT"
		RoleType.CARRY: return "CARRY"
	return "?"
