class_name BagPanelView
extends RefCounted

const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _toggle_button: Button
var _summary_label: Label
var _state_label: Label
var _bag_glyph
var _details_panel: PanelContainer
var _control_panel: PanelContainer
var _control_status_label: Label
var _target_button_row: HBoxContainer
var _redraw_button: Button
var _reserve_list: VBoxContainer
var _expanded: bool = false
var _selected_active_index: int = 0
var _last_snapshot: Dictionary = {}

func build(parent: Container) -> void:
	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	parent.add_child(shell)
	_root_panel = shell

	_toggle_button = Button.new()
	_toggle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toggle_button.custom_minimum_size = Vector2(0, 62)
	_toggle_button.text = ""
	_toggle_button.clip_contents = true
	_toggle_button.focus_mode = Control.FOCUS_NONE
	DesignSystem.apply_button_variant(_toggle_button, "menu_secondary")
	_toggle_button.pressed.connect(_on_toggle_pressed)
	DesignSystem.bind_hover_lift(_toggle_button, _toggle_button, 1.02)
	shell.add_child(_toggle_button)

	var toggle_margin := MarginContainer.new()
	toggle_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toggle_margin.add_theme_constant_override("margin_left", 12)
	toggle_margin.add_theme_constant_override("margin_top", 10)
	toggle_margin.add_theme_constant_override("margin_right", 12)
	toggle_margin.add_theme_constant_override("margin_bottom", 10)
	_toggle_button.add_child(toggle_margin)

	var toggle_row := HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation", DesignSystem.get_spacing("card", 12))
	toggle_margin.add_child(toggle_row)

	var icon_panel := PanelContainer.new()
	icon_panel.custom_minimum_size = Vector2(42, 42)
	DesignSystem.apply_panel_variant(icon_panel, "table")
	toggle_row.add_child(icon_panel)

	var icon_margin := MarginContainer.new()
	icon_margin.add_theme_constant_override("margin_left", 6)
	icon_margin.add_theme_constant_override("margin_top", 6)
	icon_margin.add_theme_constant_override("margin_right", 6)
	icon_margin.add_theme_constant_override("margin_bottom", 6)
	icon_panel.add_child(icon_margin)

	_bag_glyph = GlyphWidgetClass.new()
	_bag_glyph.glyph_kind = "bag"
	_bag_glyph.custom_minimum_size = Vector2(28, 28)
	_bag_glyph.accent_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	_bag_glyph.line_color = DesignSystem.get_color("cream", Color("#F4EFE2"))
	_bag_glyph.fill_color = Color(0.96, 0.84, 0.44, 0.1)
	icon_margin.add_child(_bag_glyph)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	toggle_row.add_child(info)

	_summary_label = Label.new()
	DesignSystem.apply_label_variant(_summary_label, "body")
	info.add_child(_summary_label)

	_state_label = Label.new()
	DesignSystem.apply_label_variant(_state_label, "small")
	info.add_child(_state_label)

	_details_panel = PanelContainer.new()
	DesignSystem.apply_panel_variant(_details_panel, "table")
	_details_panel.visible = false
	shell.add_child(_details_panel)

	var details_margin := MarginContainer.new()
	details_margin.add_theme_constant_override("margin_left", 12)
	details_margin.add_theme_constant_override("margin_top", 12)
	details_margin.add_theme_constant_override("margin_right", 12)
	details_margin.add_theme_constant_override("margin_bottom", 12)
	_details_panel.add_child(details_margin)

	var details_box := VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 8)
	details_margin.add_child(details_box)

	_control_panel = PanelContainer.new()
	DesignSystem.apply_panel_variant(_control_panel, "inset")
	_control_panel.visible = false
	details_box.add_child(_control_panel)

	var control_margin := MarginContainer.new()
	control_margin.add_theme_constant_override("margin_left", 10)
	control_margin.add_theme_constant_override("margin_top", 10)
	control_margin.add_theme_constant_override("margin_right", 10)
	control_margin.add_theme_constant_override("margin_bottom", 10)
	_control_panel.add_child(control_margin)

	var control_box := VBoxContainer.new()
	control_box.add_theme_constant_override("separation", 8)
	control_margin.add_child(control_box)

	_control_status_label = Label.new()
	_control_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_control_status_label, "small")
	control_box.add_child(_control_status_label)

	_target_button_row = HBoxContainer.new()
	_target_button_row.add_theme_constant_override("separation", 6)
	control_box.add_child(_target_button_row)

	_redraw_button = Button.new()
	_redraw_button.custom_minimum_size = Vector2(0, 40)
	DesignSystem.apply_button_variant(_redraw_button, "menu_secondary")
	_redraw_button.pressed.connect(_on_redraw_pressed)
	control_box.add_child(_redraw_button)

	_reserve_list = VBoxContainer.new()
	_reserve_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	details_box.add_child(_reserve_list)

	_set_mouse_ignore_recursive(toggle_margin)

func update(snapshot: Dictionary) -> void:
	if _root_panel == null:
		return
	_last_snapshot = snapshot.duplicate(true)
	_root_panel.visible = str(snapshot.get("current_room_kind", "hub")) == "round"
	if not _root_panel.visible:
		return

	var reserve_dice: Array = snapshot.get("reserve_dice", [])
	var active_dice: Array = snapshot.get("active_dice", [])
	var pool_size: int = int(snapshot.get("pool_size", 0))
	var reserve_count: int = int(snapshot.get("reserve_dice_count", reserve_dice.size()))
	var reserve_tools_unlocked: bool = bool(snapshot.get("reserve_tools_unlocked", false))
	var swap_uses_left: int = int(snapshot.get("reserve_swap_uses_left", 0))
	var redraw_uses_left: int = int(snapshot.get("reserve_redraw_uses_left", 0))
	var can_use_swap: bool = bool(snapshot.get("can_use_reserve_swap", false))
	var can_use_redraw: bool = bool(snapshot.get("can_use_reserve_redraw", false))

	if active_dice.is_empty():
		_selected_active_index = 0
	else:
		_selected_active_index = clampi(_selected_active_index, 0, active_dice.size() - 1)

	_summary_label.text = Localization.textf("ui.bag.compact", {
		"pool": pool_size,
		"reserve": reserve_count
	}, "Bag {pool} | Reserve {reserve}")
	_summary_label.modulate = DesignSystem.get_color("text", Color.WHITE)
	_state_label.text = Localization.text("ui.bag.action.collapse", "Hide") if _expanded else Localization.text("ui.bag.action.expand", "Open")
	_state_label.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	_toggle_button.tooltip_text = _build_toggle_tooltip(pool_size, reserve_count, reserve_tools_unlocked, swap_uses_left, redraw_uses_left)
	_toggle_button.visible = true

	_details_panel.visible = _expanded
	_control_panel.visible = reserve_tools_unlocked
	_update_controls(active_dice, swap_uses_left, redraw_uses_left, can_use_swap, can_use_redraw)

	_clear_children(_reserve_list)
	if not _details_panel.visible:
		return
	if reserve_dice.is_empty():
		var empty_label := Label.new()
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.text = Localization.text("ui.bag.reserve_empty", "No reserve dice this round.")
		DesignSystem.apply_label_variant(empty_label, "small")
		empty_label.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
		_reserve_list.add_child(empty_label)
		return
	for die_data in reserve_dice:
		if not (die_data is Dictionary):
			continue
		_reserve_list.add_child(_build_reserve_row(die_data, reserve_tools_unlocked, can_use_swap))

func _build_reserve_row(die_data: Dictionary, show_swap_button: bool, can_use_swap: bool) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 60)
	var panel_variant: String = "inset"
	if str(die_data.get("type", "standard")) != "standard":
		panel_variant = "accent"
	elif bool(die_data.get("is_modified", false)):
		panel_variant = "gold"
	DesignSystem.apply_panel_variant(panel, panel_variant)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)

	row.add_child(DesignSystem.build_badge(Localization.text("ui.bag.zone.reserve", "R"), "gold", "small"))

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = _build_die_title(die_data)
	DesignSystem.apply_label_variant(title, "small")
	title.modulate = DesignSystem.get_color("text", Color.WHITE) if panel_variant != "inset" else DesignSystem.get_color("ink", Color("#09090B"))
	row.add_child(title)

	var faces := Label.new()
	faces.text = _format_faces_compact(die_data.get("faces", []))
	DesignSystem.apply_label_variant(faces, "small")
	faces.modulate = Color(1.0, 1.0, 1.0, 0.74) if panel_variant != "inset" else DesignSystem.get_color("muted", Color("#9CA3AF"))
	row.add_child(faces)

	if show_swap_button:
		var swap_button := Button.new()
		swap_button.custom_minimum_size = Vector2(124, 36)
		swap_button.text = Localization.textf("ui.bag.action.swap_into", {
			"target": _selected_active_index + 1
		}, "Swap into D{target}")
		DesignSystem.apply_button_variant(swap_button, "menu_secondary" if can_use_swap else "quiet")
		swap_button.disabled = not can_use_swap or str(die_data.get("id", "")) == ""
		swap_button.pressed.connect(_on_swap_pressed.bind(_selected_active_index, str(die_data.get("id", ""))))
		row.add_child(swap_button)

	return panel

func _build_toggle_tooltip(pool_size: int, reserve_count: int, reserve_tools_unlocked: bool, swap_uses_left: int, redraw_uses_left: int) -> String:
	var summary: String = Localization.textf("ui.bag.summary", {
		"pool": pool_size,
		"active": int(_last_snapshot.get("active_dice", []).size()),
		"reserve": reserve_count
	}, "{pool} dice in the bag. {active} in play, {reserve} in reserve.")
	if not reserve_tools_unlocked:
		return "%s\n%s" % [summary, Localization.text("ui.bag.locked", "Reserve sealed. Find a charm or blessing to unlock it.")]
	return "%s\n%s" % [summary, Localization.textf("ui.bag.tools_summary", {
		"swaps": swap_uses_left,
		"redraws": redraw_uses_left
	}, "Reserve tools | swaps {swaps} | redraws {redraws}")]

func _on_toggle_pressed() -> void:
	_expanded = not _expanded
	if not _last_snapshot.is_empty():
		update(_last_snapshot)

func _on_target_slot_pressed(index: int) -> void:
	_selected_active_index = index
	if not _last_snapshot.is_empty():
		update(_last_snapshot)

func _on_redraw_pressed() -> void:
	if _last_snapshot.is_empty():
		return
	AppState.redraw_active_die_from_reserve(_selected_active_index)

func _on_swap_pressed(active_index: int, reserve_die_id: String) -> void:
	if reserve_die_id == "":
		return
	AppState.swap_active_die_with_reserve(active_index, reserve_die_id)

func _format_faces_compact(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return " ".join(parts)

func _update_controls(active_dice: Array, swap_uses_left: int, redraw_uses_left: int, can_use_swap: bool, can_use_redraw: bool) -> void:
	if _control_panel == null:
		return
	_control_status_label.text = Localization.textf("ui.bag.control_status", {
		"target": _selected_active_index + 1,
		"swaps": swap_uses_left,
		"redraws": redraw_uses_left
	}, "Target D{target} | swaps {swaps} | redraws {redraws}")
	_control_status_label.modulate = DesignSystem.get_color("cream", Color("#F4EFE2"))
	_clear_children(_target_button_row)
	for index in range(active_dice.size()):
		var target_button := Button.new()
		target_button.custom_minimum_size = Vector2(54, 34)
		target_button.text = Localization.textf("ui.bag.action.target", {
			"target": index + 1
		}, "D{target}")
		DesignSystem.apply_button_variant(target_button, "menu_primary" if index == _selected_active_index else "quiet")
		target_button.pressed.connect(_on_target_slot_pressed.bind(index))
		_target_button_row.add_child(target_button)
	_redraw_button.text = Localization.textf("ui.bag.action.redraw", {
		"target": _selected_active_index + 1
	}, "Redraw D{target}")
	DesignSystem.apply_button_variant(_redraw_button, "menu_secondary" if can_use_redraw else "quiet")
	_redraw_button.disabled = not can_use_redraw or active_dice.is_empty()

func _build_die_title(die_data: Dictionary) -> String:
	var label: String = str(die_data.get("label", Localization.text("common.die", "Die")))
	if str(die_data.get("type", "standard")) == "standard" and bool(die_data.get("is_modified", false)):
		return Localization.textf("ui.bag.modified_standard", {
			"label": label
		}, "{label} *")
	return label

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()

func _set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_mouse_ignore_recursive(child)
