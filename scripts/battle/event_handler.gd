class_name EventHandler
extends RefCounted

# Schicht-1 dispatcher for RolledEvent execution (M61).
# Looks up the EventData template via the supplied registry (an EventRegistry
# instance or any object exposing `get_data(event_id) -> EventData`), then
# branches on event_type. Side effects go through EventContext-held managers —
# no autoload access from inside EventHandler.
# See design/events.md §EventHandler.

const EventType := preload("res://scripts/data/event_type.gd")
const EventData := preload("res://scripts/data/event_data.gd")
const RolledEvent := preload("res://scripts/data/rolled_event.gd")
const EventContext := preload("res://scripts/data/event_context.gd")


# Executes the rolled event in the given context. Sets `rolled.consumed = true`
# on success. Returns true when the dispatch path ran to completion.
#
# `registry` is duck-typed: any object with `get_data(event_id: String) -> EventData`.
# This keeps EventHandler Schicht-1-pure (no preload of the EventRegistry autoload).
static func execute(rolled: RolledEvent, registry, ctx: EventContext) -> bool:
	if rolled == null or registry == null or ctx == null:
		push_warning("EventHandler.execute: missing argument")
		return false
	var ed: EventData = registry.get_data(rolled.event_id)
	if ed == null:
		push_warning("EventHandler: unknown event_id '%s'" % rolled.event_id)
		return false
	var ok: bool = false
	match ed.event_type:
		EventType.GOLD:
			ok = _exec_gold(ed, ctx)
		EventType.XP:
			ok = _exec_xp(ed, ctx)
		EventType.SHOP:
			ok = _exec_shop(ed, rolled, ctx)
		EventType.EXTRA_PVE:
			ok = _exec_extra_pve(ed, rolled, ctx)
		_:
			push_warning("EventHandler: unhandled event_type %d" % ed.event_type)
			ok = false
	if ok:
		rolled.consumed = true
	return ok


# ── GOLD ────────────────────────────────────────────────────────────────────

# Grants `payload.gold` immediately (positive int) and/or queues an income
# modifier (`payload.interest_mult` × this_round). The modifier path requires a
# RunModifierManager-style hook — left as a TODO for now (M-extra). Plain gold
# grants always work.
static func _exec_gold(ed: EventData, ctx: EventContext) -> bool:
	var ran_anything: bool = false
	var gold: int = int(ed.payload.get("gold", 0))
	if gold > 0:
		if ctx.gold_manager == null or not ctx.gold_manager.has_method("add"):
			push_warning("GOLD event needs gold_manager.add")
			return false
		ctx.gold_manager.add(gold)
		ran_anything = true
	# Income modifier path (e.g. gold_interest_doubler). Defer to a manager hook.
	var interest_mult: float = float(ed.payload.get("interest_mult", 0.0))
	if interest_mult > 0.0:
		if ctx.run_modifier_manager != null \
				and ctx.run_modifier_manager.has_method("queue_income_modifier"):
			ctx.run_modifier_manager.queue_income_modifier(ed.payload)
			ran_anything = true
		else:
			# Acceptable: log + still mark consumed (the player chose it).
			push_warning("GOLD interest_mult: no run_modifier_manager hook; payload=%s" \
				% str(ed.payload))
			ran_anything = true
	return ran_anything


# ── XP ──────────────────────────────────────────────────────────────────────

static func _exec_xp(ed: EventData, ctx: EventContext) -> bool:
	var xp: int = int(ed.payload.get("xp", 0))
	if xp <= 0:
		return false
	if ctx.level_manager == null or not ctx.level_manager.has_method("add_xp"):
		push_warning("XP event needs level_manager.add_xp")
		return false
	ctx.level_manager.add_xp(xp)
	return true


# ── SHOP ────────────────────────────────────────────────────────────────────

# Opens the event-mode shop via ctx.shop_controller. The shop's actual UX
# (browsing, purchasing, closing) is asynchronous; this just kicks off
# `open_for_event`. The EventController (Schritt 8) listens to the shop's
# `closed` signal before advancing to the next event slot.
static func _exec_shop(ed: EventData, rolled: RolledEvent, ctx: EventContext) -> bool:
	if ctx.shop_controller == null:
		push_warning("SHOP event needs ctx.shop_controller")
		return false
	if not ctx.shop_controller.has_method("open_for_event"):
		push_warning("ctx.shop_controller missing open_for_event(rolled, event_data)")
		return false
	ctx.shop_controller.open_for_event(rolled, ed)
	return true


# ── EXTRA_PVE ───────────────────────────────────────────────────────────────

# Delegates to ctx.pve_controller (an ExtraPveController instance). Like SHOP,
# this is asynchronous — execute() returns true once the sub-combat has been
# kicked off; the EventController (Schritt 8) listens to the controller's
# `extra_pve_finished` signal before advancing the event slot.
static func _exec_extra_pve(ed: EventData, rolled: RolledEvent, ctx: EventContext) -> bool:
	if ctx.pve_controller == null:
		push_warning("EXTRA_PVE event needs ctx.pve_controller (ExtraPveController)")
		return false
	if not ctx.pve_controller.has_method("start"):
		push_warning("ctx.pve_controller missing start(rolled, event_data)")
		return false
	return bool(ctx.pve_controller.start(rolled, ed))
