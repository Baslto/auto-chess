class_name InspectorPanel
extends PanelContainer

# Wird gefeuert wenn der Sell-Button gedrückt wird — Game-Loop muss
# später hier andocken (Gold gutschreiben, Unit aus Bench/Grid entfernen).
signal sell_requested(card)

# Click-Detail-Panel (TFT-Style) — am rechten Bildschirmrand.
#
# Verhalten:
#   • Versteckt by default
#   • Sucht beim _ready alle SmallUnitCardV2 in der Szene (via Group)
#     und verbindet deren `clicked`-Signal
#   • Klick auf eine Card → Panel zeigt deren Daten (LargeUnitCard innen)
#   • Klick auf gleiche Card nochmal → Panel schließt sich
#   • Klick auf andere Card → Panel wechselt Inhalt
#
# Für die Test-Szene (Cards haben keine echte unit_data, nur preview_rarity)
# wird eine Fallback-UnitData geladen und mit der preview_rarity der Card
# gemerged, damit das Panel was Sinnvolles zeigt.

const UnitData := preload("res://scripts/data/unit_data.gd")
const UnitCardTokens := preload("res://scripts/ui/unit_card_tokens.gd")
const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const BenchSlotV2 := preload("res://scripts/board/bench_slot_v2.gd")
const GridCellV2 := preload("res://scripts/board/grid_cell_v2.gd")
const RoundPhase := preload("res://scripts/data/round_phase.gd")
const _FallbackData: UnitData = preload("res://data/units/themes/xianxia/tie_yi.tres")

@onready var _large_card: Control = $Margin/VBox/LargeCard
@onready var _sell_button: Button = $Margin/VBox/SellButton
@onready var _gm: Node = get_node_or_null("/root/GameManager")

var _current_card: Node = null


func _ready() -> void:
	visible = false
	_sell_button.pressed.connect(_on_sell_pressed)
	# Initial-Bind aller Cards die schon in der Scene sind (Shop-Slots).
	call_deferred("_bind_cards")
	# Cards die später dynamisch hinzukommen (Kauf → Bench/Grid) auch fangen.
	get_tree().node_added.connect(_on_node_added)
	# Phase-Wechsel (PRE_ROUND ↔ PVE/PVP_ROUND) togglen die Sell-Sichtbarkeit.
	if _gm != null and _gm.has_signal("phase_started"):
		_gm.phase_started.connect(func(_p): _refresh_sell_visibility())


# Deprecated — Sell-Sichtbarkeit wird jetzt pro Click in _refresh_sell_visibility()
# bestimmt (Card-Quelle + Phase). Behalten als API-Kompat für externe Caller.
func set_sell_enabled(_enabled: bool) -> void:
	_refresh_sell_visibility()


# Verkaufen darf der Spieler nur:
#   • wenn die Card in Bench oder PlayerGrid (nicht EnemyGrid, nicht Shop,
#     nicht Battle-Visualizer-Spawn) liegt,
#   • und das Spiel NICHT in einer Kampfphase (PVE_ROUND/PVP_ROUND) ist.
func _refresh_sell_visibility() -> void:
	if _sell_button == null:
		return
	_sell_button.visible = _can_sell_current()


func _can_sell_current() -> bool:
	if _current_card == null or not is_instance_valid(_current_card):
		return false
	# Phase-Check: in PVE_ROUND/PVP_ROUND ist Verkauf gesperrt.
	if _gm != null:
		var phase: int = _gm.current_phase
		if phase == RoundPhase.PVE_ROUND or phase == RoundPhase.PVP_ROUND:
			return false
	# Parent muss Bench-Slot oder Player-Grid-Cell sein.
	var p: Node = _current_card.get_parent()
	if p is BenchSlotV2:
		return true
	if p is GridCellV2:
		return not (p as GridCellV2).is_enemy
	return false


func _on_sell_pressed() -> void:
	if _current_card != null:
		sell_requested.emit(_current_card)


func _bind_cards() -> void:
	for card in get_tree().get_nodes_in_group("small_unit_card_v2"):
		_bind_card(card)


func _bind_card(card: Node) -> void:
	if card == null or not card.has_signal("right_clicked"):
		return
	if not card.right_clicked.is_connected(_on_card_clicked):
		card.right_clicked.connect(_on_card_clicked)


# SceneTree.node_added feuert BEVOR der Card-_ready durch ist — die `clicked`-
# Signal-Existenz ist aber durch das Script garantiert. Wir filtern direkt
# auf die Klasse, nicht auf die Gruppe (Gruppe wird erst im _ready gesetzt).
func _on_node_added(node: Node) -> void:
	if node is SmallUnitCardV2:
		_bind_card(node)


# Polling-basierte Live-Updates während Kampf: die SmallUnitCardV2 hält
# bereits _hp_cur, _hp_max, _mana_cur, _cd_ratio etc. — diese werden vom
# BattleVisualizer per Tick aktualisiert. Hier nur weiter-syncen.
func _process(_delta: float) -> void:
	if not visible or _current_card == null:
		return
	if not is_instance_valid(_current_card):
		_current_card = null
		visible = false
		return
	var c = _current_card
	if _large_card == null:
		return
	if _large_card.has_method("set_hp"):
		_large_card.set_hp(c._hp_cur, c._hp_max)
	if _large_card.has_method("set_shield"):
		_large_card.set_shield(c._shield_val)
	if _large_card.has_method("set_mana"):
		_large_card.set_mana(c._mana_cur, c._mana_cost)
	if _large_card.has_method("set_cooldown_progress"):
		_large_card.set_cooldown_progress(c._cd_ratio)


func _on_card_clicked(card: Node) -> void:
	if _current_card == card and visible:
		visible = false
		_current_card = null
		return
	var ud: UnitData = _resolve_unit_data(card)
	if ud == null:
		return
	var is_enemy: bool = card.get("_is_enemy") if card.get("_is_enemy") != null else false
	var lvl: int = card.get("_level") if card.get("_level") != null else 1
	# XP-Werte direkt vom geklickten Card übernehmen — die LargeCard zeigt
	# damit im Level-Tooltip "X / Y XP" statt leer.
	var xp_in: int = card.get("_xp_in_level") if card.get("_xp_in_level") != null else -1
	var xp_next: int = card.get("_xp_to_next") if card.get("_xp_to_next") != null else -1
	var iid: int = card.get("_iid") if card.get("_iid") != null else -1
	if _large_card.has_method("setup"):
		# level_rewards_inline = false → Rewards landen im Hover-Popup
		# am Level-Badge statt unten in der Card.
		_large_card.setup(ud, is_enemy, lvl, iid, xp_in, xp_next, false)
	_apply_rarity_border(ud.rarity)
	visible = true
	_current_card = card
	_refresh_sell_visibility()


func _apply_rarity_border(rarity: int) -> void:
	var sb := get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		return
	var rc: Color = UnitCardTokens.rarity_text_color(rarity)
	sb.border_color = Color(rc.r, rc.g, rc.b, 0.85)


# Click außerhalb des Panels und außerhalb einer Card → schließen.
# _input statt _unhandled_input weil empty Cells (PanelContainer mit
# Tint) den Klick sonst schlucken bevor er hier ankommt.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var pos := get_global_mouse_position()
	if get_global_rect().has_point(pos):
		return
	for card in get_tree().get_nodes_in_group("small_unit_card_v2"):
		if card is Control and (card as Control).get_global_rect().has_point(pos):
			return
	visible = false
	_current_card = null


# Wenn die Card echte unit_data hat (Spielbetrieb): die verwenden.
# Sonst: Fallback laden, Rarity aus preview_rarity übernehmen (Test-Szene).
func _resolve_unit_data(card: Node) -> UnitData:
	var ud: UnitData = card.get("_unit_data") as UnitData
	if ud != null:
		return ud
	if _FallbackData == null:
		return null
	ud = _FallbackData.duplicate() as UnitData
	var pr: int = card.get("preview_rarity") if card.get("preview_rarity") != null else -1
	if pr >= 0:
		ud.rarity = pr
	return ud
