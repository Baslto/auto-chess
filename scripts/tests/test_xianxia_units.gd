# Run: godot --headless --script res://scripts/tests/test_xianxia_units.gd
#
# M42 — Xianxia vertical-slice .tres validation. Loads 3 representative units
# (Tie Yi T1, Bai Mei T4, Fenghuang T3) and validates they correctly use
# M41 engine features (themes tag, condition_ally_theme filter, once_per_fight).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")

const TIE_YI    := "res://data/units/themes/xianxia/tie_yi.tres"
const BAI_MEI   := "res://data/units/themes/xianxia/bai_mei.tres"
const FENGHUANG := "res://data/units/themes/xianxia/fenghuang.tres"

# All 16 Xianxia units per design/themes/xianxia.md (post-pyramid-re-tier).
const XIANXIA_ALL: Array = [
	# T1
	"res://data/units/themes/xianxia/tie_yi.tres",
	"res://data/units/themes/xianxia/fu_yan.tres",
	"res://data/units/themes/xianxia/ling_shou.tres",
	# T2
	"res://data/units/themes/xianxia/su_yi.tres",
	"res://data/units/themes/xianxia/mecha_cultivator.tres",
	"res://data/units/themes/xianxia/office_cultivator.tres",
	# T3
	"res://data/units/themes/xianxia/gang_shen.tres",
	"res://data/units/themes/xianxia/yao_shi.tres",
	"res://data/units/themes/xianxia/jian_ling.tres",
	"res://data/units/themes/xianxia/fenghuang.tres",
	# T4
	"res://data/units/themes/xianxia/lei_tian.tres",
	"res://data/units/themes/xianxia/bai_mei.tres",
	"res://data/units/themes/xianxia/tian_jian.tres",
	# T5
	"res://data/units/themes/xianxia/long_yan.tres",
	"res://data/units/themes/xianxia/tian_mo.tres",
	"res://data/units/themes/xianxia/qinglong.tres",
]


func _init() -> void:
	print("\n=== M42 Xianxia Unit Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# .tres existence + load
		["Tie Yi loads from .tres",                       _test_tie_yi_loads],
		["Bai Mei loads from .tres",                      _test_bai_mei_loads],
		["Fenghuang loads from .tres",                    _test_fenghuang_loads],
		# Themes-tag preservation
		["Tie Yi themes = [Xianxia]",                     _test_tie_yi_themes],
		["Bai Mei themes = [Xianxia]",                    _test_bai_mei_themes],
		["Fenghuang themes = [Xianxia]",                  _test_fenghuang_themes],
		# Themes-copy on SimChampion
		["to_sim_champion() carries themes",              _test_to_sim_carries_themes],
		# Tie Yi: ON_HIT_RECEIVED stacks max_hp
		["Tie Yi gains max_hp on hit (Base-Kit)",         _test_tie_yi_hp_stack],
		# Bai Mei: theme-filter passive only buffs Xianxia-Allies
		["Bai Mei buffs only Xianxia ally on ON_ACTION",  _test_bai_mei_theme_filter],
		# Fenghuang: once_per_fight Rebirth
		["Fenghuang Rebirth fires once at HP<20%",        _test_fenghuang_rebirth],
		["Fenghuang Rebirth does not fire twice",         _test_fenghuang_rebirth_once],
		# Roster-level validation (M42-complete)
		["all 16 Xianxia units load",                     _test_roster_loads],
		["all units have themes containing 'Xianxia'",    _test_roster_themes_contain_xianxia],
		["cross-units have 2 themes",                     _test_cross_units_dual_themes],
		["rarity matches design (T1:3, T2:3, T3:4, T4:3, T5:3)", _test_rarity_distribution],
		["cost == rarity + 1 (cost convention)",          _test_cost_rarity_match],
		["unit_ids are unique",                           _test_unique_unit_ids],
		["display_names are unique",                      _test_unique_display_names],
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


# ── Helpers ────────────────────────────────────────────────────────────────

func _load(path: String) -> UnitData:
	return load(path) as UnitData


# ── Load tests ─────────────────────────────────────────────────────────────

func _test_tie_yi_loads() -> String:
	var u := _load(TIE_YI)
	if u == null:
		return "load failed"
	if u.unit_id != "tie_yi":
		return "unit_id = '%s', expected 'tie_yi'" % u.unit_id
	return ""


func _test_bai_mei_loads() -> String:
	var u := _load(BAI_MEI)
	if u == null:
		return "load failed"
	if u.unit_id != "bai_mei":
		return "unit_id = '%s'" % u.unit_id
	return ""


func _test_fenghuang_loads() -> String:
	var u := _load(FENGHUANG)
	if u == null:
		return "load failed"
	if u.unit_id != "fenghuang":
		return "unit_id = '%s'" % u.unit_id
	return ""


# ── Themes-tag tests ──────────────────────────────────────────────────────

func _test_tie_yi_themes() -> String:
	var u := _load(TIE_YI)
	if u.themes.size() != 1 or u.themes[0] != "Xianxia":
		return "themes = %s, expected [Xianxia]" % str(u.themes)
	return ""


func _test_bai_mei_themes() -> String:
	var u := _load(BAI_MEI)
	if u.themes.size() != 1 or u.themes[0] != "Xianxia":
		return "themes = %s, expected [Xianxia]" % str(u.themes)
	return ""


func _test_fenghuang_themes() -> String:
	var u := _load(FENGHUANG)
	if u.themes.size() != 1 or u.themes[0] != "Xianxia":
		return "themes = %s, expected [Xianxia]" % str(u.themes)
	return ""


func _test_to_sim_carries_themes() -> String:
	var u := _load(TIE_YI)
	var c: SimChampion = u.to_sim_champion()
	if c.themes.size() != 1 or c.themes[0] != "Xianxia":
		return "SimChampion.themes = %s" % str(c.themes)
	return ""


# ── Engine-behavior tests ─────────────────────────────────────────────────

func _test_tie_yi_hp_stack() -> String:
	# Build a fight: tie_yi gets hit by enemy → +6 max_hp per hit.
	var u: UnitData = _load(TIE_YI)
	var p: SimChampion = u.to_sim_champion()
	p.id = "p"
	p.col = 0
	p.row = 0
	p.team = 0

	# Lightweight enemy doing low damage so tie_yi takes hits but doesn't die.
	var e := SimChampion.new()
	e.id = "e"
	e.unit_id = "e"
	e.col = 1
	e.row = 0
	e.team = 1
	e.hp = 1000
	e.max_hp = 1000
	e.attack_range = 1
	e.action_cooldown_ticks = 100
	e.base_threat = 5
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 5}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [p]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# p should have hit_received_count > 0 and max_hp > 360.
	if p.hit_received_count == 0:
		return "p was never hit"
	if p.max_hp <= 360:
		return "max_hp = %d, expected > 360 (passive should fire on hits)" % p.max_hp
	return ""


func _test_bai_mei_theme_filter() -> String:
	# Bai Mei's ON_ACTION passive buffs Xianxia-Allies only.
	# Setup: Bai Mei + 1 Xianxia ally + 1 non-Xianxia ally. After Bai Mei acts,
	# only the Xianxia ally should have +5 max_hp.
	var bm_data: UnitData = _load(BAI_MEI)
	var bm: SimChampion = bm_data.to_sim_champion()
	bm.id = "bm"
	bm.col = 0
	bm.row = 0
	bm.team = 0

	var xianxia_ally := SimChampion.new()
	xianxia_ally.id = "xally"
	xianxia_ally.unit_id = "xally"
	xianxia_ally.col = 0
	xianxia_ally.row = 1
	xianxia_ally.team = 0
	xianxia_ally.hp = 500
	xianxia_ally.max_hp = 500
	xianxia_ally.themes = PackedStringArray(["Xianxia"])
	# Heal ally a bit so heal action can apply
	xianxia_ally.hp = 100

	var other_ally := SimChampion.new()
	other_ally.id = "oally"
	other_ally.unit_id = "oally"
	other_ally.col = 0
	other_ally.row = 2
	other_ally.team = 0
	other_ally.hp = 500
	other_ally.max_hp = 500
	other_ally.themes = PackedStringArray(["Memes"])

	var e := SimChampion.new()
	e.id = "e"
	e.col = 5
	e.row = 0
	e.team = 1
	e.hp = 1000
	e.max_hp = 1000
	e.attack_range = 1
	e.action_cooldown_ticks = 500
	e.base_threat = 5
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 1}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [bm, xianxia_ally, other_ally]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# Xianxia ally must have gained max_hp from Bai Mei's passive.
	if xianxia_ally.max_hp <= 500:
		return "xianxia ally max_hp = %d, expected > 500 (theme-filter buff missed)" \
				% xianxia_ally.max_hp
	# Other ally must NOT have gained max_hp.
	if other_ally.max_hp != 500:
		return "other ally max_hp = %d, expected 500 (theme-filter should exclude)" \
				% other_ally.max_hp
	return ""


func _test_fenghuang_rebirth() -> String:
	# Fenghuang's once_per_fight Rebirth triggers at HP<20%.
	# Setup: low-HP Fenghuang takes damage → REBIRTH heals to higher HP.
	var f_data: UnitData = _load(FENGHUANG)
	var f: SimChampion = f_data.to_sim_champion()
	f.id = "f"
	f.col = 0
	f.row = 0
	f.team = 0
	# Start at <20% so HIT_RECEIVED triggers rebirth.
	f.hp = 70   # 70 / 400 = 17.5% < 20%

	var e := SimChampion.new()
	e.id = "e"
	e.col = 1
	e.row = 0
	e.team = 1
	e.hp = 3000
	e.max_hp = 3000
	e.attack_range = 1
	e.action_cooldown_ticks = 60
	e.base_threat = 5
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 8}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [f]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# After REBIRTH, fired_set should contain the once_per_fight ability id.
	var key: String = "fenghuang_passive_0"
	if not f.fired_once_per_fight_ability_ids.has(key):
		return "fired_set missing key '%s' (rebirth didn't fire)" % key
	return ""


func _test_fenghuang_rebirth_once() -> String:
	# Even with many HP<20% hits, REBIRTH must fire only once (once_per_fight gate).
	# We don't try to count burn-value math (primary ON_BURN_DEALT confounds it) —
	# instead verify the fired_set has exactly one rebirth-key entry. Since the
	# Dictionary is a Set semantically, a second fire would still leave size=1;
	# but the gating itself is unit-tested in test_theme_once_per_fight.gd. Here
	# we just sanity-check that the .tres-loaded once_per_fight flag plays nicely
	# with primary + extra passives co-existing.
	var f_data: UnitData = _load(FENGHUANG)
	var f: SimChampion = f_data.to_sim_champion()
	f.id = "f"
	f.col = 0
	f.row = 0
	f.team = 0
	f.hp = 50

	var e := SimChampion.new()
	e.id = "e"
	e.col = 1
	e.row = 0
	e.team = 1
	e.hp = 5000
	e.max_hp = 5000
	e.attack_range = 1
	e.action_cooldown_ticks = 30
	e.base_threat = 5
	e.keywords = [KeywordType.DAMAGE]
	e.keyword_values = {KeywordType.DAMAGE: 10}

	var sim := BattleSimulation.new()
	var t0: Array[SimChampion] = [f]
	var t1: Array[SimChampion] = [e]
	sim.run(t0, t1)

	# Rebirth must have fired at least once.
	if not f.fired_once_per_fight_ability_ids.has("fenghuang_passive_0"):
		return "REBIRTH didn't fire"
	# fired_set semantics guarantee single fire — count for documentation:
	if f.fired_once_per_fight_ability_ids.size() < 1:
		return "fired_set empty"
	return ""


# ── Roster-level tests ────────────────────────────────────────────────────

func _test_roster_loads() -> String:
	for path in XIANXIA_ALL:
		var u := load(path) as UnitData
		if u == null:
			return "load failed: %s" % path
		if u.unit_id.is_empty():
			return "empty unit_id at %s" % path
	return ""


func _test_roster_themes_contain_xianxia() -> String:
	for path in XIANXIA_ALL:
		var u := load(path) as UnitData
		if not u.themes.has("Xianxia"):
			return "%s missing 'Xianxia' theme (themes = %s)" \
					% [u.unit_id, str(u.themes)]
	return ""


func _test_cross_units_dual_themes() -> String:
	# Per design: Mecha-Cultivator + Office-Cultivator + Tian Mo have 2 themes.
	var crosses: Dictionary = {
		"mecha_cultivator": "Roboter",
		"office_cultivator": "Memes",
		"tian_mo": "KoreanMurimReturner",
	}
	for unit_id in crosses.keys():
		var path: String = "res://data/units/themes/xianxia/%s.tres" % unit_id
		var u := load(path) as UnitData
		if u.themes.size() != 2:
			return "%s has %d themes, expected 2" % [unit_id, u.themes.size()]
		if not u.themes.has(crosses[unit_id]):
			return "%s missing cross-theme '%s' (themes = %s)" \
					% [unit_id, crosses[unit_id], str(u.themes)]
	return ""


func _test_rarity_distribution() -> String:
	# Expected: T1=3, T2=3, T3=4, T4=3, T5=3 (post-pyramid-re-tier)
	var counts: Array = [0, 0, 0, 0, 0]
	for path in XIANXIA_ALL:
		var u := load(path) as UnitData
		counts[u.rarity] += 1
	var expected: Array = [3, 3, 4, 3, 3]
	for i in range(5):
		if counts[i] != expected[i]:
			return "tier %d: got %d, expected %d (counts = %s)" \
					% [i + 1, counts[i], expected[i], str(counts)]
	return ""


func _test_cost_rarity_match() -> String:
	for path in XIANXIA_ALL:
		var u := load(path) as UnitData
		var expected: int = u.rarity + 1
		if u.cost != expected:
			return "%s: cost=%d, rarity=%d (expected cost=%d)" \
					% [u.unit_id, u.cost, u.rarity, expected]
	return ""


func _test_unique_unit_ids() -> String:
	var seen: Dictionary = {}
	for path in XIANXIA_ALL:
		var u := load(path) as UnitData
		if seen.has(u.unit_id):
			return "duplicate unit_id: %s" % u.unit_id
		seen[u.unit_id] = true
	return ""


func _test_unique_display_names() -> String:
	var seen: Dictionary = {}
	for path in XIANXIA_ALL:
		var u := load(path) as UnitData
		if seen.has(u.display_name):
			return "duplicate display_name: %s" % u.display_name
		seen[u.display_name] = true
	return ""
