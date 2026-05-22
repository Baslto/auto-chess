class_name RoundType
extends RefCounted

enum {
	PVE,
	PVP,
}


# Per design/run_loop.md: rounds 1+2 are PvE; from round 3 on the pattern is
# PvP unless the round number is ≥ 6 and divisible by 3.
static func for_round(round_num: int) -> int:
	if round_num <= 2:
		return PVE
	if round_num >= 6 and round_num % 3 == 0:
		return PVE
	return PVP
