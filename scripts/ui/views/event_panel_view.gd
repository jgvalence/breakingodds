class_name EventPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _intro_label: Label
var _prompt_label: Label
var _hover_info_panel: PanelContainer
var _hover_info_title: Label
var _hover_info_body: Label
var _empty_label: Label
var _back_button: Button
var _choice_list: VBoxContainer
var _die_list: VBoxContainer
var _slot_list: VBoxContainer
var _face_list: HFlowContainer
var _was_visible: bool = false
var _last_stage: String = ""
var _hover_choice_key: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.event", "Event"), "hero")
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false

	_intro_label = Label.new()
	_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_intro_label, "body")
	section.add_child(_intro_label)

	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_prompt_label, "small")
	section.add_child(_prompt_label)

	_hover_info_panel = PanelContainer.new()
	_hover_info_panel.visible = false
	_hover_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hover_info_panel.custom_minimum_size = Vector2(0, 126)
	DesignSystem.apply_panel_variant(_hover_info_panel, "inset")
	section.add_child(_hover_info_panel)

	var hover_margin := MarginContainer.new()
	hover_margin.add_theme_constant_override("margin_left", 12)
	hover_margin.add_theme_constant_override("margin_top", 10)
	hover_margin.add_theme_constant_override("margin_right", 12)
	hover_margin.add_theme_constant_override("margin_bottom", 10)
	_hover_info_panel.add_child(hover_margin)

	var hover_box := VBoxContainer.new()
	hover_box.add_theme_constant_override("separation", 3)
	hover_margin.add_child(hover_box)

	_hover_info_title = Label.new()
	DesignSystem.apply_label_variant(_hover_info_title, "small")
	hover_box.add_child(_hover_info_title)

	_hover_info_body = Label.new()
	_hover_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_hover_info_body, "small")
	_hover_info_body.modulate = DesignSystem.get_color("text", Color.WHITE)
	hover_box.add_child(_hover_info_body)

	_empty_label = Label.new()
	_empty_label.visible = false
	_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_empty_label, "small")
	section.add_child(_empty_label)

	_back_button = Button.new()
	_back_button.visible = false
	_back_button.custom_minimum_size = Vector2(0, 42)
	DesignSystem.apply_button_variant(_back_button, "menu_secondary")
	_back_button.pressed.connect(_on_back_pressed)
	section.add_child(_back_button)

	_choice_list = VBoxContainer.new()
	_choice_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	section.add_child(_choice_list)

	_die_list = VBoxContainer.new()
	_die_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	_die_list.visible = false
	section.add_child(_die_list)

	_slot_list = VBoxContainer.new()
	_slot_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	_slot_list.visible = false
	section.add_child(_slot_list)

	_face_list = HFlowContainer.new()
	_face_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 8))
	_face_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 8))
	_face_list.visible = false
	section.add_child(_face_list)

func update(snapshot: Dictionary) -> void:
	var event_data: Dictionary = snapshot.get("event", {"active": false})
	var active: bool = bool(event_data.get("active", false))
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	if _root_panel != null:
		_root_panel.visible = active and current_room_kind == "event"
	if not active or current_room_kind != "event":
		_was_visible = false
		_last_stage = ""
		_clear_choice_hover()
		return

	var stage: String = str(event_data.get("stage", "choice"))
	var target_dice: Array = event_data.get("target_dice", [])
	var target_slots: Array = event_data.get("target_slots", [])
	var selected_die: Dictionary = event_data.get("selected_die", {})
	var selected_faces: Array = selected_die.get("faces", [])
	_intro_label.text = Localization.textf("ui.event.header", {
		"label": str(event_data.get("label", Localization.text("ui.section.event", "Event"))),
		"description": str(event_data.get("description", ""))
	}, "{label}\n{description}")
	_prompt_label.text = _build_prompt(event_data)
	_hover_info_panel.visible = stage == "choice"
	if stage == "choice":
		if _hover_choice_key == "":
			_set_default_hover_info()
	else:
		_clear_choice_hover()
	_empty_label.visible = false
	_back_button.visible = stage in ["die", "slot", "face"]
	if stage == "die":
		_back_button.text = Localization.text("ui.event.action.back_to_choices", "Back to Choices")
	elif stage == "slot":
		_back_button.text = Localization.text("ui.event.action.back_to_choices", "Back to Choices")
	elif stage == "face":
		_back_button.text = Localization.text("ui.event.action.back_to_dice", "Back to Dice")
	_choice_list.visible = stage == "choice"
	_die_list.visible = stage == "die"
	_slot_list.visible = stage == "slot"
	_face_list.visible = stage == "face"
	_rebuild_choice_cards(event_data)
	_rebuild_die_cards(event_data)
	_rebuild_slot_cards(event_data)
	_rebuild_face_cards(event_data)
	if stage == "die" and target_dice.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.event.empty.die", "No valid die is available for this choice. Go back and pick a different option.")
	elif stage == "slot" and target_slots.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.event.empty.slot", "No valid score line is available for this choice.")
	elif stage == "face" and selected_faces.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.event.empty.face", "No editable faces are available on that die. Go back to the previous step.")
	if not _was_visible:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.18)
	elif stage != _last_stage:
		DesignSystem.play_flash(_root_panel, Color(0.83, 0.73, 1.0, 1.0), 0.22)
	match stage:
		"choice":
			DesignSystem.play_staggered_reveal(_choice_list, 0.01, 0.05)
		"die":
			DesignSystem.play_staggered_reveal(_die_list, 0.01, 0.04)
		"slot":
			DesignSystem.play_staggered_reveal(_slot_list, 0.01, 0.04)
		"face":
			DesignSystem.play_staggered_reveal(_face_list, 0.0, 0.03)
	_was_visible = true
	_last_stage = stage

func _build_prompt(event_data: Dictionary) -> String:
	var stage: String = str(event_data.get("stage", "choice"))
	match stage:
		"die":
			return Localization.textf("ui.event.prompt.die", {
				"choice": str(event_data.get("selected_choice_label", Localization.text("ui.event.choice_fallback", "Choice")))
			}, "{choice}: choose a die from the bag.")
		"face":
			var selected_die: Dictionary = event_data.get("selected_die", {})
			return Localization.textf("ui.event.prompt.face", {
				"choice": str(event_data.get("selected_choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(selected_die.get("label", Localization.text("common.die", "Die")))
			}, "{choice}: choose a face on {label}.")
		"slot":
			return Localization.textf("ui.event.prompt.slot", {
				"choice": str(event_data.get("selected_choice_label", Localization.text("ui.event.choice_fallback", "Choice")))
			}, "{choice}: choose one score line to replace.")
		_:
			if str(event_data.get("prompt_choice", "")) != "":
				return str(event_data.get("prompt_choice", ""))
			return Localization.text("ui.event.prompt.choice", "Choose how to rig one die before the next draw.")

func _rebuild_choice_cards(event_data: Dictionary) -> void:
	_clear_children(_choice_list)
	if not _choice_list.visible:
		return
	var choices: Array = event_data.get("choices", [])
	for index in range(choices.size()):
		var choice = choices[index]
		if not (choice is Dictionary):
			continue
		_choice_list.add_child(_build_choice_card(choice, index))

func _build_choice_card(choice: Dictionary, index: int) -> Control:
	var available: bool = bool(choice.get("available", true))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 122)
	DesignSystem.apply_panel_variant(panel, "accent" if available and index == 0 else "default")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	margin.add_child(box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	box.add_child(top_row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "event"
	glyph.accent_color = DesignSystem.get_color("accent", Color("#7C3AED"))
	glyph.line_color = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	top_row.add_child(glyph)

	var label := Label.new()
	label.text = str(choice.get("label", Localization.text("ui.event.choice_fallback", "Choice")))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_label_variant(label, "heading")
	top_row.add_child(label)

	var description := Label.new()
	description.text = str(choice.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(description, "small")
	box.add_child(description)

	var button := Button.new()
	button.text = Localization.text("ui.event.action.choose", "Take This")
	button.custom_minimum_size = Vector2(0, 44)
	button.disabled = not available
	DesignSystem.apply_button_variant(button, "menu_primary" if available and index == 0 else "menu_secondary")
	button.pressed.connect(_on_choice_pressed.bind(index))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	var hover_key: String = _choice_hover_key(choice, index)
	panel.mouse_entered.connect(_on_choice_mouse_entered.bind(choice, hover_key))
	panel.mouse_exited.connect(_on_choice_mouse_exited.bind(hover_key))
	box.add_child(button)
	return panel

func _rebuild_die_cards(event_data: Dictionary) -> void:
	_clear_children(_die_list)
	if not _die_list.visible:
		return
	for die_data in event_data.get("target_dice", []):
		if not (die_data is Dictionary):
			continue
		_die_list.add_child(_build_die_card(die_data))

func _rebuild_slot_cards(event_data: Dictionary) -> void:
	_clear_children(_slot_list)
	if not _slot_list.visible:
		return
	for slot_data in event_data.get("target_slots", []):
		if not (slot_data is Dictionary):
			continue
		_slot_list.add_child(_build_slot_card(slot_data))

func _build_slot_card(slot_data: Dictionary) -> Control:
	var slot_id: String = str(slot_data.get("slot_id", ""))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 92)
	DesignSystem.apply_panel_variant(panel, "table")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("card", 14))
	margin.add_child(row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "event"
	glyph.accent_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	glyph.line_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	row.add_child(glyph)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := Label.new()
	title.text = str(slot_data.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	DesignSystem.apply_label_variant(title, "body")
	info.add_child(title)

	var description := Label.new()
	description.text = str(slot_data.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(description, "small")
	info.add_child(description)

	var button := Button.new()
	button.custom_minimum_size = Vector2(132, 0)
	button.text = Localization.text("ui.event.action.select_slot", "Select Line")
	DesignSystem.apply_button_variant(button, "menu_secondary")
	button.pressed.connect(_on_slot_pressed.bind(slot_id))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	row.add_child(button)
	return panel

func _build_die_card(die_data: Dictionary) -> Control:
	var die_id: String = str(die_data.get("id", ""))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 92)
	DesignSystem.apply_panel_variant(panel, "table" if str(die_data.get("type", "standard")) == "standard" else "accent")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("card", 14))
	margin.add_child(row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "die"
	glyph.accent_color = DesignSystem.get_color("accent_gold", Color("#FBBF24")) if str(die_data.get("type", "standard")) == "standard" else DesignSystem.get_color("accent", Color("#7C3AED"))
	glyph.line_color = glyph.accent_color
	row.add_child(glyph)

	row.add_child(DesignSystem.build_badge(_format_die_zone(str(die_data.get("zone", "bag"))), "gold", "small"))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := Label.new()
	title.text = str(die_data.get("label", Localization.text("common.die", "Die")))
	DesignSystem.apply_label_variant(title, "body")
	info.add_child(title)

	var faces := Label.new()
	faces.text = _format_faces_compact(die_data.get("faces", []))
	DesignSystem.apply_label_variant(faces, "small")
	info.add_child(faces)

	var button := Button.new()
	button.custom_minimum_size = Vector2(132, 0)
	button.text = Localization.text("ui.event.action.select_die", "Select Die")
	DesignSystem.apply_button_variant(button, "menu_secondary")
	button.pressed.connect(_on_die_pressed.bind(die_id))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	row.add_child(button)
	return panel

func _rebuild_face_cards(event_data: Dictionary) -> void:
	_clear_children(_face_list)
	if not _face_list.visible:
		return
	var selected_die: Dictionary = event_data.get("selected_die", {})
	var faces: Array = selected_die.get("faces", [])
	for index in range(faces.size()):
		_face_list.add_child(_build_face_card(index, int(faces[index])))

func _build_face_card(index: int, value: int) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(150, 84)
	DesignSystem.apply_panel_variant(panel, "gold")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "event"
	glyph.accent_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	glyph.line_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	box.add_child(glyph)

	var title := Label.new()
	title.text = Localization.textf("ui.event.face", {
		"face": index + 1,
		"value": value
	}, "Face {face}: {value}")
	DesignSystem.apply_label_variant(title, "body")
	box.add_child(title)

	var button := Button.new()
	button.text = Localization.text("ui.event.action.select_face", "Rewrite Face")
	button.custom_minimum_size = Vector2(0, 38)
	DesignSystem.apply_button_variant(button, "menu_primary")
	button.pressed.connect(_on_face_pressed.bind(index))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	box.add_child(button)
	return panel

func _format_faces_compact(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return " ".join(parts)

func _format_die_zone(zone: String) -> String:
	match zone:
		"active":
			return Localization.text("ui.bag.zone.active", "A")
		"reserve":
			return Localization.text("ui.bag.zone.reserve", "R")
		_:
			return Localization.text("ui.bag.zone.bag", "B")

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()

func _choice_hover_key(choice: Dictionary, index: int) -> String:
	return "%s|%d" % [str(choice.get("id", "")), index]

func _on_choice_mouse_entered(choice: Dictionary, hover_key: String) -> void:
	_hover_choice_key = hover_key
	if _hover_info_title != null:
		_hover_info_title.text = _build_choice_hover_title(choice)
		_hover_info_title.modulate = DesignSystem.get_color("text", Color.WHITE)
	if _hover_info_body != null:
		_hover_info_body.text = _build_choice_hover_body(choice)
		_hover_info_body.modulate = DesignSystem.get_color("text", Color.WHITE)
	if _hover_info_panel != null:
		_hover_info_panel.visible = true

func _on_choice_mouse_exited(hover_key: String) -> void:
	if _hover_choice_key != hover_key:
		return
	_hover_choice_key = ""
	_set_default_hover_info()

func _build_choice_hover_title(choice: Dictionary) -> String:
	var preview_title: String = str(choice.get("preview_title", ""))
	if preview_title != "":
		return preview_title
	return str(choice.get("label", Localization.text("ui.event.choice_fallback", "Choice")))

func _build_choice_hover_body(choice: Dictionary) -> String:
	var preview_body: String = str(choice.get("preview_body", ""))
	if preview_body != "":
		return preview_body
	return str(choice.get("description", ""))

func _clear_choice_hover() -> void:
	_hover_choice_key = ""
	if _hover_info_panel != null:
		_hover_info_panel.visible = false
	if _hover_info_title != null:
		_hover_info_title.text = ""
	if _hover_info_body != null:
		_hover_info_body.text = ""

func _set_default_hover_info() -> void:
	if _hover_info_title != null:
		_hover_info_title.text = Localization.text("ui.event.hover_idle.title", "Infos choix")
		_hover_info_title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	if _hover_info_body != null:
		_hover_info_body.text = Localization.text("ui.event.hover_idle.body", "Survole une option pour voir le detail de la recompense.")
		_hover_info_body.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))

func _on_choice_pressed(index: int) -> void:
	AppState.select_event_choice(index)

func _on_die_pressed(die_id: String) -> void:
	AppState.select_event_die(die_id)

func _on_slot_pressed(slot_id: String) -> void:
	AppState.select_event_slot(slot_id)

func _on_face_pressed(index: int) -> void:
	AppState.select_event_face(index)

func _on_back_pressed() -> void:
	AppState.step_back_event()
