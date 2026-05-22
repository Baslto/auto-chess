# Run: godot --headless --script res://scripts/tests/test_theme_visuals.gd
#
# Theme-Visuals — validates the UnitCardTokens theme-color palette and
# display-name helpers. All 12 Phase-5 themes must have a distinct color
# entry; cross-loaded units' themes must produce valid colors via
# theme_color() lookup.
extends SceneTree

const UnitCardTokens := preload("res://scripts/ui/unit_card_tokens.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const SmallUnitCardScene := preload("res://scenes/small_unit_card_v2.tscn")
const LargeUnitCardScene := preload("res://scenes/large_unit_card.tscn")

const PHASE5_THEMES: Array = [
	"Xianxia", "KoreanMurimReturner", "Yokai", "Nordic", "Fey",
	"Roboter", "Piraten", "MagicalGirls", "Superheroes",
	"Fahrzeuge", "Tiere", "Memes",
]

# Sample cross-units to verify themes round-trip from .tres → card-color.
const SAMPLE_PATHS: Array = [
	"res://data/units/themes/xianxia/mecha_cultivator.tres",   # Xianxia + Roboter
	"res://data/units/themes/kmr/cure_returner.tres",          # KMR + MagicalGirls
	"res://data/units/themes/yokai/inugami_doge.tres",         # Yokai + Memes
	"res://data/units/themes/fey/beast_druid.tres",            # Fey + Tiere
	"res://data/units/themes/vehicles/drachen_bus.tres",       # Fahrzeuge + Xianxia
	"res://data/units/themes/beasts/wolf.tres",                # Tiere + Nordic
]


func _init() -> void:
	print("\n=== Theme-Visuals Tests ===\n")
	var failed: int = 0
	var total: int = 0
	var tests: Array = [
		["all 12 themes have THEME_COLORS entry",       _test_all_themes_have_color],
		["theme colors are distinct (no duplicates)",   _test_colors_distinct],
		["empty string → transparent color",            _test_empty_theme_transparent],
		["unknown theme → neutral fallback",            _test_unknown_theme_fallback],
		["theme_display_name compact for known",        _test_display_name_compact],
		["theme_long_name for KMR / MG / Superhelden",  _test_long_name],
		["cross-units load with valid theme colors",    _test_cross_units_colors],
		["theme alpha is fully opaque (visible)",       _test_alpha_opaque],
		# Visual Layer 2 — SmallUnitCardV2 theme-pip rendering
		["single-theme unit creates 1 pip",             _test_single_theme_pip],
		["dual-theme cross-unit creates 2 pips",        _test_dual_theme_pips],
		["pip colors match theme palette",              _test_pip_colors_match],
		["clear_display removes theme pips",            _test_clear_removes_pips],
		# Visual Layer 3 — LargeUnitCard tag-row chip rendering
		["LargeUnitCard adds theme chip per theme",     _test_large_card_theme_chips],
	]
	for entry in tests:
		total += 1
		var err: String = entry[1].call()
		if err.is_empty():
			print("  ✓ " + entry[0])
		else:
			failed += 1
			print("  ✗ %s\n      → %s" % [entry[0], err])
	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func _test_all_themes_have_color() -> String:
	for theme_name in PHASE5_THEMES:
		if not UnitCardTokens.THEME_COLORS.has(theme_name):
			return "missing THEME_COLORS entry: %s" % theme_name
		var c: Color = UnitCardTokens.THEME_COLORS[theme_name]
		if c == Color(0, 0, 0, 0):
			return "%s has transparent color (should have hue)" % theme_name
	return ""


func _test_colors_distinct() -> String:
	# Each theme must have a unique hex string — same color for 2 themes
	# would make pip-rendering ambiguous.
	var seen: Dictionary = {}
	for theme_name in PHASE5_THEMES:
		var c: Color = UnitCardTokens.THEME_COLORS[theme_name]
		var hex: String = c.to_html(false)
		if seen.has(hex):
			return "%s and %s share color %s" % [seen[hex], theme_name, hex]
		seen[hex] = theme_name
	return ""


func _test_empty_theme_transparent() -> String:
	var c: Color = UnitCardTokens.theme_color("")
	if c.a != 0.0:
		return "empty theme has alpha %f, expected 0.0" % c.a
	return ""


func _test_unknown_theme_fallback() -> String:
	var c: Color = UnitCardTokens.theme_color("UnknownThemeXYZ")
	if c.a == 0.0:
		return "unknown theme is transparent (should fall back to neutral)"
	# Should be a visible gray, not the same as any Phase-5 theme.
	for known_theme in PHASE5_THEMES:
		if c == UnitCardTokens.THEME_COLORS[known_theme]:
			return "fallback equals known theme '%s'" % known_theme
	return ""


func _test_display_name_compact() -> String:
	# Canonical → compact display:
	var pairs: Dictionary = {
		"KoreanMurimReturner": "KMR",
		"MagicalGirls":        "Magical-Girls",
		"Superheroes":         "Superhelden",
		"Xianxia":             "Xianxia",   # passes through
		"Yokai":               "Yokai",
	}
	for canonical in pairs.keys():
		var got: String = UnitCardTokens.theme_display_name(canonical)
		if got != pairs[canonical]:
			return "%s → '%s', expected '%s'" % [canonical, got, pairs[canonical]]
	return ""


func _test_long_name() -> String:
	var pairs: Dictionary = {
		"KoreanMurimReturner": "Korean Murim Returner",
		"MagicalGirls":        "Magical-Girls",
		"Superheroes":         "Superhelden",
		"Xianxia":             "Xianxia",
	}
	for canonical in pairs.keys():
		var got: String = UnitCardTokens.theme_long_name(canonical)
		if got != pairs[canonical]:
			return "%s long → '%s', expected '%s'" % [canonical, got, pairs[canonical]]
	return ""


func _test_cross_units_colors() -> String:
	# Each sample cross-unit's themes must yield non-transparent colors.
	for path in SAMPLE_PATHS:
		var u := load(path) as UnitData
		if u == null:
			return "load failed: %s" % path
		if u.themes.size() < 2:
			return "%s expected ≥2 themes, got %d" % [u.unit_id, u.themes.size()]
		for theme_name in u.themes:
			var c: Color = UnitCardTokens.theme_color(theme_name)
			if c.a == 0.0:
				return "%s theme '%s' has transparent color" % [u.unit_id, theme_name]
	return ""


func _test_alpha_opaque() -> String:
	# Theme colors must be fully opaque so pips/borders render visibly.
	for theme_name in PHASE5_THEMES:
		var c: Color = UnitCardTokens.THEME_COLORS[theme_name]
		if c.a < 0.99:
			return "%s alpha = %f (should be ~1.0)" % [theme_name, c.a]
	return ""


# ── Layer 2 — SmallUnitCardV2 pip rendering ───────────────────────────────

# Instantiates a card in the running SceneTree, calls setup() with the unit,
# and lets the deferred _apply_setup() fire (via `ready.connect`). Returns
# the instantiated card.
func _spawn_card(unit: UnitData):
	# In SceneTree-based tests, `_ready()` does NOT fire synchronously after
	# add_child — it's deferred to the next process frame. We force it here
	# via NOTIFICATION_READY so @onready vars resolve before setup().
	var card = SmallUnitCardScene.instantiate()
	root.add_child(card)
	# Trigger _ready on the card and all its descendants so @onready vars resolve.
	_force_ready(card)
	card.setup(unit, false, 1, 0, 0, 0)
	return card


# Recursively send NOTIFICATION_READY to a node and its children (children
# first, matching Godot's natural ready-order). Only sends if not already
# ready — repeated calls are a no-op.
func _force_ready(node: Node) -> void:
	for child in node.get_children():
		_force_ready(child)
	if not node.is_node_ready():
		node.notification(Node.NOTIFICATION_READY)


func _test_single_theme_pip() -> String:
	var u := load("res://data/units/themes/xianxia/tie_yi.tres") as UnitData
	if u == null:
		return "tie_yi.tres failed to load"
	var card = _spawn_card(u)
	if card._theme_pip_count() != 1:
		var got: int = card._theme_pip_count()
		card.queue_free()
		return "Tie Yi expected 1 pip, got %d" % got
	card.queue_free()
	return ""


func _test_dual_theme_pips() -> String:
	var u := load("res://data/units/themes/xianxia/mecha_cultivator.tres") as UnitData
	if u == null:
		return "mecha_cultivator.tres failed to load"
	var card = _spawn_card(u)
	if card._theme_pip_count() != 2:
		var got: int = card._theme_pip_count()
		card.queue_free()
		return "Mecha-Cultivator expected 2 pips, got %d" % got
	card.queue_free()
	return ""


func _test_pip_colors_match() -> String:
	# Cure Returner is KMR + MagicalGirls. Pips must match THEME_COLORS exactly.
	var u := load("res://data/units/themes/kmr/cure_returner.tres") as UnitData
	if u == null:
		return "cure_returner.tres failed to load"
	var card = _spawn_card(u)
	var pips: Array = card._theme_row.get_children()
	if pips.size() != 2:
		card.queue_free()
		return "expected 2 pips, got %d" % pips.size()
	# Order matches u.themes order (KMR first per .tres, then MagicalGirls).
	var expected_a: Color = UnitCardTokens.THEME_COLORS["KoreanMurimReturner"]
	var expected_b: Color = UnitCardTokens.THEME_COLORS["MagicalGirls"]
	var pip_a: ColorRect = pips[0]
	var pip_b: ColorRect = pips[1]
	if pip_a.color != expected_a:
		card.queue_free()
		return "pip[0] color mismatch: %s vs %s" \
				% [pip_a.color.to_html(false), expected_a.to_html(false)]
	if pip_b.color != expected_b:
		card.queue_free()
		return "pip[1] color mismatch: %s vs %s" \
				% [pip_b.color.to_html(false), expected_b.to_html(false)]
	card.queue_free()
	return ""


func _test_clear_removes_pips() -> String:
	var u := load("res://data/units/themes/xianxia/mecha_cultivator.tres") as UnitData
	var card = _spawn_card(u)
	if card._theme_pip_count() == 0:
		card.queue_free()
		return "setup failed to create pips before clear"
	card.clear_display()
	# After clear_display, pips should be removed (queue_free is deferred,
	# but get_child_count drops immediately on remove_child).
	if card._theme_row.get_child_count() != 0:
		var n: int = card._theme_row.get_child_count()
		card.queue_free()
		return "after clear_display, %d pip(s) remain" % n
	card.queue_free()
	return ""


# ── Layer 3 — LargeUnitCard tag-row theme chips ───────────────────────────

func _test_large_card_theme_chips() -> String:
	# Mecha-Cultivator has 2 themes (Xianxia + Roboter). The tag row should
	# contain: rarity-badge + role-chip + (maybe range-chip) + target-mode-chip
	# + 2 theme-chips. The theme-chip count is what we validate.
	var u := load("res://data/units/themes/xianxia/mecha_cultivator.tres") as UnitData
	var card = LargeUnitCardScene.instantiate()
	root.add_child(card)
	_force_ready(card)
	card.setup(u, false, 1, 0, 0, 0)
	# Theme chips are the rightmost in the tag row. We check that AT LEAST
	# 2 chips with theme-color exist (Mecha-Cultivator = 2 themes).
	var theme_color_xianxia: Color = UnitCardTokens.theme_color("Xianxia")
	var theme_color_robots: Color = UnitCardTokens.theme_color("Roboter")
	var found_xianxia: bool = false
	var found_robots: bool = false
	for child in card._tag_row.get_children():
		if not (child is PanelContainer):
			continue
		var panel := child as PanelContainer
		var sb := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb == null:
			continue
		# Border color carries theme hue with 0.25 alpha — compare rgb only.
		var bc: Color = sb.border_color
		if _color_rgb_eq(bc, theme_color_xianxia):
			found_xianxia = true
		if _color_rgb_eq(bc, theme_color_robots):
			found_robots = true
	card.queue_free()
	if not found_xianxia:
		return "Xianxia theme chip missing in tag-row"
	if not found_robots:
		return "Roboter theme chip missing in tag-row"
	return ""


func _color_rgb_eq(a: Color, b: Color, eps: float = 0.01) -> bool:
	return abs(a.r - b.r) < eps and abs(a.g - b.g) < eps and abs(a.b - b.b) < eps
