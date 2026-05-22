class_name BattleVisualizer
extends Node

const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")

# Float-text colors per keyword/event semantic.
const _COLOR_DAMAGE := Color("#e05c5c")
const _COLOR_HEAL   := Color("#39e87a")
const _COLOR_BURN   := Color("#ff7043")
const _COLOR_POISON := Color("#8bc34a")
const _COLOR_STUN   := Color("#ffca28")
const _COLOR_SHIELD := Color("#6db8e8")
const _COLOR_STORM   := Color("#60a0e0")
const _COLOR_DEFAULT := Color.WHITE

# Sim runs at 20 ticks/sec → 50ms wall-clock per tick at 1× replay speed.
const _TICK_DURATION: float = 0.05

signal battle_finished(winner_team: int)
signal event_dispatched(ev: BattleEvent)
signal tick_changed(tick: int)

var _events: Array = []
var _visuals: Dictionary = {}        # actor_id (String) → Node (v1 oder v2)
var _meta: Dictionary = {}           # actor_id → {team, col, row, hp, max_hp, mana, mana_cost, shield, burn, poison, stun, slow}
# Duck-typed Grid-Refs — beliebige Node mit get_tile(col, row) Methode.
var _enemy_grid: Node = null
var _player_grid: Node = null
var _skipping: bool = false
var _is_playing: bool = false


func is_playing() -> bool:
	return _is_playing


# Returns the instance_ids of player units still alive after combat (i.e. with
# non-freed visuals in the dict). Player actor_ids are formatted as "p<iid>"
# by BoardBuilder.build_player_lineup. MainScreen uses this to restore
# survivors to the bench.
func get_surviving_player_iids() -> Array[int]:
	var out: Array[int] = []
	for actor_id in _visuals.keys():
		var key: String = actor_id
		if not key.begins_with("p"):
			continue
		var visual = _visuals[key]
		if visual == null or not is_instance_valid(visual):
			continue
		if visual.is_queued_for_deletion():
			continue
		var suffix: String = key.substr(1)
		if suffix.is_valid_int():
			out.append(int(suffix))
	return out


# Returns all visuals still tracked by the visualizer (alive at battle end).
# MainScreen uses this for post-battle cleanup since enemy visuals aren't
# tracked via _occupant on tiles.
func get_remaining_visuals() -> Array:
	var out: Array = []
	for actor_id in _visuals.keys():
		var v = _visuals[actor_id]
		if v != null and is_instance_valid(v) and not v.is_queued_for_deletion():
			out.append(v)
	return out


# Kicks off replay. Caller passes events from `BattleSimulation.get_events()`,
# the actor_id → UnitVisual map (already mounted on tiles), and a meta dict
# describing each unit (team, starting position, max_hp, mana_cost).
func play(events: Array, visuals: Dictionary, unit_meta: Dictionary,
		enemy_grid: Node, player_grid: Node) -> void:
	_events = events
	_visuals = visuals
	_meta = _seed_meta(unit_meta)
	_enemy_grid = enemy_grid
	_player_grid = player_grid
	_skipping = false
	_is_playing = true
	_play_events()


func skip_to_end() -> void:
	_skipping = true


# ── Event loop ──────────────────────────────────────────────────────────────

func _play_events() -> void:
	var idx: int = 0
	var current_tick: int = 0
	tick_changed.emit(current_tick)
	while idx < _events.size():
		var batch: Array = []
		while idx < _events.size() and _events[idx].tick == current_tick:
			batch.append(_events[idx])
			idx += 1
		for ev in batch:
			_dispatch(ev)
		_tick_cd_and_mana()
		if not _skipping:
			await get_tree().create_timer(_TICK_DURATION).timeout
		current_tick += 1
		tick_changed.emit(current_tick)
	_is_playing = false


func _dispatch(ev: BattleEvent) -> void:
	match ev.type:
		BattleEvent.Type.MOVE:        _on_move(ev)
		BattleEvent.Type.ACTION:      _on_action(ev)
		BattleEvent.Type.KEYWORD_APPLY: _on_keyword_apply(ev)
		BattleEvent.Type.KEYWORD_TICK:  _on_keyword_tick(ev)
		BattleEvent.Type.DEATH:       _on_death(ev)
		BattleEvent.Type.ABILITY:     _on_ability(ev)
		BattleEvent.Type.STORM_TICK:  _on_storm_tick(ev)
		BattleEvent.Type.BATTLE_END:  _on_battle_end(ev)
		BattleEvent.Type.STAT_BONUS:  _on_stat_bonus(ev)
	event_dispatched.emit(ev)


# ── Per-event handlers ─────────────────────────────────────────────────────

func _on_move(ev: BattleEvent) -> void:
	var visual: Node = _visuals.get(ev.actor_id)
	if visual == null:
		return
	var meta: Dictionary = _meta.get(ev.actor_id, {})
	# Re-parent into the new tile via the appropriate grid.
	var new_col: int = ev.to_col
	var new_row: int = ev.to_row
	# Grid and UI-row are determined by sim-row position, not team: units that
	# advance into enemy territory must render in the enemy grid and vice versa.
	var grid: Node = _grid_for_sim_row(new_row)
	if grid == null:
		return
	var ui_row: int = new_row if new_row < 3 else new_row - 3
	var tile = grid.get_tile(new_col, ui_row)
	if tile == null:
		return
	var old_tile: Node = _get_tile_for_actor(ev.actor_id)
	if old_tile != null:
		old_tile.notify_occupied(false)
	# Detach from current parent, attach to new tile.
	if visual.get_parent() != null:
		visual.get_parent().remove_child(visual)
	tile.add_child(visual)
	tile.notify_occupied(true)
	# Update tracked position.
	meta["col"] = new_col
	meta["row"] = new_row


func _on_action(ev: BattleEvent) -> void:
	if _meta.has(ev.actor_id):
		var meta: Dictionary = _meta[ev.actor_id]
		meta["current_cooldown"] = meta.get("action_cooldown_ticks", 1)
		meta["slow_active_value"] = 0
		meta["slow_remaining"] = 0
		_grant_meta_mana(ev.actor_id, 10)
	if _skipping:
		return
	var visual: Node = _visuals.get(ev.actor_id)
	if visual != null:
		visual.set_slow_remaining(0)
		visual.play_action()
	var tile: Node = _get_tile_for_actor(ev.actor_id)
	if tile != null:
		tile.flash(Color(1.0, 1.0, 1.0, 0.25))


func _on_keyword_apply(ev: BattleEvent) -> void:
	_apply_effect(ev.target_id, ev.keyword, ev.stacks, ev.damage, ev.hp_after,
			ev.shield_after, ev.is_crit)
	if ev.keyword == KeywordType.DAMAGE and ev.damage > 0:
		_grant_meta_mana(ev.target_id, 5)


func _on_keyword_tick(ev: BattleEvent) -> void:
	# For DoT ticks, ev.actor_id is the *source* (who applied the stacks) and
	# ev.target_id is the victim taking the tick damage. hp_after / shield_after
	# describe the victim, so the visual update must target the victim.
	_apply_effect(ev.target_id, ev.keyword, ev.stacks, ev.damage, ev.hp_after,
			ev.shield_after, ev.is_crit)
	if ev.keyword == KeywordType.BURN or ev.keyword == KeywordType.POISON:
		_grant_meta_mana(ev.target_id, 5)


func _on_death(ev: BattleEvent) -> void:
	if _meta.has(ev.actor_id):
		var dead_team: int = _meta[ev.actor_id].get("team", -1)
		for ally_id in _meta:
			if ally_id == ev.actor_id:
				continue
			if _meta[ally_id].get("team", -1) != dead_team:
				continue
			var av = _visuals.get(ally_id)
			if av != null and is_instance_valid(av) and not av.is_queued_for_deletion():
				_grant_meta_mana(ally_id, 15)
	var tile: Node = _get_tile_for_actor(ev.actor_id)
	if tile != null:
		tile.notify_occupied(false)
		tile.clear_tracking()
	var visual: Node = _visuals.get(ev.actor_id)
	if visual == null:
		return
	if _skipping:
		visual.queue_free()
		_visuals.erase(ev.actor_id)
		return
	var t: Tween = visual.play_death()
	t.finished.connect(func():
		if visual != null and is_instance_valid(visual):
			visual.queue_free())
	_visuals.erase(ev.actor_id)


func _on_ability(ev: BattleEvent) -> void:
	if _meta.has(ev.actor_id):
		_meta[ev.actor_id]["mana_current"] = 0
	if _skipping:
		return
	var visual: Node = _visuals.get(ev.actor_id)
	if visual != null:
		visual.play_ability()
		visual.float_text("✨ %s" % ev.ability_id, _COLOR_DEFAULT)
	var tile: Node = _get_tile_for_actor(ev.actor_id)
	if tile != null:
		tile.flash(Color(1.0, 0.85, 0.3, 0.5))


func _on_stat_bonus(ev: BattleEvent) -> void:
	var meta: Dictionary = _meta.get(ev.target_id, {})
	if meta.is_empty():
		return
	if ev.stat == "hp":
		var new_max_hp: int = maxi(1, meta.get("max_hp", 1) + ev.damage)
		var new_hp: int = maxi(0, meta.get("hp", new_max_hp) + ev.damage)
		meta["max_hp"] = new_max_hp
		meta["hp"] = new_hp
		if _skipping:
			return
		var visual: Node = _visuals.get(ev.target_id)
		if visual != null:
			visual.set_hp(new_hp, new_max_hp)
		return
	if ev.stat == "action_cooldown_ticks":
		# Mirror SimChampion's clamp: never below MIN_ACTION_COOLDOWN_TICKS.
		# tick_scale is applied at sim start; meta already holds the scaled value.
		var min_cd: int = SimChampion.MIN_ACTION_COOLDOWN_TICKS
		var new_cd: int = maxi(meta.get("action_cooldown_ticks", 1) + ev.damage, min_cd)
		meta["action_cooldown_ticks"] = new_cd
		# Keep the in-flight cooldown within the new denominator so the bar
		# doesn't overshoot for one tick after a sudden CD shortening.
		var cur_cd: int = mini(meta.get("current_cooldown", 0), new_cd)
		meta["current_cooldown"] = cur_cd
		if _skipping:
			return
		var visual: Node = _visuals.get(ev.target_id)
		if visual != null:
			var ratio: float = float(cur_cd) / float(new_cd) if new_cd > 0 else 0.0
			visual.set_cooldown_progress(ratio)
		return
	var kw: int = _stat_string_to_keyword(ev.stat)
	if kw < 0:
		return
	var kw_vals: Dictionary = meta.get("kw_values", {})
	kw_vals[kw] = maxi(0, kw_vals.get(kw, 0) + ev.damage)
	meta["kw_values"] = kw_vals
	if _skipping:
		return
	var visual: Node = _visuals.get(ev.target_id)
	if visual != null:
		visual.set_action_keyword_value(kw, kw_vals[kw])


static func _stat_string_to_keyword(stat: String) -> int:
	match stat:
		"damage":  return KeywordType.DAMAGE
		"burn":    return KeywordType.BURN
		"poison":  return KeywordType.POISON
		"stun":    return KeywordType.STUN
		"slow":    return KeywordType.SLOW
		"healing": return KeywordType.HEALING
		"haste":   return KeywordType.HASTE
		"shield":  return KeywordType.SHIELD
	return -1


func _on_storm_tick(ev: BattleEvent) -> void:
	var visual: Node = _visuals.get(ev.target_id)
	if visual == null:
		return
	var meta: Dictionary = _meta.get(ev.target_id, {})
	var hp_before: int = meta.get("hp", 0)
	var max_hp: int = meta.get("max_hp", 1)
	visual.set_hp(ev.hp_after, max_hp)
	meta["hp"] = ev.hp_after
	var hp_damage: int = hp_before - ev.hp_after
	var shield_absorbed: int = ev.damage - hp_damage
	if shield_absorbed > 0:
		var new_shield: int = maxi(0, meta.get("shield", 0) - shield_absorbed)
		meta["shield"] = new_shield
		visual.set_shield(new_shield)
	if not _skipping:
		visual.float_text("-%d" % ev.damage, _COLOR_STORM)


func _on_battle_end(ev: BattleEvent) -> void:
	# Defer the signal one frame so the last batch's tweens can begin.
	call_deferred("_emit_finished", ev.winner_team)


func _emit_finished(winner_team: int) -> void:
	_is_playing = false
	battle_finished.emit(winner_team)


# ── Effect application ─────────────────────────────────────────────────────

func _apply_effect(target_id: String, keyword: int, stacks: int,
		damage: int, hp_after: int, shield_after: int = -1,
		is_crit: bool = false) -> void:
	var visual: Node = _visuals.get(target_id)
	if visual == null:
		return
	var meta: Dictionary = _meta.get(target_id, {})
	var hp_before: int = meta.get("hp", 0)

	# HP-update via hp_after (sim has authoritative number).
	if hp_after >= 0:
		var max_hp: int = meta.get("max_hp", 1)
		visual.set_hp(hp_after, max_hp)
		meta["hp"] = hp_after

	match keyword:
		KeywordType.BURN:
			var burn_before: int = meta.get("burn", 0)
			meta["burn"] = stacks
			visual.set_burn_stacks(stacks)
			if shield_after >= 0:
				meta["shield"] = shield_after
				visual.set_shield(shield_after)
			if not _skipping and absi(stacks - burn_before) >= 2:
				visual.pulse_stack_chip(KeywordType.BURN)
			if damage > 0 and not _skipping:
				visual.float_text("-%d" % damage, _COLOR_BURN)
		KeywordType.POISON:
			var poison_before: int = meta.get("poison", 0)
			meta["poison"] = stacks
			visual.set_poison_stacks(stacks)
			if not _skipping and absi(stacks - poison_before) >= 2:
				visual.pulse_stack_chip(KeywordType.POISON)
			if damage > 0 and not _skipping:
				visual.float_text("-%d" % damage, _COLOR_POISON)
		KeywordType.STUN:
			meta["stun"] = stacks
			meta["stun_remaining"] = stacks
			visual.set_stun_remaining(stacks)
			if not _skipping:
				visual.float_text("STUN", _COLOR_STUN)
		KeywordType.SLOW:
			var old_slow: int = meta.get("slow_active_value", 0)
			var extra: int = maxi(0, stacks - old_slow)
			meta["slow_active_value"] = stacks
			meta["slow_remaining"] = stacks
			meta["current_cooldown"] = meta.get("current_cooldown", 0) + extra
			visual.set_slow_remaining(stacks)
			if not _skipping:
				visual.float_text("SLOW", _COLOR_DEFAULT)
		KeywordType.SHIELD:
			meta["shield"] = stacks
			visual.set_shield(stacks)
			if not _skipping:
				visual.float_text("+%d" % stacks if stacks > 0 else "🛡", _COLOR_SHIELD)
		KeywordType.DAMAGE:
			# Sim emits the post-hit shield directly (nominal-damage convention
			# would otherwise break `shield_absorbed = damage - hp_damage`).
			if shield_after >= 0:
				meta["shield"] = shield_after
				visual.set_shield(shield_after)
			if damage > 0 and not _skipping:
				if is_crit:
					visual.float_crit_text(damage)
				else:
					visual.float_text("-%d" % damage, _COLOR_DAMAGE)
		KeywordType.HEALING:
			if damage < 0 and not _skipping:
				visual.float_text("+%d" % (-damage), _COLOR_HEAL)
		KeywordType.HASTE:
			meta["current_cooldown"] = maxi(0, meta.get("current_cooldown", 0) - stacks)
			if not _skipping:
				var cd_ticks: int = meta.get("action_cooldown_ticks", 1)
				var ratio: float = float(meta.get("current_cooldown", 0)) / float(cd_ticks) if cd_ticks > 0 else 0.0
				visual.set_cooldown_progress(ratio)
				visual.flash_haste()
				visual.float_text("HASTE", _COLOR_DEFAULT)


# ── Helpers ────────────────────────────────────────────────────────────────

func _seed_meta(unit_meta: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for actor_id in unit_meta:
		var src: Dictionary = unit_meta[actor_id]
		var cd_ticks: int = src.get("action_cooldown_ticks", 1)
		out[actor_id] = {
			"team":                  src.get("team", 0),
			"col":                   src.get("col", 0),
			"row":                   src.get("row", 0),
			"max_hp":                src.get("max_hp", 1),
			"hp":                    src.get("max_hp", 1),
			"mana_cost":             src.get("mana_cost", 0),
			"mana_current":          0,
			"action_cooldown_ticks": cd_ticks,
			"current_cooldown":      cd_ticks,
			"stun_remaining":        0,
			"slow_active_value":     0,
			"slow_remaining":        0,
			"shield":                0,
			"burn":                  0,
			"poison":                0,
			"stun":                  0,
			"slow":                  false,
			"kw_values":             src.get("keyword_values", {}).duplicate(),
		}
	return out


func _grid_for_team(team: int) -> Node:
	return _enemy_grid if team == 1 else _player_grid


# Sim rows: 0–2 = enemy grid, 3–5 = player grid (position-based, not team-based).
func _grid_for_sim_row(sim_row: int) -> Node:
	return _enemy_grid if sim_row < 3 else _player_grid


func _tick_cd_and_mana() -> void:
	for actor_id in _meta:
		var meta: Dictionary = _meta[actor_id]
		var visual: Node = _visuals.get(actor_id)
		if visual == null or not is_instance_valid(visual) or visual.is_queued_for_deletion():
			continue
		var stun: int = meta.get("stun_remaining", 0)
		if stun > 0:
			meta["stun_remaining"] = stun - 1
			visual.set_stun_remaining(stun - 1)
		else:
			var slow: int = meta.get("slow_remaining", 0)
			if slow > 0:
				meta["slow_remaining"] = slow - 1
				visual.set_slow_remaining(slow - 1)
			var cd: int = meta.get("current_cooldown", 0)
			if cd > 0:
				meta["current_cooldown"] = cd - 1
		var cd_ticks: int = meta.get("action_cooldown_ticks", 1)
		var ratio: float = float(meta.get("current_cooldown", 0)) / float(cd_ticks) if cd_ticks > 0 else 0.0
		visual.set_cooldown_progress(ratio)
		var mana_cost: int = meta.get("mana_cost", 0)
		if mana_cost > 0:
			visual.set_mana(meta.get("mana_current", 0), mana_cost)


func _get_tile_for_actor(actor_id: String) -> Node:
	var meta: Dictionary = _meta.get(actor_id, {})
	if meta.is_empty():
		return null
	var sim_row: int = meta.get("row", 0)
	var col: int = meta.get("col", 0)
	var grid: Node = _grid_for_sim_row(sim_row)
	if grid == null:
		return null
	var ui_row: int = sim_row if sim_row < 3 else sim_row - 3
	return grid.get_tile(col, ui_row)


func _grant_meta_mana(actor_id: String, amount: int) -> void:
	if not _meta.has(actor_id):
		return
	var meta: Dictionary = _meta[actor_id]
	var cost: int = meta.get("mana_cost", 0)
	if cost <= 0:
		return
	meta["mana_current"] = mini(meta.get("mana_current", 0) + amount, cost)
