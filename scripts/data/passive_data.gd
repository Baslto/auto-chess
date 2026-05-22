class_name PassiveData
extends Resource

# Bundles trigger + effects for a single passive ability.
# A unit's primary passive lives directly on UnitData (passive_trigger /
# passive_effects). Additional passives are stored in
# UnitData.extra_passives: Array[PassiveData] — each fires on its own trigger.

@export var trigger: int = -1
@export var trigger_param: float = 0.0
@export var effects: Array[Resource] = []

# M41c — Threshold-spike passives (Awakening / Rebirth / Transformation).
# When true, this passive can fire at most once per fight. Tracked in
# SimChampion.fired_once_per_fight_ability_ids by auto-generated ability_id
# `"%s_passive_%d" % [unit_id, index_in_extra_passives]`. On firing, BattleSim
# dispatches ON_ALLY_ONCE_PER_FIGHT_FIRED to teammates (excluding source).
@export var once_per_fight: bool = false
