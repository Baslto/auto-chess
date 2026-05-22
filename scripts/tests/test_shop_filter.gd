# Run: godot --headless --script res://scripts/tests/test_shop_filter.gd
#
# M61 Schritt 5: Schicht-1 tests for ShopFilter (filter_pool + apply_rarity_boost).
extends SceneTree

const UnitData := preload("res://scripts/data/unit_data.gd")
const EventData := preload("res://scripts/data/event_data.gd")
const EventType := preload("res://scripts/data/event_type.gd")
const FilterMode := preload("res://scripts/data/filter_mode.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")
const ShopFilter := preload("res://scripts/shop/shop_filter.gd")


func _init() -> void:
	print("\n=== M61 Schritt 5: ShopFilter ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# filter_pool
		["NONE event returns full pool",                _test_filter_none],
		["RARITY event returns full pool (boost in odds)", _test_filter_rarity_passthrough],
		["KEYWORD DAMAGE filters DAMAGE units only",    _test_filter_keyword_damage],
		["KEYWORD SHIELD filters SHIELD units only",    _test_filter_keyword_shield],
		["KEYWORD with empty tag returns full pool",    _test_filter_keyword_empty_tag],
		["KEYWORD with unknown tag returns full pool",  _test_filter_keyword_unknown],
		["THEME 'yokai' filters yokai-tagged units",    _test_filter_theme_yokai],
		["THEME cross-tag matches when one tag present",_test_filter_theme_cross_tag],
		["THEME with empty tag returns full pool",      _test_filter_theme_empty_tag],
		["null event_data returns pool unchanged",      _test_filter_null_event],
		# apply_rarity_boost
		["NONE event passes odds through unchanged",    _test_boost_none],
		["KEYWORD event passes odds through unchanged", _test_boost_keyword_passthrough],
		["RARITY ULTRA boost increases ULTRA share",    _test_boost_ultra],
		["RARITY boost result sums to 1.0",             _test_boost_sums_to_1],
		["RARITY with boost=0 unchanged (normalized)",  _test_boost_zero],
		["RARITY with invalid rarity_focus unchanged",  _test_boost_invalid_focus],
	]

	for entry in tests:
		total += 1
		var name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + name)
		else:
			failed += 1
			print("  ✗ " + name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Fixtures ────────────────────────────────────────────────────────────────

func _make_unit(id: String, kws: Array, themes: Array = []) -> UnitData:
	var u := UnitData.new()
	u.unit_id = id
	# UnitData.keywords is Array[int]; build a typed copy to satisfy the setter.
	var typed_kws: Array[int] = []
	for k in kws:
		typed_kws.append(int(k))
	u.keywords = typed_kws
	if not themes.is_empty():
		u.themes = PackedStringArray(themes)
	return u

func _make_pool() -> Array:
	return [
		_make_unit("a", [KeywordType.DAMAGE], ["yokai"]),
		_make_unit("b", [KeywordType.DAMAGE, KeywordType.SHIELD], ["fey-wild", "fey"]),
		_make_unit("c", [KeywordType.SHIELD], ["robots"]),
		_make_unit("d", [KeywordType.HEALING], ["yokai", "fey"]),
		_make_unit("e", [KeywordType.POISON], ["eldritch"]),
	]

func _make_event(fmode: int, rarity_focus: int = -1,
		payload: Dictionary = {}) -> EventData:
	var e := EventData.new()
	e.event_id = "test_event"
	e.event_type = EventType.SHOP
	e.filter_mode = fmode
	e.rarity_focus = rarity_focus
	e.payload = payload
	return e

func _make_rolled(tag: String) -> RolledEvent:
	var re := RolledEvent.new()
	re.resolved_tag = tag
	return re

func _ids_of(arr: Array) -> Array:
	var out: Array = []
	for u in arr:
		out.append(u.unit_id)
	return out


# ── filter_pool ────────────────────────────────────────────────────────────

func _test_filter_none() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.NONE)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled(""))
	if result.size() != pool.size():
		return "expected %d, got %d" % [pool.size(), result.size()]
	return ""

func _test_filter_rarity_passthrough() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.RARITY, RarityType.ULTRA, {"boost": 0.4})
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled(""))
	# RARITY filter does NOT touch the pool; the boost lives in apply_rarity_boost.
	if result.size() != pool.size():
		return "RARITY should pass pool through"
	return ""

func _test_filter_keyword_damage() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.KEYWORD)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled("DAMAGE"))
	# a (DAMAGE), b (DAMAGE+SHIELD) → 2 hits
	var ids: Array = _ids_of(result)
	if ids.size() != 2: return "expected 2, got %s" % str(ids)
	if not ("a" in ids and "b" in ids):
		return "expected [a, b], got %s" % str(ids)
	return ""

func _test_filter_keyword_shield() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.KEYWORD)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled("SHIELD"))
	# b, c → 2 hits
	var ids: Array = _ids_of(result)
	if not ("b" in ids and "c" in ids):
		return "expected [b, c], got %s" % str(ids)
	return ""

func _test_filter_keyword_empty_tag() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.KEYWORD)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled(""))
	if result.size() != pool.size():
		return "empty tag should pass full pool"
	return ""

func _test_filter_keyword_unknown() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.KEYWORD)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled("XYZ_UNKNOWN"))
	if result.size() != pool.size():
		return "unknown tag should pass full pool"
	return ""

func _test_filter_theme_yokai() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.THEME)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled("yokai"))
	var ids: Array = _ids_of(result)
	# a (yokai), d (yokai, fey) → 2 hits
	if not ("a" in ids and "d" in ids):
		return "expected [a, d], got %s" % str(ids)
	if ids.size() != 2:
		return "expected size 2, got %d" % ids.size()
	return ""

func _test_filter_theme_cross_tag() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.THEME)
	# b has ["fey-wild", "fey"] — both "fey-wild" filter and "fey" filter match.
	var result_fey: Array = ShopFilter.filter_pool(pool, e, _make_rolled("fey"))
	var ids_fey: Array = _ids_of(result_fey)
	# b (fey), d (fey) → 2 hits
	if not ("b" in ids_fey and "d" in ids_fey):
		return "expected [b, d] for fey, got %s" % str(ids_fey)
	var result_fw: Array = ShopFilter.filter_pool(pool, e, _make_rolled("fey-wild"))
	var ids_fw: Array = _ids_of(result_fw)
	if not ("b" in ids_fw):
		return "expected b for fey-wild, got %s" % str(ids_fw)
	return ""

func _test_filter_theme_empty_tag() -> String:
	var pool: Array = _make_pool()
	var e := _make_event(FilterMode.THEME)
	var result: Array = ShopFilter.filter_pool(pool, e, _make_rolled(""))
	if result.size() != pool.size():
		return "empty tag should pass full pool"
	return ""

func _test_filter_null_event() -> String:
	var pool: Array = _make_pool()
	var result: Array = ShopFilter.filter_pool(pool, null, _make_rolled(""))
	if result.size() != pool.size():
		return "null event should pass pool"
	return ""


# ── apply_rarity_boost ─────────────────────────────────────────────────────

func _test_boost_none() -> String:
	var base: Array = [0.5, 0.3, 0.15, 0.04, 0.01]
	var e := _make_event(FilterMode.NONE)
	var out: Array = ShopFilter.apply_rarity_boost(base, e)
	for i in range(base.size()):
		if abs(float(out[i]) - float(base[i])) > 0.0001:
			return "odds[%d] changed: %f → %f" % [i, base[i], out[i]]
	return ""

func _test_boost_keyword_passthrough() -> String:
	var base: Array = [0.5, 0.3, 0.15, 0.04, 0.01]
	var e := _make_event(FilterMode.KEYWORD)
	var out: Array = ShopFilter.apply_rarity_boost(base, e)
	for i in range(base.size()):
		if abs(float(out[i]) - float(base[i])) > 0.0001:
			return "KEYWORD should not change odds"
	return ""

func _test_boost_ultra() -> String:
	# Base from LevelManager-ish: level 5 odds = [0.40, 0.35, 0.22, 0.03, 0.00]
	var base: Array = [0.40, 0.35, 0.22, 0.03, 0.00]
	var e := _make_event(FilterMode.RARITY, RarityType.ULTRA, {"boost": 0.40})
	var out: Array = ShopFilter.apply_rarity_boost(base, e)
	# ULTRA share before boost = 0.03; after boost = 0.03 + 0.40 = 0.43 (pre-normalize).
	# Total before normalize = 0.40 + 0.35 + 0.22 + 0.43 + 0.00 = 1.40
	# Normalized: ULTRA = 0.43 / 1.40 ≈ 0.307
	if float(out[RarityType.ULTRA]) <= float(base[RarityType.ULTRA]):
		return "ULTRA share should increase: %f → %f" \
			% [base[RarityType.ULTRA], out[RarityType.ULTRA]]
	# Sanity: every other rarity should be reduced (normalization).
	if float(out[RarityType.COMMON]) >= float(base[RarityType.COMMON]):
		return "COMMON share should decrease after normalization"
	return ""

func _test_boost_sums_to_1() -> String:
	var base: Array = [0.20, 0.30, 0.39, 0.08, 0.03]
	var e := _make_event(FilterMode.RARITY, RarityType.LEGENDARY, {"boost": 0.40})
	var out: Array = ShopFilter.apply_rarity_boost(base, e)
	var total: float = 0.0
	for x in out:
		total += float(x)
	if abs(total - 1.0) > 0.0001:
		return "sum != 1.0, got %f" % total
	return ""

func _test_boost_zero() -> String:
	var base: Array = [0.40, 0.35, 0.22, 0.03, 0.00]
	var e := _make_event(FilterMode.RARITY, RarityType.ULTRA, {"boost": 0.0})
	var out: Array = ShopFilter.apply_rarity_boost(base, e)
	for i in range(base.size()):
		if abs(float(out[i]) - float(base[i])) > 0.0001:
			return "boost=0 should leave odds unchanged at i=%d" % i
	return ""

func _test_boost_invalid_focus() -> String:
	var base: Array = [0.40, 0.35, 0.22, 0.03, 0.00]
	var e := _make_event(FilterMode.RARITY, -1, {"boost": 0.40})
	var out: Array = ShopFilter.apply_rarity_boost(base, e)
	for i in range(base.size()):
		if abs(float(out[i]) - float(base[i])) > 0.0001:
			return "invalid rarity_focus should leave odds unchanged"
	return ""
