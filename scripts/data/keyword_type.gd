class_name KeywordType
extends RefCounted

enum {
	DAMAGE,
	BURN,
	POISON,
	STUN,
	SLOW,
	HEALING,
	HASTE,
	SHIELD,
}

static func is_offensive(kw: int) -> bool:
	return kw == DAMAGE or kw == BURN or kw == POISON or kw == STUN or kw == SLOW

static func is_supportive(kw: int) -> bool:
	return kw == HEALING or kw == HASTE or kw == SHIELD
