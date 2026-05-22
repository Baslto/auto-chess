# Run: godot --headless --script res://scripts/tests/audit_unit_power.gd
#
# Read-only diagnostic. Runs the simulation-based UnitPowerScore for every
# unit in the pool and prints the four components plus the composite score,
# sorted by rarity then by composite descending.
extends SceneTree

const UnitPool := preload("res://scripts/shop/unit_pool.gd")
const UnitPowerScore := preload("res://scripts/data/unit_power_score.gd")

const RARITY_NAMES: Array[String] = ["C", "U", "R", "Ul", "L"]


func _init() -> void:
	var units: Array = UnitPool.load_all()
	print("\n=== Unit Power Score Audit (%d Units) ===\n" % units.size())
	print("Setup: 1v1 sim, %d ticks (pre-storm)" % UnitPowerScore.SIM_TICKS)
	print("  solo_dps     vs tank dummy (50k HP, no DMG)")
	print("  survival     vs dmg dummy (DMG %d / %d ticks)" % [
		UnitPowerScore.DMG_DUMMY_DAMAGE, UnitPowerScore.DMG_DUMMY_CD])
	print("  amp          ΔDPS of std carry (DMG %d, range %d, CD %d)" % [
		UnitPowerScore.STD_CARRY_DMG,
		UnitPowerScore.STD_CARRY_RANGE,
		UnitPowerScore.STD_CARRY_CD])
	print("  composite    %.0f×dps + %.0f×(survival/SIM_TICKS) + %.0f×amp" % [
		UnitPowerScore.W_DPS_DEFAULT,
		UnitPowerScore.W_SURVIVAL_DEFAULT,
		UnitPowerScore.W_AMP_DEFAULT])
	print("")

	# Pre-compute scores at lvl 1 (fresh buy) and lvl 5 (mid-game). Diff
	# highlights scaling units whose passives unlock above lvl 1.
	var rows: Array = []
	for u in units:
		var dps_1: float = UnitPowerScore.solo_dps(u, 1)
		var surv_1: int = UnitPowerScore.solo_survival(u, 1)
		var amp_1: float = UnitPowerScore.amp_contribution(u, 1)
		var comp_1: float = UnitPowerScore.composite(u, 1)
		var comp_5: float = UnitPowerScore.composite(u, 5)
		rows.append({
			"unit": u,
			"dps": dps_1,
			"survival": surv_1,
			"amp": amp_1,
			"comp_1": comp_1,
			"comp_5": comp_5,
		})
	rows.sort_custom(_sort_rows)

	var header := "%-15s %-3s   %7s %7s %7s   %8s %8s %7s" % [
		"unit_id", "rar", "dps", "surv", "amp", "comp@1", "comp@5", "Δ"
	]
	print(header)
	print("-".repeat(header.length()))

	var prev_rarity: int = -1
	for row in rows:
		var u = row["unit"]
		if u.rarity != prev_rarity and prev_rarity != -1:
			print("")
		prev_rarity = u.rarity
		var diff: float = row["comp_5"] - row["comp_1"]
		var marker: String = "  "
		if diff >= 30.0: marker = "**"
		elif diff >= 15.0: marker = " *"
		print("%-15s %-3s   %7.3f %7d %7.3f   %8.2f %8.2f %+7.1f %s" % [
			u.unit_id,
			RARITY_NAMES[u.rarity] if u.rarity >= 0 and u.rarity < RARITY_NAMES.size() else "?",
			row["dps"],
			row["survival"],
			row["amp"],
			row["comp_1"],
			row["comp_5"],
			diff,
			marker,
		])

	print("\n  dps/surv/amp at lvl 1; comp@1 / comp@5 use level-applied rewards")
	print("  Δ = comp@5 − comp@1 — high Δ marks scalers / late-unlocked passives")
	print("  surv cap = %d ticks (%.1fs)" % [UnitPowerScore.SIM_TICKS,
			float(UnitPowerScore.SIM_TICKS) / 20.0])
	quit()


func _sort_rows(a: Dictionary, b: Dictionary) -> bool:
	var ra: int = a["unit"].rarity
	var rb: int = b["unit"].rarity
	if ra != rb:
		return ra < rb
	return a["comp_5"] > b["comp_5"]
