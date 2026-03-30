class_name BagPanelView
extends RefCounted

const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _top_button_row: HBoxContainer
var _toggle_button: Button
var _summary_label: Label
var _state_label: Label
var _bag_glyph
var _combo_toggle_button: Button
var _combo_state_label: Label
var _details_panel: PanelContainer
var _control_panel: PanelContainer
var _control_status_label: Label
var _target_button_row: HBoxContainer
var _redraw_button: Button
var _reserve_list: VBoxContainer
var _combo_panel: PanelContainer
var _combo_list: VBoxContainer
var _expanded: bool = false
var _combo_expanded: bool = false
var _selected_active_index: int = 0
var _last_snapshot: Dictionary = {}

func build(parent: Container) -> void:
	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	parent.add_child(shell)
	_root_panel = shell

	_top_button_row = HBoxContainer.new()
	_top_button_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_button_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	shell.add_child(_top_button_row)

	_toggle_button = Button.new()
	_toggle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toggle_button.custom_minimum_size = Vector2(0, 62)
	_toggle_button.text = ""
	_toggle_button.clip_contents = true
	_toggle_button.focus_mode = Control.FOCUS_NONE
	DesignSystem.apply_button_variant(_toggle_button, "menu_secondary")
	_toggle_button.pressed.connect(_on_toggle_pressed)
	DesignSystem.bind_hover_lift(_toggle_button, _toggle_button, 1.02)
	_top_button_row.add_child(_toggle_button)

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

	_combo_toggle_button = Button.new()
	_combo_toggle_button.custom_minimum_size = Vector2(112, 62)
	_combo_toggle_button.text = ""
	_combo_toggle_button.clip_contents = true
	_combo_toggle_button.focus_mode = Control.FOCUS_NONE
	DesignSystem.apply_button_variant(_combo_toggle_button, "menu_secondary")
	_combo_toggle_button.pressed.connect(_on_combo_toggle_pressed)
	DesignSystem.bind_hover_lift(_combo_toggle_button, _combo_toggle_button, 1.02)
	_top_button_row.add_child(_combo_toggle_button)

	var combo_margin := MarginContainer.new()
	combo_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	combo_margin.add_theme_constant_override("margin_left", 10)
	combo_margin.add_theme_constant_override("margin_top", 8)
	combo_margin.add_theme_constant_override("margin_right", 10)
	combo_margin.add_theme_constant_override("margin_bottom", 8)
	_combo_toggle_button.add_child(combo_margin)

	var combo_box := VBoxContainer.new()
	combo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	combo_box.add_theme_constant_override("separation", 2)
	combo_margin.add_child(combo_box)

	var combo_glyph := GlyphWidgetClass.new()
	combo_glyph.glyph_kind = "round"
	combo_glyph.custom_minimum_size = Vector2(24, 24)
	combo_glyph.accent_color = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	combo_glyph.line_color = DesignSystem.get_color("cream", Color("#F4EFE2"))
	combo_box.add_child(combo_glyph)

	var combo_title := Label.new()
	combo_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_title.text = Localization.text("ui.bag.combo_toggle.title", "Combos")
	DesignSystem.apply_label_variant(combo_title, "small")
	combo_box.add_child(combo_title)

	_combo_state_label = Label.new()
	_combo_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(_combo_state_label, "small")
	combo_box.add_child(_combo_state_label)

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

	_combo_panel = PanelContainer.new()
	DesignSystem.apply_panel_variant(_combo_panel, "table")
	_combo_panel.visible = false
	shell.add_child(_combo_panel)

	var combo_details_margin := MarginContainer.new()
	combo_details_margin.add_theme_constant_override("margin_left", 12)
	combo_details_margin.add_theme_constant_override("margin_top", 12)
	combo_details_margin.add_theme_constant_override("margin_right", 12)
	combo_details_margin.add_theme_constant_override("margin_bottom", 12)
	_combo_panel.add_child(combo_details_margin)

	_combo_list = VBoxContainer.new()
	_combo_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	combo_details_margin.add_child(_combo_list)

	_set_mouse_ignore_recursive(toggle_margin)
	_set_mouse_ignore_recursive(combo_margin)

func update(snapshot: Dictionary) -> void:
	if _root_panel == null:
		return
	_last_snapshot = snapshot.duplicate(true)
	_root_panel.visible = str(snapshot.get("current_room_kind", "hub")) == "round"
	if not _root_panel.visible:
		return

	var reserve_dice: Array = snapshot.get("reserve_dice", [])
	var active_dice: Array = snapshot.get("active_dice", [])
	var category_results: Array = snapshot.get("categories", [])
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
	_combo_state_label.text = Localization.text("ui.bag.action.collapse", "Hide") if _combo_expanded else Localization.text("ui.bag.combo_toggle.open", "Show")
	_combo_state_label.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	_combo_toggle_button.tooltip_text = _build_combo_toggle_tooltip(category_results)

	_details_panel.visible = _expanded
	_combo_panel.visible = _combo_expanded
	_control_panel.visible = reserve_tools_unlocked
	_update_controls(active_dice, swap_uses_left, redraw_uses_left, can_use_swap, can_use_redraw)
	_rebuild_reserve_rows(reserve_dice, reserve_tools_unlocked, can_use_swap)
	_rebuild_combo_cards(category_results)

func _rebuild_reserve_rows(reserve_dice: Array, reserve_tools_unlocked: bool, can_use_swap: bool) -> void:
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

func _rebuild_combo_cards(category_results: Array) -> void:
	_clear_children(_combo_list)
	if not _combo_panel.visible:
		return
	for result in category_results:
		if result is not Dictionary:
			continue
		_combo_list.add_child(_build_combo_card(result))

func _build_combo_card(category_data: Dictionary) -> Control:
	var matched: bool = bool(category_data.get("matched", false))
	var used: bool = bool(category_data.get("used", false))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(panel, "accent" if matched and not used else ("gold" if used else "inset"))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = str(category_data.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	DesignSystem.apply_label_variant(title, "body")
	title.modulate = DesignSystem.get_color("text", Color.WHITE) if matched and not used else DesignSystem.get_color("ink", Color("#09090B"))
	header.add_child(title)

	var play_badge := DesignSystem.build_badge(Localization.textf("ui.combo.played_badge", {
		"count": int(category_data.get("play_count", 0))
	}, "x{count}"), "accent" if int(category_data.get("play_count", 0)) > 0 else "inset", "small")
	play_badge.tooltip_text = Localization.textf("ui.combo.played_tooltip", {
		"count": int(category_data.get("play_count", 0))
	}, "Played {count} time(s) this run.")
	header.add_child(play_badge)

	var base_label := Label.new()
	base_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	base_label.text = _build_combo_formula_text(category_data)
	DesignSystem.apply_label_variant(base_label, "small")
	base_label.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	box.add_child(base_label)

	var current_label := Label.new()
	current_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	current_label.text = _build_combo_current_text(category_data)
	DesignSystem.apply_label_variant(current_label, "small")
	current_label.modulate = DesignSystem.get_color("text", Color.WHITE) if matched and not used else DesignSystem.get_color("muted", Color("#9CA3AF"))
	box.add_child(current_label)

	var chip_sources: Array = category_data.get("chip_sources", [])
	var mult_sources: Array = category_data.get("mult_sources", [])
	var has_modifiers: bool = not chip_sources.is_empty() or not mult_sources.is_empty()
	if not has_modifiers:
		var none_label := Label.new()
		none_label.text = Localization.text("ui.combo.modifiers.none", "No active modifiers on this line.")
		DesignSystem.apply_label_variant(none_label, "small")
		none_label.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
		box.add_child(none_label)
		return panel

	_append_modifier_row(box, Localization.text("ui.combo.modifiers.chips", "Chips"), chip_sources, "bonus")
	_append_modifier_row(box, Localization.text("ui.combo.modifiers.mult", "Mult"), mult_sources, "mult_bonus")
	return panel

func _append_modifier_row(parent: VBoxContainer, title_text: String, sources: Array, value_key: String) -> void:
	if sources.is_empty():
		return
	var row_box := VBoxContainer.new()
	row_box.add_theme_constant_override("separation", 4)
	parent.add_child(row_box)

	var title := Label.new()
	title.text = title_text
	DesignSystem.apply_label_variant(title, "kicker")
	title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	row_box.add_child(title)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	row_box.add_child(flow)

	for source in sources:
		if source is not Dictionary:
			continue
		var badge := DesignSystem.build_badge(_build_source_badge_text(source, value_key), _modifier_variant(str(source.get("source_type", ""))), "small")
		badge.tooltip_text = _build_source_tooltip(source)
		flow.add_child(badge)

func _build_combo_formula_text(category_data: Dictionary) -> String:
	var base_chips: int = int(category_data.get("line_base_chips", 0))
	var total_multiplier: float = float(category_data.get("line_total_chips_multiplier", 1.0))
	var base_mult: int = max(1, int(category_data.get("line_base_mult", 1)))
	var parts: Array[String] = []
	if absf(total_multiplier) > 0.001:
		parts.append(Localization.textf("ui.combo.formula.total", {
			"base": base_chips,
			"multiplier": "x%.2f" % total_multiplier
		}, "Line {base} + total {multiplier}"))
	else:
		parts.append(Localization.textf("ui.combo.formula.base", {
			"base": base_chips
		}, "Line {base} chips"))
	parts.append(Localization.textf("ui.combo.formula.mult", {
		"mult": base_mult
	}, "Mult {mult}"))
	return " | ".join(parts)

func _build_combo_current_text(category_data: Dictionary) -> String:
	if bool(category_data.get("used", false)):
		return Localization.textf("ui.combo.current.used", {
			"score": int(category_data.get("used_score", 0))
		}, "Locked this round: {score}")
	if bool(category_data.get("matched", false)):
		return Localization.textf("ui.combo.current.live", {
			"raw": int(category_data.get("raw_score", 0)),
			"score": int(category_data.get("score", 0))
		}, "This roll: {raw} raw -> {score} final")
	return Localization.text("ui.combo.current.idle", "This roll: not active.")

func _build_source_badge_text(source: Dictionary, value_key: String) -> String:
	var base_text: String = ""
	match value_key:
		"bonus":
			base_text = Localization.textf("ui.combo.source.chips", {
				"value": "%+d" % int(source.get("bonus", 0))
			}, "{value} chips")
		"mult_bonus":
			base_text = Localization.textf("ui.combo.source.mult", {
				"value": "%+d" % int(source.get("mult_bonus", 0))
			}, "{value} Mult")
	if base_text == "":
		return ""
	if bool(source.get("retriggered", false)):
		return Localization.textf("ui.combo.source.retrigger", {
			"value": base_text
		}, "Echo {value}")
	return base_text

func _build_source_tooltip(source: Dictionary) -> String:
	var tooltip: String = str(source.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer")))
	if not bool(source.get("retriggered", false)):
		return tooltip
	var owner_label: String = str(source.get("retrigger_owner_label", ""))
	if owner_label == "":
		return tooltip
	return "%s\n%s" % [tooltip, Localization.textf("ui.combo.source.retrigger_tooltip", {
		"type": _source_type_label(str(source.get("retrigger_owner_type", ""))),
		"label": owner_label
	}, "Replayed via {type} {label}")]

func _source_type_label(source_type: String) -> String:
	match source_type:
		"die":
			return Localization.text("ui.fx.source_type.die", "die")
		"relic":
			return Localization.text("ui.fx.source_type.relic", "charm")
		"blessing":
			return Localization.text("ui.fx.source_type.blessing", "blessing")
		"curse":
			return Localization.text("ui.fx.source_type.curse", "curse")
		"special_rule":
			return Localization.text("ui.fx.source_type.special_rule", "boss rule")
		_:
			return Localization.text("ui.shop.offer_prefix.offer", "Offer")

func _modifier_variant(source_type: String) -> String:
	match source_type:
		"relic":
			return "gold"
		"die":
			return "accent"
		"blessing":
			return "table"
		"curse":
			return "danger"
		"special_rule":
			return "accent"
		_:
			return "inset"

func _build_combo_toggle_tooltip(category_results: Array) -> String:
	if category_results.is_empty():
		return Localization.text("ui.combo.current.idle", "This roll: not active.")
	return Localization.text("ui.bag.combo_toggle.tooltip", "Open the combo board: base line values, active modifiers, and run play counts.")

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

func _on_combo_toggle_pressed() -> void:
	_combo_expanded = not _combo_expanded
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
