class_name RunHubView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _subtitle_label: Label
var _room_list: HFlowContainer
var _was_visible: bool = false
var _last_route_signature: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.hub", "Hub"), "table")
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false

	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_subtitle_label, "accent")
	section.add_child(_subtitle_label)

	_room_list = HFlowContainer.new()
	_room_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("card", 14))
	_room_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("card", 14))
	section.add_child(_room_list)

func update(snapshot: Dictionary) -> void:
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var cycle_rooms: Array = snapshot.get("hub_cycle_rooms", [])
	var route_signature: String = JSON.stringify(cycle_rooms)
	if _root_panel != null:
		_root_panel.visible = current_room_kind == "hub"
	if current_room_kind != "hub":
		_was_visible = false
		return

	_subtitle_label.text = Localization.text("ui.hub.subtitle", "Current cycle. Three standard rooms, then one boss room.")
	_clear_children(_room_list)
	for room_data in cycle_rooms:
		if not (room_data is Dictionary):
			continue
		_room_list.add_child(_build_room_card(room_data))
	if not _was_visible:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.18)
		DesignSystem.play_staggered_reveal(_room_list, 0.01, 0.05)
	elif route_signature != _last_route_signature:
		DesignSystem.play_staggered_reveal(_room_list, 0.0, 0.04)
	_was_visible = true
	_last_route_signature = route_signature

func _build_room_card(room_data: Dictionary) -> Control:
	var state: String = str(room_data.get("state", "locked"))
	var is_special_round: bool = bool(room_data.get("is_special_round", false))
	var is_clickable: bool = bool(room_data.get("clickable", false))
	var room_id: String = str(room_data.get("room_id", ""))
	var accent_color: Color = _room_color(is_special_round)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(240, 208)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	DesignSystem.apply_panel_variant(panel, _card_variant(state, is_special_round))

	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 0)
	panel.add_child(shell)

	var accent_strip := ColorRect.new()
	accent_strip.custom_minimum_size = Vector2(0, 6)
	accent_strip.color = Color(accent_color.r, accent_color.g, accent_color.b, 0.34 if state == "completed" else 1.0)
	shell.add_child(accent_strip)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	shell.add_child(margin)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	box.add_child(top_row)

	top_row.add_child(DesignSystem.build_badge(Localization.textf("ui.hub.room.ante", {
		"ante": int(room_data.get("ante_index", 1))
	}, "Cycle {ante}"), "inset", "small"))
	top_row.add_child(DesignSystem.build_badge(Localization.textf("ui.hub.room.hand", {
		"step": int(room_data.get("cycle_step", 1)),
		"cycle": int(room_data.get("cycle_length", 4))
	}, "Hand {step}/{cycle}"), "gold" if is_special_round else "table", "small"))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	top_row.add_child(DesignSystem.build_badge(_state_label(state), _state_badge_variant(state), "small"))

	var center_row := HBoxContainer.new()
	center_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_row.add_theme_constant_override("separation", 14)
	box.add_child(center_row)

	var glyph_panel := PanelContainer.new()
	glyph_panel.custom_minimum_size = Vector2(78, 78)
	DesignSystem.apply_panel_variant(glyph_panel, "gold" if is_special_round else "table")
	center_row.add_child(glyph_panel)

	var glyph_margin := MarginContainer.new()
	glyph_margin.add_theme_constant_override("margin_left", 10)
	glyph_margin.add_theme_constant_override("margin_top", 10)
	glyph_margin.add_theme_constant_override("margin_right", 10)
	glyph_margin.add_theme_constant_override("margin_bottom", 10)
	glyph_panel.add_child(glyph_margin)

	var glyph := GlyphWidgetClass.new()
	glyph.custom_minimum_size = Vector2(54, 54)
	glyph.glyph_kind = "special_round" if is_special_round else "round"
	glyph.accent_color = accent_color
	glyph.line_color = DesignSystem.get_color("cream", Color("#F4EFE2"))
	glyph.fill_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.14)
	glyph_margin.add_child(glyph)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	center_row.add_child(info)

	var kicker := Label.new()
	kicker.text = Localization.text("ui.hub.room.special_rule", "Boss") if is_special_round else Localization.text("ui.hub.room.standard_rule", "Standard")
	DesignSystem.apply_label_variant(kicker, "kicker")
	kicker.modulate = accent_color if state != "completed" else DesignSystem.get_color("muted", Color("#9CA3AF"))
	info.add_child(kicker)

	var title := Label.new()
	title.text = str(room_data.get("title", Localization.text("ui.hub.room.unknown", "Room")))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(title, "heading")
	title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF")) if state == "completed" else DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	info.add_child(title)

	var subtitle := Label.new()
	subtitle.text = str(room_data.get("subtitle", ""))
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(subtitle, "small")
	subtitle.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	info.add_child(subtitle)

	if is_special_round:
		var special_rule: Dictionary = room_data.get("special_rule", {})
		if not special_rule.is_empty():
			var rule_label := Label.new()
			rule_label.text = Localization.textf("ui.hub.room.special_rule_note", {
				"label": str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
			}, "Rule: {label}")
			rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			DesignSystem.apply_label_variant(rule_label, "kicker")
			rule_label.modulate = accent_color if state != "completed" else DesignSystem.get_color("muted", Color("#9CA3AF"))
			info.add_child(rule_label)

			var rule_description := Label.new()
			rule_description.text = str(special_rule.get("description", ""))
			rule_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			DesignSystem.apply_label_variant(rule_description, "small")
			rule_description.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
			info.add_child(rule_description)

	if is_special_round and state != "completed":
		var note := Label.new()
		note.text = Localization.text("ui.hub.room.event_after_special", "The House Deal unlocks after this room.")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(note, "small")
		note.modulate = accent_color
		info.add_child(note)

	if is_clickable and room_id != "":
		_set_mouse_filter_recursive(shell, Control.MOUSE_FILTER_IGNORE)
		panel.add_child(_build_card_hitbox(room_id, panel))

	return panel

func _build_card_hitbox(room_id: String, hover_target: Control) -> Button:
	var hitbox := Button.new()
	hitbox.anchor_right = 1.0
	hitbox.anchor_bottom = 1.0
	hitbox.focus_mode = Control.FOCUS_NONE
	hitbox.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hitbox.flat = true
	var empty_style := StyleBoxEmpty.new()
	hitbox.add_theme_stylebox_override("normal", empty_style)
	hitbox.add_theme_stylebox_override("hover", empty_style)
	hitbox.add_theme_stylebox_override("pressed", empty_style)
	hitbox.add_theme_stylebox_override("disabled", empty_style)
	hitbox.pressed.connect(_on_room_card_pressed.bind(room_id))
	DesignSystem.bind_hover_lift(hitbox, hover_target, 1.015)
	return hitbox

func _on_room_card_pressed(room_id: String) -> void:
	if room_id == "":
		return
	AppState.call_deferred("enter_route_room", room_id)

func _set_mouse_filter_recursive(node: Node, mouse_filter: Control.MouseFilter) -> void:
	if node is Control:
		(node as Control).mouse_filter = mouse_filter
	for child in node.get_children():
		_set_mouse_filter_recursive(child, mouse_filter)

func _card_variant(state: String, is_special_round: bool) -> String:
	if state == "completed":
		return "inset"
	if is_special_round:
		return "hero"
	if state == "current":
		return "accent"
	if state == "available":
		return "table"
	return "inset"

func _state_label(state: String) -> String:
	match state:
		"completed":
			return Localization.text("ui.hub.room.cleared", "Cleared")
		"available":
			return Localization.text("ui.hub.room.up_next", "Up Next")
		"current":
			return Localization.text("ui.hub.room.in_play", "In Play")
		_:
			return Localization.text("ui.hub.state.locked", "Locked")

func _state_badge_variant(state: String) -> String:
	match state:
		"completed":
			return "inset"
		"available":
			return "gold"
		"current":
			return "accent"
		_:
			return "inset"

func _room_color(is_special_round: bool) -> Color:
	if is_special_round:
		return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	return DesignSystem.get_color("success", Color("#10B981"))

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()
