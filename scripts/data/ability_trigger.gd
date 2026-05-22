class_name AbilityTrigger
extends RefCounted

const MANA_FULL: int          = 0
const COMBAT_START: int       = 1
const ON_ACTION: int          = 2
const ON_HIT_RECEIVED: int    = 3
const ON_HEAL_RECEIVED: int   = 4
const ON_ALLY_HEALED: int     = 5
const ON_KILL: int            = 6
const ON_ALLY_DEATH: int      = 7
const ON_DEATH: int           = 8
const EVERY_N_TICKS: int      = 9
const ON_SHIELD_RECEIVED: int = 10
const ON_CRIT: int            = 11
const ON_ALLY_CRIT: int       = 12
# M19
const ON_DAMAGE: int          = 13
const ON_HEAL_ACTION: int     = 14
const ON_SHIELD_BREAK: int    = 15
const ON_SHIELD_GIVEN: int    = 16
const ON_BURN_DEALT: int      = 17
const ON_POISON_DEALT: int    = 18
const ON_SLOW_APPLIED: int    = 19
const ON_STUN_APPLIED: int    = 20
const ON_ALLY_HASTED: int     = 21
const ON_ANY_ENEMY_STUNNED: int = 22
# M-extra — fires when caster's total_damage_dealt crosses each multiple of
# `trigger_param` (Crescendo: every 300 dmg → +15 perm damage).
const ON_DAMAGE_THRESHOLD: int = 23
# Broadcast variant: when any ally is healed via action, fires on every ally
# of the healer (including healer and healed). ctx_target = healed ally.
const ON_ANY_ALLY_HEALED: int = 24
# Fires when caster's total_actions_taken crosses each multiple of
# `trigger_param` (Tempest: every 5 actions → +10 perm dmg, CDR perm).
const ON_ACTION_THRESHOLD: int = 25
# Broadcast: any ally receives SHIELD → fires on every ally of shielder
# (incl. shielder + shielded). ctx_target = shielded ally.
const ON_ANY_ALLY_SHIELDED: int = 26
# Broadcast: any ally deals direct DAMAGE → fires on every ally of damager
# (incl. damager + dead). ctx_target = damaged enemy.
const ON_ANY_ALLY_DAMAGE_DEALT: int = 27
# Fires when caster's hit_received_count crosses each multiple of
# `trigger_param` (Shockwall: every 4 hits → STUN attacker).
const ON_HIT_THRESHOLD: int = 28
# M41c — fires on all teammates (excluding source) when an ally's
# once_per_fight passive triggers. ctx_target = source-ally. Used as the
# generic Cascade-Trigger for theme-system "Awakening"-Follower patterns.
const ON_ALLY_ONCE_PER_FIGHT_FIRED: int = 29
# M41d — fires once on all surviving units at fight-end (after winner is
# determined, before BATTLE_END event is emitted). ctx_target = null. Used
# for run-permanent buffs like "BATTLE_END if won → +1 perm X to all allies".
const BATTLE_END: int = 30
