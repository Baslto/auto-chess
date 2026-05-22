extends SceneTree

const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleEvent := preload("res://scripts/battle/battle_event.gd")


func _init() -> void:
	var failures: Array[String] = []
	failures.append(_test_weaker_team_loses())
	failures.append(_test_storm_events_emitted())
	failures.append(_test_no_storm_before_600())
	failures.append(_test_no_draw_on_timeout())

	for msg in failures:
		if msg != "":
			printerr("FAIL: " + msg)
			quit(1)
			return
	print("OK")
	quit(0)


func _make_unit(uid: String, hp: int, team_row: int) -> SimChampion:
	var u := SimChampion.new()
	u.id = uid
	u.max_hp = hp
	u.hp = hp
	u.shield = 0
	u.col = 0
	u.row = team_row
	u.action_cooldown_ticks = 20
	u.attack_range = 1
	return u


# Team 0 (200 HP) dies from storm before team 1 (400 HP) → team 1 wins.
# Units have no keywords so combat damage is zero.
func _test_weaker_team_loses() -> String:
	var sim := BattleSimulation.new()
	var u0 := _make_unit("u0", 200, 4)
	var u1 := _make_unit("u1", 400, 3)
	var result := sim.run([u0], [u1])
	if result.winner_team != 1:
		return "weaker_team_loses: expected winner=1, got %d" % result.winner_team
	return ""


# At least one STORM_TICK event must appear in the event stream.
func _test_storm_events_emitted() -> String:
	var sim := BattleSimulation.new()
	var u0 := _make_unit("u0", 200, 4)
	var u1 := _make_unit("u1", 400, 3)
	sim.run([u0], [u1])
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.STORM_TICK:
			return ""
	return "storm_events_emitted: no STORM_TICK found"


# No STORM_TICK event should appear before tick 600.
func _test_no_storm_before_600() -> String:
	var sim := BattleSimulation.new()
	var u0 := _make_unit("u0", 200, 4)
	var u1 := _make_unit("u1", 400, 3)
	sim.run([u0], [u1])
	for ev in sim.get_events():
		if ev.type == BattleEvent.Type.STORM_TICK and ev.tick < 600:
			return "no_storm_before_600: STORM_TICK at tick %d" % ev.tick
	return ""


# Units with no keywords survive combat but die from storm. Team with less HP
# dies first → no draw. Values chosen so both die within 900 ticks.
# team0 (1000 HP) dies ~tick 773, team1 (2000 HP) dies ~tick 854 → team1 wins.
func _test_no_draw_on_timeout() -> String:
	var sim := BattleSimulation.new()
	var u0 := _make_unit("u0", 1000, 4)
	var u1 := _make_unit("u1", 2000, 3)
	var result := sim.run([u0], [u1])
	if result.winner_team == -1:
		return "no_draw_on_timeout: battle ended as draw, expected team1 to win"
	if result.winner_team != 1:
		return "no_draw_on_timeout: expected winner=1, got %d" % result.winner_team
	return ""
