class_name CooldownScore
extends RefCounted

# Recommends an action cooldown (in ticks) for a unit based on the strength of
# its keywords and attack range. Used as the auto-default when a unit's
# `action_cooldown_ticks` is left at -1; units with skaling abilities or
# bespoke pacing override this by setting the field explicitly.

const KW = preload("res://scripts/data/keyword_type.gd")

const WEIGHTS: Dictionary = {
	KW.DAMAGE:  1.0,
	KW.BURN:    25.0,
	KW.POISON:  30.0,
	KW.STUN:    4.0,
	KW.SLOW:    1.5,
	KW.HEALING: 0.7,
	KW.SHIELD:  0.7,
	KW.HASTE:   2.0,
}

# Ascending [score_max, cooldown_ticks] bands. First match wins.
const BANDS: Array = [
	[25.0,  70],
	[40.0,  80],
	[55.0,  90],
	[70.0,  100],
	[85.0,  110],
	[100.0, 120],
	[130.0, 130],
	[170.0, 140],
]
const FALLBACK_CD: int = 150


static func score(keywords: Array, keyword_values: Dictionary,
		attack_range: int) -> float:
	var s: float = 0.0
	for kw in keywords:
		var v: int = int(keyword_values.get(kw, 0))
		var w: float = float(WEIGHTS.get(kw, 1.0))
		s += float(v) * w
	var range_mult: float = 1.0 + 0.1 * float(max(0, attack_range - 1))
	return s * range_mult


static func recommend(keywords: Array, keyword_values: Dictionary,
		attack_range: int) -> int:
	var s: float = score(keywords, keyword_values, attack_range)
	for band in BANDS:
		if s <= float(band[0]):
			return int(band[1])
	return FALLBACK_CD
