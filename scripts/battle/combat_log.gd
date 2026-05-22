class_name CombatLog
extends RefCounted

const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

const _TICKS_PER_SEC := 20.0
const _COLOR_TICK   := "#777777"
const _COLOR_TEAM   := ["#7ec8e3", "#ff8080"]  # 0=player blue, 1=enemy red
const _COLOR_HEAL   := "#86efac"
const _COLOR_DMG    := "#ff6b6b"
const _COLOR_DEATH  := "#ff4444"
const _COLOR_AB     := "#fbbf24"
const _COLOR_MUTED  := "#888888"

const _KW_COLORS: Dictionary = {
	0: "#ff6b6b",  # DAMAGE
	1: "#ff9d45",  # BURN
	2: "#7bc67e",  # POISON
	3: "#c084fc",  # STUN
	4: "#67e8f9",  # SLOW
	5: "#86efac",  # HEALING
	6: "#fde68a",  # HASTE
	7: "#93c5fd",  # SHIELD
}

static func format(result: BattleResult, names: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for ev in result.events:
		lines.append(format_event(ev, names))
	return lines


static func format_event(ev: BattleEvent, names: Dictionary) -> String:
	match ev.type:
		BattleEvent.Type.MOVE:
			return "[T%d] %s → (%d,%d)" % [
				ev.tick, _label(ev.actor_id, names), ev.to_col, ev.to_row
			]

		BattleEvent.Type.ACTION:
			var actor: String = _label(ev.actor_id, names)
			if ev.target_enemy_id != "":
				return "[T%d] %s handelt → %s" % [
					ev.tick, actor, _label(ev.target_enemy_id, names)
				]
			elif ev.target_ally_id != "":
				return "[T%d] %s unterstützt %s" % [
					ev.tick, actor, _label(ev.target_ally_id, names)
				]
			else:
				return "[T%d] %s handelt" % [ev.tick, actor]

		BattleEvent.Type.KEYWORD_APPLY:
			var actor: String = _label(ev.actor_id, names)
			var target: String = _label(ev.target_id, names)
			var kw: String = _keyword_name(ev.keyword)
			var crit_tag: String = " (CRIT!)" if ev.is_crit else ""
			if ev.damage > 0:
				return "[T%d] %s wendet %s auf %s an — %d Schaden%s, HP: %d" % [
					ev.tick, actor, kw, target, ev.damage, crit_tag, ev.hp_after
				]
			elif ev.damage < 0:
				return "[T%d] %s heilt %s um %d HP → %d" % [
					ev.tick, actor, target, -ev.damage, ev.hp_after
				]
			elif ev.stacks > 0:
				return "[T%d] %s wendet %s×%d auf %s an" % [
					ev.tick, actor, kw, ev.stacks, target
				]
			else:
				return "[T%d] %s wendet %s auf %s an" % [
					ev.tick, actor, kw, target
				]

		BattleEvent.Type.KEYWORD_TICK:
			var target: String = _label(ev.target_id, names)
			var kw: String = _keyword_name(ev.keyword)
			if ev.actor_id != "":
				return "[T%d] %s erleidet %d durch %s von %s (×%d), HP: %d" % [
					ev.tick, target, ev.damage, kw, _label(ev.actor_id, names),
					ev.stacks, ev.hp_after
				]
			return "[T%d] %s erleidet %d durch %s (×%d), HP: %d" % [
				ev.tick, target, ev.damage, kw, ev.stacks, ev.hp_after
			]

		BattleEvent.Type.DEATH:
			return "[T%d] %s ist gestorben" % [ev.tick, _label(ev.actor_id, names)]

		BattleEvent.Type.BATTLE_END:
			if ev.winner_team == -1:
				return "[T%d] Kampf beendet — Unentschieden" % ev.tick
			else:
				return "[T%d] Kampf beendet — Sieger: Team %d" % [ev.tick, ev.winner_team]

		BattleEvent.Type.ABILITY:
			var actor: String = _label(ev.actor_id, names)
			if ev.targets.is_empty():
				return "[T%d] %s setzt %s ein" % [ev.tick, actor, ev.ability_id]
			var target_labels: Array[String] = []
			for t in ev.targets:
				target_labels.append(_label(t, names))
			return "[T%d] %s setzt %s ein auf: %s" % [
				ev.tick, actor, ev.ability_id, ", ".join(target_labels)
			]

		BattleEvent.Type.STORM_TICK:
			return "[T%d] Sturm: %s erhält %d Schaden, HP: %d" % [
				ev.tick, _label(ev.target_id, names), ev.damage, ev.hp_after
			]

		BattleEvent.Type.STAT_BONUS:
			var sign: String = "+" if ev.damage >= 0 else ""
			var perm_tag: String = " [run-perm]" if ev.is_run_permanent else ""
			return "[T%d] %s (%s) → %s %s%d %s%s" % [
				ev.tick, ev.ability_id, _label(ev.actor_id, names),
				_label(ev.target_id, names), sign, ev.damage,
				_stat_name(ev.stat), perm_tag
			]

		BattleEvent.Type.DEBUG_IDLE:
			return "[T%d] ⚠ DEBUG: %s steht still — %s" % [
				ev.tick, _label(ev.actor_id, names), ev.debug_reason
			]

		_:
			return "[T%d] Unbekanntes Event (type=%d)" % [ev.tick, ev.type]


static func _label(id: String, names: Dictionary) -> String:
	if names.has(id):
		return "%s (%s)" % [names[id], id]
	return "(%s)" % id


static func _stat_name(stat: String) -> String:
	match stat:
		"hp":                          return "max_hp"
		"damage":                      return "Damage"
		"action_cooldown_ticks":       return "CD"
		"current_cooldown":            return "current CD"
		"attack_range":                return "Range"
		"action_targets":              return "Action Targets"
		"crit_chance":                 return "Crit Chance"
		"crit_damage_pct":             return "Crit-DMG"
		"crit_chance_while_hasted":    return "Crit (hasted)"
		"crit_chance_while_shielded":  return "Crit (shielded)"
		"kill_multiplier_pct":         return "Kill-Mult"
		"damage_scale_percent":        return "DMG-Skalierung"
		_:                             return stat


static func _keyword_name(kw: int) -> String:
	match kw:
		KeywordType.DAMAGE:  return "DAMAGE"
		KeywordType.BURN:    return "BURN"
		KeywordType.POISON:  return "POISON"
		KeywordType.STUN:    return "STUN"
		KeywordType.SLOW:    return "SLOW"
		KeywordType.HEALING: return "HEALING"
		KeywordType.HASTE:   return "HASTE"
		KeywordType.SHIELD:  return "SHIELD"
		_:                   return "KW_%d" % kw


# ── Rich (BBCode) formatting ───────────────────────────────────────────────

static func format_event_rich(ev: BattleEvent, names: Dictionary, teams: Dictionary) -> String:
	var t := "[color=%s][T%d][/color] " % [_COLOR_TICK, ev.tick]
	match ev.type:
		BattleEvent.Type.MOVE:
			return t + "%s [color=%s]→ (%d,%d)[/color]" % [
				_unit_r(ev.actor_id, names, teams), _COLOR_MUTED, ev.to_col, ev.to_row
			]

		BattleEvent.Type.ACTION:
			var actor := _unit_r(ev.actor_id, names, teams)
			if ev.target_enemy_id != "":
				return t + "%s handelt → %s" % [actor, _unit_r(ev.target_enemy_id, names, teams)]
			elif ev.target_ally_id != "":
				return t + "%s unterstützt %s" % [actor, _unit_r(ev.target_ally_id, names, teams)]
			else:
				return t + "%s handelt" % actor

		BattleEvent.Type.KEYWORD_APPLY:
			var actor  := _unit_r(ev.actor_id, names, teams)
			var target := _unit_r(ev.target_id, names, teams)
			var kw     := _kw_r(ev.keyword)
			if ev.damage > 0:
				return t + "%s wendet %s auf %s an — [color=%s]%d Schaden[/color], HP: %d" % [
					actor, kw, target, _COLOR_DMG, ev.damage, ev.hp_after
				]
			elif ev.damage < 0:
				return t + "%s [color=%s]heilt[/color] %s um [color=%s]%d HP[/color] → %d" % [
					actor, _COLOR_HEAL, target, _COLOR_HEAL, -ev.damage, ev.hp_after
				]
			elif ev.stacks > 0:
				if ev.keyword in [KeywordType.STUN, KeywordType.SLOW, KeywordType.HASTE]:
					return t + "%s wendet %s [color=%s](%s)[/color] auf %s an" % [
						actor, kw, _COLOR_MUTED, _secs(ev.stacks), target
					]
				else:
					return t + "%s wendet %s[color=%s]×%d[/color] auf %s an" % [
						actor, kw, _COLOR_MUTED, ev.stacks, target
					]
			else:
				return t + "%s wendet %s auf %s an" % [actor, kw, target]

		BattleEvent.Type.KEYWORD_TICK:
			var target := _unit_r(ev.target_id, names, teams)
			var kw     := _kw_r(ev.keyword)
			if ev.actor_id != "":
				return t + "%s erleidet [color=%s]%d[/color] durch %s von %s [color=%s](×%d)[/color], HP: %d" % [
					target, _COLOR_DMG, ev.damage, kw,
					_unit_r(ev.actor_id, names, teams),
					_COLOR_MUTED, ev.stacks, ev.hp_after
				]
			return t + "%s erleidet [color=%s]%d[/color] durch %s [color=%s](×%d)[/color], HP: %d" % [
				target, _COLOR_DMG, ev.damage, kw, _COLOR_MUTED, ev.stacks, ev.hp_after
			]

		BattleEvent.Type.DEATH:
			return t + "%s [color=%s]ist gestorben[/color]" % [
				_unit_r(ev.actor_id, names, teams), _COLOR_DEATH
			]

		BattleEvent.Type.BATTLE_END:
			if ev.winner_team == -1:
				return t + "[color=%s]Kampf beendet — Unentschieden[/color]" % _COLOR_MUTED
			var wc: String = _COLOR_TEAM[ev.winner_team] if ev.winner_team < 2 else "#ffffff"
			return t + "Kampf beendet — [color=%s]Sieger: Team %d[/color]" % [wc, ev.winner_team]

		BattleEvent.Type.ABILITY:
			var actor := _unit_r(ev.actor_id, names, teams)
			var ab    := "[color=%s]%s[/color]" % [_COLOR_AB, ev.ability_id]
			if ev.targets.is_empty():
				return t + "%s setzt %s ein" % [actor, ab]
			var tgts: Array[String] = []
			for tid in ev.targets:
				tgts.append(_unit_r(tid, names, teams))
			return t + "%s setzt %s ein auf: %s" % [actor, ab, ", ".join(tgts)]

		BattleEvent.Type.STORM_TICK:
			return t + "[color=%s]Sturm:[/color] %s erhält [color=%s]%d Schaden[/color], HP: %d" % [
				_COLOR_MUTED, _unit_r(ev.target_id, names, teams), _COLOR_DMG, ev.damage, ev.hp_after
			]

		BattleEvent.Type.STAT_BONUS:
			var sign := "+" if ev.damage >= 0 else ""
			return t + "[color=%s]%s[/color] (%s) → %s [color=%s]%s%d %s[/color]" % [
				_COLOR_AB, ev.ability_id, _unit_r(ev.actor_id, names, teams),
				_unit_r(ev.target_id, names, teams), _COLOR_MUTED, sign, ev.damage, _stat_name(ev.stat)
			]

		BattleEvent.Type.DEBUG_IDLE:
			return t + "[color=#ffaa33]⚠ DEBUG idle:[/color] %s — %s" % [
				_unit_r(ev.actor_id, names, teams), ev.debug_reason
			]

		_:
			return t + "[color=%s]Unbekanntes Event (type=%d)[/color]" % [_COLOR_MUTED, ev.type]


static func _unit_r(id: String, names: Dictionary, teams: Dictionary) -> String:
	var label := _label(id, names)
	var team: int = teams.get(id, -1)
	var color: String
	if team == 0:
		color = str(_COLOR_TEAM[0])
	elif team == 1:
		color = str(_COLOR_TEAM[1])
	else:
		color = "#cccccc"
	return "[color=%s]%s[/color]" % [color, label]


static func _kw_r(kw: int) -> String:
	var color: String = str(_KW_COLORS.get(kw, "#ffffff"))
	return "[color=%s]%s[/color]" % [color, _keyword_name(kw)]


static func _secs(ticks: int) -> String:
	var s := ticks / _TICKS_PER_SEC
	if fmod(s, 1.0) == 0.0:
		return "%.0fs" % s
	return "%.1fs" % s
