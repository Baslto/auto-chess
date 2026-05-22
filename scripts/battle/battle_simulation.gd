class_name BattleSimulation
extends RefCounted

const BattleEvent := preload("res://scripts/battle/battle_event.gd")
const BattleResult := preload("res://scripts/battle/battle_result.gd")
const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const AbilityHandler := preload("res://scripts/battle/ability_handler.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")

const GRID_COLS: int = 7
const GRID_ROWS: int = 6
const MAX_TICKS: int = 2400

const ACTION_MANA: int = 10
const ALLY_DEATH_MANA: int = 15

const STORM_START_TICK: int = 700
const STORM_DAMAGE_INTERVAL: int = 5   # 0.5 s — wie oft ein Sturm-Tick feuert
const STORM_SCALE_INTERVAL: int = 15   # 1.5 s — alle 3 Ticks verdoppelt sich der Schaden

# Debug instrumentation: emit DEBUG_IDLE if a unit stays "ready" (cd=0, alive,
# not stunned) for this many ticks without acting. 60 ticks = 3 s @ tick_scale 1
# — longer than any unit's CD, so a healthy unit never trips this.
const IDLE_DEBUG_THRESHOLD: int = 60

# World-order tiebreaker per design: [N, E, S, W, NE, SE, SW, NW]
const NEIGHBOR_OFFSETS: Array = [
	Vector2i(0, -1),   # N
	Vector2i(1, 0),    # E
	Vector2i(0, 1),    # S
	Vector2i(-1, 0),   # W
	Vector2i(1, -1),   # NE
	Vector2i(1, 1),    # SE
	Vector2i(-1, 1),   # SW
	Vector2i(-1, -1),  # NW
]

var _events: Array[BattleEvent] = []
var _units: Array[SimChampion] = []
var _dead_ids: Dictionary = {}
var _battle_ended: bool = false
var _final_tick: int = 0
var _ability_handler: AbilityHandler = AbilityHandler.new()

# Stretches every tick-based quantity (cooldowns, MAX_TICKS, BURN/POISON cadence,
# STUN/SLOW/HASTE durations, EVERY_N_TICKS interval, modifier durations) by this
# factor. Default 1 keeps existing tests deterministic; production sets 2 to make
# battles roughly twice as long without changing relative balance.
var tick_scale: int = 1


func run(team0: Array[SimChampion], team1: Array[SimChampion]) -> BattleResult:
	_events.clear()
	_units.clear()
	_dead_ids.clear()
	_battle_ended = false
	_final_tick = 0

	var idx: int = 0
	for u in team0:
		u.team = 0
		u.sim_index = idx
		idx += 1
		_units.append(u)
	for u in team1:
		u.team = 1
		u.sim_index = idx
		idx += 1
		_units.append(u)

	for u in _units:
		# Apply tick_scale to each unit so its DoT cadence scales too.
		u.tick_scale = tick_scale
		u.action_cooldown_ticks = u.action_cooldown_ticks * tick_scale
		u.current_cooldown = u.action_cooldown_ticks
		u.last_action_tick = -100000
		u.move_speed_ticks = u.move_speed_ticks * tick_scale
		u.current_move_cooldown = 0
		# Scale tick-typed keyword values (STUN duration, SLOW ticks, HASTE ticks).
		for kw in [KeywordType.STUN, KeywordType.SLOW, KeywordType.HASTE]:
			if u.keyword_values.has(kw):
				u.keyword_values[kw] = int(u.keyword_values[kw]) * tick_scale
		u.mana_current = 0
		u.active_modifiers.clear()
		u.last_damaged_by = null
		# Per-fight trackers (M17a)
		u.total_damage_dealt = 0
		u.total_actions_taken = 0
		u.kill_count = 0
		u.kill_damage_total = 0
		u.damage_threshold_fires = 0
		u.action_threshold_fires = 0
		u.hit_received_count = 0
		u.hit_threshold_fires = 0
		u.idle_ready_ticks = 0
		# M41b — Generic theme-system counters
		u.crit_count = 0
		u.slow_applied_count = 0
		u.stun_applied_count = 0
		u.burn_dealt_count = 0
		u.poison_dealt_count = 0
		u.dot_stacks_applied_count = 0
		u.heal_action_count = 0
		u.ally_death_count = 0
		# M41c — Reset fired-once-per-fight tracking
		u.fired_once_per_fight_ability_ids = {}
		# hasted_remaining is a status effect like stun_remaining; we don't
		# reset it here (convention: fresh SimChampions start at 0).
		# Run-permanent grant queue (M17b) — fresh per fight
		u.pending_permanent_grants = []

	# COMBAT_START fires once before tick 1 — order is team0-then-team1, then sim_index.
	for u in _units:
		_fire_passive(u, AbilityTrigger.COMBAT_START, 0)

	var max_ticks: int = MAX_TICKS * tick_scale
	for tick in range(1, max_ticks + 1):
		_tick(tick)
		if _battle_ended:
			break

	if not _battle_ended:
		_emit_battle_end(max_ticks, -1)

	return _build_result()


func get_events() -> Array[BattleEvent]:
	return _events


# ── Tick ──────────────────────────────────────────────────────────────────────

func _tick(tick: int) -> void:
	for u in _units:
		if not u.is_alive():
			continue
		# Crit RNG seed: bind tick to unit and reset roll counter each tick.
		u._current_tick = tick
		u._crit_roll_counter = 0
		if u.stun_remaining > 0:
			u.stun_remaining -= 1
		elif u.current_cooldown > 0:
			u.current_cooldown -= 1
		if u.current_move_cooldown > 0:
			u.current_move_cooldown -= 1
		if u.hasted_remaining > 0:
			u.hasted_remaining -= 1
		var mod_events: Array[BattleEvent] = _ability_handler.tick_modifiers(u, tick)
		for ev: BattleEvent in mod_events:
			_events.append(ev)

	for u in _units:
		if not u.is_alive():
			continue
		_fire_every_n_ticks(u, tick)

	for u in _units:
		if not u.is_alive():
			continue
		var allies: Array = _team_living(u.team)
		var ticks: Array = u.tick_keywords(tick, allies)
		for r in ticks:
			_emit_keyword_tick(tick, u.id, r)

	_apply_storm(tick)

	_process_deaths(tick)
	if _check_battle_end(tick):
		return

	_update_targeting_counts()

	for unit in _living_in_action_order():
		if not unit.is_alive():
			continue
		if unit.stun_remaining > 0:
			continue
		if unit.current_cooldown > 0:
			continue
		_unit_action(tick, unit)

	_process_deaths(tick)
	_check_battle_end(tick)

	_track_idle_ready(tick)


# Debug-only: detect units that are ready but didn't act this tick. Reset on
# action, count up otherwise; emit a single DEBUG_IDLE event when the streak
# crosses IDLE_DEBUG_THRESHOLD so investigators can locate visually-stuck units
# in the combat log.
func _track_idle_ready(tick: int) -> void:
	for u in _units:
		if not u.is_alive() or u.stun_remaining > 0 or u.current_cooldown > 0:
			u.idle_ready_ticks = 0
			continue
		if u.last_action_tick == tick:
			u.idle_ready_ticks = 0
			continue
		u.idle_ready_ticks += 1
		if u.idle_ready_ticks == IDLE_DEBUG_THRESHOLD:
			var ev := BattleEvent.new()
			ev.type = BattleEvent.Type.DEBUG_IDLE
			ev.tick = tick
			ev.actor_id = u.id
			ev.debug_reason = _diagnose_idle(u)
			_events.append(ev)


func _diagnose_idle(unit: SimChampion) -> String:
	var enemies: Array = _team_living(1 - unit.team)
	if enemies.is_empty():
		return "keine Gegner mehr"
	var in_range: Array = enemies.filter(func(e: SimChampion) -> bool:
		return _attack_dist(unit, e.col, e.row) <= unit.attack_range)
	if not in_range.is_empty():
		return "BUG: Gegner in Reichweite, aber keine Action ausgeführt"
	var enemy: SimChampion = _find_target(unit, enemies)
	if enemy == null:
		return "BUG: _find_target null (target_mode=%d)" % unit.target_mode
	if unit.current_move_cooldown > 0:
		return "Move-CD aktiv (%d Ticks Rest), Ziel %s @ (%d,%d)" % [
			unit.current_move_cooldown, enemy.id, enemy.col, enemy.row]
	# Replicate _perform_move's reachability check.
	var current_dist: int = _attack_dist(unit, enemy.col, enemy.row)
	for off in NEIGHBOR_OFFSETS:
		var nc: int = unit.col + off.x
		var nr: int = unit.row + off.y
		if nc < 0 or nc >= GRID_COLS or nr < 0 or nr >= GRID_ROWS:
			continue
		if _is_occupied(nc, nr, unit):
			continue
		var new_dist: int = maxi(absi(nc - enemy.col), absi(nr - enemy.row)) \
				if unit.allow_diagonal_attacks \
				else absi(nc - enemy.col) + absi(nr - enemy.row)
		if new_dist < current_dist:
			return "BUG: Move möglich aber nicht ausgeführt (Ziel %s @ (%d,%d))" % [
					enemy.id, enemy.col, enemy.row]
	return "Pfad blockiert (Ziel %s @ (%d,%d), dist=%d, Range=%d)" % [
			enemy.id, enemy.col, enemy.row, current_dist, unit.attack_range]


# ── Action / Movement ────────────────────────────────────────────────────────

func _unit_action(tick: int, unit: SimChampion) -> void:
	var enemies: Array = _team_living(1 - unit.team)
	if enemies.is_empty():
		return
	# If any enemy is already within attack range, attack the best one among
	# those (per target_mode). This prevents oscillation caused by target
	# switching: a unit standing adjacent to enemy A should attack it rather
	# than turning away to chase a more-preferred-but-distant enemy B.
	var in_range: Array = enemies.filter(func(e: SimChampion) -> bool:
		return _attack_dist(unit, e.col, e.row) <= unit.attack_range)
	if not in_range.is_empty():
		var n: int = maxi(unit.action_targets, 1)
		var enemy_targets: Array = _find_n_targets(unit, in_range, n)
		var ally_targets: Array = _find_n_ally_targets(unit, _team_living(unit.team), n)
		_perform_action(tick, unit, enemy_targets, ally_targets)
		return
	var enemy: SimChampion = _find_target(unit, enemies)
	if enemy != null:
		_perform_move(tick, unit, enemy)


func _perform_action(tick: int, unit: SimChampion,
		enemy_targets: Array, ally_targets: Array) -> void:
	var primary_enemy: SimChampion = enemy_targets[0] if not enemy_targets.is_empty() else null
	var primary_ally: SimChampion = ally_targets[0] if not ally_targets.is_empty() else null

	var has_supportive: bool = _has_supportive(unit)

	# ACTION marks the cast cue and is emitted before effect delivery.
	var action_ev := BattleEvent.new()
	action_ev.type = BattleEvent.Type.ACTION
	action_ev.tick = tick
	action_ev.actor_id = unit.id
	if primary_enemy != null:
		action_ev.target_enemy_id = primary_enemy.id
	if has_supportive and primary_ally != null:
		action_ev.target_ally_id = primary_ally.id
	_events.append(action_ev)

	for kw in unit.keywords:
		var value: int = unit.keyword_values.get(kw, 0)
		# M18 — caster-stat-scaled action DAMAGE.
		# Flat keyword_values[DAMAGE] (Basis + Buffs) und der skalierte Anteil
		# addieren sich, damit Buffs auch auf HP-skalierte Units wirken.
		if kw == KeywordType.DAMAGE and unit.damage_from_caster_stat != "":
			var stat_v: int = _ability_handler._read_caster_dynamic_stat(
					unit, unit.damage_from_caster_stat)
			value += int(round(float(stat_v) * float(unit.damage_scale_percent) / 100.0))
		var targets: Array = []
		if KeywordType.is_offensive(kw):
			targets = enemy_targets
		elif KeywordType.is_supportive(kw):
			targets = ally_targets if not ally_targets.is_empty() else [unit]
		for t in targets:
			if t == null:
				continue
			# M20 — evaluate ACTION_DAMAGE_MULT entries per (caster, target) pair.
			var per_target_value: int = value
			if kw == KeywordType.DAMAGE and not unit.action_damage_mods.is_empty():
				per_target_value = _apply_action_damage_mods(unit, t, value)
			# M24 — apply next_actions multiplier on action DAMAGE.
			if kw == KeywordType.DAMAGE \
					and unit.next_actions_remaining > 0 \
					and unit.next_actions_damage_mult != 100:
				per_target_value = int(round(float(per_target_value)
						* float(unit.next_actions_damage_mult) / 100.0))
			var r: Dictionary = unit.apply_keyword(kw, per_target_value, t)
			_emit_keyword_apply(tick, unit.id, r)
			var dmg: int = r.get("damage", 0)
			var stacks: int = r.get("stacks", 0)
			if dmg > 0:
				_fire_passive(t, AbilityTrigger.ON_HIT_RECEIVED, tick, unit)
				t.hit_received_count += 1
				_check_hit_threshold(t, tick, unit)
				if kw == KeywordType.DAMAGE:
					_fire_passive(unit, AbilityTrigger.ON_DAMAGE, tick, t)
					_check_damage_threshold(unit, tick)
					# Broadcast: every ally sees the damage event.
					for ally in _team_living(unit.team):
						_fire_passive(ally, AbilityTrigger.ON_ANY_ALLY_DAMAGE_DEALT, tick, t)
					if r.get("shield_broke", false):
						_fire_passive(t, AbilityTrigger.ON_SHIELD_BREAK, tick, unit)
				if r.get("is_crit", false):
					_fire_passive(unit, AbilityTrigger.ON_CRIT, tick, t)
					for ally in _team_living(unit.team):
						if ally != unit:
							_fire_passive(ally, AbilityTrigger.ON_ALLY_CRIT, tick, unit)
			elif dmg < 0:
				_fire_passive(t, AbilityTrigger.ON_HEAL_RECEIVED, tick, unit)
				_fire_passive(unit, AbilityTrigger.ON_ALLY_HEALED, tick, t)
				# Broadcast (M-extra): every ally sees the heal event.
				for ally in _team_living(unit.team):
					_fire_passive(ally, AbilityTrigger.ON_ANY_ALLY_HEALED, tick, t)
			if kw == KeywordType.SHIELD and value > 0:
				_fire_passive(t, AbilityTrigger.ON_SHIELD_RECEIVED, tick, unit)
				_fire_passive(unit, AbilityTrigger.ON_SHIELD_GIVEN, tick, t)
				# Broadcast: every ally sees the shield event.
				for ally in _team_living(unit.team):
					_fire_passive(ally, AbilityTrigger.ON_ANY_ALLY_SHIELDED, tick, t)
			if kw == KeywordType.BURN and stacks > 0:
				for ally in _team_living(unit.team):
					_fire_passive(ally, AbilityTrigger.ON_BURN_DEALT, tick, unit)
			if kw == KeywordType.POISON and stacks > 0:
				for ally in _team_living(unit.team):
					_fire_passive(ally, AbilityTrigger.ON_POISON_DEALT, tick, unit)
			if kw == KeywordType.STUN and stacks > 0:
				_fire_passive(unit, AbilityTrigger.ON_STUN_APPLIED, tick, t)
				for ally in _team_living(unit.team):
					_fire_passive(ally, AbilityTrigger.ON_ANY_ENEMY_STUNNED, tick, t)
			if kw == KeywordType.SLOW and stacks > 0:
				_fire_passive(unit, AbilityTrigger.ON_SLOW_APPLIED, tick, t)
			if kw == KeywordType.HASTE and stacks > 0:
				for ally in _team_living(unit.team):
					if ally != t:
						_fire_passive(ally, AbilityTrigger.ON_ALLY_HASTED, tick, t)

	unit.current_cooldown = unit.action_cooldown_ticks
	unit.last_action_tick = tick
	unit.slow_active_value = 0
	unit.total_actions_taken += 1
	# M24 — consume one charge of the next-N-actions damage multiplier.
	if unit.next_actions_remaining > 0:
		unit.next_actions_remaining -= 1
		if unit.next_actions_remaining == 0:
			unit.next_actions_damage_mult = 100

	# Active ability (MANA_FULL) fires after the action damage and after the
	# cooldown reset so that self-targeting HASTE/CDR effects can shorten the
	# *next* action's wait. NEXT_N_ACTIONS_DAMAGE_MULT and CRIT_GUARANTEED_CHARGES_ADD
	# therefore apply to the literal next N actions, not the current one.
	if not unit.active_effects.is_empty() \
			and unit.mana_cost > 0 \
			and unit.mana_current >= unit.mana_cost:
		_fire_active(unit, tick, primary_enemy, primary_ally)
		unit.mana_current = 0
	unit.grant_mana(ACTION_MANA)

	# ON_ACTION ctx: for pure-supportive units, the relevant "target of action"
	# is the buffed/healed ally, not the enemy that brought us into range.
	var action_ctx: SimChampion = primary_enemy
	if not _has_offensive(unit) and primary_ally != null:
		action_ctx = primary_ally
	_fire_passive(unit, AbilityTrigger.ON_ACTION, tick, action_ctx)
	if unit.keywords.has(KeywordType.HEALING) and not ally_targets.is_empty():
		_fire_passive(unit, AbilityTrigger.ON_HEAL_ACTION, tick, primary_ally)
	_check_action_threshold(unit, tick)


# M-extra — fires ON_DAMAGE_THRESHOLD as many times as `total_damage_dealt`
# has crossed a multiple of passive_trigger_param since fight start.
func _check_damage_threshold(unit: SimChampion, tick: int) -> void:
	if unit.passive_trigger != AbilityTrigger.ON_DAMAGE_THRESHOLD:
		return
	if unit.passive_trigger_param <= 0.0:
		return
	var threshold: int = int(round(unit.passive_trigger_param))
	if threshold <= 0:
		return
	var expected: int = unit.total_damage_dealt / threshold
	while unit.damage_threshold_fires < expected:
		unit.damage_threshold_fires += 1
		_fire_passive(unit, AbilityTrigger.ON_DAMAGE_THRESHOLD, tick)


# Mirrors _check_damage_threshold for hit_received_count. Fires
# ON_HIT_THRESHOLD on the hit unit with the attacker as ctx_target.
func _check_hit_threshold(unit: SimChampion, tick: int,
		attacker: SimChampion) -> void:
	if unit.passive_trigger != AbilityTrigger.ON_HIT_THRESHOLD:
		return
	if unit.passive_trigger_param <= 0.0:
		return
	var threshold: int = int(round(unit.passive_trigger_param))
	if threshold <= 0:
		return
	var expected: int = unit.hit_received_count / threshold
	while unit.hit_threshold_fires < expected:
		unit.hit_threshold_fires += 1
		_fire_passive(unit, AbilityTrigger.ON_HIT_THRESHOLD, tick, attacker)


# Mirrors _check_damage_threshold for total_actions_taken.
func _check_action_threshold(unit: SimChampion, tick: int) -> void:
	if unit.passive_trigger != AbilityTrigger.ON_ACTION_THRESHOLD:
		return
	if unit.passive_trigger_param <= 0.0:
		return
	var threshold: int = int(round(unit.passive_trigger_param))
	if threshold <= 0:
		return
	var expected: int = unit.total_actions_taken / threshold
	while unit.action_threshold_fires < expected:
		unit.action_threshold_fires += 1
		_fire_passive(unit, AbilityTrigger.ON_ACTION_THRESHOLD, tick)


# M20 — evaluates each ACTION_DAMAGE_MULT entry against (caster, target).
# Multiplicative across matching entries.
func _apply_action_damage_mods(caster: SimChampion, target: SimChampion,
		base_value: int) -> int:
	var mult: float = 1.0
	for ed_res in caster.action_damage_mods:
		var ed: AbilityEffectData = ed_res
		if ed == null:
			continue
		if not _ability_handler._self_conditions_met(ed, caster):
			continue
		# Target-state filters
		if ed.condition_target_stunned != 0:
			if not _ability_handler._bool_match(target.stun_remaining > 0,
					ed.condition_target_stunned):
				continue
		if ed.condition_target_slowed != 0:
			if not _ability_handler._bool_match(target.slow_active_value > 0,
					ed.condition_target_slowed):
				continue
		# Target-keyword threshold (existing condition_keyword)
		if ed.condition_keyword >= 0:
			if _ability_handler._get_keyword_stacks(target, ed.condition_keyword) \
					< ed.condition_value_min:
				continue
		mult *= 1.0 + float(ed.value) / 100.0
	if mult == 1.0:
		return base_value
	return int(round(float(base_value) * mult))


func _attack_dist(unit: SimChampion, other_col: int, other_row: int) -> int:
	if unit.allow_diagonal_attacks:
		return unit.chebyshev_dist(other_col, other_row)
	return unit.manhattan_dist(other_col, other_row)


func _perform_move(tick: int, unit: SimChampion, target: SimChampion) -> void:
	if unit.current_move_cooldown > 0:
		return
	var current_dist: int = _attack_dist(unit, target.col, target.row)
	var current_col_dist: int = absi(unit.col - target.col)

	var best_key: Array = []
	var best_col: int = unit.col
	var best_row: int = unit.row
	var found: bool = false

	for i in range(NEIGHBOR_OFFSETS.size()):
		var off: Vector2i = NEIGHBOR_OFFSETS[i]
		var nc: int = unit.col + off.x
		var nr: int = unit.row + off.y
		if nc < 0 or nc >= GRID_COLS or nr < 0 or nr >= GRID_ROWS:
			continue
		if _is_occupied(nc, nr, unit):
			continue
		var new_dist: int = maxi(absi(nc - target.col), absi(nr - target.row)) \
			if unit.allow_diagonal_attacks \
			else absi(nc - target.col) + absi(nr - target.row)
		if new_dist >= current_dist:
			continue
		var closes_col: bool = absi(nc - target.col) < current_col_dist
		var key: Array = [new_dist, 0 if closes_col else 1, i]
		if not found or _key_less(key, best_key):
			found = true
			best_key = key
			best_col = nc
			best_row = nr

	if not found:
		return

	unit.col = best_col
	unit.row = best_row
	unit.current_move_cooldown = unit.move_speed_ticks

	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.MOVE
	ev.tick = tick
	ev.actor_id = unit.id
	ev.to_col = best_col
	ev.to_row = best_row
	_events.append(ev)


func _key_less(a: Array, b: Array) -> bool:
	for i in range(a.size()):
		if a[i] < b[i]: return true
		if a[i] > b[i]: return false
	return false


# ── Targeting ─────────────────────────────────────────────────────────────────

func _find_target(unit: SimChampion, enemies: Array) -> SimChampion:
	# Delegates to _find_n_targets so every TargetMode (incl. LOWEST_MAX_HP /
	# RANDOM / HIGHEST_DAMAGE / LOWEST_HP_PCT) yields a valid pick. Without
	# this, units whose mode wasn't matched here would receive `null` and stand
	# still forever once no enemy was in attack range — most visible after
	# Bloodtracker's ON_KILL TARGET_MODE_SET → LOWEST_MAX_HP.
	var picks: Array = _find_n_targets(unit, enemies, 1)
	return picks[0] if not picks.is_empty() else null


func _max_by(units: Array, fn: Callable) -> SimChampion:
	var best: SimChampion = null
	var best_val: float = -INF
	for u in units:
		var v: float = fn.call(u)
		if best == null or v > best_val \
				or (v == best_val and u.sim_index < best.sim_index):
			best = u
			best_val = v
	return best


func _min_by(units: Array, fn: Callable) -> SimChampion:
	var best: SimChampion = null
	var best_val: float = INF
	for u in units:
		var v: float = fn.call(u)
		if best == null or v < best_val \
				or (v == best_val and u.sim_index < best.sim_index):
			best = u
			best_val = v
	return best


func _find_lowest_hp_ally(allies: Array) -> SimChampion:
	if allies.is_empty():
		return null
	return _min_by(allies, func(u: SimChampion) -> float: return float(u.hp))


# Multi-target enemy selection (M15). Uses unit.target_mode.
func _find_n_targets(unit: SimChampion, enemies: Array, n: int) -> Array:
	if enemies.is_empty() or n <= 0:
		return []
	if unit.target_mode == TargetMode.RANDOM:
		return _find_n_random(unit, enemies, n)
	var sorted: Array = enemies.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		return _target_priority_less(unit, a, b))
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


# True if a should come before b for `unit`'s targeting.
func _target_priority_less(unit: SimChampion,
		a: SimChampion, b: SimChampion) -> bool:
	match unit.target_mode:
		TargetMode.HIGHEST_THREAT:
			var ta: float = a.get_threat(unit.col, unit.row)
			var tb: float = b.get_threat(unit.col, unit.row)
			if ta != tb:
				return ta > tb
		TargetMode.LOWEST_THREAT:
			var ta2: float = a.get_threat(unit.col, unit.row)
			var tb2: float = b.get_threat(unit.col, unit.row)
			if ta2 != tb2:
				return ta2 < tb2
		TargetMode.LOWEST_HP:
			if a.hp != b.hp:
				return a.hp < b.hp
		TargetMode.LOWEST_HP_PCT:
			var pa: float = float(a.hp) / float(maxi(a.max_hp, 1))
			var pb: float = float(b.hp) / float(maxi(b.max_hp, 1))
			if pa != pb:
				return pa < pb
		TargetMode.NEAREST:
			var da: int = unit.chebyshev_dist(a.col, a.row)
			var db: int = unit.chebyshev_dist(b.col, b.row)
			if da != db:
				return da < db
		TargetMode.LOWEST_MAX_HP:
			if a.max_hp != b.max_hp:
				return a.max_hp < b.max_hp
	return a.sim_index < b.sim_index


# Multi-target ally selection (M16). Uses unit.ally_target_mode.
func _find_n_ally_targets(unit: SimChampion, allies: Array, n: int) -> Array:
	if allies.is_empty() or n <= 0:
		return []
	match unit.ally_target_mode:
		TargetMode.LOWEST_HP:
			return _find_n_lowest_hp_allies(allies, n)
		TargetMode.LOWEST_HP_PCT:
			return _find_n_lowest_hp_pct_allies(allies, n)
		TargetMode.HIGHEST_DAMAGE:
			return _find_n_highest_damage_allies(allies, n)
		TargetMode.RANDOM:
			return _find_n_random(unit, allies, n)
		TargetMode.SELF:
			return [unit]
	# Fallback for unsupported ally modes — keep prior behavior.
	return _find_n_lowest_hp_pct_allies(allies, n)


func _find_n_lowest_hp_allies(allies: Array, n: int) -> Array:
	if allies.is_empty() or n <= 0:
		return []
	var sorted: Array = allies.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		if a.hp != b.hp:
			return a.hp < b.hp
		return a.sim_index < b.sim_index)
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


func _find_n_lowest_hp_pct_allies(allies: Array, n: int) -> Array:
	if allies.is_empty() or n <= 0:
		return []
	var sorted: Array = allies.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		var pa: float = float(a.hp) / float(maxi(a.max_hp, 1))
		var pb: float = float(b.hp) / float(maxi(b.max_hp, 1))
		if pa != pb:
			return pa < pb
		return a.sim_index < b.sim_index)
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


func _find_n_highest_damage_allies(allies: Array, n: int) -> Array:
	if allies.is_empty() or n <= 0:
		return []
	var sorted: Array = allies.duplicate()
	sorted.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		var da: int = a.keyword_values.get(KeywordType.DAMAGE, 0)
		var db: int = b.keyword_values.get(KeywordType.DAMAGE, 0)
		if da != db:
			return da > db
		return a.sim_index < b.sim_index)
	if n >= sorted.size():
		return sorted
	return sorted.slice(0, n)


# Deterministic random pick of N units from `arr`.
# Seed is derived from the picker's tick + sim_index for replay stability.
func _find_n_random(picker: SimChampion, arr: Array, n: int) -> Array:
	if arr.is_empty() or n <= 0:
		return []
	if n >= arr.size():
		return arr.duplicate()
	var base_seed: int = hash(picker._current_tick * 7919 + picker.sim_index * 31)
	return _seeded_pick(arr, n, base_seed)


# Fisher-Yates shuffle with a deterministic seed; returns first N elements.
func _seeded_pick(arr: Array, n: int, base_seed: int) -> Array:
	var out: Array = arr.duplicate()
	var s: int = base_seed
	var size: int = out.size()
	for i in range(size - 1, 0, -1):
		s = hash(s * 1103515245 + 12345)
		var j: int = absi(s) % (i + 1)
		var tmp: SimChampion = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out.slice(0, n)


func _update_targeting_counts() -> void:
	for u in _units:
		if u.is_alive():
			u.targeting_count = 0
	for unit in _living_in_action_order():
		if unit.stun_remaining > 0:
			continue
		if unit.current_cooldown > 0:
			continue
		var enemies: Array = _team_living(1 - unit.team)
		if enemies.is_empty():
			continue
		var in_range: Array = enemies.filter(func(e: SimChampion) -> bool:
			return _attack_dist(unit, e.col, e.row) <= unit.attack_range)
		var t: SimChampion = _find_target(unit, in_range if not in_range.is_empty() else enemies)
		if t != null:
			t.targeting_count += 1


# ── Deaths / Battle end ──────────────────────────────────────────────────────

func _process_deaths(tick: int) -> void:
	for u in _units:
		if u.hp > 0:
			continue
		if _dead_ids.has(u.id):
			continue
		_dead_ids[u.id] = true

		_fire_passive(u, AbilityTrigger.ON_DEATH, tick)

		var ev := BattleEvent.new()
		ev.type = BattleEvent.Type.DEATH
		ev.tick = tick
		ev.actor_id = u.id
		_events.append(ev)

		if u.last_damaged_by != null and u.last_damaged_by.is_alive():
			var killer: SimChampion = u.last_damaged_by
			killer.kill_count += 1
			# M24 — kill_multiplier_pct scales kill_damage_total per kill.
			var dead_dmg: int = u.keyword_values.get(KeywordType.DAMAGE, 0)
			killer.kill_damage_total += int(round(
					float(dead_dmg) * float(killer.kill_multiplier_pct) / 100.0))
			_fire_passive(killer, AbilityTrigger.ON_KILL, tick, u)

		for ally in _units:
			if ally.team == u.team and ally != u and ally.is_alive():
				ally.grant_mana(ALLY_DEATH_MANA)
				ally.ally_death_count += 1   # M41b — generic counter
				_fire_passive(ally, AbilityTrigger.ON_ALLY_DEATH, tick, u)


func _check_battle_end(tick: int) -> bool:
	if _battle_ended:
		return true
	var t0_alive: bool = false
	var t1_alive: bool = false
	for u in _units:
		if u.is_alive():
			if u.team == 0: t0_alive = true
			else:           t1_alive = true
	if t0_alive and t1_alive:
		return false
	var winner: int = -1
	if t0_alive and not t1_alive: winner = 0
	elif t1_alive and not t0_alive: winner = 1
	_emit_battle_end(tick, winner)
	return true


func _emit_battle_end(tick: int, winner: int) -> void:
	if _battle_ended:
		return
	_battle_ended = true
	_final_tick = tick
	# M41d — Fire BATTLE_END passive on all surviving units (deterministic
	# order: team-then-sim_index, matching COMBAT_START). Must run before
	# the BATTLE_END event so passive-emitted events stay inside the fight.
	for u in _units:
		if u.is_alive():
			_fire_passive(u, AbilityTrigger.BATTLE_END, tick, null)
	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.BATTLE_END
	ev.tick = tick
	ev.winner_team = winner
	_events.append(ev)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _team_living(team: int) -> Array:
	var out: Array = []
	for u in _units:
		if u.team == team and u.is_alive():
			out.append(u)
	return out


func _living_in_action_order() -> Array:
	var alive: Array = []
	for u in _units:
		if u.is_alive():
			alive.append(u)
	alive.sort_custom(func(a: SimChampion, b: SimChampion) -> bool:
		if a.team != b.team: return a.team < b.team
		if a.row  != b.row:  return a.row  < b.row
		if a.col  != b.col:  return a.col  < b.col
		return a.sim_index < b.sim_index)
	return alive


func _is_occupied(c: int, r: int, exclude: SimChampion) -> bool:
	for u in _units:
		if u == exclude or not u.is_alive():
			continue
		if u.col == c and u.row == r:
			return true
	return false


func _has_supportive(unit: SimChampion) -> bool:
	for kw in unit.keywords:
		if KeywordType.is_supportive(kw):
			return true
	return false


func _has_offensive(unit: SimChampion) -> bool:
	for kw in unit.keywords:
		if KeywordType.is_offensive(kw):
			return true
	return false


func _fire_passive(unit: SimChampion, trigger: int, tick: int,
		ctx_target: SimChampion = null) -> void:
	# Main passive
	if unit.passive_trigger == trigger and not unit.passive_effects.is_empty():
		var main_id: String = unit.unit_id + "_passive"
		# M41c — once_per_fight gate
		var skip: bool = unit.passive_once_per_fight \
				and unit.fired_once_per_fight_ability_ids.has(main_id)
		if not skip:
			var allies: Array = _team_living(unit.team)
			var enemies: Array = _team_living(1 - unit.team)
			var evs: Array = _ability_handler.fire(
				unit.passive_effects, main_id,
				unit, allies, enemies, tick, ctx_target)
			for e in evs:
				_events.append(e)
			if unit.passive_once_per_fight:
				unit.fired_once_per_fight_ability_ids[main_id] = true
				_dispatch_on_ally_once_per_fight_fired(unit, tick)
	# Extra passives (M-extra)
	if unit.extra_passives.is_empty():
		return
	for i in range(unit.extra_passives.size()):
		var pd = unit.extra_passives[i]
		if pd == null or pd.trigger != trigger or pd.effects.is_empty():
			continue
		var pd_id: String = "%s_passive_%d" % [unit.unit_id, i]
		# M41c — once_per_fight gate on extra passive
		if pd.once_per_fight and unit.fired_once_per_fight_ability_ids.has(pd_id):
			continue
		var allies2: Array = _team_living(unit.team)
		var enemies2: Array = _team_living(1 - unit.team)
		var evs2: Array = _ability_handler.fire(
			pd.effects, pd_id,
			unit, allies2, enemies2, tick, ctx_target)
		for e in evs2:
			_events.append(e)
		if pd.once_per_fight:
			unit.fired_once_per_fight_ability_ids[pd_id] = true
			_dispatch_on_ally_once_per_fight_fired(unit, tick)


# M41c — Cascade-Dispatch: after a once_per_fight passive fires on `source`,
# notify all teammates (excluding source) via ON_ALLY_ONCE_PER_FIGHT_FIRED.
# This is the generic Follower-Awakening / Cascade-Synergy hook used by
# Soo-Yeon-style passives. Source itself doesn't receive its own trigger
# (prevents feedback loops). Recursion is bounded by once_per_fight gating
# on the receivers.
func _dispatch_on_ally_once_per_fight_fired(source: SimChampion, tick: int) -> void:
	for ally in _team_living(source.team):
		if ally != source:
			_fire_passive(ally, AbilityTrigger.ON_ALLY_ONCE_PER_FIGHT_FIRED,
					tick, source)


func _fire_active(unit: SimChampion, tick: int,
		enemy_target: SimChampion, _ally_target: SimChampion) -> void:
	if unit.active_effects.is_empty():
		return
	var allies: Array = _team_living(unit.team)
	var enemies: Array = _team_living(1 - unit.team)
	# ctx_target is consumed by effects with target=TARGET_CONTEXT. Per-effect
	# Target.TARGET_ALLY resolves itself via lowest-hp lookup, no ctx needed.
	var evs: Array = _ability_handler.fire(
		unit.active_effects, unit.unit_id + "_active",
		unit, allies, enemies, tick, enemy_target)
	for e in evs:
		_events.append(e)


func _fire_every_n_ticks(unit: SimChampion, tick: int) -> void:
	# Main passive (if it's EVERY_N_TICKS)
	if unit.passive_trigger == AbilityTrigger.EVERY_N_TICKS \
			and not unit.passive_effects.is_empty() \
			and unit.passive_trigger_param > 0.0:
		var interval: int = roundi(unit.passive_trigger_param * 20.0 * tick_scale)
		if interval > 0 and tick % interval == 0:
			var allies: Array = _team_living(unit.team)
			var enemies: Array = _team_living(1 - unit.team)
			var evs: Array = _ability_handler.fire(
				unit.passive_effects, unit.unit_id + "_passive",
				unit, allies, enemies, tick)
			for e in evs:
				_events.append(e)
	# Extra passives — EVERY_N_TICKS variants
	if unit.extra_passives.is_empty():
		return
	for i in range(unit.extra_passives.size()):
		var pd = unit.extra_passives[i]
		if pd == null or pd.trigger != AbilityTrigger.EVERY_N_TICKS:
			continue
		if pd.effects.is_empty() or pd.trigger_param <= 0.0:
			continue
		var interval2: int = roundi(pd.trigger_param * 20.0 * tick_scale)
		if interval2 <= 0 or tick % interval2 != 0:
			continue
		var allies2: Array = _team_living(unit.team)
		var enemies2: Array = _team_living(1 - unit.team)
		var evs2: Array = _ability_handler.fire(
			pd.effects, "%s_passive_%d" % [unit.unit_id, i],
			unit, allies2, enemies2, tick)
		for e in evs2:
			_events.append(e)


func _apply_storm(tick: int) -> void:
	var storm_start: int = STORM_START_TICK * tick_scale
	if tick < storm_start:
		return
	var elapsed: int = tick - storm_start
	var interval: int = STORM_DAMAGE_INTERVAL * tick_scale
	if elapsed % interval != 0:
		return
	# Schaden feuert alle 0,5 s, verdoppelt sich aber nur alle 1,5 s
	# (drei Ticks pro Stufe). Step 0 = 0 Schaden, danach 1, 2, 4, 8 …
	var scale_step: int = elapsed / (STORM_SCALE_INTERVAL * tick_scale)
	var dmg: int = 0 if scale_step == 0 else (1 << (scale_step - 1))
	for u in _units:
		if not u.is_alive():
			continue
		u.take_damage(dmg)
		var ev := BattleEvent.new()
		ev.type = BattleEvent.Type.STORM_TICK
		ev.tick = tick
		ev.target_id = u.id
		ev.damage = dmg
		ev.hp_after = u.hp
		_events.append(ev)


func _emit_keyword_tick(tick: int, victim_id: String, r: Dictionary) -> void:
	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.KEYWORD_TICK
	ev.tick = tick
	# actor_id is the *source* of the DoT (the unit that applied the stacks);
	# falls back to victim when source was never tracked (direct-stacks tests).
	ev.actor_id = String(r.get("source_id", ""))
	ev.target_id = r.get("target_id", victim_id)
	ev.keyword = r.get("keyword", -1)
	ev.stacks = r.get("stacks", 0)
	ev.damage = r.get("damage", 0)
	ev.hp_after = r.get("hp_after", 0)
	ev.shield_after = r.get("shield_after", -1)
	_events.append(ev)


func _emit_keyword_apply(tick: int, actor_id: String, r: Dictionary) -> void:
	var ev := BattleEvent.new()
	ev.type = BattleEvent.Type.KEYWORD_APPLY
	ev.tick = tick
	ev.actor_id = actor_id
	ev.target_id = r.get("target_id", "")
	ev.keyword = r.get("keyword", -1)
	ev.stacks = r.get("stacks", 0)
	ev.damage = r.get("damage", 0)
	ev.hp_after = r.get("hp_after", 0)
	ev.shield_after = r.get("shield_after", -1)
	ev.is_crit = r.get("is_crit", false)
	_events.append(ev)


# ── Result ────────────────────────────────────────────────────────────────────

func _build_result() -> BattleResult:
	var r := BattleResult.new()
	r.ticks_elapsed = _final_tick
	r.events = _events.duplicate()
	for ev in _events:
		if ev.type == BattleEvent.Type.BATTLE_END:
			r.winner_team = ev.winner_team
	for u in _units:
		if u.is_alive():
			if u.team == 0: r.player_survivors += 1
			else:           r.enemy_survivors  += 1
	# Collect run-permanent grants (M17b) — only for managed instances.
	for u in _units:
		if u.instance_id < 0:
			continue
		for g in u.pending_permanent_grants:
			r.permanent_grants.append({
				"instance_id": u.instance_id,
				"stat":        g["stat"],
				"value":       g["value"],
			})
	# Break inter-unit RefCounted cycles so SimChampions can be freed once the
	# caller drops the team arrays. `last_damaged_by` is the only field that
	# holds another SimChampion — mutual refs (A killed B, B previously damaged A)
	# would otherwise leak both units (and their inline AbilityEffectData
	# SubResources) until process exit, since Godot RefCounted has no cycle GC.
	for u in _units:
		u.last_damaged_by = null
	return r
