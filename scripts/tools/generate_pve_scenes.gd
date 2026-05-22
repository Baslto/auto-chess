# One-shot generator for the PvE selection UI.
# Run: godot --headless --script res://scripts/tools/generate_pve_scenes.gd
extends SceneTree

const _PveDifficultyCard := preload("res://scripts/pve/pve_difficulty_card.gd")
const _PveController := preload("res://scripts/pve/pve_controller.gd")

func _init() -> void:
	_build_card()
	_build_selection()
	print("PvE scenes generated")
	quit(0)


func _build_card() -> void:
	var root: Button = _PveDifficultyCard.new()
	root.name = "PveDifficultyCard"
	root.custom_minimum_size = Vector2(180, 200)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 8)
	root.add_child(vbox)
	vbox.owner = root

	_add_label(vbox, root, "Stage", "Stufe ?", HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(vbox, root, "Name",  "—",        HORIZONTAL_ALIGNMENT_CENTER)
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	spacer.owner = root
	_add_label(vbox, root, "Gold", "+0 Gold", HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(vbox, root, "XP",   "+0 XP",   HORIZONTAL_ALIGNMENT_CENTER)

	_save(root, "res://scenes/pve_difficulty_card.tscn")


func _build_selection() -> void:
	var card_scene: PackedScene = load("res://scenes/pve_difficulty_card.tscn")

	var root: PanelContainer = _PveController.new()
	root.name = "PveSelection"
	root.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	root.custom_minimum_size = Vector2(900, 320)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 12)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(vbox)
	vbox.owner = root

	var top := HBoxContainer.new()
	top.name = "Top"
	top.add_theme_constant_override("separation", 16)
	vbox.add_child(top)
	top.owner = root

	_add_label(top, root, "Title", "Wähle Schwierigkeit", HORIZONTAL_ALIGNMENT_LEFT)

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

	var cards := HBoxContainer.new()
	cards.name = "Cards"
	cards.add_theme_constant_override("separation", 12)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cards)
	cards.owner = root

	for i in range(4):
		var c: Node = card_scene.instantiate()
		c.name = "Card%d" % (i + 1)
		cards.add_child(c)
		c.owner = root

	_save(root, "res://scenes/pve_selection.tscn")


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
