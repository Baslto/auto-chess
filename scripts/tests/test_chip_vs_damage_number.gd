# Run: godot --headless --script res://scripts/tests/test_chip_vs_damage_number.gd
#
# Diagnostic test: where does the float "damage number" rendered on hit by the
# BattleVisualizer (= result["damage"] returned from SimChampion.apply_keyword,
# or per_target_value as fed into apply_keyword by BattleSimulation) diverge
# from the Chip / Tooltip value (= unit.keyword_values[kw] after Level + Run-
# Buffs)?
#
# Each scenario prints:
#   chip_value | sim_value (after caster-scaling + mods) | float (result.damage)
#   → category: MATCH / OVERKILL / OVERHEAL / CASTER_SCALED / ACTION_MOD / CRIT
#
# Output is human-readable so we can decide which divergences are bugs and
# which are working-as-designed (e.g. overkill is legitimately clamped damage).
extends SceneTree

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")

var _rows: Array = []

func _init() -> void:
	print("\n=== Chip-Value vs Float Damage-Number Diagnose ===\n")
	print("Spalten: chip | sim-value | float | kategorie")
	print("  chip       = unit.keyword_values[kw] (was Tooltip/Chip zeigt)")
	print("  sim-value  = wert der in apply_keyword(...) reingeht (nach caster-scale + mods)")
	print("  float      = result['damage'] (was BattleVisualizer als -X rendert)")
	print("")

	_scenario_damage_no_clamp()
	_scenario_damage_overkill_hp()
	_scenario_damage_overkill_hp_plus_shield()
	_scenario_damage_shield_full_absorb()
	_scenario_damage_crit()
	_scenario_heal_no_clamp()
	_scenario_heal_overheal()
	_scenario_damage_caster_stat_scaled()
	_scenario_damage_action_mod()
	_scenario_damage_next_actions_mult()
	_scenario_shield_apply()
	_scenario_burn_apply()
	_scenario_poison_apply()
	_scenario_burn_tick_no_shield()
	_scenario_burn_tick_with_shield()
	_scenario_poison_tick_overkill()

	_print_table()
	quit(0)


# ── Helpers ──────────────────────────────────────────────────────────────────

func _row(name: String, chip: int, sim_value: int, float_dmg: int,
		category: String, note: String = "") -> void:
	_rows.append({
		"name": name,
		"chip": chip,
		"sim_value": sim_value,
		"float": float_dmg,
		"category": category,
		"note": note,
	})


func _print_table() -> void:
	var diverge: int = 0
	for r in _rows:
		var match_mark: String = "  "
		if r.chip != absi(r.float):
			match_mark = "≠ "
			diverge += 1
		print("%s%-44s  chip=%4d  sim=%4d  float=%5d  [%s] %s"
			% [match_mark, r.name, r.chip, r.sim_value, r.float,
				r.category, r.note])
	print("")
	print("→ %d / %d Szenarien divergieren (chip ≠ |float|)" % [diverge, _rows.size()])


func _make(hp: int = 100, shield: int = 0, kw_dmg: int = 0) -> SimChampion:
	var c := SimChampion.new()
	c.id = "u%d" % (_rows.size() + 1)
	c.max_hp = hp
	c.hp = hp
	c.shield = shield
	if kw_dmg > 0:
		c.keywords = [KeywordType.DAMAGE]
		c.keyword_values = {KeywordType.DAMAGE: kw_dmg}
	return c


# ── Scenarios: direct apply_keyword (no BattleSimulation) ────────────────────

func _scenario_damage_no_clamp() -> void:
	# Chip shows 100, target has 200 hp → dealt = 100 (no clamp).
	var src := _make(100, 0, 100)
	var t := _make(200, 0, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 100, t)
	_row("DAMAGE 100 → 200hp ziel", 100, 100, r["damage"], "MATCH")


func _scenario_damage_overkill_hp() -> void:
	# Chip 380, target only 200 hp → dealt = 200 (OVERKILL clamp).
	var src := _make(100, 0, 380)
	var t := _make(200, 0, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 380, t)
	_row("DAMAGE 380 → 200hp ziel (overkill)", 380, 380, r["damage"],
		"OVERKILL", "≙ user-bug-report")


func _scenario_damage_overkill_hp_plus_shield() -> void:
	# Chip 380, target 150 hp + 50 shield = 200 total → dealt = 200.
	var src := _make(100, 0, 380)
	var t := _make(150, 50, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 380, t)
	_row("DAMAGE 380 → 150hp+50shield", 380, 380, r["damage"], "OVERKILL")


func _scenario_damage_shield_full_absorb() -> void:
	# Chip 50, target 100 shield → dealt = 50 (no clamp, shield absorbs).
	var src := _make(100, 0, 50)
	var t := _make(100, 100, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 50, t)
	_row("DAMAGE 50 → 100shield ziel", 50, 50, r["damage"], "MATCH")


func _scenario_damage_crit() -> void:
	# Chip 100, crit_pct 200, guaranteed crit → dealt = 200 (×2 via crit).
	var src := _make(100, 0, 100)
	src.crit_chance = 100
	src.crit_damage_pct = 200
	var t := _make(500, 0, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.DAMAGE, 100, t)
	_row("DAMAGE 100 + crit 100% x2", 100, 100, r["damage"],
		"CRIT", "float zeigt 200, chip 100 (crit invisible in chip)")


# ── Healing ──────────────────────────────────────────────────────────────────

func _scenario_heal_no_clamp() -> void:
	# Chip 50, target 100/200 hp → heal_amount = 50.
	var src := _make()
	src.keywords = [KeywordType.HEALING]
	src.keyword_values = {KeywordType.HEALING: 50}
	var t := _make(200, 0, 0)
	t.hp = 100
	var r: Dictionary = src.apply_keyword(KeywordType.HEALING, 50, t)
	_row("HEAL 50 → 100/200 ziel", 50, 50, -int(r["damage"]), "MATCH")


func _scenario_heal_overheal() -> void:
	# Chip 380, target 180/200 hp → heal_amount = 20 (capped).
	var src := _make()
	src.keywords = [KeywordType.HEALING]
	src.keyword_values = {KeywordType.HEALING: 380}
	var t := _make(200, 0, 0)
	t.hp = 180
	var r: Dictionary = src.apply_keyword(KeywordType.HEALING, 380, t)
	_row("HEAL 380 → 180/200 ziel (overheal)", 380, 380, -int(r["damage"]),
		"OVERHEAL", "ähnlich zum user-bug auf heal-units")


# ── Caster-stat-scaled damage (M18) ──────────────────────────────────────────

func _scenario_damage_caster_stat_scaled() -> void:
	# Chip computes flat + 100% of caster.max_hp. Sim does the same scaling.
	# Float = dealt (no overkill here). MATCH expected.
	var src := _make(300, 0, 0)
	src.damage_from_caster_stat = "max_hp"
	src.damage_scale_percent = 100
	src.keywords = [KeywordType.DAMAGE]
	src.keyword_values = {KeywordType.DAMAGE: 0}
	# Run via BattleSimulation to get caster-scaling applied.
	var t := _make(1000, 0, 0)
	src.team = 0; src.col = 0; src.row = 0
	t.team = 1; t.col = 0; t.row = 0; t.id = "tgt"
	src.action_cooldown_ticks = 20
	src.attack_range = 5
	var sim := BattleSimulation.new()
	var typed_a: Array[SimChampion] = [src]
	var typed_b: Array[SimChampion] = [t]
	sim.run(typed_a, typed_b)
	var first_kw_apply: int = 0
	for ev in sim.get_events():
		if ev.type == ev.Type.KEYWORD_APPLY and ev.keyword == KeywordType.DAMAGE:
			first_kw_apply = ev.damage
			break
	# Chip would show flat(0) + max_hp(300)*100% = 300.
	_row("DAMAGE caster-stat 100%×maxHP(300)", 300, 300, first_kw_apply,
		"CASTER_SCALED")


# ── Action damage mods (M20) ─────────────────────────────────────────────────

func _scenario_damage_action_mod() -> void:
	# Chip shows 100. action_damage_mods adds conditional +50% if target slowed.
	# Sim multiplies → per_target_value = 150 → float = 150.
	# Tooltip lists the conditional as a separate line, but Chip stays at 100.
	var src := _make(300, 0, 100)
	src.damage_from_caster_stat = ""
	src.team = 0; src.col = 0; src.row = 0
	src.action_cooldown_ticks = 20
	src.attack_range = 5
	# Build the +50% conditional mod
	var mod := AbilityEffectData.new()
	mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	mod.value = 50
	mod.condition_target_slowed = 1   # only when target is slowed
	src.action_damage_mods = [mod]

	var t := _make(1000, 0, 0)
	t.id = "tgt"; t.team = 1; t.col = 0; t.row = 0
	t.slow_active_value = 30  # pre-slowed

	var sim := BattleSimulation.new()
	var typed_a: Array[SimChampion] = [src]
	var typed_b: Array[SimChampion] = [t]
	sim.run(typed_a, typed_b)
	var first_dmg: int = 0
	for ev in sim.get_events():
		if ev.type == ev.Type.KEYWORD_APPLY and ev.keyword == KeywordType.DAMAGE:
			first_dmg = ev.damage
			break
	# Chip = 100 (base only, conditional mods invisible until they fire).
	_row("DAMAGE 100 + +50% mod (target slowed)", 100, 150, first_dmg,
		"ACTION_MOD", "chip < float, conditional nicht im chip sichtbar")


func _scenario_damage_next_actions_mult() -> void:
	# Chip 100, next_actions_damage_mult = 50 (50%), 2 charges remaining.
	# Sim: per_target_value = 100 * 50/100 = 50. Float = 50.
	var src := _make(300, 0, 100)
	src.next_actions_damage_mult = 50
	src.next_actions_remaining = 2
	src.team = 0; src.col = 0; src.row = 0
	src.action_cooldown_ticks = 20
	src.attack_range = 5
	var t := _make(1000, 0, 0)
	t.id = "tgt"; t.team = 1; t.col = 0; t.row = 0
	var sim := BattleSimulation.new()
	var typed_a: Array[SimChampion] = [src]
	var typed_b: Array[SimChampion] = [t]
	sim.run(typed_a, typed_b)
	var first_dmg: int = 0
	for ev in sim.get_events():
		if ev.type == ev.Type.KEYWORD_APPLY and ev.keyword == KeywordType.DAMAGE:
			first_dmg = ev.damage
			break
	_row("DAMAGE 100 + next-N×0.5", 100, 50, first_dmg,
		"NEXT_N_MULT", "chip > float, temp-debuff nicht im chip")


# ── Status keywords (Apply only; no direct damage number) ────────────────────

func _scenario_shield_apply() -> void:
	var src := _make()
	var t := _make(200, 0, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.SHIELD, 50, t)
	# Float shows "+50" via result.damage which equals 0 for SHIELD apply.
	# Visualizer falls back to ev.damage > 0 ? "+%d" : "🛡" → here zeigt es 🛡.
	_row("SHIELD 50 apply", 50, 50, r.get("damage", 0),
		"STATUS", "float-text via stacks, nicht via 'damage'")


func _scenario_burn_apply() -> void:
	var src := _make()
	var t := _make(200, 0, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.BURN, 20, t)
	_row("BURN 20 apply (stacks)", 20, 20, r.get("damage", 0),
		"STATUS", "stacks=%d, kein direkter dmg" % int(r["stacks"]))


func _scenario_poison_apply() -> void:
	var src := _make()
	var t := _make(200, 0, 0)
	var r: Dictionary = src.apply_keyword(KeywordType.POISON, 20, t)
	_row("POISON 20 apply (stacks)", 20, 20, r.get("damage", 0),
		"STATUS", "stacks=%d, kein direkter dmg" % int(r["stacks"]))


# ── DoT ticks ────────────────────────────────────────────────────────────────

func _scenario_burn_tick_no_shield() -> void:
	# 20 stacks, no shield → 20 hp damage per tick (burn_power=40, all → hp).
	var t := _make(200, 0, 0)
	t.kw_burn_stacks = 20
	t.kw_burn_sources["src"] = 20
	var results: Array = t.tick_keywords(30, [])
	var float_dmg: int = 0
	for r in results:
		if r["keyword"] == KeywordType.BURN:
			float_dmg = r["damage"]
	# "chip" for BURN really means stacks shown in tooltip
	_row("BURN 20 tick (no shield)", 20, 20, float_dmg,
		"DOT_TICK", "1 stack = 1 hp dmg; expected 20")


func _scenario_burn_tick_with_shield() -> void:
	# 20 stacks vs shield 30 → burn_power=40, shield absorbs 30, excess=10, hp_dmg=5.
	var t := _make(200, 30, 0)
	t.kw_burn_stacks = 20
	t.kw_burn_sources["src"] = 20
	var results: Array = t.tick_keywords(30, [])
	var float_dmg: int = 0
	for r in results:
		if r["keyword"] == KeywordType.BURN:
			float_dmg = r["damage"]
	_row("BURN 20 tick + 30 shield", 20, 20, float_dmg,
		"DOT_TICK", "hp_dmg=5, chip-zeigt-stacks irreführend")


func _scenario_poison_tick_overkill() -> void:
	# 50 stacks poison, target only 30 hp → tick deals 50 raw, but hp clamps at 0.
	# Reported damage in result is 50 (NOT clamped, see sim_champion.gd:382-385).
	var t := _make(30, 0, 0)
	t.kw_poison_stacks = 50
	t.kw_poison_sources["src"] = 50
	var results: Array = t.tick_keywords(30, [])
	var float_dmg: int = 0
	for r in results:
		if r["keyword"] == KeywordType.POISON:
			float_dmg = r["damage"]
	_row("POISON 50 tick → 30hp ziel", 50, 50, float_dmg,
		"DOT_TICK", "hp_after=%d, dmg-feld=stacks (kein clamp!)" % t.hp)
