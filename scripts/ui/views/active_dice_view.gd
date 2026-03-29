class_name ActiveDiceView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const DieFaceWidgetClass = preload("res://scripts/ui/widgets/die_face_widget.gd")

const BASE_CARD_TILTS := [-5.5, -2.5, 0.0, 2.5, 5.5]

var _host: Control
var _root_panel: Control
var _dice_cards: Array = []
var _rng := RandomNumberGenerator.new()
var _is_animating: bool = false
var _animating_signature: String = ""
var _last_applied_snapshot: Dictionary = {}
var _queued_snapshot: Dictionary = {}
var _was_visible: bool = false
var _last_resolution_signature: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.drawn_dice", "Table"), "table")
	_host = section
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false
	_rng.randomize()

	var dice_grid := GridContainer.new()
	dice_grid.columns = 5
	dice_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_grid.add_theme_constant_override("h_separation", DesignSystem.get_spacing("card", 12))
	dice_grid.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 10))
	section.add_child(dice_grid)

	for index in range(5):
		var die_button := Button.new()
		die_button.custom_minimum_size = Vector2(0, 206)
		die_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		die_button.clip_contents = true
		DesignSystem.apply_button_variant(die_button, "dice_card")
		die_button.pressed.connect(_on_die_button_pressed.bind(index))
		DesignSystem.bind_hover_lift(die_button, die_button, 1.02)
		dice_grid.add_child(die_button)

		var margin := MarginContainer.new()
		margin.anchor_right = 1.0
		margin.anchor_bottom = 1.0
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 10)
		die_button.add_child(margin)

		var box := VBoxContainer.new()
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 6)
		margin.add_child(box)

		var header := HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_theme_constant_override("separation", 6)
		box.add_child(header)

		var slot_label := Label.new()
		slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		DesignSystem.apply_label_variant(slot_label, "small")
		header.add_child(slot_label)

		var name_label := Label.new()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(name_label, "kicker")
		header.add_child(name_label)

		var value_label := Label.new()
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		DesignSystem.apply_label_variant(value_label, "display")
		header.add_child(value_label)

		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(spacer)

		var face_widget = DieFaceWidgetClass.new()
		face_widget.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face_widget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face_widget.custom_minimum_size = Vector2(96, 96)
		box.add_child(face_widget)

		var bottom_spacer := Control.new()
		bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(bottom_spacer)

		var footer_label := Label.new()
		footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(footer_label, "small")
		box.add_child(footer_label)

		_dice_cards.append({
			"button": die_button,
			"slot_label": slot_label,
			"name_label": name_label,
			"value_label": value_label,
			"face_widget": face_widget,
			"footer_label": footer_label
		})

func update(snapshot: Dictionary) -> void:
	if _root_panel != null:
		_root_panel.visible = str(snapshot.get("current_room_kind", "hub")) == "round"
	if _root_panel != null and not _root_panel.visible:
		_was_visible = false
		_last_resolution_signature = ""
		return
	if not _was_visible and _root_panel != null:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.18)
		_was_visible = true
	if not _animations_enabled():
		_is_animating = false
		_animating_signature = ""
		_queued_snapshot.clear()
		_apply_snapshot(snapshot)
		return
	if _should_start_roll_animation(snapshot):
		_queued_snapshot = snapshot.duplicate(true)
		_start_roll_animation(snapshot)
		return
	if _is_animating:
		_queued_snapshot = snapshot.duplicate(true)
		return
	_apply_snapshot(snapshot)
	_play_source_feedback(snapshot)

func _animations_enabled() -> bool:
	return _host != null and DisplayServer.get_name() != "headless"

func _should_start_roll_animation(snapshot: Dictionary) -> bool:
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	if run_status != "active" or round_state != "playing":
		return false
	var active_dice: Array = snapshot.get("active_dice", [])
	var dice: Array = snapshot.get("dice", [])
	if active_dice.is_empty() or dice.is_empty():
		return false
	var signature: String = _build_roll_signature(snapshot)
	if _is_animating and signature == _animating_signature:
		return false
	for is_rolling in _build_rolling_mask(snapshot):
		if bool(is_rolling):
			return true
	return false

func _start_roll_animation(snapshot: Dictionary) -> void:
	if _host == null or _host.get_tree() == null:
		_apply_snapshot(snapshot)
		return
	_is_animating = true
	_animating_signature = _build_roll_signature(snapshot)
	var rolling_mask: Array = _build_rolling_mask(snapshot)
	var step_count: int = 5
	for step in range(step_count):
		var display_values: Array = _build_display_values(snapshot, rolling_mask, step == step_count - 1)
		_apply_snapshot(snapshot, display_values, rolling_mask, step < step_count - 1)
		if step < step_count - 1:
			_play_bounce(rolling_mask)
			await _host.get_tree().create_timer(0.055).timeout
	_is_animating = false
	_animating_signature = ""
	_apply_snapshot(snapshot)
	if not _queued_snapshot.is_empty() and _build_roll_signature(_queued_snapshot) != _build_roll_signature(snapshot):
		var queued_snapshot: Dictionary = _queued_snapshot.duplicate(true)
		_queued_snapshot.clear()
		update(queued_snapshot)
		return
	_queued_snapshot.clear()

func _apply_snapshot(snapshot: Dictionary, display_values: Array = [], rolling_mask: Array = [], force_animation_state: bool = false) -> void:
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var dice: Array = snapshot.get("dice", [])
	var held: Array = snapshot.get("held", [])
	var active_dice: Array = snapshot.get("active_dice", [])
	for index in range(_dice_cards.size()):
		var card: Dictionary = _dice_cards[index]
		var button: Button = card["button"]
		var slot_label: Label = card["slot_label"]
		var name_label: Label = card["name_label"]
		var value_label: Label = card["value_label"]
		var face_widget = card["face_widget"]
		var footer_label: Label = card["footer_label"]
		var die_meta: Dictionary = active_dice[index] if index < active_dice.size() else {}
		var is_held: bool = bool(held[index]) if index < held.size() else false
		var is_rolling: bool = index < rolling_mask.size() and bool(rolling_mask[index]) and force_animation_state
		var value: int = int(display_values[index]) if index < display_values.size() else (int(dice[index]) if index < dice.size() else 1)
		var die_label: String = _build_die_title(die_meta)
		var faces_text: String = _format_faces_compact(die_meta.get("faces", []))
		var is_nonstandard: bool = _is_nonstandard_die(die_meta)

		slot_label.text = "D%d" % (index + 1)
		slot_label.modulate = DesignSystem.get_color("ink", Color("#09090B")) if not is_rolling else DesignSystem.get_color("text", Color.WHITE)
		name_label.text = die_label
		name_label.visible = die_label != ""
		name_label.modulate = DesignSystem.get_color("ink", Color("#09090B")) if not is_rolling else DesignSystem.get_color("text", Color.WHITE)
		value_label.text = str(value)
		value_label.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA")) if is_rolling else DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		footer_label.text = _build_footer_text(is_held, is_rolling, is_nonstandard, faces_text)
		footer_label.modulate = DesignSystem.get_color("ink", Color("#09090B")) if is_held else (DesignSystem.get_color("text", Color.WHITE) if is_rolling else Color(0.07, 0.07, 0.09, 0.66))

		face_widget.face_value = value
		face_widget.face_color = _resolve_face_color(is_held, is_rolling, is_nonstandard)
		face_widget.pip_color = DesignSystem.get_color("ink", Color("#09090B"))
		face_widget.border_color = _resolve_face_border(is_held, is_rolling, is_nonstandard)

		button.tooltip_text = Localization.textf("ui.dice.faces_tooltip", {
			"label": str(die_meta.get("label", Localization.text("common.standard_die", "Standard"))),
			"faces": faces_text
		}, "{label} faces: {faces}")
		button.disabled = _is_animating or run_status != "active" or round_state != "playing"
		button.scale = Vector2.ONE
		button.rotation_degrees = _base_card_tilt(index, is_held, is_rolling)
		button.modulate = Color.WHITE
		if is_rolling:
			DesignSystem.apply_button_variant(button, "dice_card_rolling")
		elif is_held:
			DesignSystem.apply_button_variant(button, "dice_card_held")
		else:
			DesignSystem.apply_button_variant(button, "dice_card")
	_last_applied_snapshot = snapshot.duplicate(true)

func _build_footer_text(is_held: bool, is_rolling: bool, is_nonstandard: bool, faces_text: String) -> String:
	if is_rolling:
		return Localization.text("ui.dice.state.rolling", "Rolling")
	if is_held:
		return Localization.text("ui.dice.state.held", "Held")
	if is_nonstandard:
		return faces_text
	return Localization.text("ui.dice.state.ready", "Ready")

func _build_die_title(die_meta: Dictionary) -> String:
	var faces: Array = die_meta.get("faces", [])
	var die_type: String = str(die_meta.get("type", "standard"))
	if die_type != "standard":
		return str(die_meta.get("label", Localization.text("common.special_die", "Special Die")))
	if _is_standard_faces(faces):
		return ""
	return Localization.text("ui.dice.label.rigged", "Rigged")

func _resolve_face_color(is_held: bool, is_rolling: bool, is_nonstandard: bool) -> Color:
	if is_rolling:
		return Color("#E6D9FF")
	if is_held:
		return Color("#FFE4A3")
	if is_nonstandard:
		return Color("#F5E9D0")
	return Color("#F3F1EA")

func _resolve_face_border(is_held: bool, is_rolling: bool, is_nonstandard: bool) -> Color:
	if is_rolling:
		return DesignSystem.get_color("accent", Color("#7C3AED"))
	if is_held:
		return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	if is_nonstandard:
		return DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	return Color("#D9D3C3")

func _is_nonstandard_die(die_meta: Dictionary) -> bool:
	var die_type: String = str(die_meta.get("type", "standard"))
	if die_type != "standard":
		return true
	return not _is_standard_faces(die_meta.get("faces", []))

func _is_standard_faces(values: Array) -> bool:
	if values.size() != 6:
		return false
	var standard_faces := [1, 2, 3, 4, 5, 6]
	for index in range(standard_faces.size()):
		if int(values[index]) != standard_faces[index]:
			return false
	return true

func _build_display_values(snapshot: Dictionary, rolling_mask: Array, settle: bool) -> Array:
	var display_values: Array = []
	var dice: Array = snapshot.get("dice", [])
	var active_dice: Array = snapshot.get("active_dice", [])
	for index in range(_dice_cards.size()):
		var target_value: int = int(dice[index]) if index < dice.size() else 1
		if settle or index >= rolling_mask.size() or not bool(rolling_mask[index]):
			display_values.append(target_value)
			continue
		var die_meta: Dictionary = active_dice[index] if index < active_dice.size() else {}
		display_values.append(_sample_face_value(die_meta))
	return display_values

func _build_rolling_mask(snapshot: Dictionary) -> Array:
	var mask: Array = []
	var dice: Array = snapshot.get("dice", [])
	var held: Array = snapshot.get("held", [])
	var active_dice: Array = snapshot.get("active_dice", [])
	var previous_dice: Array = _last_applied_snapshot.get("dice", [])
	var previous_active: Array = _last_applied_snapshot.get("active_dice", [])
	var did_roll: bool = _did_roll_since_last_snapshot(snapshot)
	for index in range(_dice_cards.size()):
		var current_value: int = int(dice[index]) if index < dice.size() else 1
		var previous_value: int = int(previous_dice[index]) if index < previous_dice.size() else -1
		var current_id: String = _die_id_at(active_dice, index)
		var previous_id: String = _die_id_at(previous_active, index)
		var is_held: bool = bool(held[index]) if index < held.size() else false
		mask.append(not is_held and (did_roll or current_value != previous_value or current_id != previous_id))
	return mask

func _build_roll_signature(snapshot: Dictionary) -> String:
	var value_parts: Array[String] = []
	for value in snapshot.get("dice", []):
		value_parts.append(str(int(value)))
	var id_parts: Array[String] = []
	for die_data in snapshot.get("active_dice", []):
		if die_data is Dictionary:
			id_parts.append(str(die_data.get("id", "")))
	return "%s|%s|%s|%s|%s" % [
		str(int(snapshot.get("round_number", 0))),
		str(int(snapshot.get("attempt_index", 0))),
		str(int(snapshot.get("rolls_left", 0))),
		",".join(id_parts),
		",".join(value_parts)
	]

func _did_roll_since_last_snapshot(snapshot: Dictionary) -> bool:
	if _last_applied_snapshot.is_empty():
		return true
	var current_round: int = int(snapshot.get("round_number", 0))
	var previous_round: int = int(_last_applied_snapshot.get("round_number", -1))
	var current_attempt: int = int(snapshot.get("attempt_index", 0))
	var previous_attempt: int = int(_last_applied_snapshot.get("attempt_index", -1))
	var current_rolls_left: int = int(snapshot.get("rolls_left", -1))
	var previous_rolls_left: int = int(_last_applied_snapshot.get("rolls_left", -1))
	if current_round != previous_round:
		return current_attempt > 0
	if current_attempt > previous_attempt:
		return true
	if current_attempt == previous_attempt and previous_rolls_left >= 0 and current_rolls_left < previous_rolls_left:
		return true
	return false

func _die_id_at(dice_list: Array, index: int) -> String:
	if index < 0 or index >= dice_list.size():
		return ""
	var die_data = dice_list[index]
	if not (die_data is Dictionary):
		return ""
	return str(die_data.get("id", ""))

func _sample_face_value(die_meta: Dictionary) -> int:
	var faces: Array = die_meta.get("faces", [1, 2, 3, 4, 5, 6])
	if faces.is_empty():
		return _rng.randi_range(1, 6)
	return int(faces[_rng.randi_range(0, faces.size() - 1)])

func _play_bounce(rolling_mask: Array) -> void:
	if _host == null:
		return
	for index in range(_dice_cards.size()):
		if index >= rolling_mask.size() or not bool(rolling_mask[index]):
			continue
		var button: Button = _dice_cards[index]["button"]
		button.pivot_offset = button.size * 0.5
		button.rotation_degrees = _base_card_tilt(index, false, true) + _rng.randf_range(-2.0, 2.0)
		var tween := _host.create_tween()
		tween.tween_property(button, "scale", Vector2(1.03, 0.97), 0.03)
		tween.tween_property(button, "scale", Vector2.ONE, 0.05)
		tween.parallel().tween_property(button, "rotation_degrees", _base_card_tilt(index, false, false), 0.08)

func _format_faces_compact(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return " ".join(parts)

func _base_card_tilt(index: int, is_held: bool, is_rolling: bool) -> float:
	var tilt: float = BASE_CARD_TILTS[index] if index >= 0 and index < BASE_CARD_TILTS.size() else 0.0
	if is_held:
		return tilt * 0.4
	if is_rolling:
		return tilt * 0.65
	return tilt

func _on_die_button_pressed(index: int) -> void:
	AppState.toggle_hold(index)

func _play_source_feedback(snapshot: Dictionary) -> void:
	var resolution: Dictionary = snapshot.get("last_resolution", {})
	var resolution_signature: String = JSON.stringify(resolution)
	if resolution_signature == "" or resolution_signature == "{}" or resolution_signature == _last_resolution_signature:
		_last_resolution_signature = resolution_signature
		return
	var highlighted_ids: Array[String] = []
	for source in resolution.get("chip_sources", resolution.get("bonus_sources", [])):
		if source is Dictionary and str(source.get("source_type", "")) == "die":
			highlighted_ids.append(str(source.get("id", "")))
	for source in resolution.get("mult_sources", []):
		if source is Dictionary and str(source.get("source_type", "")) == "die":
			var mult_source_id: String = str(source.get("id", ""))
			if not highlighted_ids.has(mult_source_id):
				highlighted_ids.append(mult_source_id)
	for source in resolution.get("xmult_sources", resolution.get("multiplier_sources", [])):
		if source is Dictionary and str(source.get("source_type", "")) == "die":
			var source_id: String = str(source.get("id", ""))
			if not highlighted_ids.has(source_id):
				highlighted_ids.append(source_id)
	for index in range(_dice_cards.size()):
		var die_id: String = _die_id_at(snapshot.get("active_dice", []), index)
		if die_id == "" or not highlighted_ids.has(die_id):
			continue
		var button: Button = _dice_cards[index]["button"]
		DesignSystem.play_flash(button, Color(1.0, 0.93, 0.62, 1.0), 0.24)
		DesignSystem.play_pulse(button, 1.045, 0.24)
	_last_resolution_signature = resolution_signature
