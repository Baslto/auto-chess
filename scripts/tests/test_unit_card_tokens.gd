extends SceneTree

const UnitCardTokens := preload("res://scripts/ui/unit_card_tokens.gd")
const KeywordType    := preload("res://scripts/data/keyword_type.gd")
const RarityType     := preload("res://scripts/data/rarity_type.gd")

var _failed := false


func _run(name: String, err: String) -> void:
	if err == "":
		print("OK  " + name)
	else:
		printerr("FAIL  " + name + ": " + err)
		_failed = true


func _check(cond: bool, msg: String) -> String:
	return "" if cond else msg


func _init() -> void:
	_run("KW_COLORS has 9 entries",
		_check(UnitCardTokens.KW_COLORS.size() == 9,
			"expected 9, got %d" % UnitCardTokens.KW_COLORS.size()))

	_run("KW_COLORS contains all keyword strings",
		_check(
			UnitCardTokens.KW_COLORS.has("DAMAGE") and
			UnitCardTokens.KW_COLORS.has("HEAL") and
			UnitCardTokens.KW_COLORS.has("HEALING") and
			UnitCardTokens.KW_COLORS.has("SHIELD") and
			UnitCardTokens.KW_COLORS.has("POISON") and
			UnitCardTokens.KW_COLORS.has("BURN") and
			UnitCardTokens.KW_COLORS.has("SLOW") and
			UnitCardTokens.KW_COLORS.has("STUN") and
			UnitCardTokens.KW_COLORS.has("HASTE"),
			"one or more keys missing"))

	_run("HEAL and HEALING share the same color",
		_check(UnitCardTokens.KW_COLORS["HEAL"] == UnitCardTokens.KW_COLORS["HEALING"],
			"colors differ"))

	_run("rarity_text_color LEGENDARY is gold (#f0c040)",
		_check(UnitCardTokens.rarity_text_color(RarityType.LEGENDARY).to_html(false) == "f0c040",
			"got " + UnitCardTokens.rarity_text_color(RarityType.LEGENDARY).to_html(false)))

	_run("rarity_border_color RARE is dark blue (#2d5a8e)",
		_check(UnitCardTokens.rarity_border_color(RarityType.RARE).to_html(false) == "2d5a8e",
			"got " + UnitCardTokens.rarity_border_color(RarityType.RARE).to_html(false)))

	_run("keyword_color DAMAGE matches KW_COLORS[DAMAGE]",
		_check(UnitCardTokens.keyword_color(KeywordType.DAMAGE) == UnitCardTokens.KW_COLORS["DAMAGE"],
			"mismatch"))

	_run("keyword_color HEALING matches KW_COLORS[HEAL]",
		_check(UnitCardTokens.keyword_color(KeywordType.HEALING) == UnitCardTokens.KW_COLORS["HEAL"],
			"mismatch"))

	_run("colorize_ability_text: empty string returns empty",
		_check(UnitCardTokens.colorize_ability_text("") == "", "not empty"))

	var colored_burn := UnitCardTokens.colorize_ability_text("deals BURN(3) to attacker")
	_run("colorize wraps BURN(3) in color tag",
		_check(colored_burn.contains("[color=#ff7043]BURN(3)[/color]"),
			"not found in: " + colored_burn))

	_run("colorize wraps surrounding text in muted gray",
		_check(colored_burn.contains("[color=#777777]") ,
			"no gray wrapper found"))

	var colored_dmg := UnitCardTokens.colorize_ability_text("DAMAGE")
	_run("colorize bare DAMAGE keyword",
		_check(colored_dmg.contains("[color=#e05c5c]DAMAGE[/color]"),
			"not found in: " + colored_dmg))

	var colored_heal := UnitCardTokens.colorize_ability_text("HEAL(35) and HEALING(10)")
	_run("colorize matches both HEAL and HEALING tokens",
		_check(colored_heal.contains("HEAL(35)") and colored_heal.contains("HEALING(10)"),
			"missing token in: " + colored_heal))

	var plain := UnitCardTokens.colorize_ability_text("just some text")
	_run("colorize plain text wraps fully in muted gray",
		_check(plain == "[color=#777777]just some text[/color]",
			"got: " + plain))

	if _failed:
		quit(1)
	else:
		print("All tests passed.")
		quit(0)
