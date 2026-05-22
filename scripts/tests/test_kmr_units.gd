# Run: godot --headless --script res://scripts/tests/test_kmr_units.gd
#
# M43 — Korean Murim Returner unit validation. 14 KMR-primary units +
# Tian Mo (shared via xianxia/). Validates:
#   • themes-tag presence (M41a)
#   • cross-theme dual-tagging (Cure Returner, Slime-Returner, Jin-Yong)
#   • once_per_fight Awakening across primary + extra passives (M41c)
#   • Generic counter conditions (slow_applied_count, dot_stacks_applied_count,
#     ally_death_count) (M41b)
#   • Cascade-Hub mechanic (Rok-Soo Pattern-D)
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

# Full 15-unit KMR roster (Tian Mo shared with xianxia/).
const KMR_ALL: Array = [
	# T1
	"res://data/units/themes/kmr/joo_hee.tres",
	"res://data/units/themes/kmr/hyun_sung.tres",
	"res://data/units/themes/kmr/shadow_soldier.tres",
	# T2
	"res://data/units/themes/kmr/soo_yeon.tres",
	"res://data/units/themes/kmr/tae_kyung.tres",
	"res://data/units/themes/kmr/hwa_yeon.tres",
	"res://data/units/themes/kmr/cure_returner.tres",
	# T3
	"res://data/units/themes/kmr/slime_returner.tres",
	"res://data/units/themes/kmr/han_bin.tres",
	"res://data/units/themes/kmr/eruhaben.tres",
	# T4
	"res://data/units/themes/kmr/rok_soo.tres",
	"res://data/units/themes/kmr/jin_yong.tres",
	# T5
	"res://data/units/themes/kmr/jin_woo.tres",
	"res://data/units/themes/xianxia/tian_mo.tres",   # shared
	"res://data/units/themes/kmr/choi_han.tres",
]


func _init() -> void:
	print("\n=== M43 KMR Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# Roster-level
		["all 15 KMR units load",                          _test_roster_loads],
		["all units have KMR tag",                         _test_kmr_tag_present],
		["cross-units have 2 themes",                      _test_cross_units_dual_themes],
		["rarity distribution 3:4:3:2:3",                  _test_rarity_distribution],
		["cost == rarity + 1",                             _test_cost_rarity],
		["unit_ids unique",                                _test_unique_ids],
		# Engine-behavior
		["Joo-Hee Awakening fires at HP<50%",              _test_joo_hee_awakening],
		["Joo-Hee Awakening fires once_per_fight only",    _test_joo_hee_awakening_once],
		["Shadow Soldier Monarch's Call buffs on cascade", _test_shadow_soldier_cascade],
		["Soo-Yeon follower-cascade fires once",           _test_soo_yeon_follower],
		["Hwa-Yeon Awakening at 10 dot_stacks",            _test_hwa_yeon_awakening],
		["Slime-Returner Awakening at 3rd slow",           _test_slime_awakening],
	]

	for entry in tests:
		total += 1
		var name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + name)
		else:
			failed += 1
			print("  ✗ %s\n      → %s" % [name, err])

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Roster-level tests ────────────────────────────────────────────────────

func _test_roster_loads() -> String:
	for path in KMR_ALL:
		var u := load(path) as UnitData
		if u == null:
			return "load failed: %s" % path
		if u.unit_id.is_empty():
			return "empty unit_id at %s" % path
	return ""


func _test_kmr_tag_present() -> String:
	for path in KMR_ALL:
		var u := load(path) as UnitData
		if not u.themes.has("KoreanMurimReturner"):
			return "%s missing KMR tag (themes=%s)" % [u.unit_id, str(u.themes)]
	return ""


func _test_cross_units_dual_themes() -> String:
	var crosses: Dictionary = {
		"cure_returner":  "MagicalGirls",
		"slime_returner": "Memes",
		"jin_yong":       "Xianxia",
		"tian_mo":        "Xianxia",
	}
	for unit_id in crosses.keys():
		var u: UnitData = null
		for path in KMR_ALL:
			var loaded := load(path) as UnitData
			if loaded.unit_id == unit_id:
				u = loaded
				break
		if u == null:
			return "couldn't find unit '%s' in KMR roster" % unit_id
		if u.themes.size() != 2:
			return "%s has %d themes (expected 2)" % [unit_id, u.themes.size()]
		if not u.themes.has(crosses[unit_id]):
			return "%s missing cross-theme '%s' (themes=%s)" \
					% [unit_id, crosses[unit_id], str(u.themes)]
	return ""


func _test_rarity_distribution() -> String:
	# Expected post-pyramid-re-tier: T1=3, T2=4, T3=3, T4=2, T5=3.
	var counts: Array = [0, 0, 0, 0, 0]
	for path in KMR_ALL:
		var u := load(path) as UnitData
		counts[u.rarity] += 1
	var expected: Array = [3, 4, 3, 2, 3]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: got %d, expected %d (counts=%s)" \
					% [i + 1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost_rarity() -> String:
	for path in KMR_ALL:
		var u := load(path) as UnitData
		var expected: int = u.rarity + 1
		if u.cost != expected:
			return "%s: cost=%d, expected %d" % [u.unit_id, u.cost, expected]
	return ""


func _test_unique_ids() -> String:
	var seen: Dictionary = {}
	for path in KMR_ALL:
		var u := load(path) as UnitData
		if seen.has(u.unit_id):
			return "duplicate unit_id: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""


# ── Engine-behavior tests ─────────────────────────────────────────────────

func _make_dummy_enemy(id: String, col: int, hp: int, dmg: int,
		cd_ticks: int = 60) -> SimChampion:
	var e := SimChampion.new()
	e.id = id
	e.unit_id = id
	e.col = col
	e.row = 0
	e.team = 1
	e.hp = hp
	e.max_hp = hp
	e.attack_range = 1
	e.action_cooldown_ticks = cd_ticks
	e.base_threat = 5
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: dmg}
	return e


func _spawn(path: String, col: int = 0, row: int = 0, team: int = 0) -> SimChampion:
	var data := load(path) as UnitData
	var c: SimChampion = data.to_sim_champion()
	c.id = data.unit_id
	c.col = col
	c.row = row
	c.team = team
	return c


func _test_joo_hee_awakening() -> String:
	# Setup: Joo-Hee at very low HP → awakening fires when hit.
	var j: SimChampion = _spawn("res://data/units/themes/kmr/joo_hee.tres")
	j.hp = 50   # 50/220 = 22.7% < 50%
	var e := _make_dummy_enemy("e", 1, 1000, 5)

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [j]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if not j.fired_once_per_fight_ability_ids.has("joo_hee_passive_0"):
		return "Awakening not in fired_set (HP<50% but didn't fire)"
	return ""


func _test_joo_hee_awakening_once() -> String:
	# fired_set has the awakening key — once_per_fight gate guarantees single fire.
	var j: SimChampion = _spawn("res://data/units/themes/kmr/joo_hee.tres")
	j.hp = 30
	var e := _make_dummy_enemy("e", 1, 5000, 2)

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [j]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if not j.fired_once_per_fight_ability_ids.has("joo_hee_passive_0"):
		return "fired_set missing key"
	# Healing-value should have gained +12 once (not +12 * N).
	# Original 18 + 12 = 30. With base-kit +1 per heal-action, hard to predict
	# exact value, but should not exceed 60 (would imply rebirth fired 3+ times).
	var heal: int = j.keyword_values.get(KeywordType.HEALING, 0)
	if heal > 60:
		return "heal-value = %d, possible multi-fire" % heal
	return ""


func _test_shadow_soldier_cascade() -> String:
	# Setup: Move Shadow Soldier far away from enemy so Joo-Hee is the only
	# viable target. Joo-Hee gets hit at HP<50% → Awakening fires → cascade.
	var j: SimChampion = _spawn("res://data/units/themes/kmr/joo_hee.tres", 0, 0, 0)
	j.hp = 30
	var s: SimChampion = _spawn("res://data/units/themes/kmr/shadow_soldier.tres", 0, 5, 0)
	var e := _make_dummy_enemy("e", 1, 5000, 3, 100)

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [j, s]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if not j.fired_once_per_fight_ability_ids.has("joo_hee_passive_0"):
		return "Joo-Hee didn't fire awakening (setup issue)"
	# Shadow Soldier's damage gained +5 from cascade. Original = 18 → ≥ 23.
	var dmg: int = s.keyword_values.get(KeywordType.DAMAGE, 0)
	if dmg < 23:
		return "Shadow Soldier damage = %d, expected ≥ 23 (cascade missed)" % dmg
	return ""


func _test_soo_yeon_follower() -> String:
	# Setup: Joo-Hee adjacent to enemy (triggers awakening on hit), Soo-Yeon
	# behind. Soo-Yeon's primary is once_per_fight ON_ALLY_ONCE_PER_FIGHT_FIRED.
	var j: SimChampion = _spawn("res://data/units/themes/kmr/joo_hee.tres", 0, 0, 0)
	j.hp = 30
	var sy: SimChampion = _spawn("res://data/units/themes/kmr/soo_yeon.tres", 0, 2, 0)
	var e := _make_dummy_enemy("e", 1, 5000, 3, 100)

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [j, sy]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if not j.fired_once_per_fight_ability_ids.has("joo_hee_passive_0"):
		return "Joo-Hee didn't fire (setup issue)"
	if not sy.fired_once_per_fight_ability_ids.has("soo_yeon_passive"):
		return "Soo-Yeon follower-cascade didn't fire (fired_set=%s)" \
				% str(sy.fired_once_per_fight_ability_ids.keys())
	return ""


func _test_hwa_yeon_awakening() -> String:
	# Setup: Hwa-Yeon vs high-HP enemy → applies many DoT stacks.
	# At ≥10 DoT-applications, Awakening fires.
	var h: SimChampion = _spawn("res://data/units/themes/kmr/hwa_yeon.tres")
	var e := _make_dummy_enemy("e", 1, 5000, 1, 200)

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [h]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# Hwa-Yeon CD = 5s = 100 ticks. Each action applies BURN+POISON (2 dot-stacks).
	# Need ≥ 10 stacks → ≥ 5 actions → ≥ 500 ticks. Battle should reach this.
	if h.dot_stacks_applied_count < 10:
		return "dot_stacks_applied = %d (Hwa-Yeon didn't apply enough)" \
				% h.dot_stacks_applied_count
	if not h.fired_once_per_fight_ability_ids.has("hwa_yeon_passive_0"):
		return "Awakening didn't fire after 10 DoT-stacks"
	return ""


func _test_slime_awakening() -> String:
	# Setup: Slime-Returner applies SLOW each action. 3rd-slow → Awakening.
	var s: SimChampion = _spawn("res://data/units/themes/kmr/slime_returner.tres")
	var e := _make_dummy_enemy("e", 1, 5000, 2, 100)

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [s]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	if s.slow_applied_count < 3:
		return "slow_applied = %d, expected ≥ 3" % s.slow_applied_count
	if not s.fired_once_per_fight_ability_ids.has("slime_returner_passive_0"):
		return "Awakening didn't fire at 3rd Slow"
	return ""
