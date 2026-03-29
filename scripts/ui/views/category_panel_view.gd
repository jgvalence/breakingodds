class_name CategoryPanelView
extends RefCounted

const ScoreBreakdownFormatterClass = preload("res://scripts/core/score_breakdown_formatter.gd")
const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")

var _root_panel: Control
var _grid: GridContainer
var _category_buttons: Dictionary = {}
var _last_category_signature: String = ""
var _was_visible: bool = false
var _last_resolution_signature: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.categories", "Score Sheet"), "table", true)
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	section.add_child(_grid)

func update(snapshot: Dictionary) -> void:
	if _root_panel != null:
		_root_panel.visible = str(snapshot.get("current_room_kind", "hub")) == "round"
	if _root_panel != null and not _root_panel.visible:
		_was_visible = false
		_last_resolution_signature = ""
		return
	if not _was_visible and _root_panel != null:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.2)
		_was_visible = true

	var category_results: Array = snapshot.get("categories", [])
	var category_signature: String = _build_category_signature(category_results)
	if category_signature != _last_category_signature:
		_rebuild_category_buttons(category_results)
		_last_category_signature = category_signature

	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	for result in category_results:
		var slot_id := str(result.get("slot_id", ""))
		if not _category_buttons.has(slot_id):
			continue
		var button: Button = _category_buttons[slot_id]
		var used: bool = bool(result.get("used", false))
		var matched: bool = bool(result.get("matched", false))
		var bonus: int = int(result.get("bonus", 0))
		if used:
			var used_breakdown: String = _format_breakdown(
				int(result.get("used_base_chips", 0)),
				int(result.get("used_chip_bonus", 0)),
				int(result.get("used_mult", 1)),
				float(result.get("used_xmult", 1.0))
			)
			button.text = Localization.textf("ui.categories.card.used", {
				"label": result.get("label", slot_id),
				"score": int(result.get("used_score", 0)),
				"details": used_breakdown
			}, "{label}\nAlready locked: {score}\n{details}")
			DesignSystem.apply_button_variant(button, "score_card_used")
			button.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
		elif matched:
			var live_breakdown: String = _format_breakdown(
				int(result.get("base_chips", 0)),
				int(result.get("chip_bonus", bonus)),
				int(result.get("mult", 1)),
				float(result.get("xmult", 1.0))
			)
			button.text = Localization.textf("ui.categories.card.match", {
				"label": result.get("label", slot_id),
				"score": int(result.get("score", 0)),
				"details": live_breakdown
			}, "{label}\nLock now: {score}\n{details}")
			DesignSystem.apply_button_variant(button, "score_card_live")
			button.modulate = Color.WHITE
		else:
			button.text = Localization.textf("ui.categories.card.miss", {
				"label": result.get("label", slot_id)
			}, "{label}\nMiss right now: 0")
			DesignSystem.apply_button_variant(button, "score_card_miss")
			button.modulate = Color.WHITE

		button.tooltip_text = str(result.get("description", ""))
		button.disabled = run_status != "active" or round_state != "playing" or used
	_play_resolution_feedback(snapshot)

func _rebuild_category_buttons(category_results: Array) -> void:
	_category_buttons.clear()
	for child in _grid.get_children():
		child.queue_free()
	for result in category_results:
		if result is not Dictionary:
			continue
		var slot_id := str(result.get("slot_id", ""))
		if slot_id == "":
			continue
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 112)
		button.clip_text = false
		DesignSystem.apply_button_variant(button, "score_card_ready")
		button.pressed.connect(_on_category_button_pressed.bind(slot_id))
		DesignSystem.bind_hover_lift(button, button, 1.015)
		_grid.add_child(button)
		_category_buttons[slot_id] = button

func _build_category_signature(category_results: Array) -> String:
	var signature_parts: Array[String] = []
	for result in category_results:
		if result is not Dictionary:
			continue
		signature_parts.append("%s|%s" % [
			str(result.get("slot_id", "")),
			str(result.get("category_id", result.get("id", "")))
		])
	return "|".join(signature_parts)

func _on_category_button_pressed(slot_id: String) -> void:
	AppState.score_category(slot_id)

func _play_resolution_feedback(snapshot: Dictionary) -> void:
	var resolution: Dictionary = snapshot.get("last_resolution", {})
	var resolution_signature: String = JSON.stringify(resolution)
	if resolution_signature == "" or resolution_signature == "{}" or resolution_signature == _last_resolution_signature:
		_last_resolution_signature = resolution_signature
		return
	var slot_id: String = str(resolution.get("slot_id", ""))
	if _category_buttons.has(slot_id):
		var button: Button = _category_buttons[slot_id]
		var score: int = int(resolution.get("score", 0))
		var strong: bool = score >= 48 or int(resolution.get("mult", 1)) >= 4 or float(resolution.get("xmult", 1.0)) >= 1.5
		DesignSystem.play_flash(button, Color(1.0, 0.94, 0.62, 1.0) if bool(resolution.get("matched", false)) else Color(1.0, 0.56, 0.56, 1.0), 0.26)
		DesignSystem.play_pulse(button, 1.04 if strong else 1.025, 0.24)
	_last_resolution_signature = resolution_signature

func _format_breakdown(base_chips: int, chip_bonus: int, mult: int, xmult: float) -> String:
	return ScoreBreakdownFormatterClass.format_compact(base_chips, chip_bonus, mult, xmult)
