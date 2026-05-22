class_name LargeUnitCard
extends VBoxContainer

const UnitCardTokens   := preload("res://scripts/ui/unit_card_tokens.gd")
const KeywordChip      := preload("res://scripts/ui/keyword_chip.gd")
const KeywordChipScene := preload("res://scenes/keyword_chip.tscn")
const UnitData         := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger   := preload("res://scripts/data/ability_trigger.gd")
const TooltipBuilder   := preload("res://scripts/ui/tooltip_builder.gd")
const RoleType         := preload("res://scripts/data/role_type.gd")
const TargetMode       := preload("res://scripts/data/target_mode.gd")
const KeywordType      := preload("res://scripts/data/keyword_type.gd")
const LevelRewardEntry := preload("res://scripts/data/level_reward_entry.gd")
const LevelReward      := preload("res://scripts/data/unit_level_data.gd")

@onready var _header:          PanelContainer = $Header
@onready var _name_label:      Label          = $Header/Margin/HBox/HeaderLeft/NameLabel
@onready var _rarity_badge:    Label          = $Header/Margin/HBox/HeaderLeft/TagRow/RarityBadge
@onready var _tag_row:         FlowContainer  = $Header/Margin/HBox/HeaderLeft/TagRow
@onready var _level_badge:     Label          = $Header/Margin/HBox/LevelBadge
@onready var _hp_bar:          Control        = $HpBar
@onready var _hp_fill:         ColorRect      = $HpBar/HpFill
@onready var _shield_overlay:  ColorRect      = $HpBar/ShieldOverlay
@onready var _hp_value:        Label          = $HpBar/HpValue
@onready var _mp_bar:          Control        = $MpBar
@onready var _mp_fill:         ColorRect      = $MpBar/MpFill
@onready var _mp_value:        Label          = $MpBar/MpValue
@onready var _cd_fill:         TextureRect    = $CdBar/CdFill
@onready var _action_label:    Label          = $ActionSection/Margin/Content/ActionHeader/ActionLabel
@onready var _cooldown_label:  Label          = $ActionSection/Margin/Content/ActionHeader/CooldownLabel
@onready var _action_chips:    HBoxContainer  = $ActionSection/Margin/Content/ActionChips
@onready var _ability_section: VBoxContainer  = $AbilitySection
@onready var _passive_row:     VBoxContainer  = $AbilitySection/Margin/Content/PassiveRow
@onready var _passive_name:    Label          = $AbilitySection/Margin/Content/PassiveRow/PassiveHeader/PassiveName
@onready var _passive_text:    RichTextLabel  = $AbilitySection/Margin/Content/PassiveRow/PassiveText
@onready var _active_row:      VBoxContainer  = $AbilitySection/Margin/Content/ActiveRow
@onready var _active_name:     Label          = $AbilitySection/Margin/Content/ActiveRow/ActiveHeader/ActiveName
@onready var _mana_cost_label: Label          = $AbilitySection/Margin/Content/ActiveRow/ActiveHeader/ManaCost
@onready var _active_text:     RichTextLabel  = $AbilitySection/Margin/Content/ActiveRow/ActiveText

var _unit_data:   UnitData     = null
var _is_enemy:    bool         = false
var _level:       int          = 1
var _iid:         int          = -1
var _xp_in_level: int          = -1
var _xp_to_next:  int          = -1
var _hp_cur:      int          = 0
var _hp_max:      int          = 1
var _shield_val:  int          = 0
var _bg_sb:       StyleBoxFlat = null
# When false, level rewards are shown in a hover popup attached to the level
# badge instead of inline at the bottom of the card. Used by ShopSlot to keep
# the always-visible shop card compact.
var _level_rewards_inline: bool = true
var _level_popup: PanelContainer = null
var _level_popup_layer: CanvasLayer = null


func setup(unit_data: UnitData, is_enemy: bool, level: int = 1,
		iid: int = -1, xp_in: int = -1, xp_next: int = -1,
		level_rewards_inline: bool = true) -> void:
	_unit_data   = unit_data
	_is_enemy    = is_enemy
	_level       = level
	_iid         = iid
	_xp_in_level = xp_in
	_xp_to_next  = xp_next
	_level_rewards_inline = level_rewards_inline
	if unit_data == null:
		return
	if _name_label != null:
		_apply_setup()
	else:
		if not ready.is_connected(_apply_setup):
			ready.connect(_apply_setup, CONNECT_ONE_SHOT)


func _apply_setup() -> void:
	if _unit_data == null or _name_label == null:
		return
	_apply_styles()
	_name_label.text   = _unit_data.display_name
	_rarity_badge.text = UnitCardTokens.rarity_name(_unit_data.rarity)
	_level_badge.text  = "Lv.%d" % _level
	set_hp(_unit_data.max_hp, _unit_data.max_hp)
	set_mana(0, _unit_data.mana_cost)
	set_shield(0)
	set_cooldown_progress(0.0)
	_setup_cd_gradient()
	_build_tag_row()
	_build_stats_section()
	_build_action_section()
	_build_ability_section()
	_build_level_section()


# ── Bar updates (same API as SmallUnitCard) ───────────────────────────────────

func set_hp(current: int, max_hp: int) -> void:
	_hp_cur = current
	_hp_max = maxi(max_hp, 1)
	if _hp_fill == null:
		return
	var ratio := float(_hp_cur) / float(_hp_max)
	_hp_fill.anchor_left   = 0.0
	_hp_fill.anchor_right  = ratio
	_hp_fill.anchor_top    = 0.0
	_hp_fill.anchor_bottom = 1.0
	_hp_fill.offset_left   = 0.0
	_hp_fill.offset_right  = 0.0
	_hp_fill.offset_top    = 0.0
	_hp_fill.offset_bottom = 0.0
	_hp_fill.color = UnitCardTokens.HP_ENEMY if _is_enemy else UnitCardTokens.HP_PLAYER
	_update_hp_text()
	_update_shield_overlay()


func set_shield(value: int) -> void:
	_shield_val = value
	if _shield_overlay == null:
		return
	_shield_overlay.visible = value > 0
	_update_hp_text()
	_update_shield_overlay()


func set_mana(current: int, cost: int) -> void:
	if _mp_bar == null:
		return
	_mp_bar.visible = cost > 0
	if cost <= 0:
		return
	var ratio := float(clampi(current, 0, cost)) / float(cost)
	_mp_fill.anchor_left   = 0.0
	_mp_fill.anchor_right  = ratio
	_mp_fill.anchor_top    = 0.0
	_mp_fill.anchor_bottom = 1.0
	_mp_fill.offset_left   = 0.0
	_mp_fill.offset_right  = 0.0
	_mp_fill.offset_top    = 0.0
	_mp_fill.offset_bottom = 0.0
	_mp_value.text = "%d/%d" % [current, cost]


func set_cooldown_progress(ratio: float) -> void:
	if _cd_fill == null:
		return
	var r := clampf(ratio, 0.0, 1.0)
	_cd_fill.anchor_left   = 0.0
	_cd_fill.anchor_right  = r
	_cd_fill.anchor_top    = 0.0
	_cd_fill.anchor_bottom = 1.0
	_cd_fill.offset_left   = 0.0
	_cd_fill.offset_right  = 0.0
	_cd_fill.offset_top    = 0.0
	_cd_fill.offset_bottom = 0.0


func set_burn_stacks(_n: int) -> void: pass
func set_poison_stacks(_n: int) -> void: pass
func set_stun_remaining(_ticks: int) -> void: pass
func set_slow_active(_active: bool) -> void: pass


# ── Internal ──────────────────────────────────────────────────────────────────

func _ready() -> void:
	_bg_sb = StyleBoxFlat.new()
	_bg_sb.bg_color = UnitCardTokens.BG_CARD

	var header_bg := StyleBoxFlat.new()
	header_bg.bg_color = UnitCardTokens.BG_HEADER
	header_bg.border_width_bottom = 2
	header_bg.border_color = UnitCardTokens.BORDER_DEFAULT
	_header.add_theme_stylebox_override("panel", header_bg)

	var action_bg := StyleBoxFlat.new()
	action_bg.bg_color = UnitCardTokens.BG_ACTION
	$ActionSection.add_theme_stylebox_override("panel", action_bg)

	var ability_bg := StyleBoxFlat.new()
	ability_bg.bg_color = UnitCardTokens.BG_ABILITY
	_ability_section.add_theme_stylebox_override("panel", ability_bg)

	_level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if _bg_sb != null:
		draw_style_box(_bg_sb, Rect2(Vector2.ZERO, size))


func _apply_styles() -> void:
	if _unit_data == null:
		return
	var text_col   := UnitCardTokens.rarity_text_color(_unit_data.rarity)
	var border_col := UnitCardTokens.rarity_border_color(_unit_data.rarity)
	_rarity_badge.add_theme_color_override("font_color", text_col)
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color             = Color(text_col.r, text_col.g, text_col.b, 0.125)
	badge_sb.border_width_left    = 1
	badge_sb.border_width_top     = 1
	badge_sb.border_width_right   = 1
	badge_sb.border_width_bottom  = 1
	badge_sb.border_color         = Color(text_col.r, text_col.g, text_col.b, 0.267)
	badge_sb.corner_radius_top_left     = 3
	badge_sb.corner_radius_top_right    = 3
	badge_sb.corner_radius_bottom_left  = 3
	badge_sb.corner_radius_bottom_right = 3
	badge_sb.content_margin_left   = 7
	badge_sb.content_margin_right  = 7
	badge_sb.content_margin_top    = 2
	badge_sb.content_margin_bottom = 2
	_rarity_badge.add_theme_stylebox_override("normal", badge_sb)
	_level_badge.add_theme_color_override("font_color", text_col)
	var header_sb := _header.get_theme_stylebox("panel") as StyleBoxFlat
	if header_sb != null:
		header_sb.border_color = Color(border_col.r, border_col.g, border_col.b, 0.3)


func _build_tag_row() -> void:
	for child in _tag_row.get_children():
		if child != _rarity_badge:
			child.queue_free()
	if _unit_data == null:
		return
	_add_meta_chip(_tag_row, _role_display_name(_unit_data.role), UnitCardTokens.TEXT_SUBTLE)
	if _unit_data.attack_range > 1:
		_add_meta_chip(_tag_row, "Range %d" % _unit_data.attack_range, UnitCardTokens.TEXT_GHOST)
	_add_meta_chip(_tag_row, _target_mode_display_name(_unit_data.target_mode), UnitCardTokens.TEXT_GHOST)
	# Theme-Chips (M-Theme-Visuals) — one colored chip per theme tag, using
	# the theme's THEME_COLORS hue. Cross-units show 2 chips side-by-side.
	for theme_name_v in _unit_data.themes:
		var theme_name: String = String(theme_name_v)
		_add_meta_chip(_tag_row,
				UnitCardTokens.theme_display_name(theme_name),
				UnitCardTokens.theme_color(theme_name))


func _add_meta_chip(parent: FlowContainer, label_text: String, chip_color: Color) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color             = Color(chip_color.r, chip_color.g, chip_color.b, 0.08)
	sb.border_width_left    = 1
	sb.border_width_top     = 1
	sb.border_width_right   = 1
	sb.border_width_bottom  = 1
	sb.border_color         = Color(chip_color.r, chip_color.g, chip_color.b, 0.25)
	sb.corner_radius_top_left     = 3
	sb.corner_radius_top_right    = 3
	sb.corner_radius_bottom_left  = 3
	sb.corner_radius_bottom_right = 3
	sb.content_margin_left   = 7
	sb.content_margin_right  = 7
	sb.content_margin_top    = 2
	sb.content_margin_bottom = 2
	panel.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", chip_color)
	panel.add_child(lbl)
	parent.add_child(panel)


static func _role_display_name(role: int) -> String:
	match role:
		RoleType.TANK:     return "+Tank"
		RoleType.FIGHTER:  return "+Fighter"
		RoleType.CARRY:    return "+Carry"
		RoleType.SUPPORT:  return "+Support"
		RoleType.ASSASSIN: return "+Assassin"
	return ""


static func _target_mode_display_name(mode: int) -> String:
	match mode:
		TargetMode.HIGHEST_THREAT: return "→ Threat"
		TargetMode.LOWEST_THREAT:  return "→ Weak"
		TargetMode.LOWEST_HP:      return "→ Low HP"
		TargetMode.NEAREST:        return "→ Nearest"
	return ""


func _build_stats_section() -> void:
	for child in get_children():
		if child.has_meta("dyn_stats"):
			child.queue_free()
	if _unit_data == null:
		return
	var text: String = _build_stats_text()
	if text.is_empty():
		return

	var section := PanelContainer.new()
	section.set_meta("dyn_stats", true)
	section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UnitCardTokens.BG_ACTION
	section.add_theme_stylebox_override("panel", sb)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	section.add_child(margin)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", UnitCardTokens.TEXT_MUTED)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	margin.add_child(lbl)

	add_child(section)
	var action_section: Node = get_node_or_null("ActionSection")
	if action_section != null:
		move_child(section, action_section.get_index())


func _build_stats_text() -> String:
	var crit_parts: PackedStringArray = []
	if _unit_data.crit_chance > 0:
		crit_parts.append("%d%%" % _unit_data.crit_chance)
	if _unit_data.crit_chance_while_hasted > 0:
		crit_parts.append("+%d%% (Hasted)" % _unit_data.crit_chance_while_hasted)
	if _unit_data.crit_chance_while_shielded > 0:
		crit_parts.append("+%d%% (Shielded)" % _unit_data.crit_chance_while_shielded)
	var line: String = ""
	if not crit_parts.is_empty():
		line = "Crit: " + ", ".join(crit_parts)
	if _unit_data.crit_damage_pct != 200:
		var dmg_part: String = "Crit-DMG ×%.2f" % (float(_unit_data.crit_damage_pct) / 100.0)
		if line.is_empty():
			line = dmg_part
		else:
			line += " · " + dmg_part
	return line


func _build_action_section() -> void:
	var content: VBoxContainer = $ActionSection/Margin/Content
	for child in content.get_children():
		if child.has_meta("dyn_action"):
			child.queue_free()
	_action_chips.visible = false

	if _unit_data == null:
		return

	_action_label.text = "[ACTION]"
	_action_label.add_theme_color_override("font_color", UnitCardTokens.TEXT_MUTED)
	_action_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	var header: HBoxContainer = $ActionSection/Margin/Content/ActionHeader
	var name_lbl: Label = header.get_node_or_null("ActionName")
	if name_lbl == null:
		name_lbl = Label.new()
		name_lbl.name = "ActionName"
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 11)
		header.add_child(name_lbl)
		header.move_child(name_lbl, _action_label.get_index() + 1)
	name_lbl.text = "Action"

	var cd_str := "%.1fs" % (float(_unit_data.effective_cooldown_ticks()) / 20.0)
	_cooldown_label.text = "⏱ " + cd_str

	var text := RichTextLabel.new()
	text.set_meta("dyn_action", true)
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(200, 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override("normal_font_size", 13)
	text.add_theme_font_size_override("bold_font_size", 13)
	text.text = UnitCardTokens.colorize_ability_text(_build_action_description())
	content.add_child(text)


func _build_action_description() -> String:
	if _unit_data == null or _unit_data.keywords.is_empty():
		return ""
	var parts: PackedStringArray = []
	for kw: int in _unit_data.keywords:
		var kw_name: String = UnitCardTokens.keyword_display_name(kw)
		var val_str: String
		if kw == KeywordType.DAMAGE and _unit_data.damage_from_caster_stat != "" \
				and _unit_data.damage_scale_percent > 0:
			var scale_str: String = "%d%% %s" % [_unit_data.damage_scale_percent,
					_short_stat_label(_unit_data.damage_from_caster_stat)]
			var flat_d: int = int(_unit_data.keyword_values.get(kw, 0))
			if flat_d > 0:
				val_str = "%d + %s" % [flat_d, scale_str]
			else:
				val_str = scale_str
		else:
			val_str = str(int(_unit_data.keyword_values.get(kw, 0)))
		parts.append("%s(%s)" % [kw_name, val_str])
	var s: String = " + ".join(parts)
	if _unit_data.action_targets > 1:
		s += " auf %d Ziele" % _unit_data.action_targets
	return s


static func _short_stat_label(stat: String) -> String:
	match stat:
		"max_hp":              return "HP"
		"shield_current":      return "Shield"
		"hp_current":          return "HP"
		"mana_current":        return "Mana"
		"damage":              return "DMG"
	return stat


func _build_ability_section() -> void:
	# Static rows from the .tscn are hidden — every ability is rendered as a
	# dynamically generated row so we can also surface locked future unlocks.
	_passive_row.visible = false
	_active_row.visible = false

	var content: VBoxContainer = $AbilitySection/Margin/Content
	for child in content.get_children():
		if child.has_meta("dyn_ability"):
			child.queue_free()

	var slots: Array = _collect_ability_slots()
	_ability_section.visible = not slots.is_empty()
	for slot in slots:
		var row: VBoxContainer = _make_ability_row(slot)
		row.set_meta("dyn_ability", true)
		content.add_child(row)


# Collects every ability slot the unit will ever have, sorted by unlock level.
# Base passive/active/extra_passives are level 1. ABILITY_UNLOCK and
# EXTRA_PASSIVE_UNLOCK level_rewards contribute slots at their respective level.
func _collect_ability_slots() -> Array:
	# Build candidate lists for the two "main" slots (passive + active) and a
	# separate list of additive extra passives. Multiple ABILITY_UNLOCKs of the
	# same kind are collapsed at the end so the player sees one row per slot.
	var main_passive_candidates: Array = []
	var main_active_candidates: Array = []
	var extra_slots: Array = []

	if not _unit_data.passive_effects.is_empty():
		main_passive_candidates.append({
			"unlock_level":  1,
			"trigger":       _unit_data.passive_trigger,
			"trigger_param": _unit_data.passive_trigger_param,
			"effects":       _unit_data.passive_effects,
			"mana_cost":     0,
			"kind":          "PASSIVE",
		})
	if not _unit_data.active_effects.is_empty():
		main_active_candidates.append({
			"unlock_level":  1,
			"trigger":       AbilityTrigger.MANA_FULL,
			"trigger_param": 0.0,
			"effects":       _unit_data.active_effects,
			"mana_cost":     _unit_data.mana_cost,
			"kind":          "ACTIVE",
		})
	for pd in _unit_data.extra_passives:
		if pd == null:
			continue
		extra_slots.append({
			"kind":          "PASSIVE",
			"unlock_level":  1,
			"trigger":       pd.trigger,
			"trigger_param": pd.trigger_param,
			"effects":       pd.effects,
			"mana_cost":     0,
		})
	for entry in _unit_data.level_rewards:
		if entry == null:
			continue
		for r in entry.rewards:
			if r == null:
				continue
			match r.type:
				"ABILITY_UNLOCK":
					var is_active: bool = r.ability_is_active
					var cand := {
						"unlock_level":  entry.level,
						"trigger":       AbilityTrigger.MANA_FULL if is_active \
								else r.ability_trigger,
						"trigger_param": r.ability_trigger_param,
						"effects":       r.ability_effects,
						"mana_cost":     _unit_data.mana_cost if is_active else 0,
						"kind":          "ACTIVE" if is_active else "PASSIVE",
					}
					if is_active:
						main_active_candidates.append(cand)
					else:
						main_passive_candidates.append(cand)
				"EXTRA_PASSIVE_UNLOCK":
					extra_slots.append({
						"kind":          "PASSIVE",
						"unlock_level":  entry.level,
						"trigger":       r.ability_trigger,
						"trigger_param": r.ability_trigger_param,
						"effects":       r.ability_effects,
						"mana_cost":     0,
					})

	# Collapse the main passive/active to a single slot each. ABILITY_UNLOCK
	# replaces the prior version in the engine, so we keep the earliest
	# unlock_level (when the player first gets the ability) and the effects
	# from the latest unlock at or below _level — or the earliest candidate if
	# the player hasn't reached any of them yet.
	var slots: Array = []
	var collapsed_passive: Dictionary = _collapse_main_slot(main_passive_candidates)
	if not collapsed_passive.is_empty():
		# Use effective passive_effects when the slot is currently active so
		# ABILITY_UPGRADE deltas applied at later levels are visible.
		if _level >= int(collapsed_passive["unlock_level"]) \
				and not _unit_data.passive_effects.is_empty():
			collapsed_passive["effects"] = _unit_data.passive_effects
		slots.append(collapsed_passive)
	var collapsed_active: Dictionary = _collapse_main_slot(main_active_candidates)
	if not collapsed_active.is_empty():
		if _level >= int(collapsed_active["unlock_level"]) \
				and not _unit_data.active_effects.is_empty():
			collapsed_active["effects"] = _unit_data.active_effects
		slots.append(collapsed_active)
	for s in extra_slots:
		slots.append(s)
	slots.sort_custom(func(a, b):
		if a["unlock_level"] != b["unlock_level"]:
			return a["unlock_level"] < b["unlock_level"]
		return a["kind"] < b["kind"])
	return slots


# Picks one slot dict from a list of ABILITY_UNLOCK candidates of the same
# kind (passive or active). Each ABILITY_UNLOCK replaces the previous one in
# the engine, so we surface a single row:
# - unlock_level = earliest candidate (when the player first gets the ability)
# - effects/trigger = candidate that's currently active for the player —
#   the latest unlock_level <= _level, or the earliest candidate when the
#   player hasn't reached any unlock yet (preview of the next thing).
func _collapse_main_slot(candidates: Array) -> Dictionary:
	if candidates.is_empty():
		return {}
	var sorted: Array = candidates.duplicate()
	sorted.sort_custom(func(a, b): return int(a["unlock_level"]) < int(b["unlock_level"]))
	var chosen: Dictionary = sorted[0]
	for c in sorted:
		if int(c["unlock_level"]) <= _level:
			chosen = c
	var earliest: int = int(sorted[0]["unlock_level"])
	var out: Dictionary = chosen.duplicate()
	out["unlock_level"] = earliest
	return out


func _make_ability_row(slot: Dictionary) -> VBoxContainer:
	var unlock_level: int = int(slot["unlock_level"])
	var locked: bool = unlock_level > _level
	var kind: String = slot["kind"]

	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 4)
	row.add_child(header)

	var pill := Label.new()
	pill.text = "[%s]" % kind
	pill.add_theme_font_size_override("font_size", 11)
	if kind == "ACTIVE":
		pill.add_theme_color_override("font_color", UnitCardTokens.MP_BRIGHT)
	else:
		pill.add_theme_color_override("font_color", UnitCardTokens.TEXT_MUTED)
	header.add_child(pill)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.text = kind.capitalize()
	header.add_child(name_lbl)

	if locked:
		var lock_lbl := Label.new()
		lock_lbl.text = "🔒 Lv %d" % unlock_level
		lock_lbl.add_theme_font_size_override("font_size", 11)
		lock_lbl.add_theme_color_override("font_color", UnitCardTokens.TEXT_GHOST)
		header.add_child(lock_lbl)
	elif kind == "ACTIVE" and int(slot["mana_cost"]) > 0:
		var mana_lbl := Label.new()
		mana_lbl.text = "%d MP" % int(slot["mana_cost"])
		mana_lbl.add_theme_font_size_override("font_size", 11)
		mana_lbl.modulate = UnitCardTokens.MP_BAR
		header.add_child(mana_lbl)

	# RichTextLabel.fit_content needs a constrained width to compute its height
	# correctly; without custom_minimum_size.x the min-size query can return a
	# runaway height during initial layout (tooltip popup shows up screen-tall).
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(200, 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override("normal_font_size", 13)
	text.add_theme_font_size_override("bold_font_size", 13)
	text.text = UnitCardTokens.colorize_ability_text(
		TooltipBuilder.ability_description(
			int(slot["trigger"]), float(slot["trigger_param"]), slot["effects"]))
	row.add_child(text)

	if locked:
		row.modulate = Color(1.0, 1.0, 1.0, 0.45)
	return row


func _build_level_section() -> void:
	for child in get_children():
		if child.has_meta("dyn_level"):
			child.queue_free()
	_teardown_level_popup()
	if _unit_data == null:
		return

	# Show every reward — including ability unlocks/upgrades — so the level
	# tooltip is a complete progression list with no missing levels.
	var stat_rewards: Array = []
	for entry: LevelRewardEntry in _unit_data.level_rewards:
		if entry == null:
			continue
		for reward: LevelReward in entry.rewards:
			if reward == null:
				continue
			stat_rewards.append({"level": entry.level, "reward": reward})

	# Popup-mode shop card: only attach a popup when there's content worth
	# revealing on hover; otherwise leave the level badge inert.
	if not _level_rewards_inline and stat_rewards.is_empty():
		return

	var section := PanelContainer.new()
	section.set_meta("dyn_level", true)
	section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UnitCardTokens.BG_ABILITY
	section.add_theme_stylebox_override("panel", sb)
	if _level_rewards_inline:
		add_child(section)
	else:
		_setup_level_popup(section)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	section.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	margin.add_child(vbox)

	var xp_line := HBoxContainer.new()
	xp_line.add_theme_constant_override("separation", 6)
	vbox.add_child(xp_line)

	var lv_label := Label.new()
	lv_label.text = "Lv. %d" % _level
	lv_label.add_theme_font_size_override("font_size", 10)
	lv_label.add_theme_color_override("font_color", UnitCardTokens.TEXT_LABEL)
	xp_line.add_child(lv_label)

	var xp_value := Label.new()
	xp_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_value.add_theme_font_size_override("font_size", 9)
	xp_value.add_theme_color_override("font_color", UnitCardTokens.TEXT_MUTED)
	if _xp_in_level >= 0 and _xp_to_next > 0:
		xp_value.text = "%d / %d XP" % [_xp_in_level, _xp_to_next]
	xp_line.add_child(xp_value)

	if _xp_in_level >= 0 and _xp_to_next > 0:
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(0, 3)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(bar)
		var bg := ColorRect.new()
		bg.color = UnitCardTokens.BORDER_DEFAULT
		bg.anchor_right = 1.0
		bg.anchor_bottom = 1.0
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(bg)
		var fill := ColorRect.new()
		fill.color = UnitCardTokens.MP_BAR
		fill.anchor_bottom = 1.0
		fill.anchor_right = clampf(
			float(_xp_in_level) / float(_xp_to_next), 0.0, 1.0)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(fill)

	if stat_rewards.is_empty():
		return

	stat_rewards.sort_custom(func(a, b): return a["level"] < b["level"])
	# Mark every-but-the-first ABILITY_UNLOCK per slot kind as "refined" — the
	# engine replaces the prior unlock, so subsequent rows aren't new abilities.
	var seen_active_unlock: bool = false
	var seen_passive_unlock: bool = false
	for item in stat_rewards:
		var lvl: int = item["level"]
		var reward: LevelReward = item["reward"]
		var earned: bool = lvl <= _level
		var text_col: Color = UnitCardTokens.TEXT_LABEL if earned \
				else UnitCardTokens.TEXT_MUTED
		var prefix: String = "✓ " if earned else "Lv.%d " % lvl
		var is_refinement: bool = false
		if reward.type == "ABILITY_UNLOCK":
			if reward.ability_is_active:
				is_refinement = seen_active_unlock
				seen_active_unlock = true
			else:
				is_refinement = seen_passive_unlock
				seen_passive_unlock = true
		_add_compact_row(vbox, prefix + _reward_text_for(reward, is_refinement), text_col)


func _setup_level_popup(section: PanelContainer) -> void:
	# Eigener CanvasLayer mit hoher layer-Nummer — rendert garantiert über
	# allen normalen Controls (Shop-Modal, Inspector etc.), unabhängig von
	# z_index oder clip_contents in der Eltern-Card.
	var layer := CanvasLayer.new()
	layer.layer = 100
	var popup := PanelContainer.new()
	popup.set_meta("dyn_level", true)
	popup.visible = false
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UnitCardTokens.BG_CARD
	sb.border_color = UnitCardTokens.BORDER_DEFAULT
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	popup.add_theme_stylebox_override("panel", sb)
	popup.custom_minimum_size = Vector2(200, 0)
	popup.add_child(section)
	layer.add_child(popup)
	_attach_popup_layer(layer)
	_level_popup = popup
	_level_popup_layer = layer
	if _level_badge != null:
		_level_badge.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _level_badge.mouse_entered.is_connected(_on_level_badge_hover):
			_level_badge.mouse_entered.connect(_on_level_badge_hover)
		if not _level_badge.mouse_exited.is_connected(_on_level_badge_unhover):
			_level_badge.mouse_exited.connect(_on_level_badge_unhover)


func _attach_popup_layer(layer: CanvasLayer) -> void:
	if is_inside_tree():
		get_tree().root.add_child(layer)
	else:
		ready.connect(func(): get_tree().root.add_child(layer), CONNECT_ONE_SHOT)
	if not tree_exiting.is_connected(_teardown_level_popup):
		tree_exiting.connect(_teardown_level_popup)


func _teardown_level_popup() -> void:
	if _level_popup_layer != null and is_instance_valid(_level_popup_layer):
		_level_popup_layer.queue_free()
	_level_popup_layer = null
	_level_popup = null


func _on_level_badge_hover() -> void:
	if _level_popup == null or not is_instance_valid(_level_popup):
		return
	var anchor := _level_badge.get_screen_position()
	# Position below-and-aligned-right of the badge so it doesn't overlap the
	# card itself; the badge sits at the top-right corner of the header.
	var popup_w: float = _level_popup.size.x
	if popup_w <= 0.0:
		popup_w = _level_popup.custom_minimum_size.x
	_level_popup.global_position = Vector2(
		anchor.x + _level_badge.size.x - popup_w,
		anchor.y + _level_badge.size.y + 4)
	_level_popup.visible = true


func _on_level_badge_unhover() -> void:
	if _level_popup != null and is_instance_valid(_level_popup):
		_level_popup.visible = false


func _add_compact_row(parent: VBoxContainer, text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", color)
	parent.add_child(lbl)


func _reward_text_for(reward: LevelReward, is_refinement: bool = false) -> String:
	match reward.type:
		"STAT_BONUS":
			if reward.stat == "action_cooldown_ticks" and reward.value < 0:
				return "-%.1fs CD" % (float(-reward.value) / 20.0)
			var sign: String = "+" if reward.value >= 0 else ""
			return "%s%d %s" % [sign, reward.value, _level_stat_name(reward.stat)]
		"STAT_BONUS_PCT":
			return "+%d%% %s" % [reward.value, _level_stat_name(reward.stat)]
		"KEYWORD_ADD":
			return reward.keyword
		"KEYWORD_UPGRADE":
			return "%s +%d" % [reward.keyword, reward.value]
		"ABILITY_UNLOCK":
			if reward.ability_effects.is_empty():
				return "Ability"
			var slot_name: String = "Active" if reward.ability_is_active else "Passive"
			if is_refinement:
				return "%s verfeinert" % slot_name
			return "%s Ability" % slot_name
		"ABILITY_UPGRADE":
			return _ability_upgrade_text(reward.value)
		"ACTION_DAMAGE_MOD_ADD":
			return "+ Conditional DMG-Mod"
		"ACTION_DAMAGE_MOD_REPLACE":
			return "Conditional DMG-Mod ändern"
		"EXTRA_PASSIVE_UNLOCK":
			return "Zusätzliche Passive"
	return ""


# ABILITY_UPGRADE applies its `value` to every effect of the upgraded slot
# (active over passive, mirroring UnitLevelHandler._upgrade_ability). If all
# effects share a single keyword, we surface it in the label so the player
# sees what's actually being buffed ("Passive: +4 BURN" beats "Ability +4").
func _ability_upgrade_text(value: int) -> String:
	if _unit_data == null:
		return "Ability +%d" % value
	var slot: String = ""
	var effs: Array = []
	if not _unit_data.active_effects.is_empty():
		slot = "Active"
		effs = _unit_data.active_effects
	elif not _unit_data.passive_effects.is_empty():
		slot = "Passive"
		effs = _unit_data.passive_effects
	if slot == "":
		return "Ability +%d" % value
	var kw: int = -1
	for eff in effs:
		if eff == null:
			continue
		if eff.effect != AbilityEffectData.Effect.KEYWORD_APPLY:
			kw = -1
			break
		if kw == -1:
			kw = eff.keyword
		elif kw != eff.keyword:
			kw = -1
			break
	if kw >= 0:
		return "%s: +%d %s" % [slot, value, _keyword_short_name(kw)]
	return "%s +%d" % [slot, value]


static func _keyword_short_name(kw: int) -> String:
	match kw:
		KeywordType.DAMAGE:  return "DMG"
		KeywordType.BURN:    return "BURN"
		KeywordType.POISON:  return "POISON"
		KeywordType.STUN:    return "STUN"
		KeywordType.SLOW:    return "SLOW"
		KeywordType.HEALING: return "HEAL"
		KeywordType.HASTE:   return "HASTE"
		KeywordType.SHIELD:  return "SHIELD"
	return ""


static func _level_stat_name(stat: String) -> String:
	match stat:
		"hp":                          return "HP"
		"damage":                      return "DMG"
		"action_cooldown_ticks":       return "CD"
		"attack_range":                return "Range"
		"action_targets":              return "Action Targets"
		"crit_chance":                 return "Crit Chance"
		"crit_damage_pct":             return "Crit-DMG"
		"crit_chance_while_hasted":    return "Crit (hasted)"
		"crit_chance_while_shielded":  return "Crit (shielded)"
		"kill_multiplier_pct":         return "Kill-Mult"
		"damage_scale_percent":        return "DMG-Skalierung"
		"burn":                        return "BURN"
		"poison":                      return "POISON"
		"stun":                        return "STUN"
		"slow":                        return "SLOW"
		"healing":                     return "HEAL"
		"haste":                       return "HASTE"
		"shield":                      return "SHIELD"
	return stat


func _update_shield_overlay() -> void:
	if _shield_overlay == null:
		return
	if _shield_val <= 0:
		_shield_overlay.visible = false
		return
	var ratio := float(_shield_val) / float(_hp_max)
	_shield_overlay.anchor_left   = 1.0 - ratio
	_shield_overlay.anchor_right  = 1.0
	_shield_overlay.anchor_top    = 0.0
	_shield_overlay.anchor_bottom = 1.0
	_shield_overlay.offset_left   = 0.0
	_shield_overlay.offset_right  = 0.0
	_shield_overlay.offset_top    = 0.0
	_shield_overlay.offset_bottom = 0.0
	_shield_overlay.visible = true


func _setup_cd_gradient() -> void:
	if _cd_fill == null:
		return
	var grad := Gradient.new()
	grad.set_color(0, UnitCardTokens.CD_BAR_A)
	grad.set_color(1, UnitCardTokens.CD_BAR_B)
	var tex := GradientTexture1D.new()
	tex.gradient = grad
	_cd_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cd_fill.texture = tex


func _update_hp_text() -> void:
	if _hp_value == null:
		return
	if _shield_val > 0:
		_hp_value.text = "%d/%d +%d" % [_hp_cur, _hp_max, _shield_val]
	else:
		_hp_value.text = "%d/%d" % [_hp_cur, _hp_max]
