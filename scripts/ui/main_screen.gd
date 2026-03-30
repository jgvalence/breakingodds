extends Control

const TitleMenuViewClass = preload("res://scripts/ui/views/title_menu_view.gd")
const RunOverviewViewClass = preload("res://scripts/ui/views/run_overview_view.gd")
const RunHubViewClass = preload("res://scripts/ui/views/run_hub_view.gd")
const ActiveDiceViewClass = preload("res://scripts/ui/views/active_dice_view.gd")
const ActionPanelViewClass = preload("res://scripts/ui/views/action_panel_view.gd")
const RoundFeedViewClass = preload("res://scripts/ui/views/round_feed_view.gd")
const CurseRoomViewClass = preload("res://scripts/ui/views/curse_room_view.gd")
const EventPanelViewClass = preload("res://scripts/ui/views/event_panel_view.gd")
const ShopPanelViewClass = preload("res://scripts/ui/views/shop_panel_view.gd")
const RelicPanelViewClass = preload("res://scripts/ui/views/relic_panel_view.gd")
const BlessingPanelViewClass = preload("res://scripts/ui/views/blessing_panel_view.gd")
const CursePanelViewClass = preload("res://scripts/ui/views/curse_panel_view.gd")
const BagPanelViewClass = preload("res://scripts/ui/views/bag_panel_view.gd")
const CategoryPanelViewClass = preload("res://scripts/ui/views/category_panel_view.gd")
const SettingsPanelViewClass = preload("res://scripts/ui/views/settings_panel_view.gd")
const AmbientTableEffectClass = preload("res://scripts/ui/widgets/ambient_table_effect.gd")
const ScoreFxOverlayClass = preload("res://scripts/ui/widgets/score_fx_overlay.gd")

var _app_mode: String = "menu"

var _title_menu_view
var _settings_panel_view
var _run_overview_view
var _run_hub_view
var _active_dice_view
var _action_panel_view
var _round_feed_view
var _curse_room_view
var _event_panel_view
var _shop_panel_view
var _relic_panel_view
var _blessing_panel_view
var _curse_panel_view
var _bag_panel_view
var _category_panel_view
var _transition_overlay: ColorRect
var _ambient_effect
var _score_fx_overlay
var _last_room_kind: String = ""
var _last_round_state: String = ""
var _last_run_status: String = ""
var _last_resolution_signature: String = ""
var _layout_kind: String = "menu"

func _ready() -> void:
	_ensure_display_mode()
	AppState.run_updated.connect(_on_run_updated)
	Localization.locale_changed.connect(_on_locale_changed)
	var snapshot: Dictionary = AppState.get_snapshot()
	_app_mode = str(snapshot.get("app_mode", "menu"))
	_last_room_kind = str(snapshot.get("current_room_kind", ""))
	_last_round_state = str(snapshot.get("round_state", ""))
	_last_run_status = str(snapshot.get("run_status", ""))
	_last_resolution_signature = JSON.stringify(snapshot.get("last_resolution", {}))
	_layout_kind = _resolve_layout_kind(snapshot)
	_rebuild_ui()
	_on_run_updated(snapshot)

func _ensure_display_mode() -> void:
	SettingsManager.apply_display_mode(get_window())

func _rebuild_ui() -> void:
	theme = DesignSystem.build_theme()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_create_views()
	_add_background_layers()
	if _app_mode == "menu":
		_build_menu_ui()
	else:
		_build_run_ui()

func _create_views() -> void:
	_title_menu_view = TitleMenuViewClass.new()
	_settings_panel_view = SettingsPanelViewClass.new()
	_run_overview_view = RunOverviewViewClass.new()
	_run_hub_view = RunHubViewClass.new()
	_active_dice_view = ActiveDiceViewClass.new()
	_action_panel_view = ActionPanelViewClass.new()
	_round_feed_view = RoundFeedViewClass.new()
	_curse_room_view = CurseRoomViewClass.new()
	_event_panel_view = EventPanelViewClass.new()
	_shop_panel_view = ShopPanelViewClass.new()
	_relic_panel_view = RelicPanelViewClass.new()
	_blessing_panel_view = BlessingPanelViewClass.new()
	_curse_panel_view = CursePanelViewClass.new()
	_bag_panel_view = BagPanelViewClass.new()
	_category_panel_view = CategoryPanelViewClass.new()

func _build_menu_ui() -> void:
	var margin := _build_root_margin(self, 28, 24)
	var shell := VBoxContainer.new()
	shell.size_flags_vertical = SIZE_EXPAND_FILL
	shell.add_theme_constant_override("separation", DesignSystem.get_spacing("section", 20))
	margin.add_child(shell)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = SIZE_EXPAND_FILL
	shell.add_child(top_spacer)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", DesignSystem.get_spacing("section", 20))
	shell.add_child(columns)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_vertical = SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.55
	left.add_theme_constant_override("separation", DesignSystem.get_spacing("section", 20))
	columns.add_child(left)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_vertical = SIZE_SHRINK_CENTER
	right.size_flags_stretch_ratio = 0.8
	right.add_theme_constant_override("separation", DesignSystem.get_spacing("section", 20))
	columns.add_child(right)

	_title_menu_view.build(left)
	_settings_panel_view.build(right)

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = SIZE_EXPAND_FILL
	shell.add_child(bottom_spacer)

func _build_run_ui() -> void:
	if _layout_kind == "hub":
		_build_hub_run_ui()
		return
	_build_room_run_ui()

func _build_hub_run_ui() -> void:
	var margin := _build_scroll_margin(24, 22)
	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = SIZE_EXPAND_FILL
	shell.size_flags_vertical = SIZE_SHRINK_BEGIN
	shell.add_theme_constant_override("separation", 16)
	margin.add_child(shell)

	_run_hub_view.build(shell)

	var bottom_row := HBoxContainer.new()
	bottom_row.size_flags_horizontal = SIZE_EXPAND_FILL
	bottom_row.add_theme_constant_override("separation", 16)
	shell.add_child(bottom_row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.0
	left.add_theme_constant_override("separation", 16)
	bottom_row.add_child(left)

	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.size_flags_stretch_ratio = 1.0
	middle.add_theme_constant_override("separation", 16)
	bottom_row.add_child(middle)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	right.add_theme_constant_override("separation", 16)
	bottom_row.add_child(right)

	_relic_panel_view.build(left)
	_blessing_panel_view.build(middle)
	_curse_panel_view.build(right)

func _build_room_run_ui() -> void:
	var margin := _build_scroll_margin(24, 22)
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = SIZE_EXPAND_FILL
	columns.size_flags_vertical = SIZE_SHRINK_BEGIN
	columns.add_theme_constant_override("separation", 18)
	margin.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	left.size_flags_vertical = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 16)
	columns.add_child(left)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	center.size_flags_vertical = SIZE_EXPAND_FILL
	center.size_flags_stretch_ratio = 3.7
	center.add_theme_constant_override("separation", 16)
	columns.add_child(center)

	_run_overview_view.build(left)
	_bag_panel_view.build(left)
	_action_panel_view.build(left)
	_blessing_panel_view.build(left)
	_curse_panel_view.build(left)

	var center_top := VBoxContainer.new()
	center_top.size_flags_horizontal = SIZE_EXPAND_FILL
	center_top.add_theme_constant_override("separation", 14)
	center.add_child(center_top)

	_relic_panel_view.build(center_top)

	var play_stage := VBoxContainer.new()
	play_stage.size_flags_horizontal = SIZE_EXPAND_FILL
	play_stage.size_flags_vertical = SIZE_EXPAND_FILL
	play_stage.add_theme_constant_override("separation", 16)
	center.add_child(play_stage)

	_run_hub_view.build(play_stage)
	_curse_room_view.build(play_stage)
	_event_panel_view.build(play_stage)
	_shop_panel_view.build(play_stage)
	_active_dice_view.build(play_stage)
	_category_panel_view.build(play_stage)

func _build_root_margin(parent: Control, horizontal_margin: int = 36, vertical_margin: int = 30) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_theme_constant_override("margin_left", horizontal_margin)
	margin.add_theme_constant_override("margin_top", vertical_margin)
	margin.add_theme_constant_override("margin_right", horizontal_margin)
	margin.add_theme_constant_override("margin_bottom", vertical_margin)
	parent.add_child(margin)
	return margin

func _build_scroll_margin(horizontal_margin: int = 36, vertical_margin: int = 30) -> MarginContainer:
	var scroll := ScrollContainer.new()
	scroll.anchor_right = 1.0
	scroll.anchor_bottom = 1.0
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = SIZE_EXPAND_FILL
	margin.custom_minimum_size = Vector2(get_viewport_rect().size.x, 0)
	margin.add_theme_constant_override("margin_left", horizontal_margin)
	margin.add_theme_constant_override("margin_top", vertical_margin)
	margin.add_theme_constant_override("margin_right", horizontal_margin)
	margin.add_theme_constant_override("margin_bottom", vertical_margin)
	scroll.add_child(margin)
	return margin

func _add_background_layers() -> void:
	var background := ColorRect.new()
	background.color = DesignSystem.get_color("background", Color("#0B0B0F"))
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	_ambient_effect = AmbientTableEffectClass.new()
	_ambient_effect.anchor_right = 1.0
	_ambient_effect.anchor_bottom = 1.0
	add_child(_ambient_effect)

	if _app_mode == "run":
		var outline_left: float = 0.09 if _layout_kind == "hub" else 0.12
		var outline_top: float = 0.08 if _layout_kind == "hub" else 0.1
		var outline_right: float = 0.91 if _layout_kind == "hub" else 0.88
		var outline_bottom: float = 0.94 if _layout_kind == "hub" else 0.92

		var table_outline := PanelContainer.new()
		table_outline.anchor_left = outline_left
		table_outline.anchor_top = outline_top
		table_outline.anchor_right = outline_right
		table_outline.anchor_bottom = outline_bottom
		var outline_style := StyleBoxFlat.new()
		outline_style.bg_color = Color(0.11, 0.09, 0.05, 0.45)
		outline_style.border_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		outline_style.border_width_left = 2
		outline_style.border_width_top = 2
		outline_style.border_width_right = 2
		outline_style.border_width_bottom = 2
		outline_style.corner_radius_top_left = 34
		outline_style.corner_radius_top_right = 34
		outline_style.corner_radius_bottom_right = 34
		outline_style.corner_radius_bottom_left = 34
		table_outline.add_theme_stylebox_override("panel", outline_style)
		add_child(table_outline)

		var band := ColorRect.new()
		band.anchor_left = outline_left + 0.015
		band.anchor_top = outline_top + 0.01
		band.anchor_right = outline_right - 0.015
		band.anchor_bottom = outline_top + 0.055
		band.color = Color(0.35, 0.23, 0.05, 0.36)
		add_child(band)

		var table_surface := PanelContainer.new()
		table_surface.anchor_left = outline_left + 0.015
		table_surface.anchor_top = outline_top + 0.02
		table_surface.anchor_right = outline_right - 0.015
		table_surface.anchor_bottom = outline_bottom - 0.025
		var table_style := StyleBoxFlat.new()
		table_style.bg_color = Color(0.07, 0.2, 0.18, 0.62 if _layout_kind == "hub" else 0.56)
		table_style.border_color = Color(0.98, 0.75, 0.14, 0.16)
		table_style.border_width_left = 1
		table_style.border_width_top = 1
		table_style.border_width_right = 1
		table_style.border_width_bottom = 1
		table_style.corner_radius_top_left = 30
		table_style.corner_radius_top_right = 30
		table_style.corner_radius_bottom_right = 30
		table_style.corner_radius_bottom_left = 30
		table_surface.add_theme_stylebox_override("panel", table_style)
		add_child(table_surface)

		var inner_rail := PanelContainer.new()
		inner_rail.anchor_left = table_surface.anchor_left + 0.018
		inner_rail.anchor_top = table_surface.anchor_top + 0.025
		inner_rail.anchor_right = table_surface.anchor_right - 0.018
		inner_rail.anchor_bottom = table_surface.anchor_bottom - 0.03
		var inner_style := StyleBoxFlat.new()
		inner_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		inner_style.border_color = Color(0.98, 0.86, 0.49, 0.16)
		inner_style.border_width_left = 1
		inner_style.border_width_top = 1
		inner_style.border_width_right = 1
		inner_style.border_width_bottom = 1
		inner_style.corner_radius_top_left = 26
		inner_style.corner_radius_top_right = 26
		inner_style.corner_radius_bottom_right = 26
		inner_style.corner_radius_bottom_left = 26
		inner_rail.add_theme_stylebox_override("panel", inner_style)
		add_child(inner_rail)

		var center_emblem := PanelContainer.new()
		center_emblem.anchor_left = 0.42 if _layout_kind == "hub" else 0.455
		center_emblem.anchor_top = 0.165 if _layout_kind == "hub" else 0.19
		center_emblem.anchor_right = 0.58 if _layout_kind == "hub" else 0.545
		center_emblem.anchor_bottom = 0.315 if _layout_kind == "hub" else 0.285
		var emblem_style := StyleBoxFlat.new()
		emblem_style.bg_color = Color(0.19, 0.15, 0.08, 0.2)
		emblem_style.border_color = Color(0.98, 0.86, 0.49, 0.18)
		emblem_style.border_width_left = 1
		emblem_style.border_width_top = 1
		emblem_style.border_width_right = 1
		emblem_style.border_width_bottom = 1
		emblem_style.corner_radius_top_left = 999
		emblem_style.corner_radius_top_right = 999
		emblem_style.corner_radius_bottom_right = 999
		emblem_style.corner_radius_bottom_left = 999
		center_emblem.add_theme_stylebox_override("panel", emblem_style)
		add_child(center_emblem)

		var left_lamp := ColorRect.new()
		left_lamp.anchor_left = outline_left - 0.02
		left_lamp.anchor_top = outline_top + 0.12
		left_lamp.anchor_right = outline_left + 0.035
		left_lamp.anchor_bottom = outline_bottom - 0.12
		left_lamp.color = Color(0.97, 0.74, 0.12, 0.05)
		add_child(left_lamp)

		var right_lamp := ColorRect.new()
		right_lamp.anchor_left = outline_right - 0.035
		right_lamp.anchor_top = outline_top + 0.12
		right_lamp.anchor_right = outline_right + 0.02
		right_lamp.anchor_bottom = outline_bottom - 0.12
		right_lamp.color = Color(0.97, 0.74, 0.12, 0.05)
		add_child(right_lamp)

	var top_glow_color: Color = DesignSystem.get_color("accent", Color("#7C3AED"))
	top_glow_color.a = 0.09
	var top_glow := ColorRect.new()
	top_glow.color = top_glow_color
	top_glow.anchor_right = 1.0
	top_glow.offset_bottom = 250.0
	add_child(top_glow)

	var gold_glow := ColorRect.new()
	var gold_glow_color: Color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	gold_glow_color.a = 0.05
	gold_glow.color = gold_glow_color
	gold_glow.anchor_top = 0.72
	gold_glow.anchor_right = 1.0
	gold_glow.anchor_bottom = 1.0
	add_child(gold_glow)

	var glitch_color: Color = DesignSystem.get_color("glitch", Color("#EC4899"))
	glitch_color.a = 0.05
	var glitch_band := ColorRect.new()
	glitch_band.color = glitch_color
	glitch_band.anchor_left = 0.74
	glitch_band.anchor_right = 1.0
	glitch_band.anchor_bottom = 1.0
	add_child(glitch_band)

	var accent_strip := ColorRect.new()
	accent_strip.color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	accent_strip.anchor_right = 1.0
	accent_strip.offset_bottom = 4.0
	add_child(accent_strip)

	_transition_overlay = ColorRect.new()
	_transition_overlay.anchor_right = 1.0
	_transition_overlay.anchor_bottom = 1.0
	_transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	add_child(_transition_overlay)

	if _app_mode == "run":
		_score_fx_overlay = ScoreFxOverlayClass.new()
		_score_fx_overlay.source_revealed.connect(_on_score_source_revealed)
		add_child(_score_fx_overlay)
	else:
		_score_fx_overlay = null

func _on_run_updated(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	var next_mode: String = str(snapshot.get("app_mode", "menu"))
	var next_room_kind: String = str(snapshot.get("current_room_kind", ""))
	var next_round_state: String = str(snapshot.get("round_state", ""))
	var next_run_status: String = str(snapshot.get("run_status", ""))
	var next_resolution_signature: String = JSON.stringify(snapshot.get("last_resolution", {}))
	var next_layout_kind: String = _resolve_layout_kind(snapshot)
	if next_mode != _app_mode:
		_app_mode = next_mode
		_layout_kind = next_layout_kind
		_rebuild_ui()
		_last_room_kind = next_room_kind
		_last_round_state = next_round_state
		_last_run_status = next_run_status
		_last_resolution_signature = next_resolution_signature
	elif next_layout_kind != _layout_kind:
		_layout_kind = next_layout_kind
		_rebuild_ui()
		_last_room_kind = next_room_kind
	elif _app_mode == "run" and next_room_kind != "" and next_room_kind != _last_room_kind:
		_play_room_transition(next_room_kind)
		_last_room_kind = next_room_kind
	if _app_mode == "menu":
		_title_menu_view.update(snapshot)
		_settings_panel_view.update(snapshot)
		return
	_run_hub_view.update(snapshot)
	_relic_panel_view.update(snapshot)
	_blessing_panel_view.update(snapshot)
	_curse_panel_view.update(snapshot)
	if _layout_kind == "room":
		_run_overview_view.update(snapshot)
		_active_dice_view.update(snapshot)
		_action_panel_view.update(snapshot)
		_round_feed_view.update(snapshot)
		_curse_room_view.update(snapshot)
		_event_panel_view.update(snapshot)
		_shop_panel_view.update(snapshot)
		_bag_panel_view.update(snapshot)
		_category_panel_view.update(snapshot)
	_play_round_fx(snapshot, next_round_state, next_run_status, next_resolution_signature)
	_last_round_state = next_round_state
	_last_run_status = next_run_status
	_last_resolution_signature = next_resolution_signature

func _on_locale_changed(_locale: String) -> void:
	call_deferred("_rebuild_after_locale_change")

func _rebuild_after_locale_change() -> void:
	_rebuild_ui()
	_on_run_updated(AppState.get_snapshot())

func _play_room_transition(room_kind: String) -> void:
	if _transition_overlay == null or not is_instance_valid(_transition_overlay):
		return
	AudioDirector.play_sfx("room_enter")
	var color := _room_transition_color(room_kind)
	color.a = 0.0
	_transition_overlay.color = color
	if _transition_overlay.get_tree() == null:
		return
	var tween := _transition_overlay.create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	var flash_color := _room_transition_color(room_kind)
	flash_color.a = 0.11
	tween.tween_property(_transition_overlay, "color", flash_color, 0.08)
	var clear_color := flash_color
	clear_color.a = 0.0
	tween.tween_property(_transition_overlay, "color", clear_color, 0.18)

func _room_transition_color(room_kind: String) -> Color:
	match room_kind:
		"shop":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"event":
			return DesignSystem.get_color("accent", Color("#7C3AED"))
		"curse":
			return DesignSystem.get_color("danger", Color("#EF4444"))
		"round":
			return DesignSystem.get_color("success", Color("#10B981"))
		_:
			return DesignSystem.get_color("accent_soft", Color("#A78BFA"))

func _play_round_fx(snapshot: Dictionary, next_round_state: String, next_run_status: String, next_resolution_signature: String) -> void:
	if _score_fx_overlay == null or not is_instance_valid(_score_fx_overlay):
		return
	if next_resolution_signature != "" and next_resolution_signature != "{}" and next_resolution_signature != _last_resolution_signature:
		_score_fx_overlay.show_score_popup(snapshot.get("last_resolution", {}))
	var current_enemy: Dictionary = snapshot.get("current_enemy", {})
	var current_enemy_label: String = str(current_enemy.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
	if next_round_state == "cash_out" and _last_round_state != "cash_out":
		_score_fx_overlay.show_target_broken(
			int(snapshot.get("round_score", 0)),
			int(snapshot.get("round_target", 0)),
			snapshot.get("reward_preview", {}),
			snapshot.get("round_chain_preview", {}),
			current_enemy_label
		)
	elif next_round_state == "between_rounds" and _last_round_state != "between_rounds":
		_score_fx_overlay.show_round_cleared(
			snapshot.get("last_reward", {}),
			int(snapshot.get("next_round_target", 0)),
			_find_next_available_enemy_label(snapshot)
		)
	if next_run_status == "lost" and _last_run_status != "lost":
		_score_fx_overlay.show_run_lost(
			int(snapshot.get("round_number", 0)),
			int(snapshot.get("round_score", 0)),
			int(snapshot.get("round_target", 0)),
			current_enemy_label,
			int(snapshot.get("enemy_hp_current", 0))
		)

func _resolve_layout_kind(snapshot: Dictionary) -> String:
	if str(snapshot.get("app_mode", "menu")) != "run":
		return "menu"
	var room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	if room_kind == "hub":
		return "hub"
	return "room"

func _find_next_available_enemy_label(snapshot: Dictionary) -> String:
	var target_round_number: int = int(snapshot.get("round_number", 0)) + 1
	for room_data in snapshot.get("hub_cycle_rooms", []):
		if not (room_data is Dictionary):
			continue
		if int(room_data.get("round_number", 0)) != target_round_number:
			continue
		var choice_enemies: Array = room_data.get("choice_enemies", [])
		for choice_data in room_data.get("choice_enemies", []):
			if choice_data is Dictionary and bool(choice_data.get("selected", false)):
				return str(choice_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
		if not choice_enemies.is_empty():
			return Localization.text("ui.hub.room.choose_enemy", "Choose Opponent")
	for room_data in snapshot.get("room_route", []):
		if not (room_data is Dictionary):
			continue
		if not bool(room_data.get("clickable", false)):
			continue
		var enemy_data: Dictionary = room_data.get("enemy", {})
		if enemy_data.is_empty():
			continue
		return str(enemy_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
	return Localization.text("ui.run.enemy.fallback", "Enemy")

func _on_score_source_revealed(source_type: String, source_id: String) -> void:
	if source_id == "":
		return
	if source_type == "relic" and _relic_panel_view != null:
		_relic_panel_view.highlight_relic(source_id)
	elif source_type == "die" and _active_dice_view != null:
		_active_dice_view.highlight_die(source_id)
