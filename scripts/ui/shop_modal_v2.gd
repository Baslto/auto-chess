class_name ShopModalV2
extends Control

# Modal-Shop für main_v2 — Modal-Verwaltung + ShopController-Logik in einem.
#
# Verhalten:
#   • Versteckt by default, Toggle via Shop-Button (Group "shop_button")
#   • Klick auf Slot-Card = Kauf (kein Inspector — shop cards werden aus der
#     small_unit_card_v2-Gruppe ausgehängt)
#   • Reroll-Button → neue zufällige Picks (kostet Gold)
#   • XP-Kaufen-Button → spendet Gold für Player-Level-XP
#   • Klick außerhalb / Esc → schließt

const UnitData       := preload("res://scripts/data/unit_data.gd")
const ShopRoller     := preload("res://scripts/shop/shop_roller.gd")
const ShopFilter     := preload("res://scripts/shop/shop_filter.gd")
const UnitPool       := preload("res://scripts/shop/unit_pool.gd")
const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const _GoldManager   := preload("res://autoloads/gold_manager.gd")
const _LevelManager  := preload("res://autoloads/level_manager.gd")
const _UnitXpManager := preload("res://autoloads/unit_xp_manager.gd")
const EventData      := preload("res://scripts/data/event_data.gd")
const RolledEvent    := preload("res://scripts/data/rolled_event.gd")

# Erste Shop-Runde im Run — limitierte Odds (kein Rare+), siehe alten Shop.
const FIRST_SHOP_ODDS: Array = [0.65, 0.30, 0.05, 0.00, 0.00]
const SHOP_SIZE: int = 6
# M61: Reroll-Cap pro Event-Shop-Open. Standard-Shop (non-event) bleibt ungekappt.
const EVENT_REROLL_CAP: int = 2

signal unit_purchased(unit)
signal unit_xp_added(unit_id: String, instance_id: int, amount: int)
signal closed

@onready var _panel:        PanelContainer = $CenterContainer/Panel
@onready var _slots_row:    HBoxContainer  = $CenterContainer/Panel/Margin/VBox/Slots
@onready var _gold_label:   Label          = $CenterContainer/Panel/Margin/VBox/Header/Gold
@onready var _level_label:  Label          = $CenterContainer/Panel/Margin/VBox/Header/Level
@onready var _xp_label:     Label          = $CenterContainer/Panel/Margin/VBox/Header/Xp
@onready var _reroll_btn:   Button         = $CenterContainer/Panel/Margin/VBox/Footer/RerollButton
@onready var _buy_xp_btn:   Button         = $CenterContainer/Panel/Margin/VBox/Footer/BuyXpButton
@onready var _close_btn:    Button         = $CenterContainer/Panel/Margin/VBox/Header/CloseButton

@onready var _gold:  Node = get_node("/root/GoldManager")
@onready var _level: Node = get_node("/root/LevelManager")
@onready var _xp:    Node = get_node("/root/UnitXpManager")
@onready var _gm:    Node = get_node("/root/GameManager")

const _RoundPhase := preload("res://scripts/data/round_phase.gd")

var _pool: Array = []
var _slots: Array = []          # Array von Slot-VBoxen
var _slot_data: Array = []      # Array von UnitData (oder null) pro Slot
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _first_shop_active: bool = false
var _can_purchase: bool = true  # extern setzbar wenn Bench voll

# M61: Event-Mode state. Set by open_for_event() and cleared by close().
var _active_event: EventData = null
var _active_rolled: RolledEvent = null
var _rerolls_used: int = 0


func _ready() -> void:
	visible = false
	_pool = UnitPool.load_all()
	_rng.randomize()

	_close_btn.pressed.connect(close)
	_reroll_btn.pressed.connect(_on_reroll_pressed)
	_buy_xp_btn.pressed.connect(_on_buy_xp_pressed)

	# Shop-Button-Toggle
	for btn in get_tree().get_nodes_in_group("shop_button"):
		if btn is Button:
			(btn as Button).pressed.connect(toggle)

	# Slots einsammeln. Links-Click auf Card kauft, Rechts-Click öffnet den
	# Inspector — die Card bleibt in der small_unit_card_v2-Gruppe damit der
	# InspectorPanel sie über das right_clicked-Signal fängt.
	for slot in _slots_row.get_children():
		_slots.append(slot)
		_slot_data.append(null)
		var card: SmallUnitCardV2 = _find_card_in_slot(slot)
		if card != null:
			var idx: int = _slots.size() - 1
			card.clicked.connect(_on_buy_pressed.bind(idx))

	# Live-Bindings für Header-Labels
	_gold.gold_changed.connect(_refresh_header)
	_level.level_changed.connect(_refresh_header)
	if _level.has_signal("xp_changed"):
		_level.xp_changed.connect(_refresh_header)
	_refresh_header()

	# Phase-Wechsel: in Kampfphase Shop automatisch zu (Backup zum
	# RunController-Signal shop_should_close).
	if _gm != null and _gm.has_signal("phase_started"):
		_gm.phase_started.connect(func(_p):
				if visible and _is_combat_phase():
					close())


# ── Public API ───────────────────────────────────────────────────────────────


func toggle() -> void:
	# Toggle ist reine Sichtbarkeit — innerhalb derselben Runde bleibt das
	# Roll-Ergebnis stabil. Neue Rolls passieren nur via Reroll-Button oder
	# wenn der RunController eine neue Runde öffnet (open_for_round).
	# Im Kampf (PVE_ROUND / PVP_ROUND) ist der Shop gesperrt.
	if visible:
		close()
	else:
		if _is_combat_phase():
			return
		visible = true
		_refresh_header()


func _is_combat_phase() -> bool:
	if _gm == null:
		return false
	var phase: int = _gm.current_phase
	return phase == _RoundPhase.PVE_ROUND or phase == _RoundPhase.PVP_ROUND


# Wird vom RunController aufgerufen wenn eine neue Pre-Round-Phase startet —
# resetet den Shop, rollt frische Picks, zeigt das Panel.
func open_for_round(first_shop: bool = false) -> void:
	_clear_event_mode()
	_first_shop_active = first_shop
	_roll(first_shop)
	visible = true
	_refresh_header()


# M61: Bazaar-Style entry — opens the shop for a specific event variant.
# Applies the event's filter_mode (KEYWORD/THEME/RARITY) to the pool/odds and
# resets the per-event reroll counter to 0.
func open_for_event(rolled: RolledEvent, event_data: EventData) -> void:
	_active_event = event_data
	_active_rolled = rolled
	_first_shop_active = false
	_rerolls_used = 0
	_roll_for_event()
	visible = true
	_refresh_header()


func _clear_event_mode() -> void:
	_active_event = null
	_active_rolled = null
	_rerolls_used = 0


# Backwards-compat Alias — frühere Caller (Bridge, Tests) rufen open().
func open(first_shop: bool = false) -> void:
	open_for_round(first_shop)


# Resume-Pfad: Slots wurden bereits via restore_slots() befüllt — diese
# Methode macht das Panel nur sichtbar und überspringt das Re-Roll.
func show_without_roll() -> void:
	visible = true
	_refresh_header()


func close() -> void:
	visible = false
	_clear_event_mode()
	closed.emit()


# How many event-rerolls remain in the current event-shop. Returns -1 when
# the shop is not in event-mode (no cap applies).
func event_rerolls_remaining() -> int:
	if _active_event == null:
		return -1
	return max(0, EVENT_REROLL_CAP - _rerolls_used)


# Wird vom Bridge gesetzt wenn die Bench voll ist (Phase 2 hat das Signal).
func set_can_purchase(value: bool) -> void:
	_can_purchase = value
	_refresh_purchasable_state()


# ── Roll / Slot-Setup ────────────────────────────────────────────────────────


func _roll(first_shop: bool = false) -> void:
	var odds: Array = FIRST_SHOP_ODDS if first_shop else _level.current_odds()
	var picks: Array = ShopRoller.roll(odds, _pool, SHOP_SIZE, _rng)
	for i in range(_slots.size()):
		if i < picks.size():
			_setup_slot_at(i, picks[i])
		else:
			_clear_slot(i)


# M61: Event-mode roll. Applies ShopFilter (filter_pool + apply_rarity_boost).
# Falls back to standard-pool picks for any slots that the filter under-fills.
func _roll_for_event() -> void:
	if _active_event == null:
		_roll()
		return
	var base_odds: Array = _level.current_odds()
	var event_odds: Array = ShopFilter.apply_rarity_boost(base_odds, _active_event)
	var filtered: Array = ShopFilter.filter_pool(_pool, _active_event, _active_rolled)
	var picks: Array = ShopRoller.roll(event_odds, filtered, SHOP_SIZE, _rng)
	# Fallback: refill from standard pool if the filter produced fewer than SHOP_SIZE.
	if picks.size() < SHOP_SIZE:
		var taken_ids := {}
		for u in picks:
			taken_ids[u.unit_id] = true
		var refill: Array = ShopRoller.roll(event_odds, _pool, SHOP_SIZE * 2, _rng)
		for u in refill:
			if picks.size() >= SHOP_SIZE:
				break
			if not taken_ids.has(u.unit_id):
				picks.append(u)
				taken_ids[u.unit_id] = true
	for i in range(_slots.size()):
		if i < picks.size():
			_setup_slot_at(i, picks[i])
		else:
			_clear_slot(i)


func _setup_slot_at(idx: int, unit: UnitData) -> void:
	if idx < 0 or idx >= _slots.size():
		return
	_slot_data[idx] = unit
	var slot: VBoxContainer = _slots[idx]
	var card: SmallUnitCardV2 = _find_card_in_slot(slot)
	var owned_iid: int = _xp.get_instance_for_unit(unit.unit_id)
	if card != null:
		var lvl: int = 1
		var xp_in: int = -1
		var xp_next: int = -1
		if owned_iid >= 0:
			lvl = _xp.get_level(owned_iid)
			xp_in = _UnitXpManager.xp_in_level(_xp.get_xp(owned_iid), lvl)
			xp_next = _UnitXpManager.xp_to_next_level(lvl)
		card.setup(unit, false, lvl, xp_in, xp_next, owned_iid)
		card.visible = true
	_set_price_label(slot, unit, owned_iid)


# M40 — Restore aus Saved-Run-State: füllt die Slots direkt mit den gegebenen
# unit_ids statt zu würfeln. Leerer unit_id "" = Slot leer.
func restore_slots(unit_ids: Array, first_shop_active: bool = false) -> void:
	_first_shop_active = first_shop_active
	for i in range(_slots.size()):
		if i >= unit_ids.size():
			_clear_slot(i)
			continue
		var uid: String = String(unit_ids[i])
		if uid.is_empty():
			_clear_slot(i)
			continue
		# Aus dem _pool die passende UnitData ziehen.
		var ud: UnitData = _find_unit_in_pool(uid)
		if ud == null:
			_clear_slot(i)
			continue
		_setup_slot_at(i, ud)


func _find_unit_in_pool(unit_id: String) -> UnitData:
	for u in _pool:
		if u != null and u.unit_id == unit_id:
			return u
	return null


func _clear_slot(idx: int) -> void:
	if idx < 0 or idx >= _slots.size():
		return
	_slot_data[idx] = null
	var slot: VBoxContainer = _slots[idx]
	var card: SmallUnitCardV2 = _find_card_in_slot(slot)
	if card != null:
		# Card sichtbar lassen (Layout-Reservation), Inhalt löschen.
		card.visible = true
		card.clear_display()
	_set_price_label(slot, null)


# ── Header / Buttons State ───────────────────────────────────────────────────


func _refresh_header(_ignored = null) -> void:
	if _gold_label != null:
		_gold_label.text = str(_gold.gold)
	if _level_label != null:
		_level_label.text = "Lv.%d" % _level.current_level
	if _xp_label != null and _level.has_method("get_xp_in_level"):
		_xp_label.text = "%d / %d" % [_level.get_xp_in_level(),
				_level.xp_to_next_level()]
	_refresh_purchasable_state()


func _refresh_purchasable_state() -> void:
	for i in range(_slots.size()):
		var unit: UnitData = _slot_data[i]
		var slot: VBoxContainer = _slots[i]
		var card: SmallUnitCardV2 = _find_card_in_slot(slot)
		if card == null:
			continue
		if unit == null:
			card.modulate = Color(1, 1, 1, 0.4)
			continue
		var affordable: bool = _gold.can_afford(unit.cost) and _can_purchase
		card.modulate = Color(1, 1, 1, 1) if affordable else Color(0.5, 0.5, 0.5, 0.7)
	var cap_reached: bool = _active_event != null \
			and _rerolls_used >= EVENT_REROLL_CAP
	_reroll_btn.disabled = cap_reached \
			or not _gold.can_afford(_GoldManager.REROLL_COST)
	_buy_xp_btn.disabled = _first_shop_active \
			or not _gold.can_afford(_GoldManager.XP_BUY_COST) \
			or _level.current_level >= _LevelManager.MAX_LEVEL


# ── Click-Handler ────────────────────────────────────────────────────────────


func _on_buy_pressed(_card, slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _slot_data.size():
		return
	var unit: UnitData = _slot_data[slot_idx]
	if unit == null:
		return
	if not _can_purchase:
		return
	if not _gold.spend(unit.cost):
		return
	var existing_iid: int = _xp.get_instance_for_unit(unit.unit_id)
	if existing_iid >= 0:
		_xp.add_xp(existing_iid, _UnitXpManager.XP_PER_DUPLICATE_BUY)
		unit_xp_added.emit(unit.unit_id, existing_iid,
				_UnitXpManager.XP_PER_DUPLICATE_BUY)
	else:
		unit_purchased.emit(unit)
	_clear_slot(slot_idx)
	# Wenn der Kauf erstmaliger Erwerb war: alle anderen Slots mit derselben
	# Unit auf "+XP" umstellen (sie sind jetzt Duplikate).
	_refresh_slots_for_unit(unit.unit_id)
	_refresh_purchasable_state()


func _refresh_slots_for_unit(unit_id: String) -> void:
	for i in range(_slot_data.size()):
		var u: UnitData = _slot_data[i]
		if u != null and u.unit_id == unit_id:
			_setup_slot_at(i, u)


func _on_reroll_pressed() -> void:
	# M61: Event-mode caps rerolls at EVENT_REROLL_CAP (2). Standard-shop mode
	# remains uncapped.
	if _active_event != null and _rerolls_used >= EVENT_REROLL_CAP:
		return
	if not _gold.spend(_GoldManager.REROLL_COST):
		return
	if _active_event != null:
		_rerolls_used += 1
		_roll_for_event()
	else:
		_roll()


func _on_buy_xp_pressed() -> void:
	if _level.current_level >= _LevelManager.MAX_LEVEL:
		return
	if not _gold.spend(_GoldManager.XP_BUY_COST):
		return
	_level.add_xp(_LevelManager.XP_BUY_AMOUNT)
	_refresh_purchasable_state()


# ── Helpers ──────────────────────────────────────────────────────────────────


func _find_card_in_slot(slot: Node) -> SmallUnitCardV2:
	for child in slot.get_children():
		if child is SmallUnitCardV2:
			return child
	return null


func _set_price_label(slot: Node, unit, owned_iid: int = -1) -> void:
	var price_panel := slot.get_node_or_null("Price")
	if price_panel == null:
		return
	var label := price_panel.get_node_or_null("Label") as Label
	if label == null:
		return
	if unit == null:
		label.text = "—"
	elif owned_iid >= 0:
		label.text = "Gold: %d + XP: %d" % [unit.cost, _UnitXpManager.XP_PER_DUPLICATE_BUY]
	else:
		label.text = "Gold: %d" % unit.cost


func _input(event: InputEvent) -> void:
	# Tab togglet den Shop unabhängig von der aktuellen Sichtbarkeit. Wir
	# fangen das Event ab bevor Godots Default-Focus-Traversal greift.
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_TAB:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
		return
	# Klick-außerhalb-schließt wurde entfernt — der Spieler interagiert oft
	# parallel mit Bench/Inspector/Sell während der Shop offen ist. Schließen
	# geht weiter über X-Button, Esc, Shop-Button oder Tab.
