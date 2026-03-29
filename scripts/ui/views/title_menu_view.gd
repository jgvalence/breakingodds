class_name TitleMenuView
extends RefCounted

var _kicker_label: Label
var _title_label: Label
var _subtitle_label: Label
var _status_badge: PanelContainer
var _status_label: Label
var _start_button: Button
var _resume_button: Button
var _relic_value_label: Label
var _dice_value_label: Label
var _best_round_value_label: Label

func build(parent: Container) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 520)
	DesignSystem.apply_panel_variant(panel, "hero")
	parent.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", DesignSystem.get_spacing("section", 20))
	margin.add_child(box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 12))
	box.add_child(top_row)

	_kicker_label = Label.new()
	_kicker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_label_variant(_kicker_label, "kicker")
	top_row.add_child(_kicker_label)

	_status_badge = PanelContainer.new()
	DesignSystem.apply_panel_variant(_status_badge, "inset")
	top_row.add_child(_status_badge)

	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 12)
	status_margin.add_theme_constant_override("margin_top", 8)
	status_margin.add_theme_constant_override("margin_right", 12)
	status_margin.add_theme_constant_override("margin_bottom", 8)
	_status_badge.add_child(status_margin)

	_status_label = Label.new()
	DesignSystem.apply_label_variant(_status_label, "small")
	status_margin.add_child(_status_label)

	_title_label = Label.new()
	DesignSystem.apply_label_variant(_title_label, "hero")
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_subtitle_label, "body")
	box.add_child(_subtitle_label)

	box.add_child(DesignSystem.create_divider("accent_gold", 2, 0.4))

	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	box.add_child(stat_row)

	_relic_value_label = _append_stat_card(stat_row, "ui.menu.stat.relics", "Relics")
	_dice_value_label = _append_stat_card(stat_row, "ui.menu.stat.dice", "Dice")
	_best_round_value_label = _append_stat_card(stat_row, "ui.menu.stat.best_round", "Best Round")

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var button_stack := VBoxContainer.new()
	button_stack.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	box.add_child(button_stack)

	_start_button = Button.new()
	_start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_button.custom_minimum_size = Vector2(0, 68)
	DesignSystem.apply_button_variant(_start_button, "menu_primary")
	_start_button.pressed.connect(_on_start_pressed)
	DesignSystem.bind_hover_lift(_start_button, _start_button, 1.02)
	button_stack.add_child(_start_button)

	_resume_button = Button.new()
	_resume_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume_button.custom_minimum_size = Vector2(0, 62)
	DesignSystem.apply_button_variant(_resume_button, "menu_secondary")
	_resume_button.pressed.connect(_on_resume_pressed)
	DesignSystem.bind_hover_lift(_resume_button, _resume_button, 1.02)
	button_stack.add_child(_resume_button)

func update(snapshot: Dictionary) -> void:
	var profile: Dictionary = snapshot.get("profile", {})
	var stats: Dictionary = profile.get("stats", {})
	var can_resume: bool = bool(snapshot.get("can_resume_run", false))

	_kicker_label.text = Localization.text("ui.menu.kicker", "Score Roguelite")
	_title_label.text = Localization.text("ui.menu.title", "Broken Odds")
	_subtitle_label.text = Localization.text("ui.menu.subtitle", "Build a crooked bag of dice, beat rising score targets, and decide when to cash out before the house bends the rules.")
	_status_label.text = Localization.text(
		"ui.menu.status.resume" if can_resume else "ui.menu.status.new",
		"Saved run ready. Jump back in or start a fresh table." if can_resume else "No suspended run. Start a fresh table and push your luck."
	)
	_status_badge.modulate = Color.WHITE
	DesignSystem.apply_panel_variant(_status_badge, "gold" if can_resume else "inset")

	_relic_value_label.text = str(int(profile.get("unlocked_relic_count", 0)))
	_dice_value_label.text = str(int(profile.get("unlocked_die_count", 0)))
	_best_round_value_label.text = str(int(stats.get("best_round", 0)))

	_start_button.text = Localization.text("ui.menu.action.start_run", "Start Run")
	_resume_button.text = Localization.text("ui.menu.action.resume_run", "Resume Run")
	_resume_button.disabled = not can_resume
	DesignSystem.apply_button_variant(_start_button, "menu_primary")
	DesignSystem.apply_button_variant(_resume_button, "menu_secondary" if can_resume else "quiet")

func _append_stat_card(parent: Container, title_key: String, fallback: String) -> Label:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(panel, "gold")
	parent.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)

	var title := Label.new()
	title.text = Localization.text(title_key, fallback)
	DesignSystem.apply_label_variant(title, "small")
	box.add_child(title)

	var value := Label.new()
	DesignSystem.apply_label_variant(value, "stat")
	box.add_child(value)
	return value

func _on_start_pressed() -> void:
	AppState.call_deferred("start_new_run")

func _on_resume_pressed() -> void:
	AppState.call_deferred("resume_saved_run")
