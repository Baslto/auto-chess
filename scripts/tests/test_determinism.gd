# Run: godot --headless --script res://scripts/tests/test_determinism.gd
#
# Determinismus-Garantie für M36 Async-Multiplayer: bei identischen Inputs muss
# BattleSimulation auf jedem Client bit-identische Events produzieren. Sonst
# sehen Spieler unterschiedliche Ergebnisse desselben Ghost-Snapshots.
#
# Strategie: Pro Szenario wird die Simulation REPEATS-mal hintereinander
# ausgeführt; jeder Lauf wird in einen Event-Fingerprint serialisiert. Wenn
# zwei Läufe abweichen, wird das erste abweichende Event ausgegeben.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

const REPEATS: int = 25


func _init() -> void:
	print("\n=== M36 Determinismus-Audit ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["simple 1v1 stable across runs",          _test_simple_1v1],
		["3v3 mixed roles stable across runs",     _test_3v3_mixed],
		["DoT split damage stable across runs",    _test_dot_split_damage],
		["AoE multi-target stable across runs",    _test_aoe_multi_target],
		["timeout draw stable across runs",        _test_timeout_draw],
		["ties on threat broken by sim_index",     _test_threat_tie_sim_index],
		["ties on HP broken by sim_index",         _test_hp_tie_sim_index],
	]

	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + test_name)
		else:
			failed += 1
			print("  ✗ " + test_name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Fingerprinting ───────────────────────────────────────────────────────────

# Verdichtet einen Event in einen String, der alle relevanten Felder erfasst.
# Bei Unterschieden zeigt der Diff direkt welches Feld driftet.
func _fingerprint_event(e: BattleEvent) -> String:
	return "%d|t%d|a=%s|tm=%d|tr=%d|te=%s|ta=%s|tg=%s|kw=%d|st=%d|dmg=%d|hp=%d|sh=%d|crit=%s|win=%d|ab=%s|stat=%s|perm=%s" % [
		e.type, e.tick, e.actor_id, e.to_col, e.to_row, e.target_enemy_id,
		e.target_ally_id, e.target_id, e.keyword, e.stacks, e.damage,
		e.hp_after, e.shield_after, str(e.is_crit), e.winner_team,
		e.ability_id, e.stat, str(e.is_run_permanent),
	]


func _fingerprint_result(r: BattleResult) -> Array:
	var lines: Array = []
	lines.append("RESULT|win=%d|ticks=%d|psurv=%d|esurv=%d|grants=%d" % [
		r.winner_team, r.ticks_elapsed, r.player_survivors, r.enemy_survivors,
		r.permanent_grants.size(),
	])
	for e in r.events:
		lines.append(_fingerprint_event(e))
	return lines


# Führt `scenario_fn` REPEATS-mal aus und prüft, dass alle Läufe identische
# Event-Sequenzen produzieren. Gibt "" bei Erfolg zurück, sonst Diff-Details.
func _assert_stable(scenario_fn: Callable) -> String:
	var reference: Array = _fingerprint_result(scenario_fn.call())
	for run in range(1, REPEATS):
		var current: Array = _fingerprint_result(scenario_fn.call())
		if current.size() != reference.size():
			return "run %d: %d events, reference has %d" % [
				run, current.size(), reference.size()]
		for i in range(reference.size()):
			if current[i] != reference[i]:
				return "run %d: divergence at event %d\n          ref: %s\n          got: %s" % [
					run, i, reference[i], current[i]]
	return ""


# ── Unit-Builder ─────────────────────────────────────────────────────────────

func _make_attacker(id_: String, team: int, col: int, row: int,
		damage: int = 10, cd: int = 20, range_: int = 1,
		hp: int = 100) -> SimChampion:
	var c := SimChampion.new()
	c.id = id_
	c.unit_id = id_
	c.team = team
	c.col = col
	c.row = row
	c.max_hp = hp
	c.hp = hp
	c.action_cooldown_ticks = cd
	c.attack_range = range_
	c.allow_diagonal_attacks = range_ > 1
	c.keywords = [KeywordType.DAMAGE]
	c.keyword_values = {KeywordType.DAMAGE: damage}
	c.target_mode = TargetMode.HIGHEST_THREAT
	c.base_threat = 6
	return c


func _make_burner(id_: String, team: int, col: int, row: int,
		burn_stacks: int = 5, cd: int = 30) -> SimChampion:
	var c := SimChampion.new()
	c.id = id_
	c.unit_id = id_
	c.team = team
	c.col = col
	c.row = row
	c.max_hp = 100
	c.hp = 100
	c.action_cooldown_ticks = cd
	c.attack_range = 2
	c.allow_diagonal_attacks = true
	c.keywords = [KeywordType.BURN]
	c.keyword_values = {KeywordType.BURN: burn_stacks}
	c.target_mode = TargetMode.HIGHEST_THREAT
	c.base_threat = 6
	return c


# ── Szenarien ────────────────────────────────────────────────────────────────

func _scenario_simple_1v1() -> BattleResult:
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [_make_attacker("p0", 0, 3, 3, 20, 15)]
	var team1: Array[SimChampion] = [_make_attacker("e0", 1, 3, 2, 15, 18)]
	return sim.run(team0, team1)


func _scenario_3v3_mixed() -> BattleResult:
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [
		_make_attacker("p0", 0, 2, 3, 12, 14, 1, 120),
		_make_attacker("p1", 0, 3, 4, 18, 22, 2,  80),
		_make_burner  ("p2", 0, 4, 4,  4, 25),
	]
	var team1: Array[SimChampion] = [
		_make_attacker("e0", 1, 2, 2, 10, 15, 1, 110),
		_make_attacker("e1", 1, 3, 1, 16, 20, 2,  90),
		_make_burner  ("e2", 1, 4, 1,  3, 24),
	]
	return sim.run(team0, team1)


# DoT-Split: Wenn mehrere Quellen denselben Keyword-Stack auf demselben Ziel
# halten, splittet sim_champion das Damage. Order der Split-Buckets darf nicht
# über Läufe driften (war ein Audit-Verdacht).
func _scenario_dot_split_damage() -> BattleResult:
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [
		_make_burner("p0", 0, 1, 3, 4),
		_make_burner("p1", 0, 3, 3, 4),
		_make_burner("p2", 0, 5, 3, 4),
	]
	var team1: Array[SimChampion] = [
		_make_attacker("e0", 1, 3, 2, 5, 30, 1, 200),
	]
	return sim.run(team0, team1)


func _scenario_aoe_multi_target() -> BattleResult:
	var sim := BattleSimulation.new()
	var caster := _make_attacker("p0", 0, 3, 3, 8, 12, 2, 100)
	caster.action_targets = 3
	var team0: Array[SimChampion] = [caster]
	var team1: Array[SimChampion] = [
		_make_attacker("e0", 1, 2, 2, 6, 20, 1, 60),
		_make_attacker("e1", 1, 3, 2, 6, 20, 1, 60),
		_make_attacker("e2", 1, 4, 2, 6, 20, 1, 60),
	]
	return sim.run(team0, team1)


# Beide Teams aus harmlosen Burnern → niemand stirbt → Storm tickt rein →
# kontrolliert die Timeout-Pfad-Determinismus.
func _scenario_timeout_draw() -> BattleResult:
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [_make_burner("p0", 0, 3, 5, 0, 60)]
	var team1: Array[SimChampion] = [_make_burner("e0", 1, 3, 0, 0, 60)]
	return sim.run(team0, team1)


# Drei Angreifer mit identischem Threat — Target-Auswahl muss deterministisch
# über sim_index brechen.
func _scenario_threat_tie() -> BattleResult:
	var sim := BattleSimulation.new()
	var team0: Array[SimChampion] = [
		_make_attacker("p0", 0, 3, 3, 30, 10, 4, 200),
	]
	var team1: Array[SimChampion] = [
		_make_attacker("e0", 1, 1, 1, 10, 99, 1, 100),
		_make_attacker("e1", 1, 3, 1, 10, 99, 1, 100),
		_make_attacker("e2", 1, 5, 1, 10, 99, 1, 100),
	]
	for u in team1:
		u.base_threat = 6
	return sim.run(team0, team1)


# Mehrere Ziele mit identischer HP — Lowest-HP-Sortierung muss stabil sein.
func _scenario_hp_tie() -> BattleResult:
	var sim := BattleSimulation.new()
	var caster := _make_attacker("p0", 0, 3, 3, 12, 10, 4, 200)
	caster.target_mode = TargetMode.LOWEST_HP
	caster.action_targets = 2
	var team0: Array[SimChampion] = [caster]
	var team1: Array[SimChampion] = [
		_make_attacker("e0", 1, 1, 1, 5, 99, 1, 50),
		_make_attacker("e1", 1, 3, 1, 5, 99, 1, 50),
		_make_attacker("e2", 1, 5, 1, 5, 99, 1, 50),
	]
	return sim.run(team0, team1)


# ── Test-Wrapper ─────────────────────────────────────────────────────────────

func _test_simple_1v1() -> String:
	return _assert_stable(_scenario_simple_1v1)

func _test_3v3_mixed() -> String:
	return _assert_stable(_scenario_3v3_mixed)

func _test_dot_split_damage() -> String:
	return _assert_stable(_scenario_dot_split_damage)

func _test_aoe_multi_target() -> String:
	return _assert_stable(_scenario_aoe_multi_target)

func _test_timeout_draw() -> String:
	return _assert_stable(_scenario_timeout_draw)

func _test_threat_tie_sim_index() -> String:
	return _assert_stable(_scenario_threat_tie)

func _test_hp_tie_sim_index() -> String:
	return _assert_stable(_scenario_hp_tie)
