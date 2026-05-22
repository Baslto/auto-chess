class_name SmallUnitCardV2
extends PanelContainer

signal clicked(card)
signal right_clicked(card)

# Kompakte Card (100×100) — Bazaar-Style.
# Auf der Card: Portrait, HP/MP/CD, Level, Status-Effekte, Rarity-Border.
# Im Tooltip: Name, Action-Chips, Stat-Badges, Beschreibungen
# (kommt aus LargeUnitCardScene über _make_custom_tooltip).

const UnitCardTokens    := preload("res://scripts/ui/unit_card_tokens.gd")
const KeywordChip       := preload("res://scripts/ui/keyword_chip.gd")
const KeywordChipScene  := preload("res://scenes/keyword_chip.tscn")
const UnitData          := preload("res://scripts/data/unit_data.gd")
const KeywordType       := preload("res://scripts/data/keyword_type.gd")

@onready var _portrait:        TextureRect    = $Layout/Portrait
@onready var _abbrev:          Label          = $Layout/Portrait/Abbrev
@onready var _hp_bar:          Control        = $Layout/HpBar
@onready var _hp_fill:         ColorRect      = $Layout/HpBar/HpFill
@onready var _shield_overlay:  ColorRect      = $Layout/HpBar/ShieldOverlay
@onready var _mp_bar:          Control        = $Layout/MpBar
@onready var _mp_fill:         ColorRect      = $Layout/MpBar/MpFill
@onready var _cd_fill:         TextureRect    = $Layout/CdBar/CdFill
@onready var _effect_row:      HFlowContainer = $Layout/Portrait/EffectRow
@onready var _action_row:      HBoxContainer  = $Layout/Portrait/ActionRow
@onready var _level_badge:     Label          = $Layout/Portrait/LevelBadge/Label

# Theme-pip row — created dynamically in _apply_setup() since the .tscn
# doesn't define one. Anchored top-right of the portrait, opposite the
# level badge (top-left). Each theme gets a small colored ColorRect.
const _THEME_PIP_SIZE := Vector2(6, 6)
const _THEME_PIP_SPACING := 2
var _theme_row: HBoxContainer = null

# Im Editor / Test-Szene: setzt die Rarity-Farben (Border, Level-Badge,
# Badge-Text) ohne dass setup() mit echten unit_data laufen muss.
# -1 = aus (Standard, Editor zeigt die hartcodierten Werte aus der .tscn).
@export_enum("Common", "Uncommon", "Rare", "Ultra", "Legendary") var preview_rarity: int = -1:
	set(value):
		preview_rarity = value
		if is_inside_tree():
			_apply_preview_rarity()

var _unit_data:    UnitData = null
var _is_enemy:     bool     = false
var _level:        int      = 1
var _xp_in_level:  int      = -1
var _xp_to_next:   int      = -1
var _iid:          int      = -1
var _hp_cur:       int      = 0
var _hp_max:       int      = 1
var _shield_val:   int      = 0
var _mana_cur:     int      = 0
var _mana_cost:    int      = 0
var _cd_ratio:     float    = 0.0
var _effect_chips: Dictionary = {}
var _action_chips: Dictionary = {}  # keyword_int → KeywordChip


func setup(unit_data: UnitData, is_enemy: bool, current_level: int = 1,
		xp_in_level: int = -1, xp_to_next: int = -1, iid: int = -1) -> void:
	_unit_data   = unit_data
	_is_enemy    = is_enemy
	_level       = current_level
	_xp_in_level = xp_in_level
	_xp_to_next  = xp_to_next
	_iid         = iid
	if unit_data == null:
		return
	if _portrait != null:
		_apply_setup()
	else:
		if not ready.is_connected(_apply_setup):
			ready.connect(_apply_setup, CONNECT_ONE_SHOT)


func _apply_setup() -> void:
	if _unit_data == null or _portrait == null:
		return
	# Editor-Preview Effect-Chips wegräumen — runtime baut sie dynamisch
	# via _update_effect_chip auf.
	for child in _effect_row.get_children():
		_effect_row.remove_child(child)
		child.free()
	_effect_chips.clear()

	_hp_max = _unit_data.max_hp
	_hp_cur = _unit_data.max_hp
	_mana_cost = _unit_data.mana_cost
	_level_badge.text = str(_level)
	# Portrait-Standard: 3-Buchstaben-Abkürzung des display_name. Sobald
	# echte Bilder existieren, kann hier _portrait.texture = _unit_data.portrait
	# stehen und Abbrev ausgeblendet werden.
	if _abbrev != null:
		_abbrev.text = _abbreviate(_unit_data.display_name)
	_build_action_chips()
	_build_theme_pips()
	_apply_card_style()
	_setup_cd_gradient()
	set_hp(_unit_data.max_hp, _unit_data.max_hp)
	set_mana(0, _unit_data.mana_cost)
	set_shield(0)
	set_cooldown_progress(0.0)


# Setzt die Card in einen "leeren Slot" Zustand — verwendet vom Shop für
# Slots wo die Unit gerade gekauft wurde. Card bleibt visible, behält die
# Layout-Reservation, zeigt aber keine Unit-Daten mehr.
func clear_display() -> void:
	_unit_data = null
	_hp_cur = 0
	_hp_max = 1
	_mana_cur = 0
	_mana_cost = 0
	_shield_val = 0
	_cd_ratio = 0.0
	if _abbrev != null:
		_abbrev.text = ""
	if _level_badge != null:
		_level_badge.text = ""
	if _hp_fill != null:
		_hp_fill.anchor_right = 0.0
	if _mp_bar != null:
		_mp_bar.visible = false
	if _shield_overlay != null:
		_shield_overlay.visible = false
	if _cd_fill != null:
		_cd_fill.anchor_right = 0.0
	# Effekt-Chips wegräumen damit kein Rest stack erscheint
	if _effect_row != null:
		for child in _effect_row.get_children():
			_effect_row.remove_child(child)
			child.free()
		_effect_chips.clear()
	# Action-Chips ebenfalls löschen — sonst zeigen leere Slots Chips der
	# zuletzt gerollten Unit.
	if _action_row != null:
		for child in _action_row.get_children():
			_action_row.remove_child(child)
			child.free()
		_action_chips.clear()
	# Border auf neutralen Ton zurück
	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(0.4, 0.35, 0.25, 0.4)
	# Level-Badge Frame ebenfalls neutral
	if _level_badge != null:
		var badge: PanelContainer = _level_badge.get_parent() as PanelContainer
		if badge != null:
			var badge_sb := badge.get_theme_stylebox("panel") as StyleBoxFlat
			if badge_sb != null:
				badge_sb.border_color = Color(0.4, 0.35, 0.25, 0.4)
	# Theme-pips ebenfalls löschen (sonst zeigt leerer Slot Theme-Reste)
	if _theme_row != null:
		for child in _theme_row.get_children():
			_theme_row.remove_child(child)
			child.queue_free()


func set_level_progress(level: int, xp_in_level: int, xp_to_next: int) -> void:
	_level       = level
	_xp_in_level = xp_in_level
	_xp_to_next  = xp_to_next
	if _level_badge != null:
		_level_badge.text = str(level)


# ── Bar updates ───────────────────────────────────────────────────────────────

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
	_update_shield_overlay()
	_refresh_damage_chip()


func set_shield(value: int) -> void:
	_shield_val = value
	if _shield_overlay == null:
		return
	_shield_overlay.visible = value > 0
	_update_shield_overlay()
	_refresh_damage_chip()


func set_mana(current: int, cost: int) -> void:
	_mana_cur  = current
	_mana_cost = cost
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
	_refresh_damage_chip()


func set_cooldown_progress(ratio: float) -> void:
	_cd_ratio = ratio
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


# ── Status effects ────────────────────────────────────────────────────────────

func set_burn_stacks(n: int) -> void:
	_update_effect_chip(KeywordType.BURN, str(n), n > 0)


func set_poison_stacks(n: int) -> void:
	_update_effect_chip(KeywordType.POISON, str(n), n > 0)


func set_stun_remaining(ticks: int) -> void:
	var display := "%.1fs" % (float(ticks) / 20.0) if ticks > 0 else ""
	_update_effect_chip(KeywordType.STUN, display, ticks > 0)


func set_slow_remaining(ticks: int) -> void:
	var display := "%.1fs" % (ticks * 0.05) if ticks > 0 else ""
	_update_effect_chip(KeywordType.SLOW, display, ticks > 0)


func set_action_keyword_value(kw: int, value: int) -> void:
	if _action_chips.has(kw):
		var chip: KeywordChip = _action_chips[kw]
		chip.setup(kw, str(value), KeywordChip.ChipStyle.SOLID, 9)


# ── Animations ────────────────────────────────────────────────────────────────

func flash_haste() -> void:
	if _cd_fill == null:
		return
	var t := create_tween()
	t.tween_property(_cd_fill, "modulate", UnitCardTokens.KW_COLORS["HASTE"], 0.05)
	t.tween_property(_cd_fill, "modulate", Color.WHITE, 0.2)


func play_action() -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.15, 1.15), 0.06)
	t.tween_property(self, "scale", Vector2.ONE, 0.06)


func play_ability() -> void:
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.3, 1.3), 0.1)
	t.tween_property(self, "scale", Vector2.ONE, 0.1)


func play_death() -> Tween:
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	return t


func float_text(text: String, color: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.modulate = color
	lbl.z_index = 10
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.top_level = true
	add_child(lbl)
	lbl.global_position = global_position + Vector2(size.x * 0.5 - 10, 0)
	var t := create_tween().set_parallel()
	t.tween_property(lbl, "global_position:y", lbl.global_position.y - 30.0, 0.6)
	t.tween_property(lbl, "modulate:a", 0.0, 0.6)
	t.chain().tween_callback(lbl.queue_free)


func float_crit_text(damage: int) -> void:
	var lbl := Label.new()
	lbl.text = "CRIT! -%d" % damage
	lbl.modulate = Color("#ffd24a")
	lbl.z_index = 11
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.top_level = true
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.0, 0.8))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.scale = Vector2(0.6, 0.6)
	add_child(lbl)
	lbl.global_position = global_position + Vector2(size.x * 0.5 - 28, -4)
	var t := create_tween().set_parallel()
	t.tween_property(lbl, "scale", Vector2(1.3, 1.3), 0.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(lbl, "global_position:y", lbl.global_position.y - 36.0, 0.85)
	t.chain().tween_property(lbl, "modulate:a", 0.0, 0.25)
	t.chain().tween_callback(lbl.queue_free)


func pulse_stack_chip(keyword: int) -> void:
	if not _effect_chips.has(keyword):
		return
	var chip: KeywordChip = _effect_chips[keyword]
	if chip == null or not chip.visible:
		return
	chip.pivot_offset = chip.size * 0.5
	var t := create_tween()
	t.tween_property(chip, "scale", Vector2(1.6, 1.6), 0.1) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(chip, "scale", Vector2.ONE, 0.18) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func tween_to(target_pos: Vector2, duration: float) -> Tween:
	var t := create_tween()
	t.tween_property(self, "position", target_pos, duration)
	return t


func _ready() -> void:
	# Kein Godot-Hover-Tooltip — Detail-View läuft über InspectorPanel
	# (Click öffnet, gleiche Card schließt). Der alte _make_custom_tooltip
	# Pfad wurde bewusst entfernt.
	if _hp_bar != null:
		_hp_bar.resized.connect(_refresh_bars)
	if preview_rarity >= 0:
		_apply_preview_rarity()
	add_to_group("small_unit_card_v2")


# Mouse-Actions auf der Card:
#   • Links-click (Tap ohne Drag)   → `clicked`        (Shop-Kauf)
#   • Rechts-click                  → `right_clicked`  (Inspector-Tooltip)
#   • Links-drag                    → _get_drag_data() (Bench/Grid-Swap)
# Drag wird von Godot ausgelöst sobald die Maus mit gedrückter Taste bewegt
# wird; kurze Klicks gehen weiter als `clicked` durch.
var _press_pos: Vector2 = Vector2.ZERO

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_press_pos = mb.position
		else:
			if (mb.position - _press_pos).length() < 5.0:
				clicked.emit(self)
	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		right_clicked.emit(self)


func _apply_preview_rarity() -> void:
	if preview_rarity < 0:
		return
	_apply_rarity_colors(preview_rarity)


# ── Drag/Drop forwarding (delegiert ans Parent-Tile) ─────────────────────────

func _get_drag_data(at_position: Vector2):
	var p: Node = get_parent()
	if p != null and p.has_method("_get_drag_data"):
		return p._get_drag_data(at_position)
	return null


func _can_drop_data(at_position: Vector2, data) -> bool:
	var p: Node = get_parent()
	if p != null and p.has_method("_can_drop_data"):
		return p._can_drop_data(at_position, data)
	return false


func _drop_data(at_position: Vector2, data) -> void:
	var p: Node = get_parent()
	if p != null and p.has_method("_drop_data"):
		p._drop_data(at_position, data)


# ── Internal helpers ──────────────────────────────────────────────────────────

# Baut die Action-Keyword-Chips am unteren Portrait-Rand. Jeder Eintrag in
# `unit_data.keywords` wird mit seinem Wert angezeigt — Damage-Actions die
# mit einer Caster-Stat skalieren (z.B. max_hp) zeigen den effektiven Wert
# (Flat + skaliert), nicht den Roh-Wert aus keyword_values.
func _build_action_chips() -> void:
	if _action_row == null:
		return
	for child in _action_row.get_children():
		_action_row.remove_child(child)
		child.free()
	_action_chips.clear()
	if _unit_data == null:
		return
	for kw_v in _unit_data.keywords:
		var kw: int = int(kw_v)
		var display: String = _action_chip_display(kw)
		var chip: KeywordChip = KeywordChipScene.instantiate()
		_action_row.add_child(chip)
		chip.setup(kw, display, KeywordChip.ChipStyle.SOLID, 9)
		_action_chips[kw] = chip


# Wenn die Caster-Stat sich ändert (HP/Shield/Mana), updaten wir den
# Damage-Chip damit der skalierte Wert live mitläuft.
func _refresh_damage_chip() -> void:
	if _unit_data == null or not _action_chips.has(KeywordType.DAMAGE):
		return
	if _unit_data.damage_from_caster_stat == "" \
			or _unit_data.damage_scale_percent <= 0:
		return
	var chip: KeywordChip = _action_chips[KeywordType.DAMAGE]
	chip.setup(KeywordType.DAMAGE,
			_action_chip_display(KeywordType.DAMAGE),
			KeywordChip.ChipStyle.SOLID, 9)


# Baut die Theme-Pip-Reihe oben rechts auf der Card auf. Eine 6×6 ColorRect
# pro Theme-Tag in der Reihenfolge der `themes`-Array. Single-Theme-Units
# zeigen einen Pip, Cross-Theme-Units zwei (Bridge-Indikator). Pips werden
# dynamisch erstellt (kein .tscn-Eintrag nötig) — der Container wird beim
# ersten Aufruf in $Layout/Portrait gehängt.
func _build_theme_pips() -> void:
	if _portrait == null:
		return
	# Container einmalig anlegen, top-right anchored (gegenüber Level-Badge top-left).
	if _theme_row == null:
		_theme_row = HBoxContainer.new()
		_theme_row.name = "ThemeRow"
		_theme_row.add_theme_constant_override("separation", _THEME_PIP_SPACING)
		_theme_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_theme_row.anchor_left = 1.0
		_theme_row.anchor_right = 1.0
		_theme_row.anchor_top = 0.0
		_theme_row.anchor_bottom = 0.0
		# Position via grow direction so the row extends left from the right edge.
		_theme_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_theme_row.offset_left = -2
		_theme_row.offset_right = -2
		_theme_row.offset_top = 2
		_theme_row.offset_bottom = 2 + int(_THEME_PIP_SIZE.y)
		_portrait.add_child(_theme_row)
	# Existierende Pips entfernen (re-setup-safe).
	for child in _theme_row.get_children():
		_theme_row.remove_child(child)
		child.queue_free()
	if _unit_data == null:
		return
	for theme_name_v in _unit_data.themes:
		var theme_name: String = String(theme_name_v)
		var pip := ColorRect.new()
		pip.custom_minimum_size = _THEME_PIP_SIZE
		pip.color = UnitCardTokens.theme_color(theme_name)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.tooltip_text = UnitCardTokens.theme_long_name(theme_name)
		_theme_row.add_child(pip)


# Hilfs-Getter für Tests — zählt aktuell sichtbare Theme-Pips.
func _theme_pip_count() -> int:
	if _theme_row == null:
		return 0
	return _theme_row.get_child_count()


func _action_chip_display(kw: int) -> String:
	if kw == KeywordType.DAMAGE and _unit_data.damage_from_caster_stat != "" \
			and _unit_data.damage_scale_percent > 0:
		var flat: int = int(_unit_data.keyword_values.get(kw, 0))
		return str(flat + _scaled_damage_value())
	return str(int(_unit_data.keyword_values.get(kw, 0)))


# Skaliert Damage anhand der Caster-Stat (max_hp / hp_current / shield / mana).
# Spiegelt SimChampion.apply_caster_scaled_damage().
func _scaled_damage_value() -> int:
	if _unit_data == null or _unit_data.damage_from_caster_stat == "" \
			or _unit_data.damage_scale_percent <= 0:
		return 0
	var stat_v: int = 0
	match _unit_data.damage_from_caster_stat:
		"max_hp":         stat_v = _hp_max
		"hp_current":     stat_v = _hp_cur
		"shield_current": stat_v = _shield_val
		"mana_current":   stat_v = _mana_cur
	return int(round(float(stat_v) * float(_unit_data.damage_scale_percent) / 100.0))


static func _abbreviate(display_name: String) -> String:
	# Mehrteilige Namen ("Storm Caller") → Initialen ("SC"). Sonst die ersten
	# 3 Buchstaben uppercase. Leere Namen → "???".
	var name := display_name.strip_edges()
	if name.is_empty():
		return "???"
	var parts := name.split(" ", false)
	if parts.size() >= 2:
		var ini := ""
		for p in parts:
			if not p.is_empty():
				ini += p.substr(0, 1)
			if ini.length() >= 3:
				break
		return ini.to_upper()
	return name.substr(0, 3).to_upper()


func _apply_card_style() -> void:
	if _unit_data == null:
		return
	_apply_rarity_colors(_unit_data.rarity)


# Setzt Panel-Border, Level-Badge-Border und Badge-Font auf die Rarity-
# Farben. Wird sowohl von setup() (echte Card mit unit_data) als auch von
# der preview_rarity-Setter (Editor / Test-Szene) genutzt.
func _apply_rarity_colors(rarity: int) -> void:
	var border_col := UnitCardTokens.rarity_border_color(rarity)
	var text_col   := UnitCardTokens.rarity_text_color(rarity)
	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(border_col.r, border_col.g, border_col.b, 0.8)
	var badge: PanelContainer = _level_badge.get_parent() as PanelContainer
	if badge != null:
		var badge_sb := badge.get_theme_stylebox("panel") as StyleBoxFlat
		if badge_sb != null:
			badge_sb.border_color = Color(text_col.r, text_col.g, text_col.b, 0.8)
	_level_badge.add_theme_color_override("font_color", text_col)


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


func _update_effect_chip(keyword: int, display_text: String, enabled: bool) -> void:
	if not enabled:
		if _effect_chips.has(keyword):
			_effect_chips[keyword].visible = false
		return
	if not _effect_chips.has(keyword):
		var new_chip: KeywordChip = KeywordChipScene.instantiate()
		_effect_row.add_child(new_chip)
		_effect_chips[keyword] = new_chip
	var chip: KeywordChip = _effect_chips[keyword]
	chip.setup(keyword, display_text, KeywordChip.ChipStyle.DASHED, 9)
	chip.visible = true


func _refresh_bars() -> void:
	# Bei Editor-Preview (kein setup() gelaufen) nichts überschreiben.
	if _unit_data == null:
		return
	set_hp(_hp_cur, _hp_max)
	set_mana(_mana_cur, _mana_cost)
	set_cooldown_progress(_cd_ratio)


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
