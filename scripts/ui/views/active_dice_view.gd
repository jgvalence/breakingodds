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
		die_button.custom_minimum_size = Vector2(0, 220)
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
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.clip_text = true
		name_label.max_lines_visible = 1
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		DesignSystem.apply_label_variant(name_label, "small")
		header.add_child(name_label)

		var value_label := Label.new()
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value_label.add_theme_font_size_override("font_size", 52)
		DesignSystem.apply_label_variant(value_label, "display")
		box.add_child(value_label)

		var face_widget = DieFaceWidgetClass.new()
		face_widget.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face_widget.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		face_widget.custom_minimum_size = Vector2(96, 96)
		box.add_child(face_widget)

		var footer_label := Label.new()
		footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		DesignSystem.apply_label_variant(footer_label, "small")
		box.add_child(footer_label)

		var bonus_label := Label.new()
		bonus_label.visible = false
		bonus_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bonus_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bonus_label.z_index = 2
		bonus_label.add_theme_font_size_override("font_size", 20)
		DesignSystem.apply_label_variant(bonus_label, "small")
		die_button.add_child(bonus_label)

		_dice_cards.append({
			"button": die_button,
			"slot_label": slot_label,
			"name_label": name_label,
			"value_label": value_label,
			"face_widget": face_widget,
			"footer_label": footer_label,
			"bonus_label": bonus_label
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

		slot_label.text = str(index + 1)
		slot_label.modulate = DesignSystem.get_color("ink", Color("#09090B")) if not is_rolling else DesignSystem.get_color("text", Color.WHITE)
		name_label.text = die_label
		name_label.visible = die_label != ""
		name_label.modulate = DesignSystem.get_color("ink", Color("#09090B")) if not is_rolling else DesignSystem.get_color("text", Color.WHITE)
		value_label.text = str(value)
		value_label.modulate = DesignSystem.get_color("accent_gold", Color("#FBBF24")) if is_held else (DesignSystem.get_color("accent_soft", Color("#A78BFA")) if is_rolling else DesignSystem.get_color("accent_gold", Color("#FBBF24")))
		footer_label.text = _build_footer_text(is_held, is_rolling, is_nonstandard, faces_text)
		footer_label.modulate = DesignSystem.get_color("ink", Color("#09090B")) if is_held else (DesignSystem.get_color("text", Color.WHITE) if is_rolling else Color(0.07, 0.07, 0.09, 0.66))
		var bonus_label: Label = card["bonus_label"]
		bonus_label.visible = false
		bonus_label.modulate = Color(1.0, 1.0, 1.0, 0.0)
		bonus_label.scale = Vector2.ONE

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
		return _compact_special_die_title(str(die_meta.get("label", Localization.text("common.special_die", "Special Die"))))
	if _is_standard_faces(faces):
		return ""
	return Localization.text("ui.dice.label.rigged", "Rigged")

func _compact_special_die_title(label: String) -> String:
	if label == "":
		return Localization.text("common.special_die", "Special Die")
	var compact: String = label.strip_edges()
	if compact.begins_with("De "):
		compact = compact.substr(3).strip_edges()
	elif compact.begins_with("Dé "):
		compact = compact.substr(3).strip_edges()
	elif compact.ends_with(" Die"):
		compact = compact.substr(0, compact.length() - 4).strip_edges()
	if compact == "":
		return label
	return compact.substr(0, 1).to_upper() + compact.substr(1)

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
	for index in range(_dice_cards.size()):
		var die_id: String = _die_id_at(snapshot.get("active_dice", []), index)
		if die_id == "" or not highlighted_ids.has(die_id):
			continue
		var button: Button = _dice_cards[index]["button"]
		DesignSystem.play_flash(button, Color(1.0, 0.93, 0.62, 1.0), 0.24)
		DesignSystem.play_pulse(button, 1.045, 0.24)
	var per_die_feedback: Dictionary = _build_per_die_bonus_feedback(snapshot, resolution)
	for die_index in per_die_feedback.keys():
		var index: int = int(die_index)
		if index < 0 or index >= _dice_cards.size():
			continue
		var feedback: Dictionary = per_die_feedback[die_index]
		_show_die_bonus_feedback(
			index,
			int(feedback.get("chips", 0)),
			int(feedback.get("mult", 0)),
			0.05 * float(index)
		)
	_last_resolution_signature = resolution_signature

func _build_per_die_bonus_feedback(snapshot: Dictionary, resolution: Dictionary) -> Dictionary:
	var active_values: Array = snapshot.get("dice", [])
	if active_values.is_empty():
		return {}
	var context: Dictionary = _build_source_context(snapshot)
	var feedback: Dictionary = {}
	for source in resolution.get("chip_sources", resolution.get("bonus_sources", [])):
		if not (source is Dictionary):
			continue
		var record: Dictionary = _resolve_source_record(snapshot, str(source.get("source_type", "")), str(source.get("id", "")))
		if record.is_empty():
			continue
		_accumulate_per_die_feedback(record, context, active_values, feedback, false)
	for source in resolution.get("mult_sources", []):
		if not (source is Dictionary):
			continue
		var record: Dictionary = _resolve_source_record(snapshot, str(source.get("source_type", "")), str(source.get("id", "")))
		if record.is_empty():
			continue
		_accumulate_per_die_feedback(record, context, active_values, feedback, true)
	return feedback

func _accumulate_per_die_feedback(record: Dictionary, context: Dictionary, active_values: Array, feedback: Dictionary, mult_mode: bool) -> void:
	_apply_record_per_die_feedback(record, active_values, feedback, mult_mode)
	for rule_data in record.get("conditional_rules", []):
		if not (rule_data is Dictionary):
			continue
		if not _matches_bonus_feedback_condition(rule_data.get("when", {}), context):
			continue
		_apply_record_per_die_feedback(rule_data, active_values, feedback, mult_mode)

func _apply_record_per_die_feedback(record: Dictionary, active_values: Array, feedback: Dictionary, mult_mode: bool) -> void:
	var even_bonus: int = int(record.get("active_even_mult_per_die", 0)) if mult_mode else int(record.get("active_even_bonus_per_die", 0))
	var odd_bonus: int = int(record.get("active_odd_mult_per_die", 0)) if mult_mode else int(record.get("active_odd_bonus_per_die", 0))
	var face_map: Dictionary = record.get("active_face_mult_per_occurrence", {}) if mult_mode else record.get("active_face_bonus_per_occurrence", {})
	for index in range(active_values.size()):
		var value: int = int(active_values[index])
		var total_delta: int = 0
		if even_bonus != 0 and value % 2 == 0:
			total_delta += even_bonus
		if odd_bonus != 0 and value % 2 != 0:
			total_delta += odd_bonus
		total_delta += int(face_map.get(str(value), 0))
		if total_delta == 0:
			continue
		var entry: Dictionary = feedback.get(index, {"chips": 0, "mult": 0})
		if mult_mode:
			entry["mult"] = int(entry.get("mult", 0)) + total_delta
		else:
			entry["chips"] = int(entry.get("chips", 0)) + total_delta
		feedback[index] = entry

func _build_source_context(snapshot: Dictionary) -> Dictionary:
	var active_values: Array = snapshot.get("dice", [])
	var face_counts: Dictionary = {}
	var active_even_count: int = 0
	var active_odd_count: int = 0
	for value in active_values:
		var face: int = int(value)
		face_counts[str(face)] = int(face_counts.get(str(face), 0)) + 1
		if face % 2 == 0:
			active_even_count += 1
		else:
			active_odd_count += 1
	var held_count: int = 0
	for held_value in snapshot.get("held", []):
		if bool(held_value):
			held_count += 1
	var modified_active_count: int = 0
	for die_data in snapshot.get("active_dice", []):
		if die_data is Dictionary and bool(die_data.get("is_modified", false)):
			modified_active_count += 1
	return {
		"reserve_count": int(snapshot.get("reserve_dice_count", 0)),
		"active_count": active_values.size(),
		"active_even_count": active_even_count,
		"active_odd_count": active_odd_count,
		"active_face_counts": face_counts,
		"held_count": held_count,
		"attempt_index": int(snapshot.get("attempt_index", 0)),
		"rolls_left": int(snapshot.get("rolls_left", 0)),
		"categories_remaining": int(snapshot.get("categories_remaining", 0)),
		"categories_used": max(0, int(snapshot.get("categories_total", 0)) - int(snapshot.get("categories_remaining", 0))),
		"modified_active_count": modified_active_count
	}

func _resolve_source_record(snapshot: Dictionary, source_type: String, source_id: String) -> Dictionary:
	if source_id == "":
		return {}
	var source_pool: Array = []
	match source_type:
		"die":
			source_pool = snapshot.get("active_dice", [])
		"relic":
			source_pool = snapshot.get("relics", [])
		"blessing":
			source_pool = snapshot.get("blessings", [])
		"curse":
			source_pool = snapshot.get("curses", [])
		"special_rule":
			var special_rule: Dictionary = snapshot.get("special_round_rule", {})
			if str(special_rule.get("id", "")) == source_id:
				return special_rule
			return {}
		_:
			return {}
	for record in source_pool:
		if record is Dictionary and str(record.get("id", "")) == source_id:
			return record
	return {}

func _matches_bonus_feedback_condition(condition, context: Dictionary) -> bool:
	if condition is not Dictionary:
		return true
	var when: Dictionary = condition
	if when.is_empty():
		return true
	if when.has("reserve_at_least") and int(context.get("reserve_count", 0)) < int(when.get("reserve_at_least", 0)):
		return false
	if when.has("active_even_at_least") and int(context.get("active_even_count", 0)) < int(when.get("active_even_at_least", 0)):
		return false
	if when.has("active_odd_at_least") and int(context.get("active_odd_count", 0)) < int(when.get("active_odd_at_least", 0)):
		return false
	if when.has("modified_active_at_least") and int(context.get("modified_active_count", 0)) < int(when.get("modified_active_at_least", 0)):
		return false
	if when.has("active_count_at_least") and int(context.get("active_count", 0)) < int(when.get("active_count_at_least", 0)):
		return false
	if when.has("held_count_at_least") and int(context.get("held_count", 0)) < int(when.get("held_count_at_least", 0)):
		return false
	if when.has("attempt_index_at_least") and int(context.get("attempt_index", 0)) < int(when.get("attempt_index_at_least", 0)):
		return false
	if when.has("rolls_left_at_most") and int(context.get("rolls_left", 0)) > int(when.get("rolls_left_at_most", 0)):
		return false
	if when.has("categories_remaining_at_most") and int(context.get("categories_remaining", 0)) > int(when.get("categories_remaining_at_most", 0)):
		return false
	if when.has("categories_used_at_least") and int(context.get("categories_used", 0)) < int(when.get("categories_used_at_least", 0)):
		return false
	if when.has("active_face_count_at_least"):
		var face_counts: Dictionary = context.get("active_face_counts", {})
		for face_key in when.get("active_face_count_at_least", {}).keys():
			if int(face_counts.get(str(face_key), 0)) < int(when.get("active_face_count_at_least", {}).get(face_key, 0)):
				return false
	if when.has("has_reserve"):
		var requires_reserve: bool = bool(when.get("has_reserve", false))
		if requires_reserve != (int(context.get("reserve_count", 0)) > 0):
			return false
	return true

func _show_die_bonus_feedback(index: int, chips_bonus: int, mult_bonus: int, delay: float = 0.0) -> void:
	if index < 0 or index >= _dice_cards.size():
		return
	if chips_bonus == 0 and mult_bonus == 0:
		return
	var button: Button = _dice_cards[index]["button"]
	var bonus_label: Label = _dice_cards[index]["bonus_label"]
	var parts: Array[String] = []
	if chips_bonus != 0:
		parts.append("%+d" % chips_bonus)
	if mult_bonus != 0:
		parts.append("%+dM" % mult_bonus)
	bonus_label.text = "  ".join(parts)
	bonus_label.visible = true
	bonus_label.modulate = Color(1.0, 0.96, 0.7, 0.0) if mult_bonus == 0 else Color(0.86, 0.78, 1.0, 0.0)
	bonus_label.size = bonus_label.get_combined_minimum_size()
	bonus_label.position = Vector2((button.size.x - bonus_label.size.x) * 0.5, button.size.y * 0.2)
	bonus_label.scale = Vector2(0.92, 0.92)
	var tween := button.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.parallel().tween_property(bonus_label, "modulate", Color(bonus_label.modulate.r, bonus_label.modulate.g, bonus_label.modulate.b, 1.0), 0.12)
	tween.parallel().tween_property(bonus_label, "position:y", max(10.0, button.size.y * 0.12), 0.18)
	tween.parallel().tween_property(bonus_label, "scale", Vector2.ONE, 0.16)
	tween.tween_interval(0.22)
	tween.parallel().tween_property(bonus_label, "modulate", Color(bonus_label.modulate.r, bonus_label.modulate.g, bonus_label.modulate.b, 0.0), 0.2)
	tween.parallel().tween_property(bonus_label, "position:y", max(4.0, button.size.y * 0.06), 0.2)
	tween.finished.connect(func() -> void:
		if is_instance_valid(bonus_label):
			bonus_label.visible = false
	)

func highlight_die(die_id: String) -> void:
	if die_id == "":
		return
	for index in range(_dice_cards.size()):
		if _die_id_at(_last_applied_snapshot.get("active_dice", []), index) != die_id:
			continue
		var button: Button = _dice_cards[index]["button"]
		DesignSystem.play_flash(button, Color(1.0, 0.93, 0.62, 1.0), 0.22)
		DesignSystem.play_pulse(button, 1.05, 0.22)
		return
