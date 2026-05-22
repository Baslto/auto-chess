class_name CombatStats
extends RefCounted

const BattleEvent  := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const KeywordType  := preload("res://scripts/data/keyword_type.gd")

const STORM_BUCKET_KEY: String = "storm"


# Aggregates a BattleResult into per-unit and total statistics.
#
# teams: actor_id (String) → team (int 0/1). Units missing here still appear
# in per_unit (team = -1) so direct-stat tests can omit a teams map.
#
# Return shape — see design/combat_stats.md.
static func aggregate(result: BattleResult, teams: Dictionary) -> Dictionary:
	var per_unit: Dictionary = {}
	var totals: Dictionary = {
		"team0_dmg": 0,
		"team1_dmg": 0,
		"team0_healing": 0,
		"team1_healing": 0,
		"ticks_elapsed": result.ticks_elapsed,
		"winner_team": result.winner_team,
	}

	var last_damager: Dictionary = {}      # target_id → actor_id
	var alive_at_end: Dictionary = {}      # actor_id → bool

	for ev: BattleEvent in result.events:
		match ev.type:
			BattleEvent.Type.KEYWORD_APPLY:
				_handle_apply(ev, per_unit, teams, totals, last_damager)
			BattleEvent.Type.KEYWORD_TICK:
				_handle_tick(ev, per_unit, teams, totals, last_damager)
			BattleEvent.Type.STORM_TICK:
				_handle_storm(ev, per_unit, teams)
			BattleEvent.Type.ABILITY:
				_ensure(per_unit, ev.actor_id, teams)
				per_unit[ev.actor_id]["abilities_used"] = \
					int(per_unit[ev.actor_id]["abilities_used"]) + 1
			BattleEvent.Type.DEATH:
				_ensure(per_unit, ev.actor_id, teams)
				per_unit[ev.actor_id]["is_alive_at_end"] = false
				var killer: String = String(last_damager.get(ev.actor_id, ""))
				if killer != "" and killer != ev.actor_id:
					_ensure(per_unit, killer, teams)
					per_unit[killer]["kills"] = int(per_unit[killer]["kills"]) + 1
			_:
				pass

	return {"per_unit": per_unit, "totals": totals}


# ── Internals ────────────────────────────────────────────────────────────────

static func _ensure(per_unit: Dictionary, uid: String, teams: Dictionary) -> void:
	if uid == "" or per_unit.has(uid):
		return
	per_unit[uid] = {
		"team":                  int(teams.get(uid, -1)),
		"dmg_dealt_total":       0,
		"dmg_dealt_by_kw":       {},   # kw (int) → int
		"dmg_taken_total":       0,
		"dmg_taken_by_kw":       {},   # kw (int) or "storm" → int
		"healing_done":          0,
		"healing_received":      0,
		"shield_granted":        0,
		"crits":                 0,
		"kills":                 0,
		"abilities_used":        0,
		"stun_ticks_applied":    0,
		"slow_ticks_applied":    0,
		"haste_ticks_granted":   0,
		"is_alive_at_end":       true,
	}


static func _add_kw(bucket: Dictionary, kw, amount: int) -> void:
	bucket[kw] = int(bucket.get(kw, 0)) + amount


static func _team_dmg(totals: Dictionary, team: int, amount: int) -> void:
	if team == 0:
		totals["team0_dmg"] = int(totals["team0_dmg"]) + amount
	elif team == 1:
		totals["team1_dmg"] = int(totals["team1_dmg"]) + amount


static func _team_heal(totals: Dictionary, team: int, amount: int) -> void:
	if team == 0:
		totals["team0_healing"] = int(totals["team0_healing"]) + amount
	elif team == 1:
		totals["team1_healing"] = int(totals["team1_healing"]) + amount


static func _handle_apply(ev: BattleEvent, per_unit: Dictionary, teams: Dictionary,
		totals: Dictionary, last_damager: Dictionary) -> void:
	_ensure(per_unit, ev.actor_id, teams)
	_ensure(per_unit, ev.target_id, teams)
	var actor: Dictionary = per_unit.get(ev.actor_id, {})
	var victim: Dictionary = per_unit.get(ev.target_id, {})

	match ev.keyword:
		KeywordType.DAMAGE:
			if ev.damage > 0:
				actor["dmg_dealt_total"] = int(actor["dmg_dealt_total"]) + ev.damage
				_add_kw(actor["dmg_dealt_by_kw"], KeywordType.DAMAGE, ev.damage)
				victim["dmg_taken_total"] = int(victim["dmg_taken_total"]) + ev.damage
				_add_kw(victim["dmg_taken_by_kw"], KeywordType.DAMAGE, ev.damage)
				_team_dmg(totals, int(actor["team"]), ev.damage)
				last_damager[ev.target_id] = ev.actor_id
				if ev.is_crit:
					actor["crits"] = int(actor["crits"]) + 1
		KeywordType.BURN, KeywordType.POISON:
			# KEYWORD_APPLY for DoT applies stacks, not direct damage.
			# Damage is reported by KEYWORD_TICK with attribution.
			pass
		KeywordType.HEALING:
			var heal: int = -ev.damage   # damage field is signed: <0 = heal
			if heal > 0:
				actor["healing_done"] = int(actor["healing_done"]) + heal
				victim["healing_received"] = int(victim["healing_received"]) + heal
				_team_heal(totals, int(actor["team"]), heal)
		KeywordType.SHIELD:
			actor["shield_granted"] = int(actor["shield_granted"]) + ev.stacks
		KeywordType.STUN:
			actor["stun_ticks_applied"] = int(actor["stun_ticks_applied"]) + ev.stacks
		KeywordType.SLOW:
			actor["slow_ticks_applied"] = int(actor["slow_ticks_applied"]) + ev.stacks
		KeywordType.HASTE:
			actor["haste_ticks_granted"] = int(actor["haste_ticks_granted"]) + ev.stacks
		_:
			pass


static func _handle_tick(ev: BattleEvent, per_unit: Dictionary, teams: Dictionary,
		totals: Dictionary, last_damager: Dictionary) -> void:
	if ev.damage <= 0:
		return
	_ensure(per_unit, ev.target_id, teams)
	var victim: Dictionary = per_unit[ev.target_id]
	victim["dmg_taken_total"] = int(victim["dmg_taken_total"]) + ev.damage
	_add_kw(victim["dmg_taken_by_kw"], ev.keyword, ev.damage)
	if ev.actor_id != "":
		_ensure(per_unit, ev.actor_id, teams)
		var actor: Dictionary = per_unit[ev.actor_id]
		actor["dmg_dealt_total"] = int(actor["dmg_dealt_total"]) + ev.damage
		_add_kw(actor["dmg_dealt_by_kw"], ev.keyword, ev.damage)
		_team_dmg(totals, int(actor["team"]), ev.damage)
		last_damager[ev.target_id] = ev.actor_id


static func _handle_storm(ev: BattleEvent, per_unit: Dictionary,
		teams: Dictionary) -> void:
	if ev.damage <= 0:
		return
	_ensure(per_unit, ev.target_id, teams)
	var victim: Dictionary = per_unit[ev.target_id]
	victim["dmg_taken_total"] = int(victim["dmg_taken_total"]) + ev.damage
	_add_kw(victim["dmg_taken_by_kw"], STORM_BUCKET_KEY, ev.damage)
