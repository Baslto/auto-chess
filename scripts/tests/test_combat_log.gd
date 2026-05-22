extends SceneTree

const BattleEvent  := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const CombatLog    := preload("res://scripts/battle/combat_log.gd")
const KeywordType  := preload("res://scripts/data/keyword_type.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_test_label_with_name()
	_test_label_without_name()
	_test_move_event()
	_test_action_enemy()
	_test_action_ally()
	_test_action_no_target()
	_test_keyword_apply_damage()
	_test_keyword_apply_heal()
	_test_keyword_apply_stacks()
	_test_keyword_apply_neutral()
	_test_keyword_tick()
	_test_death()
	_test_battle_end_winner()
	_test_battle_end_draw()
	_test_ability_with_targets()
	_test_ability_no_targets()
	_test_format_full_result()
	_test_result_has_events_after_sim()

	print("CombatLog: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _assert(test_name: String, condition: bool, msg: String = "") -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		print("FAIL [%s]%s" % [test_name, (" — " + msg) if msg != "" else ""])


func _make_event(type: int, tick: int = 1) -> BattleEvent:
	var ev := BattleEvent.new()
	ev.type = type
	ev.tick = tick
	return ev


func _make_result(evs: Array) -> BattleResult:
	var r := BattleResult.new()
	for ev in evs:
		r.events.append(ev)
	return r


# ── _label ───────────────────────────────────────────────────────────────────

func _test_label_with_name() -> void:
	var names := {"warrior_0": "Warrior"}
	var line := CombatLog.format_event(_make_move("warrior_0", 2, 3), names)
	_assert("label_with_name", "Warrior (warrior_0)" in line, line)


func _test_label_without_name() -> void:
	var line := CombatLog.format_event(_make_move("unknown_5", 0, 0), {})
	_assert("label_without_name", "(unknown_5)" in line, line)


# ── MOVE ─────────────────────────────────────────────────────────────────────

func _make_move(actor: String, col: int, row: int) -> BattleEvent:
	var ev := _make_event(BattleEvent.Type.MOVE, 5)
	ev.actor_id = actor
	ev.to_col = col
	ev.to_row = row
	return ev


func _test_move_event() -> void:
	var ev := _make_move("warrior_0", 3, 4)
	var names := {"warrior_0": "Warrior"}
	var line := CombatLog.format_event(ev, names)
	_assert("move_format", line == "[T5] Warrior (warrior_0) → (3,4)", line)


# ── ACTION ───────────────────────────────────────────────────────────────────

func _test_action_enemy() -> void:
	var ev := _make_event(BattleEvent.Type.ACTION, 10)
	ev.actor_id = "warrior_0"
	ev.target_enemy_id = "mage_1"
	var names := {"warrior_0": "Warrior", "mage_1": "Mage"}
	var line := CombatLog.format_event(ev, names)
	_assert("action_enemy", line == "[T10] Warrior (warrior_0) handelt → Mage (mage_1)", line)


func _test_action_ally() -> void:
	var ev := _make_event(BattleEvent.Type.ACTION, 10)
	ev.actor_id = "healer_0"
	ev.target_ally_id = "warrior_0"
	var names := {"healer_0": "Healer", "warrior_0": "Warrior"}
	var line := CombatLog.format_event(ev, names)
	_assert("action_ally", line == "[T10] Healer (healer_0) unterstützt Warrior (warrior_0)", line)


func _test_action_no_target() -> void:
	var ev := _make_event(BattleEvent.Type.ACTION, 10)
	ev.actor_id = "warrior_0"
	var names := {"warrior_0": "Warrior"}
	var line := CombatLog.format_event(ev, names)
	_assert("action_no_target", line == "[T10] Warrior (warrior_0) handelt", line)


# ── KEYWORD_APPLY ─────────────────────────────────────────────────────────────

func _test_keyword_apply_damage() -> void:
	var ev := _make_event(BattleEvent.Type.KEYWORD_APPLY, 10)
	ev.actor_id = "warrior_0"
	ev.target_id = "mage_1"
	ev.keyword = KeywordType.DAMAGE
	ev.damage = 15
	ev.hp_after = 45
	var names := {"warrior_0": "Warrior", "mage_1": "Mage"}
	var line := CombatLog.format_event(ev, names)
	_assert("keyword_apply_damage",
		line == "[T10] Warrior (warrior_0) wendet DAMAGE auf Mage (mage_1) an — 15 Schaden, HP: 45",
		line)


func _test_keyword_apply_heal() -> void:
	var ev := _make_event(BattleEvent.Type.KEYWORD_APPLY, 10)
	ev.actor_id = "healer_0"
	ev.target_id = "warrior_0"
	ev.keyword = KeywordType.HEALING
	ev.damage = -20
	ev.hp_after = 80
	var names := {"healer_0": "Healer", "warrior_0": "Warrior"}
	var line := CombatLog.format_event(ev, names)
	_assert("keyword_apply_heal",
		line == "[T10] Healer (healer_0) heilt Warrior (warrior_0) um 20 HP → 80",
		line)


func _test_keyword_apply_stacks() -> void:
	var ev := _make_event(BattleEvent.Type.KEYWORD_APPLY, 10)
	ev.actor_id = "warrior_0"
	ev.target_id = "mage_1"
	ev.keyword = KeywordType.BURN
	ev.damage = 0
	ev.stacks = 3
	var names := {"warrior_0": "Warrior", "mage_1": "Mage"}
	var line := CombatLog.format_event(ev, names)
	_assert("keyword_apply_stacks",
		line == "[T10] Warrior (warrior_0) wendet BURN×3 auf Mage (mage_1) an",
		line)


func _test_keyword_apply_neutral() -> void:
	var ev := _make_event(BattleEvent.Type.KEYWORD_APPLY, 10)
	ev.actor_id = "warrior_0"
	ev.target_id = "mage_1"
	ev.keyword = KeywordType.STUN
	ev.damage = 0
	ev.stacks = 0
	var names := {"warrior_0": "Warrior", "mage_1": "Mage"}
	var line := CombatLog.format_event(ev, names)
	_assert("keyword_apply_neutral",
		line == "[T10] Warrior (warrior_0) wendet STUN auf Mage (mage_1) an",
		line)


# ── KEYWORD_TICK ──────────────────────────────────────────────────────────────

func _test_keyword_tick() -> void:
	# With source attribution.
	var ev := _make_event(BattleEvent.Type.KEYWORD_TICK, 20)
	ev.actor_id = "pyro_3"
	ev.target_id = "mage_1"
	ev.keyword = KeywordType.BURN
	ev.damage = 6
	ev.stacks = 3
	ev.hp_after = 39
	var names := {"mage_1": "Mage", "pyro_3": "Pyro"}
	var line := CombatLog.format_event(ev, names)
	_assert("keyword_tick_with_source",
		line == "[T20] Mage (mage_1) erleidet 6 durch BURN von Pyro (pyro_3) (×3), HP: 39",
		line)

	# Without source (legacy direct-stacks path).
	var ev2 := _make_event(BattleEvent.Type.KEYWORD_TICK, 20)
	ev2.actor_id = ""
	ev2.target_id = "mage_1"
	ev2.keyword = KeywordType.BURN
	ev2.damage = 6
	ev2.stacks = 3
	ev2.hp_after = 39
	var line2 := CombatLog.format_event(ev2, {"mage_1": "Mage"})
	_assert("keyword_tick_no_source",
		line2 == "[T20] Mage (mage_1) erleidet 6 durch BURN (×3), HP: 39",
		line2)


# ── DEATH ─────────────────────────────────────────────────────────────────────

func _test_death() -> void:
	var ev := _make_event(BattleEvent.Type.DEATH, 25)
	ev.actor_id = "mage_1"
	var names := {"mage_1": "Mage"}
	var line := CombatLog.format_event(ev, names)
	_assert("death", line == "[T25] Mage (mage_1) ist gestorben", line)


# ── BATTLE_END ────────────────────────────────────────────────────────────────

func _test_battle_end_winner() -> void:
	var ev := _make_event(BattleEvent.Type.BATTLE_END, 30)
	ev.winner_team = 0
	var line := CombatLog.format_event(ev, {})
	_assert("battle_end_winner", line == "[T30] Kampf beendet — Sieger: Team 0", line)


func _test_battle_end_draw() -> void:
	var ev := _make_event(BattleEvent.Type.BATTLE_END, 900)
	ev.winner_team = -1
	var line := CombatLog.format_event(ev, {})
	_assert("battle_end_draw", line == "[T900] Kampf beendet — Unentschieden", line)


# ── ABILITY ───────────────────────────────────────────────────────────────────

func _test_ability_with_targets() -> void:
	var ev := _make_event(BattleEvent.Type.ABILITY, 15)
	ev.actor_id = "mage_1"
	ev.ability_id = "fireball"
	ev.targets = ["warrior_0", "archer_3"]
	var names := {"mage_1": "Mage", "warrior_0": "Warrior", "archer_3": "Archer"}
	var line := CombatLog.format_event(ev, names)
	_assert("ability_with_targets",
		line == "[T15] Mage (mage_1) setzt fireball ein auf: Warrior (warrior_0), Archer (archer_3)",
		line)


func _test_ability_no_targets() -> void:
	var ev := _make_event(BattleEvent.Type.ABILITY, 15)
	ev.actor_id = "mage_1"
	ev.ability_id = "fireball"
	ev.targets = []
	var names := {"mage_1": "Mage"}
	var line := CombatLog.format_event(ev, names)
	_assert("ability_no_targets", line == "[T15] Mage (mage_1) setzt fireball ein", line)


# ── format() on BattleResult ─────────────────────────────────────────────────

func _test_format_full_result() -> void:
	var ev1 := _make_move("warrior_0", 3, 4)
	var ev2 := _make_event(BattleEvent.Type.DEATH, 25)
	ev2.actor_id = "mage_1"
	var ev3 := _make_event(BattleEvent.Type.BATTLE_END, 30)
	ev3.winner_team = 0

	var result := _make_result([ev1, ev2, ev3])
	var names := {"warrior_0": "Warrior", "mage_1": "Mage"}
	var lines := CombatLog.format(result, names)

	_assert("format_line_count", lines.size() == 3, "expected 3, got %d" % lines.size())
	_assert("format_line_0", "[T5]" in lines[0] and "→ (3,4)" in lines[0], lines[0])
	_assert("format_line_1", "gestorben" in lines[1], lines[1])
	_assert("format_line_2", "Sieger: Team 0" in lines[2], lines[2])


# ── BattleResult.events populated by BattleSimulation ────────────────────────

func _test_result_has_events_after_sim() -> void:
	var BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
	const SimChampion     := preload("res://scripts/battle/sim_champion.gd")

	var attacker := SimChampion.new()
	attacker.id = "p0"
	attacker.unit_id = "warrior"
	attacker.max_hp = 100
	attacker.hp = 100
	attacker.col = 0
	attacker.row = 3
	attacker.action_cooldown_ticks = 5
	attacker.keywords = [KeywordType.DAMAGE]
	attacker.keyword_values = {KeywordType.DAMAGE: 200}

	var defender := SimChampion.new()
	defender.id = "e0"
	defender.unit_id = "dummy"
	defender.max_hp = 50
	defender.hp = 50
	defender.col = 0
	defender.row = 3

	var sim := BattleSimulation.new()
	var result := sim.run([attacker], [defender])

	_assert("result_has_events", result.events.size() > 0,
		"expected events, got 0")
	var has_end: bool = false
	for ev in result.events:
		if ev.type == BattleEvent.Type.BATTLE_END:
			has_end = true
			break
	_assert("result_has_battle_end", has_end, "no BATTLE_END in result.events")
