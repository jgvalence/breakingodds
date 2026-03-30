class_name RunHubView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _subtitle_label: Label
var _room_list: GridContainer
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

	_room_list = GridContainer.new()
	_room_list.columns = 4
	_room_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("card", 16))
	_room_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("card", 16))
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

	_subtitle_label.text = Localization.text("ui.hub.subtitle.map", "Current floor. Pick the next foe, then climb toward the boss.")
	_clear_children(_room_list)
	for room_data in cycle_rooms:
		if not (room_data is Dictionary):
			continue
		_room_list.add_child(_build_room_card(room_data))
	if not _was_visible:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.18)
		DesignSystem.play_staggered_reveal(_room_list, 0.01, 0.06)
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
	var is_dim: bool = state == "completed" or state == "locked"
	var choice_enemies: Array = room_data.get("choice_enemies", [])

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 360 if not choice_enemies.is_empty() else 288)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(panel, _card_variant(state, is_special_round))

	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", 0)
	panel.add_child(shell)

	# Top accent strip
	var accent_strip := ColorRect.new()
	accent_strip.custom_minimum_size = Vector2(0, 5)
	accent_strip.color = Color(accent_color.r, accent_color.g, accent_color.b, 0.25 if is_dim else 1.0)
	shell.add_child(accent_strip)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	shell.add_child(margin)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	# Badge row: hand position + state (no cycle badge)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	box.add_child(top_row)

	top_row.add_child(DesignSystem.build_badge(Localization.textf("ui.hub.room.hand", {
		"step": int(room_data.get("cycle_step", 1)),
		"cycle": int(room_data.get("cycle_length", 4))
	}, "Hand {step}/{cycle}"), "gold" if is_special_round else "table", "small"))

	var enemy_data: Dictionary = room_data.get("enemy", {})
	var family_label: String = str(enemy_data.get("family_label", ""))
	if family_label != "":
		top_row.add_child(DesignSystem.build_badge(
			family_label,
			str(enemy_data.get("family_variant", "inset")),
			"small"
		))

	var badge_spacer := Control.new()
	badge_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(badge_spacer)

	top_row.add_child(DesignSystem.build_badge(_state_label(state), _state_badge_variant(state), "small"))

	# Centered glyph
	var glyph_center := CenterContainer.new()
	glyph_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(glyph_center)

	var glyph_panel := PanelContainer.new()
	glyph_panel.custom_minimum_size = Vector2(96, 96)
	DesignSystem.apply_panel_variant(glyph_panel, "gold" if is_special_round else "table")
	glyph_panel.modulate = Color(1, 1, 1, 0.45) if is_dim else Color.WHITE
	glyph_center.add_child(glyph_panel)

	var glyph_margin := MarginContainer.new()
	glyph_margin.add_theme_constant_override("margin_left", 10)
	glyph_margin.add_theme_constant_override("margin_top", 10)
	glyph_margin.add_theme_constant_override("margin_right", 10)
	glyph_margin.add_theme_constant_override("margin_bottom", 10)
	glyph_panel.add_child(glyph_margin)

	var glyph := GlyphWidgetClass.new()
	glyph.custom_minimum_size = Vector2(70, 70)
	glyph.glyph_kind = "special_round" if is_special_round else "round"
	glyph.accent_color = accent_color
	glyph.line_color = DesignSystem.get_color("cream", Color("#F4EFE2"))
	glyph.fill_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.14)
	glyph_margin.add_child(glyph)

	# Kicker (Standard / Boss)
	var kicker := Label.new()
	kicker.text = Localization.text("ui.hub.room.special_rule", "Boss") if is_special_round else Localization.text("ui.hub.room.standard_rule", "Standard")
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(kicker, "kicker")
	kicker.modulate = accent_color if not is_dim else DesignSystem.get_color("muted", Color("#9CA3AF"))
	box.add_child(kicker)

	# Room title (e.g. "Round 2")
	var title := Label.new()
	title.text = str(room_data.get("title", Localization.text("ui.hub.room.unknown", "Room")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(title, "heading")
	title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF")) if is_dim else DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	box.add_child(title)

	# Subtitle / target — shown prominently
	var subtitle_text: String = str(room_data.get("subtitle", ""))
	if subtitle_text != "":
		var subtitle := Label.new()
		subtitle.text = subtitle_text
		subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not is_dim:
			subtitle.add_theme_font_size_override("font_size", 18)
			subtitle.modulate = Color(accent_color.r, accent_color.g, accent_color.b, 0.9)
		else:
			DesignSystem.apply_label_variant(subtitle, "small")
			subtitle.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
		box.add_child(subtitle)

	var passive_label: String = str(enemy_data.get("passive_label", ""))
	var intent_summary: String = str(enemy_data.get("intent_summary", ""))
	if intent_summary != "" and state != "completed":
		var intent_note := Label.new()
		intent_note.text = Localization.textf("ui.hub.room.enemy_intent_note", {
			"summary": intent_summary
		}, "Intent: {summary}")
		intent_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		intent_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(intent_note, "small")
		intent_note.modulate = Color(accent_color.r, accent_color.g, accent_color.b, 0.84) if not is_dim else DesignSystem.get_color("muted", Color("#9CA3AF"))
		box.add_child(intent_note)
	if passive_label != "" and state != "completed" and not is_special_round:
		var passive_note := Label.new()
		passive_note.text = Localization.textf("ui.hub.room.enemy_trait_note", {
			"label": passive_label
		}, "Trait: {label}")
		passive_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		passive_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(passive_note, "kicker")
		passive_note.modulate = accent_color if not is_dim else DesignSystem.get_color("muted", Color("#9CA3AF"))
		box.add_child(passive_note)

	# Special rule block for boss rooms
	if is_special_round and state != "completed":
		var special_rule: Dictionary = room_data.get("special_rule", {})
		if not special_rule.is_empty():
			var rule_label := Label.new()
			rule_label.text = Localization.textf("ui.hub.room.special_rule_note", {
				"label": str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
			}, "Rule: {label}")
			rule_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			DesignSystem.apply_label_variant(rule_label, "kicker")
			rule_label.modulate = accent_color
			box.add_child(rule_label)

	if is_special_round and state != "completed":
		var note := Label.new()
		note.text = Localization.text("ui.hub.room.event_after_special", "The House Deal unlocks after this room.")
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(note, "small")
		note.modulate = Color(accent_color.r, accent_color.g, accent_color.b, 0.7)
		box.add_child(note)

	if not choice_enemies.is_empty():
		box.add_child(_build_choice_list(choice_enemies))

	if is_clickable and room_id != "" and choice_enemies.is_empty():
		_set_mouse_filter_recursive(shell, Control.MOUSE_FILTER_IGNORE)
		panel.add_child(_build_card_hitbox(room_id, panel))

	return panel

func _build_choice_list(choice_enemies: Array) -> Control:
	var choice_box := VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 6)
	for choice_data in choice_enemies:
		if not (choice_data is Dictionary):
			continue
		choice_box.add_child(_build_choice_button(choice_data))
	return choice_box

func _build_choice_button(choice_data: Dictionary) -> Control:
	var label: String = str(choice_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
	var family_label: String = str(choice_data.get("family_label", ""))
	var intent_summary: String = str(choice_data.get("intent_summary", ""))
	var choice_id: String = str(choice_data.get("id", ""))
	var clickable: bool = bool(choice_data.get("clickable", false))
	var selected: bool = bool(choice_data.get("selected", false))
	var current: bool = bool(choice_data.get("current", false))
	var completed: bool = bool(choice_data.get("completed", false))
	var skipped: bool = bool(choice_data.get("skipped", false))
	var enemy_data: Dictionary = choice_data.get("enemy", {})
	var hp_value: int = int(enemy_data.get("max_hp", 0))
	var button := Button.new()
	print("BUILD CHOICE:", {
	"id": choice_id,
	"clickable": clickable,
	"selected": selected,
	"current": current,
	"completed": completed,
	"skipped": skipped
	})
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0, 42)
	button.focus_mode = Control.FOCUS_NONE
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var summary_text: String = family_label
	if intent_summary != "":
		summary_text = "%s | %s" % [family_label, intent_summary] if family_label != "" else intent_summary
	if summary_text != "":
		button.text = "%s\n%s | %d PV" % [label, summary_text, hp_value]
	else:
		button.text = "%s\n%d PV" % [label, hp_value]
	button.tooltip_text = str(enemy_data.get("description", ""))
	if clickable:
		DesignSystem.apply_button_variant(button, "menu_secondary")
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_on_choice_pressed.bind(choice_id))
		DesignSystem.bind_hover_lift(button, button, 1.02)
	elif current or selected:
		DesignSystem.apply_button_variant(button, "menu_primary")
		button.disabled = true
	elif completed:
		DesignSystem.apply_button_variant(button, "primary")
		button.disabled = true
	elif skipped:
		DesignSystem.apply_button_variant(button, "danger")
		button.disabled = true
	else:
		DesignSystem.apply_button_variant(button, "default")
		button.disabled = true
	return button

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
	DesignSystem.bind_hover_lift(hitbox, hover_target, 1.02)
	return hitbox

func _on_room_card_pressed(room_id: String) -> void:
	print("ROOM CLICK:", room_id)
	if room_id == "":
		return
	AppState.call_deferred("enter_route_room", room_id)

func _on_choice_pressed(choice_id: String) -> void:
	print("CHOICE CLICK:", choice_id)
	if choice_id == "":
		return
	AppState.call_deferred("enter_hub_encounter_choice", choice_id)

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
