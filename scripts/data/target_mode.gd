class_name TargetMode
extends RefCounted

enum {
	HIGHEST_THREAT,
	LOWEST_THREAT,
	LOWEST_HP,
	NEAREST,
	# M16
	RANDOM,
	LOWEST_MAX_HP,
	HIGHEST_DAMAGE,
	SELF,
	# Ally-side: lowest hp / max_hp ratio. Fairer than LOWEST_HP across units
	# with very different max_hp pools (squishy backline vs. tank).
	LOWEST_HP_PCT,
}
