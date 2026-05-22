class_name MainScreenV2
extends Control

# Bridge-Controller für main_v2.tscn — zentrale Orchestrierung aller
# v2-Components mit den existierenden Autoloads / Controllern.
#
# Diese Datei ist ein lebendes Dokument: jede Phase aus dem Plan trägt
# hier ihren Block ein. TODO-Marker zeigen, was die jeweilige Phase
# noch ergänzen muss.
#
#   Phase 2 — Bench-Integration
#   Phase 3 — Grid-Integration
#   Phase 4 — PlayerInfo + RoundIndicator Live-Bindings
#   Phase 5 — Shop-Integration
#   Phase 6 — Inspector Live-Updates
#   Phase 7 — End-Modals (jetzt schon teilweise verdrahtet)
#   Phase 8 — PvE-Auswahl (jetzt schon verdrahtet)
#   Phase 9 — Main-Menu / Auth (außerhalb dieses Scripts)
#   Phase 10 — Sell-Flow

const RoundPhase    := preload("res://scripts/data/round_phase.gd")
const RoundType     := preload("res://scripts/data/round_type.gd")
const UnitData      := preload("res://scripts/data/unit_data.gd")
const SimChampion   := preload("res://scripts/battle/sim_champion.gd")
const BoardBuilder  := preload("res://scripts/battle/board_builder.gd")
const BattleSimulation := preload("res://scripts/battle/battle_simulation.gd")
const GhostSnapshot := preload("res://scripts/data/ghost_snapshot.gd")
const GhostUnit     := preload("res://scripts/data/ghost_unit.gd")
const RunRecord     := preload("res://scripts/data/run_record.gd")
const SavedRunState := preload("res://scripts/data/saved_run_state.gd")
const SmallUnitCardV2 := preload("res://scripts/ui/small_unit_card_v2.gd")
const _SmallCardScene := preload("res://scenes/small_unit_card_v2.tscn")
const _UnitXpManager  := preload("res://autoloads/unit_xp_manager.gd")
const GridControllerV2 := preload("res://scripts/board/grid_controller_v2.gd")

# ── v2-Components ────────────────────────────────────────────────────────────
@onready var _bench:           Node = $Bench
@onready var _enemy_grid:      Node = $MaxSize/AspectRatio/VBox/EnemyPanel/EnemyGrid
@onready var _player_grid:     Node = $MaxSize/AspectRatio/VBox/PlayerPanel/PlayerGrid
@onready var _player_info:     Node = $TopBar/PlayerInfo
@onready var _enemy_info:      Node = $TopBar/EnemyInfo
@onready var _round_indicator: Node = $TopBar/RoundIndicator
@onready var _shop_button:     Button = $ActionButtons/ShopButton
@onready var _fight_button:    Button = $ActionButtons/FightButton
@onready var _skip_button:     Button = $ActionButtons/SkipButton
@onready var _shop_modal:      Node = $ShopModal
@onready var _pve_selection:   Node = $PveSelection
@onready var _battle_end:      Node = $BattleEndOverlay
@onready var _run_over:        Node = $RunOverOverlay
@onready var _inspector:       Node = $InspectorPanel
@onready var _menu_button:     Button = $MenuButton
@onready var _ingame_menu:     Node = $IngameMenuModal

# ── Autoloads ────────────────────────────────────────────────────────────────
@onready var _gm:             Node = get_node("/root/GameManager")
@onready var _gold:           Node = get_node("/root/GoldManager")
@onready var _level:          Node = get_node("/root/LevelManager")
@onready var _xp:             Node = get_node("/root/UnitXpManager")
@onready var _ghost_pool:     Node = get_node("/root/GhostPoolManager")
@onready var _pve:            Node = get_node("/root/PveManager")
@onready var _run_mods:       Node = get_node("/root/RunModifierManager")
@onready var _crash_logger:   Node = get_node("/root/CrashLogger")
@onready var _player_identity:Node = get_node("/root/PlayerIdentity")
@onready var _network:        Node = get_node("/root/NetworkClient")
@onready var _prestige:       Node = get_node("/root/PrestigeManager")
@onready var _streak:         Node = get_node("/root/StreakManager")

# ── In-Scene Sub-Controller (eigene Nodes) ───────────────────────────────────
# RunController + BattleVisualizer + ShopController bleiben dieselbe Logik
# wie in main.tscn — werden bei Bedarf hier als Child-Knoten in main_v2.tscn
# angelegt (Phase 5 / Phase 6).
@onready var _run_controller     := get_node_or_null("RunController")
@onready var _battle_visualizer  := get_node_or_null("BattleVisualizer")
@onready var _shop_controller    := get_node_or_null("ShopController")

# ── Per-Battle State ─────────────────────────────────────────────────────────
var _last_deployed_iids: Array[int] = []
var _last_deployed: Array = []
var _pending_pve_diff: int = 0
var _last_pve_reward_text: String = ""
var _prefetched_ghost = null
var _last_battle_result = null
var _last_names: Dictionary = {}
var _last_teams: Dictionary = {}
var _last_round_number: int = 0


func _ready() -> void:
	_wire_action_buttons()
	_wire_player_info()
	_wire_round_indicator()
	_wire_bench()
	_wire_grid()
	_wire_shop()
	_wire_modals()
	_wire_inspector()
	_wire_ingame_menu()
	_kick_off_run()


func _wire_ingame_menu() -> void:
	if _menu_button != null:
		_menu_button.pressed.connect(_on_menu_button_pressed)


func _on_menu_button_pressed() -> void:
	if _ingame_menu != null and _ingame_menu.has_method("toggle"):
		_ingame_menu.toggle()


# ESC öffnet/schließt das Ingame-Menü. _unhandled_input statt _input, damit
# Inspector/Shop ihre eigene Click-Logik vorher konsumieren können.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_ESCAPE:
		if _ingame_menu != null and _ingame_menu.has_method("toggle"):
			_ingame_menu.toggle()
			get_viewport().set_input_as_handled()


func _wire_bench() -> void:
	if _bench == null:
		return
	if _bench.has_signal("drop_received"):
		_bench.drop_received.connect(_on_bench_drop)
	if _bench.has_signal("bench_full_changed"):
		_bench.bench_full_changed.connect(_on_bench_full_changed)


func _wire_grid() -> void:
	# Nur PlayerGrid hat accepts_drops=true und feuert drop_received.
	# EnemyGrid wird hier nicht verkabelt (keine Drop-Targets).
	if _player_grid != null and _player_grid.has_signal("drop_received"):
		_player_grid.drop_received.connect(_on_player_grid_drop)


# ── Wiring-Blöcke (jede Methode = ein klar abgegrenzter Verantwortungsbereich)


func _wire_action_buttons() -> void:
	if _run_controller != null:
		_fight_button.pressed.connect(_on_fight_pressed)
	if _skip_button != null and _battle_visualizer != null \
			and _battle_visualizer.has_method("skip_to_end"):
		_skip_button.pressed.connect(_battle_visualizer.skip_to_end)
	# ShopButton ist bereits in der Group "shop_button" — das ShopModal
	# verbindet sich selbst beim _ready() darauf.
	# Shop-Button + Fight-Button werden in Kampfphasen ausgeblendet.
	if _gm != null and _gm.has_signal("phase_started"):
		_gm.phase_started.connect(_on_phase_for_action_buttons)
	_on_phase_for_action_buttons(_gm.current_phase)


func _on_phase_for_action_buttons(phase: int) -> void:
	var in_combat: bool = phase == RoundPhase.PVE_ROUND or phase == RoundPhase.PVP_ROUND
	if _shop_button != null:
		_shop_button.visible = not in_combat
	if _fight_button != null:
		_fight_button.visible = not in_combat
	if _skip_button != null:
		_skip_button.visible = in_combat
	# Außerhalb der Kampfphase Timer-Anzeige neutralisieren.
	if not in_combat and _round_indicator != null \
			and _round_indicator.has_method("clear_battle_timer"):
		_round_indicator.clear_battle_timer()


func _wire_player_info() -> void:
	if _player_info == null:
		return
	if _player_info.has_method("set_player_name") and _player_identity != null:
		var pname: String = _player_identity.display_name
		if pname.is_empty():
			pname = "Spieler"
		_player_info.set_player_name(pname)
	if _player_info.has_method("set_gold"):
		_gold.gold_changed.connect(func(g): _player_info.set_gold(g))
		_player_info.set_gold(_gold.gold)
	if _player_info.has_method("set_level"):
		_level.level_changed.connect(func(lvl): _player_info.set_level(lvl))
		_player_info.set_level(_level.current_level)
	if _player_info.has_method("set_wins"):
		_gm.wins_changed.connect(func(w): _player_info.set_wins(w, _gm.MAX_WINS))
		_player_info.set_wins(_gm.wins, _gm.MAX_WINS)
	if _player_info.has_method("set_prestige") and _prestige != null:
		_prestige.prestige_changed.connect(
				func(v): _player_info.set_prestige(v, _prestige.MAX_PRESTIGE))
		_player_info.set_prestige(_prestige.prestige, _prestige.MAX_PRESTIGE)
	if _player_info.has_method("set_xp") and _level.has_signal("xp_changed"):
		# xp_changed feuert nur den raw cumulative XP — Header braucht
		# in-level + zum-nächsten via die Helper am LevelManager.
		_level.xp_changed.connect(func(_xp_raw):
				_player_info.set_xp(_level.get_xp_in_level(),
						_level.xp_to_next_level()))
		_player_info.set_xp(_level.get_xp_in_level(),
				_level.xp_to_next_level())
	# EnemyInfo: initial alles auf "?" — wird via Phase-Signal beim Wechsel
	# in den Kampf revealed.
	_refresh_enemy_info(_gm.current_round, _gm.get_round_type(_gm.current_round))
	if _gm != null and _gm.has_signal("phase_started"):
		_gm.phase_started.connect(_on_phase_for_enemy_info)


func _wire_round_indicator() -> void:
	if _round_indicator == null:
		return
	# Dots-Default 10 (= MAX_WINS, minimaler Pfad bei 100%-Winrate). Wenn
	# die tatsächliche Runde drüber geht (Niederlagen), wächst total_rounds
	# in _on_round_started_v2 dynamisch mit.
	if _round_indicator.has_method("set_total_rounds"):
		_round_indicator.set_total_rounds(_gm.MAX_WINS)
	if _round_indicator.has_method("set_current_round"):
		_gm.round_started.connect(_on_round_started_v2)
		_round_indicator.set_current_round(_gm.current_round)
	# Live-Timer: BattleVisualizer emittiert pro Tick, Indicator zeigt
	# Countdown bis Sturmstart bzw. "Sturm + elapsed" sobald Sturm läuft.
	if _battle_visualizer != null and _battle_visualizer.has_signal("tick_changed") \
			and _round_indicator.has_method("set_battle_tick"):
		_battle_visualizer.tick_changed.connect(_round_indicator.set_battle_tick)
	if _round_indicator.has_method("clear_battle_timer"):
		_round_indicator.clear_battle_timer()


func _wire_shop() -> void:
	# shop_modal_v2 enthält jetzt die volle Controller-Logik (Phase 5).
	# Bridge fängt nur die Käufe ab → leitet an Bench.
	if _shop_modal == null:
		return
	if _shop_modal.has_signal("unit_purchased"):
		_shop_modal.unit_purchased.connect(_on_unit_purchased)
	if _shop_modal.has_signal("unit_xp_added"):
		_shop_modal.unit_xp_added.connect(_on_unit_xp_added)
	# RunController kann den Shop von außen öffnen (z.B. zu Run-Start mit
	# first_shop = true für reduzierte Odds).
	if _run_controller != null and _run_controller.has_signal("shop_should_open"):
		_run_controller.shop_should_open.connect(_on_shop_should_open)
	if _run_controller != null and _run_controller.has_signal("shop_should_close"):
		_run_controller.shop_should_close.connect(_shop_modal.close)


func _on_shop_should_open(first_shop: bool) -> void:
	if _shop_modal.has_method("open"):
		_shop_modal.open(first_shop)


func _wire_modals() -> void:
	# BattleEnd
	if _battle_visualizer != null and _battle_visualizer.has_signal("battle_finished"):
		_battle_visualizer.battle_finished.connect(_on_battle_finished)
	if _battle_end.has_signal("dismissed"):
		_battle_end.dismissed.connect(_on_battle_end_dismissed)

	# RunOver
	# Wichtig: _delete_saved_run() darf NICHT direkt aus run_won/run_lost
	# gerufen werden — _upload_run_record() startet schon einen HTTP-Request
	# und blockt _pending_op. Ein synchron folgender DELETE würde mit
	# "request in flight" abgewiesen und der Save bliebe in der DB.
	# Stattdessen einen one-shot Listener auf run_uploaded registrieren —
	# danach ist der Channel wieder frei und DELETE kommt durch.
	if _run_controller != null:
		if _run_controller.has_signal("run_won"):
			_run_controller.run_won.connect(_on_run_won_end)
		if _run_controller.has_signal("run_lost"):
			_run_controller.run_lost.connect(_on_run_lost_end)
	if _run_over.has_signal("new_run_requested"):
		_run_over.new_run_requested.connect(_on_new_run)

	# PvE-Auswahl — Modal öffnet sich VOR dem Phasenwechsel (siehe
	# _on_fight_pressed); battle_should_start signalisiert dann nur noch den
	# tatsächlichen Start des Kampfes nach erfolgter Auswahl.
	if _run_controller != null and _run_controller.has_signal("battle_should_start"):
		_run_controller.battle_should_start.connect(_on_battle_should_start)
	if _pve_selection.has_signal("difficulty_selected"):
		_pve_selection.difficulty_selected.connect(_on_pve_difficulty_selected)


func _wire_inspector() -> void:
	# Phase 10: Sell-Flow
	if _inspector.has_signal("sell_requested"):
		_inspector.sell_requested.connect(_on_sell_requested)
	# Phase 6: Inspector Live-Updates passieren intern im Inspector über
	# Polling der small-card State-Vars (siehe Plan). Keine zusätzliche
	# Verdrahtung hier nötig.

	# Sell-Button nur in Pre-Round sichtbar.
	if _inspector.has_method("set_sell_enabled"):
		_gm.phase_started.connect(func(phase):
			var is_pre: bool = phase == RoundPhase.PRE_ROUND \
				or phase == RoundPhase.PRE_ROUND_SPECIAL
			_inspector.set_sell_enabled(is_pre))


func _kick_off_run() -> void:
	# Async-Multiplayer Auth (fire-and-forget — Spiel läuft offline weiter
	# wenn das Backend nicht erreicht wird). Wenn schon im MainMenu eingeloggt
	# ist NetworkClient bereits authenticated → kein Re-Auth nötig.
	if _network.has_signal("authenticated"):
		if not _network.authenticated.is_connected(_on_network_authenticated):
			_network.authenticated.connect(_on_network_authenticated)
	if not _network.is_authenticated() and _player_identity.has_credentials():
		_network.login(_player_identity.username, _player_identity.password)

	# Save-Trigger: bei jedem PRE_ROUND-Phasenstart Server-Save erzeugen/updaten.
	if not _gm.phase_started.is_connected(_on_phase_for_save):
		_gm.phase_started.connect(_on_phase_for_save)

	# M40 — Resume-Flow: wenn pending_saved_state da ist (vom Continue-Klick
	# gesetzt), Run aus State restoren statt frisch starten.
	if _network != null and _network.pending_saved_state != null:
		var state: SavedRunState = _network.pending_saved_state
		_network.pending_saved_state = null
		_resume_run(state)
		return

	if _run_controller != null:
		_run_controller.start_run()


# Save bei jedem PRE_ROUND-Phasenstart. PRE_ROUND_SPECIAL (Run-Start) wird
# auch gespeichert — dann existiert der Save schon ab dem allerersten Shop.
func _on_phase_for_save(phase: int) -> void:
	if phase != RoundPhase.PRE_ROUND and phase != RoundPhase.PRE_ROUND_SPECIAL:
		return
	if _network == null or not _network.is_authenticated():
		return
	var state: SavedRunState = _build_saved_state()
	_network.upload_saved_run(state)


func _delete_saved_run() -> void:
	if _network == null or not _network.is_authenticated():
		return
	_network.delete_saved_run()


# M40 — Resume eines gespeicherten Runs. Ersetzt start_run() wenn der
# pending_saved_state da ist. Stellt alle Manager-Felder direkt wieder her,
# rebuilds Bench/Grid/Shop, dann gewählter Phase rein damit das UI weiterläuft.
func _resume_run(state: SavedRunState) -> void:
	# Reset zuerst — gleiche Garantie wie start_run, dann State direkt setzen.
	_gold.reset_for_new_run()
	_level.reset_for_new_run()
	_prestige.reset_for_new_run()
	_streak.reset_for_new_run()
	_xp.reset_for_new_run()
	_run_mods.reset_for_new_run()
	_gm.reset_for_new_run()

	# Manager-Scalars direkt überschreiben.
	_gm.current_run_id = state.run_id
	_gm.current_round = state.current_round
	_gm.wins = state.wins
	_gold.gold = state.gold
	_level.current_level = state.player_level
	_level.current_xp = state.player_xp
	if _prestige != null:
		_prestige.prestige = state.prestige
	if _streak != null:
		_streak.current_streak = state.current_streak

	# Per-Unit XP/Level rebuild. register_unit setzt iid==next_instance_id;
	# damit die iids aus dem Save erhalten bleiben, setzen wir next_instance_id
	# pro Unit manuell und greifen direkt in die Manager-Dicts.
	for u in state.units:
		var iid: int = int(u.get("iid", -1))
		var unit_id: String = String(u.get("unit_id", ""))
		var xp: int = int(u.get("xp", 0))
		var lvl: int = int(u.get("level", 1))
		if iid < 0 or unit_id == "":
			continue
		_xp.instance_xp[iid] = xp
		_xp.instance_levels[iid] = lvl
		_xp._instance_unit_id[iid] = unit_id
		_xp._owned_units[unit_id] = iid
		# UnitData-Cache befüllen damit later operations (z.B. Shop-Lookup)
		# nicht erneut von disk laden müssen.
		if not _xp._unit_data_cache.has(unit_id):
			var ud: UnitData = BoardBuilder.load_unit_data(unit_id)
			if ud != null:
				_xp._unit_data_cache[unit_id] = ud
	_xp.next_instance_id = state.next_instance_id

	# Modifier rebuild — direkte Dict-Injektion (keine signal_changed-Spam).
	for iid_str in state.modifiers.keys():
		var iid_int: int = int(iid_str)
		var bucket = state.modifiers[iid_str]
		if bucket is Dictionary:
			_run_mods.instance_modifiers[iid_int] = (bucket as Dictionary).duplicate(true)

	# Bench-Visuals neu instanziieren.
	for b in state.bench:
		var iid: int = int(b.get("iid", -1))
		var slot_index: int = int(b.get("slot_index", -1))
		if iid < 0 or slot_index < 0:
			continue
		var unit_id: String = _xp._instance_unit_id.get(iid, "")
		var ud: UnitData = BoardBuilder.load_unit_data(unit_id)
		if ud == null:
			continue
		var visual: SmallUnitCardV2 = _SmallCardScene.instantiate()
		_bench.place_at(slot_index, visual, ud, iid)
		_setup_visual(visual, ud, iid)

	# Grid-Visuals.
	for b in state.board:
		var iid: int = int(b.get("iid", -1))
		var col: int = int(b.get("col", -1))
		var row: int = int(b.get("row", -1))
		if iid < 0 or col < 0 or row < 0:
			continue
		var unit_id: String = _xp._instance_unit_id.get(iid, "")
		var ud: UnitData = BoardBuilder.load_unit_data(unit_id)
		if ud == null:
			continue
		var visual: SmallUnitCardV2 = _SmallCardScene.instantiate()
		_player_grid.place_unit(col, row, visual, ud, iid)
		_setup_visual(visual, ud, iid)

	# Shop-Slots: ShopModal.restore_slots() füllt direkt ohne neu zu würfeln.
	if _shop_modal != null and _shop_modal.has_method("restore_slots"):
		_shop_modal.restore_slots(state.shop_slots, state.shop_first_active)

	# UI-Signale nachträglich emittieren — die direkten Feld-Assignments oben
	# triggern keine *_changed-Signale, also würden PlayerInfo / RoundIndicator
	# auf den Reset-Werten (Runde 1, 0 Gold, Lvl 1 …) hängenbleiben.
	_gold.gold_changed.emit(_gold.gold)
	_level.level_changed.emit(_level.current_level)
	_level.xp_changed.emit(_level.current_xp)
	_gm.wins_changed.emit(_gm.wins)
	_gm.round_started.emit(_gm.current_round, _gm.get_round_type(_gm.current_round))
	if _prestige != null:
		_prestige.prestige_changed.emit(_prestige.prestige)
	if _streak != null:
		_streak.streak_changed.emit(_streak.current_streak)

	# Phasenwechsel ohne Side-Effects: RunController._on_phase_started würde
	# bei PRE_ROUND_SPECIAL einen Shop-Reroll auslösen und bei PRE_ROUND
	# nochmal XP_PER_ROUND vergeben. _on_phase_for_save würde den gerade
	# geladenen State direkt wieder hochladen (mit den überschriebenen
	# Slots). Beide während enter_phase abkoppeln, danach reattachen.
	var rc_was_connected: bool = _run_controller != null \
			and _gm.phase_started.is_connected(_run_controller._on_phase_started)
	if rc_was_connected:
		_gm.phase_started.disconnect(_run_controller._on_phase_started)
	var save_was_connected: bool = _gm.phase_started.is_connected(_on_phase_for_save)
	if save_was_connected:
		_gm.phase_started.disconnect(_on_phase_for_save)

	_gm.enter_phase(state.current_phase, true)

	if rc_was_connected:
		_gm.phase_started.connect(_run_controller._on_phase_started)
	if save_was_connected:
		_gm.phase_started.connect(_on_phase_for_save)

	# Shop war beim Save sichtbar — manuell ohne Re-Roll wieder einblenden.
	# (PRE_ROUND_SPECIAL = Run-Start mit first-shop, PRE_ROUND = normaler
	# Pre-Round-Shop. PVE/PVP-Phasen werden gar nicht gespeichert.)
	if _shop_modal != null and _shop_modal.has_method("show_without_roll") \
			and (state.current_phase == RoundPhase.PRE_ROUND \
				or state.current_phase == RoundPhase.PRE_ROUND_SPECIAL):
		_shop_modal.show_without_roll()


func _build_saved_state() -> SavedRunState:
	var s := SavedRunState.new()
	# Manager-Scalars.
	s.run_id = _gm.current_run_id
	s.current_round = _gm.current_round
	s.current_phase = _gm.current_phase
	s.wins = _gm.wins
	s.gold = _gold.gold
	s.player_level = _level.current_level
	s.player_xp = _level.current_xp
	s.prestige = maxi(_prestige.prestige, 0) if _prestige != null else 0
	s.current_streak = _streak.current_streak if _streak != null else 0
	s.next_instance_id = _xp.next_instance_id

	# Per-Unit: alle bekannten iids aus UnitXpManager.
	for iid in _xp.instance_xp.keys():
		var unit_id: String = _xp._instance_unit_id.get(iid, "")
		if unit_id == "":
			continue
		s.units.append({
			"iid":     iid,
			"unit_id": unit_id,
			"xp":      _xp.instance_xp.get(iid, 0),
			"level":   _xp.instance_levels.get(iid, 1),
		})

	# RunModifier-Buckets als String-Keys (JSON-safe).
	for iid in _run_mods.instance_modifiers.keys():
		s.modifiers[str(iid)] = _run_mods.instance_modifiers[iid].duplicate(true)

	# Bench-Placements.
	if _bench != null:
		for i in range(5):
			var slot = _bench.get_slot(i)
			if slot != null and slot.is_occupied():
				s.bench.append({"iid": slot.instance_id, "slot_index": i})

	# Grid-Placements.
	if _player_grid != null and _player_grid.has_method("collect_placements"):
		for p in _player_grid.collect_placements():
			s.board.append({"iid": p.instance_id, "col": p.col, "row": p.row})

	# Shop-Slots: aktuelle UnitData je Slot (oder "" für leer).
	if _shop_modal != null:
		var slot_data = _shop_modal.get("_slot_data")
		if slot_data is Array:
			for ud in slot_data:
				s.shop_slots.append(ud.unit_id if ud != null else "")
		var first_active = _shop_modal.get("_first_shop_active")
		s.shop_first_active = bool(first_active) if first_active != null else false

	return s


# ── Event-Handler ────────────────────────────────────────────────────────────


func _on_network_authenticated(success: bool, error_msg: String) -> void:
	if success:
		print("[MainV2] NetworkClient authenticated as ", _network.get_record_id())
	else:
		push_warning("[MainV2] auth failed: " + error_msg)


func _on_round_started_v2(round_num: int, round_type: int) -> void:
	# Dots wachsen mit der Rundenzahl wenn Niederlagen total_rounds übersteigen.
	if _round_indicator.has_method("set_total_rounds") \
			and round_num > _round_indicator.total_rounds:
		_round_indicator.set_total_rounds(round_num)
	if _round_indicator.has_method("set_current_round"):
		_round_indicator.set_current_round(round_num)
	_refresh_enemy_info(round_num, round_type)
	# M36 — PvP-Runden async einen Cloud-Ghost prefetchen.
	_prefetched_ghost = null
	if round_type != RoundType.PVP:
		return
	call_deferred("_prefetch_pvp_ghost")


# Während der Pre-Round-Phase ist der Gegner noch unbekannt — wir zeigen
# nur "?"-Platzhalter. Die echten Daten kommen via _reveal_enemy_info()
# wenn die Kampfphase startet, bzw. via _prefetch_pvp_ghost() für PvP-Ghosts.
func _refresh_enemy_info(_round_num: int, _round_type: int) -> void:
	if _enemy_info == null:
		return
	if _enemy_info.has_method("set_enemy_name"):
		_enemy_info.set_enemy_name("?")
	if _enemy_info.has_method("set_level"):
		_enemy_info.set_level(0)  # → "Lv.?"
	if _enemy_info.has_method("set_prestige"):
		_enemy_info.set_prestige(0, 0)  # → "—"


func _on_phase_for_enemy_info(phase: int) -> void:
	if phase == RoundPhase.PVE_ROUND or phase == RoundPhase.PVP_ROUND:
		var rt: int = _gm.get_round_type(_gm.current_round)
		_reveal_enemy_info(_gm.current_round, rt)


# Wird beim Übergang in PVE_ROUND / PVP_ROUND gerufen — jetzt darf der
# Gegner-Name + Level enthüllt werden.
func _reveal_enemy_info(round_num: int, round_type: int) -> void:
	if _enemy_info == null:
		return
	if round_type == RoundType.PVE:
		if _enemy_info.has_method("set_enemy_name"):
			_enemy_info.set_enemy_name("PvE Welle %d" % round_num)
		if _enemy_info.has_method("set_level"):
			_enemy_info.set_level(round_num)
	else:
		# PvP-Ghost wird in _prefetch_pvp_ghost() abgefüllt sobald er da ist.
		# Falls schon prefetched: jetzt anzeigen, sonst bleibt "?" bis Fetch da.
		if _prefetched_ghost != null:
			_apply_ghost_to_enemy_info(_prefetched_ghost)


func _prefetch_pvp_ghost() -> void:
	if _ghost_pool == null:
		return
	var ghost: GhostSnapshot = await _ghost_pool.get_ghost_for_round_async(
			_gm.current_round, _gm.current_run_id)
	_prefetched_ghost = ghost
	# Während Pre-Phase Ghost zwar geprefetched aber NICHT angezeigt — der
	# Reveal passiert beim Kampf-Phase-Wechsel via _reveal_enemy_info().


func _apply_ghost_to_enemy_info(ghost: GhostSnapshot) -> void:
	if ghost == null or _enemy_info == null:
		return
	# Name: bevorzugt display_name aus dem Snapshot (ab Schema v3). Fallback
	# auf gekürzte player_id, "Bot" für Generator-Ghosts, "Gegner" als
	# letzte Bastion.
	var label: String = "Gegner"
	if ghost.display_name != "":
		label = ghost.display_name
	elif ghost.run_id == -1:
		label = "Bot"
	elif ghost.player_id != "":
		label = "Gegner #" + ghost.player_id.substr(0, 6)
	if _enemy_info.has_method("set_enemy_name"):
		_enemy_info.set_enemy_name(label)
	if _enemy_info.has_method("set_level"):
		_enemy_info.set_level(ghost.player_level)
	# Prestige nur wenn vorhanden (>= 0). Sonst "—" via set_prestige(0, 0).
	if _enemy_info.has_method("set_prestige"):
		if ghost.prestige >= 0:
			var max_p: int = _prestige.MAX_PRESTIGE if _prestige != null else 15
			_enemy_info.set_prestige(ghost.prestige, max_p)
		else:
			_enemy_info.set_prestige(0, 0)


static func _classify_ghost_source(ghost: GhostSnapshot) -> String:
	if ghost == null:
		return "null"
	if ghost.run_id == -1:
		return "generator"
	if ghost.player_id != "":
		return "cloud"
	return "local"


func _on_fight_pressed() -> void:
	# PvE-Runden: zuerst Schwierigkeit wählen, dann erst die Phase wechseln.
	# So bleibt der Spieler bei Modal-Close in PRE_ROUND und kann Fight erneut
	# drücken — andernfalls würde confirm_pre_round die Phase auf PVE_ROUND
	# setzen, was Fight/Shop-Button ausblendet und den Spieler blockiert.
	var rt: int = _gm.get_round_type(_gm.current_round)
	if rt == RoundType.PVE and _pending_pve_diff == 0:
		if _pve_selection.has_method("open"):
			_pve_selection.open()
		return
	if _run_controller != null:
		_run_controller.confirm_pre_round()


func _on_battle_should_start(round_type: int) -> void:
	_start_battle(round_type)


func _on_pve_difficulty_selected(difficulty: int) -> void:
	_pending_pve_diff = difficulty
	if _run_controller != null and _run_controller.has_method("set_pve_difficulty"):
		_run_controller.set_pve_difficulty(difficulty)
	# Jetzt erst in die Combat-Phase wechseln — _on_battle_should_start
	# triggert dann _start_battle.
	if _run_controller != null:
		_run_controller.confirm_pre_round()


func _on_battle_finished(winner_team: int) -> void:
	# Ties count as a player win — no draws in the game loop.
	if winner_team == -1:
		winner_team = 0
	var won: bool = winner_team == 0
	var reward_text: String = _last_pve_reward_text if (
		_gm.get_round_type(_gm.current_round) == RoundType.PVE and won) else ""
	if _battle_end.has_method("show_result"):
		_battle_end.show_result(winner_team, reward_text,
				_last_battle_result, _last_names, _last_teams)
	# IIDs für die post-dismiss-Verarbeitung zwischenspeichern.
	var iids: Array[int] = _last_deployed_iids.duplicate()
	_battle_end.set_meta("pending_iids", iids)
	_battle_end.set_meta("pending_won", won)


func _on_battle_end_dismissed() -> void:
	_proceed_after_combat()


func _proceed_after_combat() -> void:
	var iids: Array[int] = _battle_end.get_meta("pending_iids", [] as Array[int])
	var won: bool = _battle_end.get_meta("pending_won", false)

	# Kampf-Visuals von beiden Grids freien — BattleVisualizer MOVE-Events
	# können Units reparenten ohne tile-tracking zu updaten, also walken wir
	# alle Cells direkt.
	_clear_grid_children(_player_grid)
	_clear_grid_children(_enemy_grid)
	for p in _player_grid.collect_placements():
		_player_grid.remove_unit_silent(p.col, p.row)

	# Run-permanente Grants committen NACH dem Playback — sonst würden die
	# Visuals während Playback schon auf den Post-Fight-Stats starten.
	if _last_battle_result != null and _run_controller != null:
		_run_controller.commit_permanent_grants(_last_battle_result.permanent_grants)

	# Überlebende Units zurück auf ihre Pre-Battle Positionen — MUSS vor
	# report_battle_result laufen, weil das via advance_round → enter_phase
	# den PRE_ROUND-Save triggert; ohne re-placement wäre state.board leer
	# und beim Resume tauchten keine Board-Units mehr auf.
	for entry in _last_deployed:
		var fresh: SmallUnitCardV2 = _SmallCardScene.instantiate()
		_player_grid.place_unit(entry.ui_col, entry.ui_row, fresh,
				entry.unit_data, entry.iid)
		_setup_visual(fresh, entry.unit_data, entry.iid)

	if _run_controller != null:
		_run_controller.report_battle_result(won, iids)

	_last_deployed_iids = []
	_last_deployed = []
	_pending_pve_diff = 0
	_last_pve_reward_text = ""
	_last_battle_result = null
	_last_names = {}
	_last_teams = {}
	_last_round_number = 0


func _on_run_won_end() -> void:
	_run_over.show_result(true)
	_upload_run_record(true)
	_arm_delete_after_upload()


func _on_run_lost_end() -> void:
	_run_over.show_result(false)
	_upload_run_record(false)
	_arm_delete_after_upload()


# Registriert einen one-shot Listener auf NetworkClient.run_uploaded, der
# den Mid-Run-Save löscht sobald der RunRecord-Upload durch ist. Direkter
# DELETE-Aufruf würde gegen das laufende POST race (NetworkClient erlaubt
# nur einen In-Flight-Request) und mit "request in flight" abgewiesen.
func _arm_delete_after_upload() -> void:
	if _network == null or not _network.has_signal("run_uploaded"):
		return
	if _network.run_uploaded.is_connected(_on_run_uploaded_for_delete):
		return
	_network.run_uploaded.connect(_on_run_uploaded_for_delete, CONNECT_ONE_SHOT)


func _on_run_uploaded_for_delete(_success: bool, _msg: String) -> void:
	_delete_saved_run()


func _on_new_run() -> void:
	# Bench + Grid leeren bevor der neue Run startet.
	if _bench != null and _bench.has_method("remove_unit"):
		for i in range(5):
			var r: Dictionary = _bench.remove_unit(i)
			if r.has("visual") and r.visual != null \
					and is_instance_valid(r.visual):
				r.visual.queue_free()
	if _player_grid != null and _player_grid.has_method("collect_placements"):
		for p in _player_grid.collect_placements():
			var r: Dictionary = _player_grid.remove_unit(p.col, p.row)
			if r.has("visual") and r.visual != null \
					and is_instance_valid(r.visual):
				r.visual.queue_free()
	_clear_grid_children(_enemy_grid)
	if _run_controller != null:
		_run_controller.start_run()


func _on_unit_purchased(unit_data: UnitData) -> void:
	if _bench == null or not _bench.has_method("has_room"):
		return
	if not _bench.has_room():
		return
	_add_unit_to_bench(unit_data)


func _add_unit_to_bench(unit_data: UnitData) -> void:
	var iid: int = _xp.register_unit(unit_data.unit_id, unit_data)
	var visual: SmallUnitCardV2 = _SmallCardScene.instantiate()
	_bench.add_unit(visual, unit_data, iid)
	_setup_visual(visual, unit_data, iid)


# Initialisiert eine v2-Card mit den effektiven Stats (Level + Run-Buffs
# berücksichtigt). Wird beim Kauf und beim Refresh nach XP/Level-Up genutzt.
func _setup_visual(visual: SmallUnitCardV2, unit_data: UnitData, iid: int,
		is_enemy: bool = false) -> void:
	var lvl: int = _xp.get_level(iid) if iid >= 0 else 1
	var xp_in: int = -1
	var xp_next: int = -1
	if iid >= 0:
		xp_in = _UnitXpManager.xp_in_level(_xp.get_xp(iid), lvl)
		xp_next = _UnitXpManager.xp_to_next_level(lvl)
	var mods: Dictionary = _run_mods.get_modifiers(iid) if iid >= 0 else {}
	var display_ud: UnitData = BoardBuilder.effective_unit_data(unit_data, lvl, mods)
	visual.setup(display_ud, is_enemy, lvl, xp_in, xp_next, iid)
	visual.set_hp(display_ud.max_hp, display_ud.max_hp)


func _on_unit_xp_added(_unit_id: String, iid: int, _amount: int) -> void:
	_refresh_visual_for_iid(iid)


func _refresh_visual_for_iid(iid: int) -> void:
	var v: SmallUnitCardV2 = null
	var ud: UnitData = null
	# Bench durchsuchen
	if _bench != null and _bench.has_method("find_visual_by_iid"):
		v = _bench.find_visual_by_iid(iid)
		if v != null:
			for i in range(5):
				var s = _bench.get_slot(i)
				if s != null and s.is_occupied() and s.instance_id == iid:
					ud = s.unit_data
					break
	# Grid durchsuchen (Phase 3 — sobald GridControllerV2 existiert)
	if v == null and _player_grid != null and _player_grid.has_method("find_visual_by_iid"):
		v = _player_grid.find_visual_by_iid(iid)
		if v != null and _player_grid.has_method("collect_placements"):
			for p in _player_grid.collect_placements():
				if p.instance_id == iid:
					ud = p.unit_data
					break
	if v != null and ud != null:
		_setup_visual(v, ud, iid)


# ── Drag & Drop mit Swap-Support ─────────────────────────────────────────────


func _on_bench_drop(target_slot: int, payload: Dictionary) -> void:
	var source_kind: String = payload.get("source_kind", "")
	var source_pos = payload.get("source_pos")

	# Was liegt aktuell im Ziel-Slot?
	var target_existing: Dictionary = {}
	var target_slot_node = _bench.get_slot(target_slot)
	if target_slot_node != null and target_slot_node.has_method("peek_occupant"):
		target_existing = target_slot_node.peek_occupant()

	# Source freigeben
	var moved: Dictionary = _release_source(payload)
	if moved.is_empty():
		return

	# Ziel war besetzt → Swap: Ziel-Unit zurück auf Source-Position
	if not target_existing.is_empty():
		_bench.remove_unit(target_slot)
		_place_at(source_kind, source_pos, target_existing)

	# Source-Unit ins Ziel
	_bench.place_at(target_slot, moved.visual, moved.unit_data, moved.instance_id)


func _on_player_grid_drop(target_col: int, target_row: int,
		payload: Dictionary) -> void:
	var source_kind: String = payload.get("source_kind", "")
	var source_pos = payload.get("source_pos")

	# Was liegt in der Ziel-Cell?
	var target_existing: Dictionary = {}
	var target_cell = _player_grid.get_tile(target_col, target_row)
	if target_cell != null and target_cell.has_method("peek_occupant"):
		target_existing = target_cell.peek_occupant()

	# Board-Cap: bench→empty-cell darf nicht über board_slots() gehen.
	# Grid→Grid (Reposition) und Swap (Ziel besetzt) zählen netto +0 → erlaubt.
	if source_kind == "bench" and target_existing.is_empty():
		var cap: int = _level.board_slots()
		var current: int = _player_grid.count_occupied()
		if current >= cap:
			_flash_board_full_warning()
			return

	# Source freigeben
	var moved: Dictionary = _release_source(payload)
	if moved.is_empty():
		return

	# Ziel war besetzt → Swap: Ziel-Unit zurück auf Source-Position
	if not target_existing.is_empty():
		_player_grid.remove_unit(target_col, target_row)
		_place_at(source_kind, source_pos, target_existing)

	# Source-Unit ins Ziel
	_player_grid.place_unit(target_col, target_row, moved.visual,
			moved.unit_data, moved.instance_id)


func _on_bench_full_changed(is_full: bool) -> void:
	# Shop-Buttons disablen wenn voll. ShopModal API wird in Phase 5 ergänzt.
	if _shop_modal != null and _shop_modal.has_method("set_can_purchase"):
		_shop_modal.set_can_purchase(not is_full)


func _release_source(payload: Dictionary) -> Dictionary:
	var kind: String = payload.get("source_kind", "")
	var pos = payload.get("source_pos")
	if kind == "bench" and _bench != null:
		return _bench.remove_unit(int(pos))
	if kind == "board" and _player_grid != null and _player_grid.has_method("remove_unit"):
		var v: Vector2i = pos
		return _player_grid.remove_unit(v.x, v.y)
	return {}


func _place_at(source_kind: String, source_pos, occupant: Dictionary) -> void:
	if occupant.is_empty():
		return
	if source_kind == "bench" and _bench != null:
		_bench.place_at(int(source_pos), occupant.visual,
				occupant.unit_data, occupant.instance_id)
	elif source_kind == "board" and _player_grid != null \
			and _player_grid.has_method("place_unit"):
		var v: Vector2i = source_pos
		_player_grid.place_unit(v.x, v.y, occupant.visual,
				occupant.unit_data, occupant.instance_id)


func _flash_board_full_warning() -> void:
	# Roter Flash auf dem Level-Label im PlayerInfo — signalisiert dass das
	# Board-Limit (board_slots = Spieler-Level) erreicht ist.
	if _player_info == null:
		return
	var lvl_label := _player_info.get_node_or_null(
			"HBox/InfoMargin/Info/NameRow/Level") as Label
	if lvl_label == null:
		return
	var t := create_tween()
	t.tween_property(lvl_label, "modulate", Color(1, 0.4, 0.4, 1), 0.08)
	t.tween_property(lvl_label, "modulate", Color.WHITE, 0.25)


func _on_sell_requested(card) -> void:
	if card == null:
		return
	var iid: int = card._iid
	var unit_data: UnitData = card._unit_data
	if unit_data == null or iid < 0:
		return
	# Position der Card im Bench/Grid finden — daraus payload bauen.
	var payload: Dictionary = _find_card_payload(iid)
	if payload.is_empty():
		return
	var moved: Dictionary = _release_source(payload)
	if moved.is_empty():
		return
	if moved.has("visual") and moved.visual != null \
			and is_instance_valid(moved.visual):
		moved.visual.queue_free()
	_xp.unregister_unit(iid)
	_run_mods.unregister_unit(iid)
	_gold.add(unit_data.cost)
	# Inspector schließen — die Card existiert nicht mehr.
	if _inspector != null:
		_inspector.visible = false


# Sucht eine Unit im Bench oder Grid und gibt den Drag-Style-Payload zurück.
func _find_card_payload(iid: int) -> Dictionary:
	if _bench != null and _bench.has_method("get_slot"):
		for i in range(5):
			var s = _bench.get_slot(i)
			if s != null and s.is_occupied() and s.instance_id == iid:
				return {"source_kind": "bench", "source_pos": i}
	if _player_grid != null and _player_grid.has_method("collect_placements"):
		for p in _player_grid.collect_placements():
			if p.instance_id == iid:
				return {"source_kind": "board",
					"source_pos": Vector2i(p.col, p.row)}
	return {}


# ── Battle-Setup (Stub, wird von Phase 3 / 5 ausgebaut) ──────────────────────


func _start_battle(round_type: int) -> void:
	var enemy_lineup: Array[SimChampion]
	if round_type == RoundType.PVE:
		var board = _pve.get_board(_gm.current_round, _pending_pve_diff,
				_gm.current_run_id)
		enemy_lineup = BoardBuilder.build(board.units, 1)
		var reward = _pve.get_rewards(_pending_pve_diff)
		_last_pve_reward_text = "+%d Gold, +%d XP" % [reward.gold, reward.player_xp] \
				if reward != null else ""
	else:
		var ghost: GhostSnapshot = null
		if _prefetched_ghost != null:
			ghost = _prefetched_ghost
			# NICHT auf null setzen — _on_phase_for_enemy_info läuft im
			# selben Frame nach _start_battle und braucht den Ghost noch.
			# Cleanup passiert in _on_round_started_v2 beim nächsten Round-Start.
		else:
			ghost = _ghost_pool.get_ghost_for_round(
					_gm.current_round, _gm.current_run_id)
		enemy_lineup = BoardBuilder.build(ghost.board, 1)
		_last_pve_reward_text = ""

	# Player lineup: UI rows 0-2 → sim rows 3-5.
	var ui_placements: Array = _player_grid.collect_placements()
	var sim_placements: Array = []
	for p in ui_placements:
		sim_placements.append({
			"unit_data":   p.unit_data,
			"instance_id": p.instance_id,
			"col":         p.col,
			"row":         p.row + 3,
		})
	var player_lineup: Array[SimChampion] = BoardBuilder.build_player_lineup(
			sim_placements, _xp)
	# Run-permanente Stat-Grants applyen.
	for sc in player_lineup:
		if sc.instance_id >= 0:
			_run_mods.apply_to_champion(sc.instance_id, sc)
	_last_deployed_iids = []
	_last_deployed = []
	for i in range(sim_placements.size()):
		var sp = sim_placements[i]
		var ui = ui_placements[i]
		_last_deployed_iids.append(sp.instance_id)
		_last_deployed.append({
			"iid":       sp.instance_id,
			"unit_data": sp.unit_data,
			"ui_col":    ui.col,
			"ui_row":    ui.row,
		})

	if round_type == RoundType.PVP and not sim_placements.is_empty():
		_ghost_pool.save_snapshot(_build_player_snapshot(sim_placements))

	# Pre-combat Snapshot von Positionen + Stats (sim mutiert SimChampion
	# in-place, also vor sim.run() einsammeln).
	var start_positions: Dictionary = {}
	for sc in player_lineup:
		start_positions[sc.id] = {"col": sc.col, "row": sc.row}
	for sc in enemy_lineup:
		start_positions[sc.id] = {"col": sc.col, "row": sc.row}
	var meta: Dictionary = _build_unit_meta(player_lineup, enemy_lineup, start_positions)

	if _crash_logger != null:
		_crash_logger.dump_state("fight_start", {
			"round": _gm.current_round,
			"player_units": player_lineup.size(),
			"enemy_units": enemy_lineup.size(),
			"player_ids": player_lineup.map(func(sc): return sc.unit_id),
			"enemy_ids": enemy_lineup.map(func(sc): return sc.unit_id),
		})

	var sim := BattleSimulation.new()
	sim.tick_scale = 1
	var result = sim.run(player_lineup, enemy_lineup)

	# Battle-Visuals spawnen.
	var visuals: Dictionary = _spawn_battle_visuals(
			player_lineup, enemy_lineup, start_positions)

	var names: Dictionary = _build_names(player_lineup + enemy_lineup)
	var teams: Dictionary = _build_teams(player_lineup + enemy_lineup)

	_last_battle_result = result
	_last_names = names
	_last_teams = teams
	_last_round_number = _gm.current_round

	if _battle_visualizer != null and _battle_visualizer.has_method("play"):
		_battle_visualizer.play(result.get_events() if result.has_method("get_events") \
				else sim.get_events(), visuals, meta, _enemy_grid, _player_grid)


# ── Battle-Visual Helpers ────────────────────────────────────────────────────


func _build_player_snapshot(sim_placements: Array) -> GhostSnapshot:
	var snap := GhostSnapshot.new()
	snap.run_id = _gm.current_run_id
	snap.round = _gm.current_round
	snap.player_level = _level.current_level
	snap.gold_remaining = _gold.gold
	snap.display_name = _player_identity.display_name if _player_identity != null else ""
	snap.prestige = _prestige.prestige if _prestige != null else -1
	var board: Array = []
	for p in sim_placements:
		var gu := GhostUnit.new()
		gu.unit_id = p.unit_data.unit_id
		gu.instance_id = p.instance_id
		gu.unit_level = _xp.get_level(p.instance_id)
		gu.board_pos = Vector2i(p.col, 5 - p.row)
		gu.modifiers = _run_mods.get_modifiers(p.instance_id)
		board.append(gu)
	snap.board.assign(board)
	return snap


# M38 — Run-History-Upload bei run_won/run_lost. Best-effort: offline oder
# nicht-authed → still skip, kein Fehler. Keine Offline-Queue (siehe
# design/run_history.md §"Trigger — MainScreen").
#
# Quelle für final_board: _last_deployed (Pre-Battle-Cache des letzten
# Kampfs). Zum Zeitpunkt des Signals ist _player_grid bereits aufgeräumt
# (BattleVisualizer hat übernommen), collect_placements() wäre leer.
func _upload_run_record(won: bool) -> void:
	if _network == null or not _network.is_authenticated():
		return
	var rec := RunRecord.new()
	rec.player_id = _network.get_record_id()
	rec.run_id = _gm.current_run_id
	rec.final_round = _gm.current_round
	rec.result = "victory" if won else "defeat"
	rec.wins = _gm.wins
	rec.player_level = _level.current_level
	rec.gold_remaining = _gold.gold
	# PrestigeManager.prestige kann negativ werden (Overshoot beim letzten
	# Loss). Für die History clampen wir auf 0 — negatives Prestige ist kein
	# semantischer Datenpunkt, nur Implementation-Artefakt.
	rec.prestige = maxi(_prestige.prestige, 0) if _prestige != null else 0
	var board: Array = []
	for entry in _last_deployed:
		var gu := GhostUnit.new()
		gu.unit_id = entry.unit_data.unit_id
		gu.instance_id = entry.iid
		gu.unit_level = _xp.get_level(entry.iid)
		gu.board_pos = Vector2i(entry.ui_col, entry.ui_row)
		gu.modifiers = _run_mods.get_modifiers(entry.iid)
		board.append(gu)
	rec.final_board.assign(board)
	_network.upload_run(rec)


func _spawn_battle_visuals(player_lineup: Array, enemy_lineup: Array,
		start_positions: Dictionary) -> Dictionary:
	# PlayerGrid: alte Visuals freien (drag-placed), neue Battle-Visuals einsetzen.
	for p in _player_grid.collect_placements():
		var removed: Dictionary = _player_grid.remove_unit(p.col, p.row)
		if removed.has("visual") and removed.visual != null \
				and is_instance_valid(removed.visual):
			removed.visual.queue_free()
	# EnemyGrid: keine _occupant-tracking — direkt children durchforsten.
	_clear_grid_children(_enemy_grid)

	var visuals: Dictionary = {}
	for sc in player_lineup:
		var start: Dictionary = start_positions.get(sc.id, {"col": sc.col, "row": sc.row})
		var ui_row: int = start["row"] - 3
		var tile = _player_grid.get_tile(start["col"], ui_row)
		if tile == null:
			continue
		var v: SmallUnitCardV2 = _SmallCardScene.instantiate()
		var ud: UnitData = BoardBuilder.load_unit_data(sc.unit_id)
		var iid: int = _iid_from_actor_id(sc.id)
		_player_grid.place_unit(start["col"], ui_row, v, ud, iid)
		_setup_visual(v, ud, iid)
		visuals[sc.id] = v
	for sc in enemy_lineup:
		var start: Dictionary = start_positions.get(sc.id, {"col": sc.col, "row": sc.row})
		var tile = _enemy_grid.get_tile(start["col"], start["row"])
		if tile == null:
			continue
		var v: SmallUnitCardV2 = _SmallCardScene.instantiate()
		var ud: UnitData = BoardBuilder.load_unit_data(sc.unit_id)
		tile.add_child(v)
		var display_ud: UnitData = BoardBuilder.effective_unit_data(
				ud, sc.display_level, sc.display_modifiers)
		v.setup(display_ud, true, sc.display_level, -1, -1, -1)
		v.set_hp(display_ud.max_hp, display_ud.max_hp)
		visuals[sc.id] = v
	return visuals


func _clear_grid_children(grid) -> void:
	if grid == null:
		return
	for r in range(GridControllerV2.ROWS):
		for c in range(GridControllerV2.COLS):
			var tile = grid.get_tile(c, r)
			if tile == null:
				continue
			for child in tile.get_children():
				if child is SmallUnitCardV2:
					tile.remove_child(child)
					child.queue_free()


func _iid_from_actor_id(actor_id: String) -> int:
	if not actor_id.begins_with("p"):
		return -1
	var suffix := actor_id.substr(1)
	return int(suffix) if suffix.is_valid_int() else -1


func _build_names(units: Array) -> Dictionary:
	var out: Dictionary = {}
	for sc in units:
		var ud: UnitData = BoardBuilder.load_unit_data(sc.unit_id)
		if ud != null:
			out[sc.id] = ud.display_name
	return out


func _build_teams(units: Array) -> Dictionary:
	var out: Dictionary = {}
	for sc in units:
		out[sc.id] = sc.team
	return out


func _build_unit_meta(player_lineup: Array, enemy_lineup: Array,
		start_positions: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for sc in player_lineup:
		var start: Dictionary = start_positions.get(sc.id, {"col": sc.col, "row": sc.row})
		out[sc.id] = {
			"team": sc.team, "col": start["col"], "row": start["row"],
			"max_hp": sc.max_hp, "mana_cost": sc.mana_cost,
			"action_cooldown_ticks": sc.action_cooldown_ticks,
			"keyword_values": sc.keyword_values.duplicate(),
		}
	for sc in enemy_lineup:
		var start: Dictionary = start_positions.get(sc.id, {"col": sc.col, "row": sc.row})
		out[sc.id] = {
			"team": sc.team, "col": start["col"], "row": start["row"],
			"max_hp": sc.max_hp, "mana_cost": sc.mana_cost,
			"action_cooldown_ticks": sc.action_cooldown_ticks,
			"keyword_values": sc.keyword_values.duplicate(),
		}
	return out
