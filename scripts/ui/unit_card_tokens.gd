class_name UnitCardTokens
extends RefCounted

const KeywordType := preload("res://scripts/data/keyword_type.gd")
const RarityType  := preload("res://scripts/data/rarity_type.gd")

# ── Backgrounds ───────────────────────────────────────────────────────────────
const BG_PAGE      := Color("#0e0c0a")  # page / board ground
const BG_DEEP      := Color("#111111")  # badge bg, deepest layer
const BG_SURFACE_1 := Color("#141210")  # effects row, deep sections
const BG_SURFACE_2 := Color("#18140f")  # modal, tooltip bg
const BG_ACTION    := Color("#1a1613")  # action section on card
const BG_CARD      := Color("#1e1a17")  # unit card main area
const BG_HEADER    := Color("#221e18")  # card / modal header
const BG_ABILITY   := Color("#18140f")  # ability section (Surface 2)
const BORDER_DEFAULT := Color("#2a2420")
const BORDER_STRONG  := Color("#3a3530")  # tooltip, modal border

# ── Text ──────────────────────────────────────────────────────────────────────
const TEXT_PRIMARY   := Color("#ede6dc")  # names, headlines
const TEXT_SECONDARY := Color("#dddddd")  # ability names
const TEXT_MUTED     := Color("#999999")  # body text, tooltip body
const TEXT_SUBTLE    := Color("#777777")  # ability descriptions
const TEXT_GHOST     := Color("#555555")  # cooldown, divider text
const TEXT_LABEL     := Color("#444444")  # section labels, row nums

# ── Bars ──────────────────────────────────────────────────────────────────────
const HP_PLAYER := Color("#2ed464")
const HP_ENEMY  := Color("#c05050")
const MP_BAR    := Color("#3a78c9")
const MP_BRIGHT := Color("#4a90d9")  # active pill, player label
const CD_BAR_A  := Color("#c87020")
const CD_BAR_B  := Color("#f0a030")

# ── Shield overlay ─────────────────────────────────────────────────────────────
const SHIELD_FILL   := Color(100.0 / 255.0, 180.0 / 255.0, 255.0 / 255.0, 0.38)
const SHIELD_BORDER := Color(140.0 / 255.0, 210.0 / 255.0, 255.0 / 255.0, 0.80)

# ── Keyword colors ─────────────────────────────────────────────────────────────
const KW_COLORS: Dictionary = {
	"DAMAGE":  Color("#e05c5c"),
	"HEAL":    Color("#39e87a"),
	"HEALING": Color("#39e87a"),
	"SHIELD":  Color("#6db8e8"),
	"POISON":  Color("#8bc34a"),
	"BURN":    Color("#ff7043"),
	"SLOW":    Color("#90caf9"),
	"STUN":    Color("#ffca28"),
	"HASTE":   Color("#f48fb1"),
}


static func keyword_color(kw: int) -> Color:
	match kw:
		KeywordType.DAMAGE:  return KW_COLORS["DAMAGE"]
		KeywordType.BURN:    return KW_COLORS["BURN"]
		KeywordType.POISON:  return KW_COLORS["POISON"]
		KeywordType.STUN:    return KW_COLORS["STUN"]
		KeywordType.SLOW:    return KW_COLORS["SLOW"]
		KeywordType.HEALING: return KW_COLORS["HEAL"]
		KeywordType.HASTE:   return KW_COLORS["HASTE"]
		KeywordType.SHIELD:  return KW_COLORS["SHIELD"]
	return Color.WHITE


static func keyword_display_name(kw: int) -> String:
	match kw:
		KeywordType.DAMAGE:  return "DAMAGE"
		KeywordType.BURN:    return "BURN"
		KeywordType.POISON:  return "POISON"
		KeywordType.STUN:    return "STUN"
		KeywordType.SLOW:    return "SLOW"
		KeywordType.HEALING: return "HEAL"
		KeywordType.HASTE:   return "HASTE"
		KeywordType.SHIELD:  return "SHIELD"
	return "?"


static func rarity_text_color(rarity: int) -> Color:
	match rarity:
		RarityType.COMMON:    return Color("#9e9e9e")
		RarityType.UNCOMMON:  return Color("#2edf72")
		RarityType.RARE:      return Color("#4a90d9")
		RarityType.ULTRA:     return Color("#c678e0")
		RarityType.LEGENDARY: return Color("#fff04d")
	return Color("#9e9e9e")


static func rarity_border_color(rarity: int) -> Color:
	# Border und Text teilen sich die gleiche Rarity-Farbe — pflegen wir
	# zentral in rarity_text_color().
	return rarity_text_color(rarity)


static func rarity_name(rarity: int) -> String:
	match rarity:
		RarityType.COMMON:    return "COMMON"
		RarityType.UNCOMMON:  return "UNCOMMON"
		RarityType.RARE:      return "RARE"
		RarityType.ULTRA:     return "ULTRA"
		RarityType.LEGENDARY: return "LEGENDARY"
	return ""


# ── Theme colors (M-Theme-Visuals) ─────────────────────────────────────────
# 12 distinct hues for Phase-5 theme tags. Each color is chosen to match
# the theme's visual vibe (Xianxia=gold, Magical-Girls=pink, etc.) and to
# remain readable on the dark BG_CARD surface.
const THEME_COLORS: Dictionary = {
	"Xianxia":             Color("#d4a647"),  # daoist gold / jade
	"KoreanMurimReturner": Color("#7d4a9e"),  # solo-leveling shadow purple
	"Yokai":               Color("#b03030"),  # oni red
	"Nordic":              Color("#5a8bb3"),  # frost blue
	"Fey":                 Color("#5dbf6e"),  # forest faerie green
	"Roboter":             Color("#7da3b3"),  # chrome cyber gray
	"Piraten":             Color("#8b4513"),  # rum brown
	"MagicalGirls":        Color("#ff80c2"),  # mahou pink
	"Superheroes":         Color("#e87a1f"),  # iron-man orange
	"Fahrzeuge":           Color("#e8c020"),  # taxi yellow
	"Tiere":               Color("#a67050"),  # beast brown
	"Memes":               Color("#bf3bbf"),  # neon meme magenta
}


# Returns the theme's hue or a neutral fallback for unknown themes. Empty
# string → transparent (so card-pip rendering can skip cleanly).
static func theme_color(theme_name: String) -> Color:
	if theme_name.is_empty():
		return Color(0, 0, 0, 0)
	return THEME_COLORS.get(theme_name, Color("#888888"))


# Maps the canonical theme-string (used in UnitData.themes) to a UI-friendly
# display name. KoreanMurimReturner → "KMR" (compact form for small chips),
# MagicalGirls → "Magical-Girls", etc.
static func theme_display_name(theme_name: String) -> String:
	match theme_name:
		"KoreanMurimReturner": return "KMR"
		"MagicalGirls":        return "Magical-Girls"
		"Superheroes":         return "Superhelden"
	return theme_name


# Returns the long-form display name for tooltip use (where space allows
# the full label). Compare to theme_display_name() which favors compact.
static func theme_long_name(theme_name: String) -> String:
	match theme_name:
		"KoreanMurimReturner": return "Korean Murim Returner"
		"MagicalGirls":        return "Magical-Girls"
		"Superheroes":         return "Superhelden"
	return theme_name


# Wraps recognized KEYWORD or KEYWORD(value) tokens in BBCode color tags.
# Surrounding text uses TEXT_SUBTLE. Caller must set bbcode_enabled = true.
static func colorize_ability_text(raw: String) -> String:
	if raw.is_empty():
		return ""
	var regex := RegEx.new()
	regex.compile("(DAMAGE|HEALING|HEAL|SHIELD|POISON|BURN|SLOW|STUN|HASTE)(\\(\\d+\\))?")
	var result    := ""
	var last_end  := 0
	var subtle_hex: String = TEXT_SUBTLE.to_html(false)
	for m in regex.search_all(raw):
		var start := m.get_start()
		if start > last_end:
			result += "[color=#%s]%s[/color]" % [subtle_hex, raw.substr(last_end, start - last_end)]
		var kw_str  := m.get_string(1)
		var val_str := m.get_string(2)
		var col: Color = KW_COLORS.get(kw_str, Color.WHITE)
		result += "[color=#%s]%s%s[/color]" % [col.to_html(false), kw_str, val_str]
		last_end = m.get_end()
	if last_end < raw.length():
		result += "[color=#%s]%s[/color]" % [subtle_hex, raw.substr(last_end)]
	return result
