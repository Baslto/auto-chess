class_name PveRewardData
extends Resource

@export var difficulty: int = 0
@export var gold: int = 0
@export var player_xp: int = 0
# Min player level required to select this difficulty. Tiers above the player's
# level appear disabled in the PvE selection screen (design/pve.md §Level-Gating).
# Defaults: T1=1, T2=2, T3=4, T4=6, T5=8.
@export var min_level: int = 1
