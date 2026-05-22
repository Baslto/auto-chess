# One-shot generator for shop UI scenes.
# Run: godot --headless --script res://scripts/tools/generate_shop_scenes.gd
extends SceneTree

const _ShopSlot := preload("res://scripts/shop/shop_slot.gd")
const _ShopController := preload("res://scripts/shop/shop_controller.gd")

func _init() -> void:
	_build_shop_slot()
	_build_shop_modal()
	print("shop scenes generated")
	quit(0)


# ── shop_slot.tscn ──────────────────────────────────────────────────────────

func _build_shop_slot() -> void:
	var root: VBoxContainer = _ShopSlot.new()
	root.name = "ShopSlot"
	root.custom_minimum_size = Vector2(120, 140)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 4)
	root.add_child(vbox)
	vbox.owner = root

	_add_label(vbox, root, "Name", "", HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(vbox, root, "Rarity", "", HORIZONTAL_ALIGNMENT_CENTER)
	var kw := _add_label(vbox, root, "Keywords", "", HORIZONTAL_ALIGNMENT_CENTER)
	kw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kw.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add_label(vbox, root, "Cost", "", HORIZONTAL_ALIGNMENT_CENTER)

	_save(root, "res://scenes/shop_slot.tscn")


# ── shop_modal.tscn ─────────────────────────────────────────────────────────

func _build_shop_modal() -> void:
	var slot_scene: PackedScene = load("res://scenes/shop_slot.tscn")

	var root: PanelContainer = _ShopController.new()
	root.name = "ShopModal"
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	root.custom_minimum_size = Vector2(900, 320)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 12)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(vbox)
	vbox.owner = root

	# Top row: Gold, Level, spacer, Close
	var top := HBoxContainer.new()
	top.name = "Top"
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)
	top.owner = root

	_add_label(top, root, "Gold", "Gold: 0", HORIZONTAL_ALIGNMENT_LEFT)
	_add_label(top, root, "Level", "Lvl 1", HORIZONTAL_ALIGNMENT_LEFT)

	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	spacer.owner = root

	var close := Button.new()
	close.name = "Close"
	close.text = "✕"
	close.custom_minimum_size = Vector2(40, 0)
	top.add_child(close)
	close.owner = root

	# Slots row: 6 instances of shop_slot.tscn
	var slots := HBoxContainer.new()
	slots.name = "Slots"
	slots.add_theme_constant_override("separation", 8)
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(slots)
	slots.owner = root

	for i in range(6):
		var slot: Node = slot_scene.instantiate()
		slot.name = "Slot%d" % (i + 1)
		slots.add_child(slot)
		slot.owner = root

	# Bottom row: Reroll, BuyXP
	var bottom := HBoxContainer.new()
	bottom.name = "Bottom"
	bottom.add_theme_constant_override("separation", 16)
	vbox.add_child(bottom)
	bottom.owner = root

	var reroll := Button.new()
	reroll.name = "Reroll"
	reroll.text = "Reroll (2g)"
	reroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(reroll)
	reroll.owner = root

	var buy_xp := Button.new()
	buy_xp.name = "BuyXP"
	buy_xp.text = "Buy XP (4g → +4)"
	buy_xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(buy_xp)
	buy_xp.owner = root

	_save(root, "res://scenes/shop_modal.tscn")


# ── Helpers ────────────────────────────────────────────────────────────────

func _add_label(parent: Node, owner_root: Node, label_name: String,
		text: String, align: int) -> Label:
	var lbl := Label.new()
	lbl.name = label_name
	lbl.text = text
	lbl.horizontal_alignment = align
	parent.add_child(lbl)
	lbl.owner = owner_root
	return lbl


func _save(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("pack failed for %s: %d" % [path, err])
		quit(1)
		return
	err = ResourceSaver.save(packed, path)
	if err != OK:
		push_error("save failed for %s: %d" % [path, err])
		quit(1)
