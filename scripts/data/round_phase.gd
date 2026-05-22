class_name RoundPhase
extends RefCounted

enum {
	PRE_ROUND_SPECIAL,   # Pre-Runde 1 — Spieler bekommt Starter-Unit, kein Shop
	PRE_ROUND,           # Ab Pre-Runde 2 — XP-Income + Shop
	PVE_ROUND,
	PVP_ROUND,
}
