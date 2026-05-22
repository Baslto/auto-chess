extends Node

# Run-scope permanent stat buffs (M17b).
#
# Stores stat grants per unit instance_id (assigned by UnitXpManager). Buffs
# survive across fights within a run and are reset on new run / unit sell.
#
# Buffs are applied to a fresh SimChampion at fight setup via apply_to_champion().
# After each fight, RunController writes BattleResult.permanent_grants here.
#
# Storage layout (M37): per-instance Dictionary{stat: int}. Same stat from
# multiple sources aggregates additively. apply_one is purely additive so
# ordering/granularity carry no semantic weight — collapsing to one entry per
# stat is loss-free and shrinks snapshots ~95% on heavily-buffed units.

const SimChampion := preload("res://scripts/battle/sim_champion.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")

# instance_id (int) → Dictionary{stat: String → int}
var instance_modifiers: Dictionary = {}

signal modifiers_changed


func add_modifier(instance_id: int, stat: String, value: int) -> void:
	if instance_id < 0:
		return
	if not instance_modifiers.has(instance_id):
		instance_modifiers[instance_id] = {}
	var bucket: Dictionary = instance_modifiers[instance_id]
	bucket[stat] = int(bucket.get(stat, 0)) + value
	modifiers_changed.emit()


func get_modifiers(instance_id: int) -> Dictionary:
	if not instance_modifiers.has(instance_id):
		return {}
	return instance_modifiers[instance_id].duplicate(true)


func unregister_unit(instance_id: int) -> void:
	if instance_modifiers.erase(instance_id):
		modifiers_changed.emit()


func reset_for_new_run() -> void:
	if instance_modifiers.is_empty():
		return
	instance_modifiers.clear()
	modifiers_changed.emit()


# Applies all stored modifiers for this instance to the champion. Called at
# fight setup (RunController), before BattleSimulation.run().
func apply_to_champion(instance_id: int, champion: SimChampion) -> void:
	if not instance_modifiers.has(instance_id):
		return
	apply_modifiers(champion, instance_modifiers[instance_id])


# Pure-data application of a modifier dict onto a SimChampion. Static so it
# can be used by Schicht-1 helpers (e.g. BoardBuilder.effective_unit_data)
# without depending on the autoload instance.
static func apply_modifiers(c: SimChampion, modifiers: Dictionary) -> void:
	for stat in modifiers.keys():
		apply_one(c, String(stat), int(modifiers[stat]))


static func apply_one(c: SimChampion, stat: String, delta: int) -> void:
	match stat:
		"hp":
			c.max_hp += delta
			c.hp = maxi(c.hp + delta, 0)
		"action_cooldown_ticks":
			c.action_cooldown_ticks = maxi(c.action_cooldown_ticks + delta,
					SimChampion.MIN_ACTION_COOLDOWN_TICKS)
		"crit_chance":
			c.crit_chance = clampi(c.crit_chance + delta, 0, 100)
		"crit_damage_pct":
			c.crit_damage_pct = maxi(c.crit_damage_pct + delta, 100)
		"action_targets":
			c.action_targets = maxi(c.action_targets + delta, 1)
		"attack_range":
			c.attack_range = maxi(c.attack_range + delta, 1)
		_:
			var kw: int = _stat_to_keyword(stat)
			if kw >= 0:
				var current: int = c.keyword_values.get(kw, 0)
				c.keyword_values[kw] = maxi(current + delta, 0)


static func _stat_to_keyword(stat: String) -> int:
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
