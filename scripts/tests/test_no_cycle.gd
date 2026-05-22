# Run: godot --headless --script res://scripts/tests/test_no_cycle.gd
# Regression: SimChampion.last_damaged_by created RefCounted cycles between
# units that mutually damaged each other, leaking both (and their inline
# AbilityEffectData SubResources) at process exit. BattleSimulation.run()
# must clear last_damaged_by on every unit before returning.
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")

func _init() -> void:
	print("\n=== Cycle Regression Test ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["last_damaged_by cleared after run()", _test_cleared_after_run],
		["mutual damage units released after run()", _test_mutual_release],
		["WeakRef to unit becomes null after run() + drop", _test_weakref_freed],
	]
	for t in tests:
		total += 1
		var msg: String = t[1].call()
		if msg != "":
			failed += 1
			print("  FAIL  %s: %s" % [t[0], msg])
		else:
			print("  OK    %s" % t[0])

	print("\n%d/%d passed" % [total - failed, total])
	if failed > 0:
		quit(1)
	quit(0)


func _make_unit(id: String, team: int, col: int, row: int) -> SimChampion:
	var u := SimChampion.new()
	u.id = id
	u.team = team
	u.col = col
	u.row = row
	u.max_hp = 100
	u.hp = 100
	u.action_cooldown_ticks = 20
	u.attack_range = 6
	u.keywords = [KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.DAMAGE: 10}
	u.target_mode = TargetMode.NEAREST
	return u


func _test_cleared_after_run() -> String:
	var a: SimChampion = _make_unit("a", 0, 0, 0)
	var b: SimChampion = _make_unit("b", 1, 0, 1)
	var sim := BattleSimulation.new()
	sim.run([a] as Array[SimChampion], [b] as Array[SimChampion])
	if a.last_damaged_by != null:
		return "a.last_damaged_by should be null, got %s" % str(a.last_damaged_by)
	if b.last_damaged_by != null:
		return "b.last_damaged_by should be null, got %s" % str(b.last_damaged_by)
	return ""


func _test_mutual_release() -> String:
	var a: SimChampion = _make_unit("a", 0, 0, 0)
	var b: SimChampion = _make_unit("b", 1, 0, 1)
	# Force a cycle directly to make sure the cleanup breaks it.
	a.last_damaged_by = b
	b.last_damaged_by = a
	var sim := BattleSimulation.new()
	sim.run([a] as Array[SimChampion], [b] as Array[SimChampion])
	if a.last_damaged_by != null or b.last_damaged_by != null:
		return "expected both cleared after run()"
	return ""


func _test_weakref_freed() -> String:
	var a: SimChampion = _make_unit("a", 0, 0, 0)
	var b: SimChampion = _make_unit("b", 1, 0, 1)
	var wa: WeakRef = weakref(a)
	var wb: WeakRef = weakref(b)
	var sim := BattleSimulation.new()
	sim.run([a] as Array[SimChampion], [b] as Array[SimChampion])
	# Drop strong refs.
	a = null
	b = null
	sim = null
	if wa.get_ref() != null:
		return "unit a still alive after dropping strong refs (cycle leak)"
	if wb.get_ref() != null:
		return "unit b still alive after dropping strong refs (cycle leak)"
	return ""
