# Run: godot --headless --script res://scripts/tests/test_unit_power_score.gd
extends SceneTree

const UnitPowerScore := preload("res://scripts/data/unit_power_score.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const KW := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")


func _init() -> void:
	print("\n=== UnitPowerScore Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		["solo_dps positive for damage unit",          _test_solo_dps_positive],
		["solo_dps zero for pure-support unit",        _test_solo_dps_zero_for_support],
		["higher DMG → higher solo_dps",               _test_solo_dps_scales_with_damage],
		["solo_dps deterministic across runs",         _test_solo_dps_deterministic],
		["solo_survival = SIM_TICKS for huge HP",      _test_solo_survival_capped],
		["solo_survival low for tiny HP",              _test_solo_survival_dies],
		["amp_contribution = 0 for pure-DMG unit",     _test_amp_zero_for_dmg_unit],
		["composite combines components correctly",    _test_composite_linear],
		# real-unit smoke + level-rewards smoke removed — roster rebuild M26+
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
			print("  ✗ " + name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ────────────────────────────────────────────────────────────────

func _make_dmg_unit(dmg: int, cd: int = 100, range_: int = 1) -> UnitData:
	var u := UnitData.new()
	u.unit_id = "test_dmg"
	u.max_hp = 200
	u.attack_range = range_
	u.action_cooldown_ticks = cd
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: dmg}
	u.target_mode = TargetMode.HIGHEST_THREAT
	return u


func _make_pure_support(heal: int) -> UnitData:
	var u := UnitData.new()
	u.unit_id = "test_support"
	u.max_hp = 200
	u.attack_range = 2
	u.action_cooldown_ticks = 80
	u.keywords = [KW.HEALING]
	u.keyword_values = {KW.HEALING: heal}
	u.target_mode = TargetMode.HIGHEST_THREAT
	return u


# ── Tests ──────────────────────────────────────────────────────────────────

func _test_solo_dps_positive() -> String:
	var u := _make_dmg_unit(50)
	var dps := UnitPowerScore.solo_dps(u)
	if dps <= 0.0:
		return "expected dps > 0, got %f" % dps
	return ""


func _test_solo_dps_zero_for_support() -> String:
	# Pure HEALING unit alone vs a tank dummy: nothing to heal, no damage dealt.
	var u := _make_pure_support(30)
	var dps := UnitPowerScore.solo_dps(u)
	if dps != 0.0:
		return "expected 0 dps, got %f" % dps
	return ""


func _test_solo_dps_scales_with_damage() -> String:
	var weak := UnitPowerScore.solo_dps(_make_dmg_unit(20))
	var strong := UnitPowerScore.solo_dps(_make_dmg_unit(80))
	if not (strong > weak):
		return "DMG 80 (%f) should beat DMG 20 (%f)" % [strong, weak]
	return ""


func _test_solo_dps_deterministic() -> String:
	var u := _make_dmg_unit(50)
	var a := UnitPowerScore.solo_dps(u)
	var b := UnitPowerScore.solo_dps(u)
	if absf(a - b) > 0.001:
		return "non-deterministic: %f vs %f" % [a, b]
	return ""


func _test_solo_survival_capped() -> String:
	# A unit with 50000 HP and damage should survive the entire SIM_TICKS.
	var u := UnitData.new()
	u.unit_id = "tanky"
	u.max_hp = 50000
	u.attack_range = 1
	u.action_cooldown_ticks = 100
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 30}
	u.target_mode = TargetMode.HIGHEST_THREAT
	var ticks := UnitPowerScore.solo_survival(u)
	if ticks != UnitPowerScore.SIM_TICKS:
		return "expected %d, got %d" % [UnitPowerScore.SIM_TICKS, ticks]
	return ""


func _test_solo_survival_dies() -> String:
	# 50 HP unit vs DMG-spam dummy: dies fast.
	var u := UnitData.new()
	u.unit_id = "fragile"
	u.max_hp = 50
	u.attack_range = 1
	u.action_cooldown_ticks = 100
	u.keywords = [KW.DAMAGE]
	u.keyword_values = {KW.DAMAGE: 10}
	u.target_mode = TargetMode.HIGHEST_THREAT
	var ticks := UnitPowerScore.solo_survival(u)
	if ticks >= UnitPowerScore.SIM_TICKS:
		return "fragile unit should die before cutoff, survived %d" % ticks
	if ticks <= 0:
		return "ticks should be > 0, got %d" % ticks
	return ""


func _test_amp_zero_for_dmg_unit() -> String:
	# A pure-DMG unit doesn't buff the standard carry — its AMP contribution
	# is whatever side-channels exist (~ 0). Allow small float noise.
	var u := _make_dmg_unit(40)
	var amp := UnitPowerScore.amp_contribution(u)
	if absf(amp) > 1.0:
		return "expected ~0, got %f" % amp
	return ""


func _test_composite_linear() -> String:
	var u := _make_dmg_unit(50)
	var dps := UnitPowerScore.solo_dps(u)
	var surv := UnitPowerScore.solo_survival(u)
	var amp := UnitPowerScore.amp_contribution(u)
	var surv_ratio := float(surv) / float(UnitPowerScore.SIM_TICKS)
	var manual := UnitPowerScore.W_DPS_DEFAULT * dps \
			+ UnitPowerScore.W_SURVIVAL_DEFAULT * surv_ratio \
			+ UnitPowerScore.W_AMP_DEFAULT * amp
	var got := UnitPowerScore.composite(u)
	if absf(manual - got) > 0.01:
		return "composite mismatch: %f vs %f" % [manual, got]
	return ""


