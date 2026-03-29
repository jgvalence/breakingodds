class_name RunOverviewView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")

var _round_label: Label
var _phase_badge: PanelContainer
var _phase_label: Label
var _hub_cta_button: Button
var _objective_label: Label
var _special_rule_panel: PanelContainer
var _special_rule_title_label: Label
var _special_rule_description_label: Label
var _progress_bar: ProgressBar
var _target_value_label: Label
var _score_value_label: Label
var _rolls_value_label: Label
var _categories_value_label: Label
var _meta_label: Label
var _next_label: Label
var _last_round_score: int = 0
var _last_resolution_signature: String = ""
var _next_room_id: String = ""
var _score_display_tween: Tween
var _displayed_round_score: int = -1
var _displayed_progress_value: float = -1.0

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.run", "Round"), "hero")

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 12))
	section.add_child(top_row)

	_round_label = Label.new()
	_round_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_label_variant(_round_label, "kicker")
	top_row.add_child(_round_label)

	_phase_badge = PanelContainer.new()
	_phase_badge.custom_minimum_size = Vector2(166, 0)
	DesignSystem.apply_panel_variant(_phase_badge, "gold")
	top_row.add_child(_phase_badge)

	var phase_margin := MarginContainer.new()
	phase_margin.add_theme_constant_override("margin_left", 12)
	phase_margin.add_theme_constant_override("margin_top", 8)
	phase_margin.add_theme_constant_override("margin_right", 12)
	phase_margin.add_theme_constant_override("margin_bottom", 8)
	_phase_badge.add_child(phase_margin)

	_phase_label = Label.new()
	DesignSystem.apply_label_variant(_phase_label, "small")
	_phase_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phase_margin.add_child(_phase_label)

	_hub_cta_button = Button.new()
	_hub_cta_button.visible = false
	_hub_cta_button.custom_minimum_size = Vector2(220, 46)
	DesignSystem.apply_button_variant(_hub_cta_button, "menu_primary")
	_hub_cta_button.pressed.connect(_on_hub_cta_pressed)
	DesignSystem.bind_hover_lift(_hub_cta_button, _hub_cta_button, 1.02)
	top_row.add_child(_hub_cta_button)

	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_objective_label, "body")
	section.add_child(_objective_label)

	_special_rule_panel = PanelContainer.new()
	_special_rule_panel.visible = false
	DesignSystem.apply_panel_variant(_special_rule_panel, "hero")
	section.add_child(_special_rule_panel)

	var special_rule_margin := MarginContainer.new()
	special_rule_margin.add_theme_constant_override("margin_left", 12)
	special_rule_margin.add_theme_constant_override("margin_top", 10)
	special_rule_margin.add_theme_constant_override("margin_right", 12)
	special_rule_margin.add_theme_constant_override("margin_bottom", 10)
	_special_rule_panel.add_child(special_rule_margin)

	var special_rule_box := VBoxContainer.new()
	special_rule_box.add_theme_constant_override("separation", 2)
	special_rule_margin.add_child(special_rule_box)

	_special_rule_title_label = Label.new()
	DesignSystem.apply_label_variant(_special_rule_title_label, "kicker")
	special_rule_box.add_child(_special_rule_title_label)

	_special_rule_description_label = Label.new()
	_special_rule_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_special_rule_description_label, "small")
	special_rule_box.add_child(_special_rule_description_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.show_percentage = false
	_progress_bar.min_value = 0
	_progress_bar.max_value = 100
	_progress_bar.custom_minimum_size = Vector2(0, 18)
	_progress_bar.add_theme_stylebox_override("background", DesignSystem.create_panel_style("inset"))
	var fill := StyleBoxFlat.new()
	fill.bg_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	fill.corner_radius_top_left = 999
	fill.corner_radius_top_right = 999
	fill.corner_radius_bottom_right = 999
	fill.corner_radius_bottom_left = 999
	_progress_bar.add_theme_stylebox_override("fill", fill)
	section.add_child(_progress_bar)

	var metric_grid := GridContainer.new()
	metric_grid.columns = 2
	metric_grid.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 8))
	metric_grid.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(metric_grid)

	_target_value_label = _append_metric_card(metric_grid, "ui.run.metric.target", "Target", "gold", "display")
	_score_value_label = _append_metric_card(metric_grid, "ui.run.metric.score", "Score", "accent", "display")
	_rolls_value_label = _append_metric_card(metric_grid, "ui.run.metric.rolls", "Rolls", "inset", "stat")
	_categories_value_label = _append_metric_card(metric_grid, "ui.run.metric.categories", "Categories", "inset", "stat")

	_meta_label = Label.new()
	_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_meta_label, "small")
	section.add_child(_meta_label)

	_next_label = Label.new()
	_next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_next_label, "accent")
	section.add_child(_next_label)

func update(snapshot: Dictionary) -> void:
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var round_number: int = int(snapshot.get("round_number", 0))
	var round_ante: int = int(snapshot.get("round_ante", 1))
	var round_target: int = int(snapshot.get("round_target", 0))
	var round_score: int = int(snapshot.get("round_score", 0))
	var needed_score: int = int(snapshot.get("needed_score", 0))
	var is_special_round: bool = bool(snapshot.get("is_special_round", false))
	var progress_ratio: float = 0.0 if round_target <= 0 else min(1.0, float(round_score) / float(round_target))
	var next_room: Dictionary = _find_next_available_room(snapshot.get("room_route", []))
	var next_room_kind: String = str(next_room.get("kind", ""))
	var next_round_target: int = int(snapshot.get("next_round_target", 0))
	var next_room_is_special: bool = bool(next_room.get("is_special_round", snapshot.get("is_next_round_special", false)))
	var special_focus: bool = (current_room_kind == "round" and is_special_round) or (current_room_kind == "hub" and next_room_kind == "next_round" and next_room_is_special)
	var current_special_rule: Dictionary = snapshot.get("special_round_rule", {})
	var next_special_rule: Dictionary = next_room.get("special_rule", snapshot.get("next_special_round_rule", {}))

	var round_label_key: String = "ui.run.round_label_special_with_ante" if is_special_round else "ui.run.round_label_with_ante"
	var round_label_fallback: String = "Cycle {ante} | Boss {round}" if is_special_round else "Cycle {ante} | Round {round}"
	_round_label.text = Localization.textf(round_label_key, {
		"ante": round_ante,
		"round": round_number
	}, round_label_fallback)
	_phase_label.text = _build_phase_title(run_status, round_state, current_room_kind, is_special_round)
	_phase_badge.visible = _should_show_phase_badge(run_status, round_state, current_room_kind, is_special_round)
	_next_room_id = str(next_room.get("id", ""))
	_hub_cta_button.visible = current_room_kind == "hub" and _next_room_id != "" and run_status == "active"
	if _hub_cta_button.visible:
		_hub_cta_button.text = Localization.textf("ui.run.hub_cta.enter", {
			"title": str(next_room.get("title", Localization.text("ui.hub.room.unknown", "Room")))
		}, "Enter: {title}")
	_objective_label.visible = false
	_update_special_rule_block(current_room_kind, is_special_round, next_room_kind, next_room_is_special, current_special_rule, next_special_rule)
	_update_score_display(round_score, progress_ratio * 100.0, snapshot)
	_target_value_label.text = str(round_target)
	_rolls_value_label.text = str(int(snapshot.get("rolls_left", 0)))
	_categories_value_label.text = str(int(snapshot.get("categories_remaining", 0)))
	_meta_label.text = Localization.textf("ui.run.meta_line", {
		"gold": int(snapshot.get("gold", 0)),
		"vip": int(snapshot.get("vip_tokens", 0)),
		"pool": int(snapshot.get("pool_size", 0)),
		"reserve": int(snapshot.get("reserve_dice_count", 0)),
		"next_target": int(snapshot.get("next_round_target", 0))
	}, "Gold {gold} | VIP {vip} | Bag {pool} | Reserve {reserve} | Next {next_target}")
	_next_label.visible = false
	_play_score_feedback(snapshot, round_score)

	if run_status == "lost":
		DesignSystem.apply_panel_variant(_phase_badge, "danger")
		_phase_label.modulate = DesignSystem.get_color("text", Color.WHITE)
	else:
		if special_focus:
			DesignSystem.apply_panel_variant(_phase_badge, "danger")
			_phase_label.modulate = DesignSystem.get_color("text", Color.WHITE)
		else:
			DesignSystem.apply_panel_variant(_phase_badge, "accent" if current_room_kind != "hub" else "accent")
			_phase_label.modulate = DesignSystem.get_color("text", Color.WHITE)
	_last_round_score = round_score

func _update_special_rule_block(current_room_kind: String, is_special_round: bool, next_room_kind: String, next_room_is_special: bool, current_special_rule: Dictionary, next_special_rule: Dictionary) -> void:
	var display_rule: Dictionary = {}
	var title_key: String = "ui.run.special_rule.title"
	var title_fallback: String = "Boss Rule: {label}"
	if current_room_kind == "round" and is_special_round:
		display_rule = current_special_rule
	elif current_room_kind == "hub" and next_room_kind == "next_round" and next_room_is_special:
		display_rule = next_special_rule
		title_key = "ui.run.special_rule.preview_title"
		title_fallback = "Next Boss Rule: {label}"
	_special_rule_panel.visible = not display_rule.is_empty()
	if not _special_rule_panel.visible:
		return
	var rule_label: String = str(display_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
	_special_rule_title_label.text = Localization.textf(title_key, {
		"label": rule_label
	}, title_fallback)
	_special_rule_description_label.text = str(display_rule.get("description", ""))

func _find_next_available_room(route: Array) -> Dictionary:
	for room_data in route:
		if not (room_data is Dictionary):
			continue
		if bool(room_data.get("clickable", false)):
			return room_data
	return {}

func _on_hub_cta_pressed() -> void:
	if _next_room_id == "":
		return
	AppState.call_deferred("enter_route_room", _next_room_id)

func _append_metric_card(parent: Container, title_key: String, fallback: String, variant: String, value_variant: String) -> Label:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(panel, variant)
	parent.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)

	var title := Label.new()
	title.text = Localization.text(title_key, fallback)
	DesignSystem.apply_label_variant(title, "small")
	box.add_child(title)

	var value := Label.new()
	DesignSystem.apply_label_variant(value, value_variant)
	box.add_child(value)
	return value

func _build_phase_title(run_status: String, round_state: String, current_room_kind: String, is_special_round: bool) -> String:
	if run_status == "lost":
		return Localization.text("ui.run.phase.run_over", "Run Over")
	if current_room_kind == "hub":
		return Localization.text("ui.run.phase.hub", "Room Hub")
	match round_state:
		"curse":
			return Localization.text("ui.run.phase.curse", "House Penalty")
		"cash_out":
			return Localization.text("ui.run.phase.cash_out", "Cash Out Window")
		"event":
			return Localization.text("ui.run.phase.event", "House Deal")
		"shop":
			return Localization.text("ui.run.phase.shop", "Market Between Rounds")
		"between_rounds":
			return Localization.text("ui.run.phase.between_rounds", "Round Cleared")
		_:
			if current_room_kind == "round" and is_special_round:
				return Localization.text("ui.run.phase.playing_special", "Boss Room")
			return Localization.text("ui.run.phase.playing", "Score This Round")

func _should_show_phase_badge(run_status: String, round_state: String, current_room_kind: String, is_special_round: bool) -> bool:
	if run_status == "lost":
		return true
	if current_room_kind == "hub":
		return false
	if current_room_kind == "round" and round_state == "playing" and not is_special_round:
		return false
	return true

func _build_next_step_text(snapshot: Dictionary, current_room_kind: String) -> String:
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var flow: String = str(snapshot.get("next_interstitial", "shop_only"))
	var next_target: int = int(snapshot.get("next_round_target", 0))
	var categories_remaining: int = int(snapshot.get("categories_remaining", 0))
	var reward_preview: Dictionary = snapshot.get("reward_preview", {})

	if run_status == "lost":
		return Localization.text("ui.run.next.run_over", "The table is dead. Start a fresh run from the menu.")
	if current_room_kind == "hub":
		var next_room: Dictionary = _find_next_available_room(snapshot.get("room_route", []))
		if str(next_room.get("kind", "")) == "next_round" and bool(next_room.get("is_special_round", snapshot.get("is_next_round_special", false))):
			return Localization.text("ui.run.next.hub_special", "Next stop is the boss room.")
		return Localization.text("ui.run.next.hub", "Pick the next room from the corridor.")
	match round_state:
		"curse":
			return Localization.text("ui.run.next.curse", "Take the curse, then return to the hub for the next stop.")
		"cash_out":
			return Localization.textf("ui.run.next.cash_out", {
				"gold": int(reward_preview.get("gold", 0)),
				"categories": categories_remaining
			}, "Target reached. Bank {gold} gold now, or keep pushing with {categories} categories left.")
		"event":
			return Localization.text("ui.run.next.event", "Resolve the House Deal first. The market opens right after.")
		"shop":
			return Localization.textf("ui.run.next.shop", {
				"target": next_target
			}, "Buy what you need, then start the next round at target {target}.")
		"between_rounds":
			return Localization.textf("ui.run.next.between_rounds", {
				"target": next_target
			}, "Round cleared. Start the next round when ready. Next target: {target}.")
		_:
			var key: String = "ui.run.next.playing_shop_only"
			var fallback: String = "Beat the target to open the market."
			match flow:
				"curse_event_shop":
					key = "ui.run.next.playing_curse_event_shop"
					fallback = "Beat the target to trigger a curse, then an event, then the market."
				"curse_shop_only":
					key = "ui.run.next.playing_curse_shop_only"
					fallback = "Beat the target to trigger a curse, then the market."
				"event_shop":
					key = "ui.run.next.playing_event_shop"
					fallback = "Beat the target to trigger the House Deal, then the market."
			return Localization.text(key, fallback)

func _update_score_display(round_score: int, progress_value: float, snapshot: Dictionary) -> void:
	var resolution_signature: String = JSON.stringify(snapshot.get("last_resolution", {}))
	if _displayed_round_score < 0 or round_score < _displayed_round_score:
		_kill_score_display_tween()
		_apply_score_counter(round_score)
		_apply_progress_counter(progress_value)
		return
	var should_animate: bool = round_score > _displayed_round_score and resolution_signature != "" and resolution_signature != "{}" and resolution_signature != _last_resolution_signature
	if not should_animate:
		_kill_score_display_tween()
		_apply_score_counter(round_score)
		_apply_progress_counter(progress_value)
		return
	_kill_score_display_tween()
	var start_score: int = _displayed_round_score
	var start_progress: float = _displayed_progress_value if _displayed_progress_value >= 0.0 else _progress_bar.value
	var duration: float = clampf(0.18 + (float(round_score - start_score) * 0.01), 0.18, 0.42)
	_score_display_tween = _score_value_label.create_tween()
	_score_display_tween.set_trans(Tween.TRANS_CUBIC)
	_score_display_tween.set_ease(Tween.EASE_OUT)
	_score_display_tween.parallel().tween_method(Callable(self, "_apply_score_counter"), start_score, round_score, duration)
	_score_display_tween.parallel().tween_method(Callable(self, "_apply_progress_counter"), start_progress, progress_value, duration)

func _apply_score_counter(value: float) -> void:
	_displayed_round_score = int(round(value))
	_score_value_label.text = str(_displayed_round_score)

func _apply_progress_counter(value: float) -> void:
	_displayed_progress_value = value
	_progress_bar.value = value

func _kill_score_display_tween() -> void:
	if _score_display_tween != null:
		_score_display_tween.kill()
		_score_display_tween = null

func _play_score_feedback(snapshot: Dictionary, round_score: int) -> void:
	var last_resolution: Dictionary = snapshot.get("last_resolution", {})
	var resolution_signature: String = JSON.stringify(last_resolution)
	if round_score <= _last_round_score or resolution_signature == _last_resolution_signature:
		_last_resolution_signature = resolution_signature
		return
	var gained_score: int = round_score - _last_round_score
	var strong: bool = gained_score >= 24 or int(last_resolution.get("mult", 1)) >= 4 or float(last_resolution.get("xmult", last_resolution.get("multiplier", 1.0))) >= 1.5
	DesignSystem.play_pulse(_score_value_label, 1.1 if strong else 1.05, 0.28 if strong else 0.2)
	DesignSystem.play_pulse(_progress_bar, 1.02, 0.2)
	if strong:
		DesignSystem.play_flash(_phase_badge, Color(1.0, 0.9, 0.55, 1.0), 0.26)
	_last_resolution_signature = resolution_signature
