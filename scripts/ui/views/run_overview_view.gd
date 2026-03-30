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
var _vip_progress_label: Label
var _chain_progress_label: Label
var _enemy_name_label: Label
var _target_value_label: Label
var _score_value_label: Label
var _rolls_value_label: Label
var _categories_value_label: Label
var _meta_label: Label
var _next_label: Label
var _gold_value_label: Label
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

	var target_outer := PanelContainer.new()
	target_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(target_outer, "gold")
	section.add_child(target_outer)

	var target_margin := MarginContainer.new()
	target_margin.add_theme_constant_override("margin_left", 16)
	target_margin.add_theme_constant_override("margin_top", 12)
	target_margin.add_theme_constant_override("margin_right", 16)
	target_margin.add_theme_constant_override("margin_bottom", 12)
	target_outer.add_child(target_margin)

	var target_box := VBoxContainer.new()
	target_box.add_theme_constant_override("separation", 2)
	target_margin.add_child(target_box)

	var target_kicker := Label.new()
	target_kicker.text = Localization.text("ui.run.metric.target", "Enemy")
	DesignSystem.apply_label_variant(target_kicker, "small")
	target_box.add_child(target_kicker)

	_enemy_name_label = Label.new()
	_enemy_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_enemy_name_label, "body")
	_enemy_name_label.modulate = DesignSystem.get_color("text", Color("#E5E7EB"))
	target_box.add_child(_enemy_name_label)

	_target_value_label = Label.new()
	_target_value_label.add_theme_font_size_override("font_size", 46)
	_target_value_label.modulate = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	target_box.add_child(_target_value_label)

	var score_outer := PanelContainer.new()
	score_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(score_outer, "accent")
	section.add_child(score_outer)

	var score_margin := MarginContainer.new()
	score_margin.add_theme_constant_override("margin_left", 16)
	score_margin.add_theme_constant_override("margin_top", 12)
	score_margin.add_theme_constant_override("margin_right", 16)
	score_margin.add_theme_constant_override("margin_bottom", 12)
	score_outer.add_child(score_margin)

	var score_box := VBoxContainer.new()
	score_box.add_theme_constant_override("separation", 2)
	score_margin.add_child(score_box)

	var score_kicker := Label.new()
	score_kicker.text = Localization.text("ui.run.metric.score", "Damage")
	DesignSystem.apply_label_variant(score_kicker, "small")
	score_kicker.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	score_box.add_child(score_kicker)

	_score_value_label = Label.new()
	_score_value_label.add_theme_font_size_override("font_size", 46)
	_score_value_label.modulate = DesignSystem.get_color("text", Color("#E5E7EB"))
	score_box.add_child(_score_value_label)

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

	_vip_progress_label = Label.new()
	_vip_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_vip_progress_label, "small")
	_vip_progress_label.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	section.add_child(_vip_progress_label)

	_chain_progress_label = Label.new()
	_chain_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_chain_progress_label, "small")
	_chain_progress_label.modulate = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	section.add_child(_chain_progress_label)

	var stat_row := HBoxContainer.new()
	stat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_theme_constant_override("separation", 8)
	section.add_child(stat_row)

	var rolls_panel := PanelContainer.new()
	rolls_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(rolls_panel, "inset")
	stat_row.add_child(rolls_panel)
	var rolls_margin := MarginContainer.new()
	rolls_margin.add_theme_constant_override("margin_left", 10)
	rolls_margin.add_theme_constant_override("margin_top", 8)
	rolls_margin.add_theme_constant_override("margin_right", 10)
	rolls_margin.add_theme_constant_override("margin_bottom", 8)
	rolls_panel.add_child(rolls_margin)
	var rolls_box := VBoxContainer.new()
	rolls_box.add_theme_constant_override("separation", 1)
	rolls_margin.add_child(rolls_box)
	var rolls_kicker := Label.new()
	rolls_kicker.text = Localization.text("ui.run.metric.rolls", "Rolls")
	DesignSystem.apply_label_variant(rolls_kicker, "kicker")
	rolls_box.add_child(rolls_kicker)
	_rolls_value_label = Label.new()
	_rolls_value_label.add_theme_font_size_override("font_size", 24)
	_rolls_value_label.modulate = DesignSystem.get_color("text", Color.WHITE)
	rolls_box.add_child(_rolls_value_label)

	var cats_panel := PanelContainer.new()
	cats_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(cats_panel, "inset")
	stat_row.add_child(cats_panel)
	var cats_margin := MarginContainer.new()
	cats_margin.add_theme_constant_override("margin_left", 10)
	cats_margin.add_theme_constant_override("margin_top", 8)
	cats_margin.add_theme_constant_override("margin_right", 10)
	cats_margin.add_theme_constant_override("margin_bottom", 8)
	cats_panel.add_child(cats_margin)
	var cats_box := VBoxContainer.new()
	cats_box.add_theme_constant_override("separation", 1)
	cats_margin.add_child(cats_box)
	var cats_kicker := Label.new()
	cats_kicker.text = Localization.text("ui.run.metric.categories", "Categories")
	DesignSystem.apply_label_variant(cats_kicker, "kicker")
	cats_box.add_child(cats_kicker)
	_categories_value_label = Label.new()
	_categories_value_label.add_theme_font_size_override("font_size", 24)
	_categories_value_label.modulate = DesignSystem.get_color("text", Color.WHITE)
	cats_box.add_child(_categories_value_label)

	var gold_panel := PanelContainer.new()
	gold_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(gold_panel, "gold")
	stat_row.add_child(gold_panel)
	var gold_margin := MarginContainer.new()
	gold_margin.add_theme_constant_override("margin_left", 10)
	gold_margin.add_theme_constant_override("margin_top", 8)
	gold_margin.add_theme_constant_override("margin_right", 10)
	gold_margin.add_theme_constant_override("margin_bottom", 8)
	gold_panel.add_child(gold_margin)
	var gold_box := VBoxContainer.new()
	gold_box.add_theme_constant_override("separation", 1)
	gold_margin.add_child(gold_box)
	var gold_kicker := Label.new()
	gold_kicker.text = Localization.text("ui.run.metric.gold", "Gold")
	DesignSystem.apply_label_variant(gold_kicker, "kicker")
	gold_box.add_child(gold_kicker)
	_gold_value_label = Label.new()
	_gold_value_label.add_theme_font_size_override("font_size", 24)
	_gold_value_label.modulate = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	gold_box.add_child(_gold_value_label)

	_meta_label = null
	_next_label = null
	_objective_label = null

func update(snapshot: Dictionary) -> void:
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var round_number: int = int(snapshot.get("round_number", 0))
	var round_ante: int = int(snapshot.get("round_ante", 1))
	var round_target: int = int(snapshot.get("round_target", 0))
	var round_score: int = int(snapshot.get("round_score", 0))
	var current_enemy: Dictionary = snapshot.get("current_enemy", {})
	var enemy_hp_current: int = int(snapshot.get("enemy_hp_current", round_target))
	var enemy_hp_max: int = int(snapshot.get("enemy_hp_max", round_target))
	var is_special_round: bool = bool(snapshot.get("is_special_round", false))
	var progress_ratio: float = 0.0 if enemy_hp_max <= 0 else min(1.0, float(enemy_hp_max - enemy_hp_current) / float(enemy_hp_max))
	var next_room: Dictionary = _find_next_available_room(snapshot.get("room_route", []))
	var next_room_kind: String = str(next_room.get("kind", ""))
	var next_round_target: int = int(snapshot.get("next_round_target", 0))
	var next_room_is_special: bool = bool(next_room.get("is_special_round", snapshot.get("is_next_round_special", false)))
	var next_hub_row: Dictionary = _find_hub_round(snapshot.get("hub_cycle_rooms", []), round_number + 1)
	var next_hub_choice_pending: bool = current_room_kind == "hub" and not next_hub_row.is_empty() and not _hub_row_has_selected_choice(next_hub_row)
	var special_focus: bool = (current_room_kind == "round" and is_special_round) or (current_room_kind == "hub" and next_room_kind == "next_round" and next_room_is_special)
	var current_special_rule: Dictionary = snapshot.get("special_round_rule", {})
	var next_special_rule: Dictionary = next_room.get("special_rule", snapshot.get("next_special_round_rule", {}))
	var next_enemy: Dictionary = next_room.get("enemy", {})

	var round_label_key: String = "ui.run.round_label_special_with_ante" if is_special_round else "ui.run.round_label_with_ante"
	var round_label_fallback: String = "Cycle {ante} | Boss {round}" if is_special_round else "Cycle {ante} | Round {round}"
	_round_label.text = Localization.textf(round_label_key, {
		"ante": round_ante,
		"round": round_number
	}, round_label_fallback)
	_phase_label.text = _build_phase_title(run_status, round_state, current_room_kind, is_special_round)
	_phase_badge.visible = _should_show_phase_badge(run_status, round_state, current_room_kind, is_special_round)
	_next_room_id = str(next_room.get("id", ""))
	_hub_cta_button.visible = false
	if _hub_cta_button.visible:
		_hub_cta_button.text = Localization.textf("ui.run.hub_cta.enter", {
			"title": str(next_room.get("title", Localization.text("ui.hub.room.unknown", "Room")))
		}, "Enter: {title}")
	_update_special_rule_block(current_room_kind, is_special_round, next_room_kind, next_room_is_special, current_special_rule, next_special_rule, current_enemy, next_enemy)
	if next_hub_choice_pending:
		_special_rule_panel.visible = false
	_update_score_display(round_score, progress_ratio * 100.0, snapshot)
	_enemy_name_label.text = str(current_enemy.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
	_target_value_label.text = str(enemy_hp_current)
	_vip_progress_label.text = _build_vip_progress_text(snapshot)
	_vip_progress_label.visible = current_room_kind == "round" and run_status == "active" and round_state == "playing" and _vip_progress_label.text != ""
	_chain_progress_label.text = _build_chain_progress_text(snapshot)
	_chain_progress_label.visible = current_room_kind == "round" and run_status == "active" and round_state == "playing" and _chain_progress_label.text != ""
	_rolls_value_label.text = str(int(snapshot.get("rolls_left", 0)))
	_categories_value_label.text = str(int(snapshot.get("categories_remaining", 0)))
	if _gold_value_label != null:
		_gold_value_label.text = str(int(snapshot.get("gold", 0)))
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

func _update_special_rule_block(current_room_kind: String, is_special_round: bool, next_room_kind: String, next_room_is_special: bool, current_special_rule: Dictionary, next_special_rule: Dictionary, current_enemy: Dictionary, next_enemy: Dictionary) -> void:
	var display_label: String = ""
	var display_description: String = ""
	var title_key: String = "ui.run.special_rule.title"
	var title_fallback: String = "Boss Rule: {label}"
	if current_room_kind == "round":
		if is_special_round and not current_special_rule.is_empty():
			display_label = str(current_special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
			display_description = str(current_special_rule.get("description", ""))
		else:
			display_label = str(current_enemy.get("passive_label", ""))
			display_description = _build_enemy_intent_description(current_enemy)
			title_key = "ui.run.enemy_intent.title"
			title_fallback = "Enemy Intent: {label}"
	elif current_room_kind == "hub" and next_room_kind == "next_round":
		if next_room_is_special and not next_special_rule.is_empty():
			display_label = str(next_special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
			display_description = str(next_special_rule.get("description", ""))
			title_key = "ui.run.special_rule.preview_title"
			title_fallback = "Next Boss Rule: {label}"
		else:
			display_label = str(next_enemy.get("passive_label", ""))
			display_description = _build_enemy_intent_description(next_enemy)
			title_key = "ui.run.enemy_intent.preview_title"
			title_fallback = "Next Enemy Intent: {label}"
	_special_rule_panel.visible = display_label != ""
	if not _special_rule_panel.visible:
		return
	_special_rule_title_label.text = Localization.textf(title_key, {
		"label": display_label
	}, title_fallback)
	_special_rule_description_label.text = display_description

func _build_enemy_intent_description(enemy_data: Dictionary) -> String:
	var family_label: String = str(enemy_data.get("family_label", ""))
	var intent_summary: String = str(enemy_data.get("intent_summary", ""))
	var passive_description: String = str(enemy_data.get("passive_description", ""))
	var summary_parts: Array[String] = []
	if family_label != "":
		summary_parts.append(Localization.textf("ui.run.enemy_intent.family", {
			"family": family_label
		}, "Family: {family}"))
	if intent_summary != "":
		summary_parts.append(intent_summary)
	if passive_description != "":
		summary_parts.append(passive_description)
	return "\n".join(summary_parts)

func _find_next_available_room(route: Array) -> Dictionary:
	for room_data in route:
		if not (room_data is Dictionary):
			continue
		if bool(room_data.get("clickable", false)):
			return room_data
	return {}

func _find_hub_round(rows: Array, target_round_number: int) -> Dictionary:
	for row_data in rows:
		if row_data is Dictionary and int(row_data.get("round_number", 0)) == target_round_number:
			return (row_data as Dictionary).duplicate(true)
	return {}

func _hub_row_has_selected_choice(row_data: Dictionary) -> bool:
	for choice_data in row_data.get("choice_enemies", []):
		if choice_data is Dictionary and bool(choice_data.get("selected", false)):
			return true
	return false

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
		"event":
			return Localization.text("ui.run.phase.event", "House Deal")
		"shop":
			return Localization.text("ui.run.phase.shop", "Market Between Rounds")
		"between_rounds":
			return Localization.text("ui.run.phase.between_rounds", "Enemy Down")
		_:
			if current_room_kind == "round" and is_special_round:
				return Localization.text("ui.run.phase.playing_special", "Boss Room")
			return Localization.text("ui.run.phase.playing", "Fight This Room")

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
		"event":
			return Localization.text("ui.run.next.event", "Resolve the House Deal first. The market opens right after.")
		"shop":
			return Localization.textf("ui.run.next.shop", {
				"target": next_target
			}, "Buy what you need, then start the next fight at {target} HP.")
		"between_rounds":
			return Localization.textf("ui.run.next.between_rounds", {
				"target": next_target,
				"overkill": int(snapshot.get("enemy_overkill_damage", 0))
			}, "Enemy dropped. Kill-shot overkill: {overkill}. Next foe: {target} HP.")
		_:
			var key: String = "ui.run.next.playing_shop_only"
			var fallback: String = "Kill the enemy to open the market."
			match flow:
				"curse_event_shop":
					key = "ui.run.next.playing_curse_event_shop"
					fallback = "Kill the enemy to trigger a curse, then an event, then the market."
				"curse_shop_only":
					key = "ui.run.next.playing_curse_shop_only"
					fallback = "Kill the enemy to trigger a curse, then the market."
				"event_shop":
					key = "ui.run.next.playing_event_shop"
					fallback = "Kill the enemy to trigger the House Deal, then the market."
			return Localization.text(key, fallback)

func _build_vip_progress_text(snapshot: Dictionary) -> String:
	var vip_progress: Dictionary = snapshot.get("vip_progress", {})
	var threshold_scores: Array = vip_progress.get("threshold_scores", [])
	if threshold_scores.is_empty():
		return ""
	var threshold_parts: Array[String] = []
	for threshold_value in threshold_scores:
		threshold_parts.append(str(int(threshold_value)))
	var thresholds_text: String = " / ".join(threshold_parts)
	var vip_now: int = int(vip_progress.get("vip_tokens", 0))
	var next_threshold: int = int(vip_progress.get("next_threshold_score", 0))
	if next_threshold > 0:
		return Localization.textf("ui.run.vip_track", {
			"vip": vip_now,
			"next": next_threshold,
			"thresholds": thresholds_text
		}, "VIP sur le coup fatal: +{vip} | prochain a {next} overkill | paliers {thresholds}")
	return Localization.textf("ui.run.vip_track.capped", {
		"vip": vip_now,
		"thresholds": thresholds_text
	}, "VIP sur le coup fatal: +{vip} | cap atteint | paliers {thresholds}")

func _build_chain_progress_text(snapshot: Dictionary) -> String:
	var chain_preview: Dictionary = snapshot.get("round_chain_preview", {})
	if not bool(chain_preview.get("active", false)):
		return ""
	var chip_bonus: int = int(chain_preview.get("chip_bonus", 0))
	var mult_bonus: int = int(chain_preview.get("mult_bonus", 0))
	if chip_bonus <= 0 and mult_bonus <= 0:
		return ""
	return Localization.textf("ui.run.chain_track", {
		"chips": chip_bonus,
		"mult": mult_bonus
	}, "Chaine active : prochain score +{chips} jetons | +{mult} Mult")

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
	var strong: bool = gained_score >= 24 or int(last_resolution.get("mult", 1)) >= 4
	DesignSystem.play_pulse(_score_value_label, 1.1 if strong else 1.05, 0.28 if strong else 0.2)
	DesignSystem.play_pulse(_progress_bar, 1.02, 0.2)
	if strong:
		DesignSystem.play_flash(_phase_badge, Color(1.0, 0.9, 0.55, 1.0), 0.26)
	_last_resolution_signature = resolution_signature
