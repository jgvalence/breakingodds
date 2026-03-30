class_name ScoreFxOverlay
extends Control

const ScoreBreakdownFormatterClass = preload("res://scripts/core/score_breakdown_formatter.gd")

signal source_revealed(source_type: String, source_id: String)

var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_body: Label
var _popup_layer: Control
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	top_level = true
	z_as_relative = false
	z_index = 200
	_rng.randomize()

	_popup_layer = Control.new()
	_popup_layer.anchor_right = 1.0
	_popup_layer.anchor_bottom = 1.0
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.z_as_relative = false
	_popup_layer.z_index = 200
	add_child(_popup_layer)

	var banner_host := CenterContainer.new()
	banner_host.anchor_right = 1.0
	banner_host.offset_top = 22.0
	banner_host.offset_bottom = 180.0
	banner_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_host.z_as_relative = false
	banner_host.z_index = 200
	add_child(banner_host)

	_banner_panel = PanelContainer.new()
	_banner_panel.custom_minimum_size = Vector2(540, 0)
	_banner_panel.visible = false
	DesignSystem.apply_panel_variant(_banner_panel, "hero")
	banner_host.add_child(_banner_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	_banner_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(_banner_title, "heading")
	box.add_child(_banner_title)

	_banner_body = Label.new()
	_banner_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_banner_body, "body")
	box.add_child(_banner_body)

func show_score_popup(resolution: Dictionary) -> void:
	if resolution.is_empty() or _popup_layer == null:
		return
	var score: int = int(resolution.get("score", 0))
	var matched: bool = bool(resolution.get("matched", false))
	var base_chips: int = int(resolution.get("base_chips", 0))
	var chip_bonus: int = int(resolution.get("chip_bonus", 0))
	var mult: int = int(resolution.get("mult", 1))
	var total_chips: int = base_chips + chip_bonus
	var effective_mult: float = float(mult)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(360, 0)
	DesignSystem.apply_panel_variant(panel, _popup_variant(score, matched))
	_popup_layer.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var title_label := Label.new()
	title_label.text = _popup_title(resolution)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(title_label, "kicker")
	box.add_child(title_label)

	if matched:
		var formula_center := CenterContainer.new()
		formula_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(formula_center)

		var formula_row := HBoxContainer.new()
		formula_row.add_theme_constant_override("separation", 10)
		formula_center.add_child(formula_row)

		var chips_panel := PanelContainer.new()
		var chips_style := StyleBoxFlat.new()
		chips_style.bg_color = Color("#1D4ED8")
		chips_style.corner_radius_top_left = 10
		chips_style.corner_radius_top_right = 10
		chips_style.corner_radius_bottom_right = 10
		chips_style.corner_radius_bottom_left = 10
		chips_style.content_margin_left = 14
		chips_style.content_margin_right = 14
		chips_style.content_margin_top = 8
		chips_style.content_margin_bottom = 8
		chips_panel.add_theme_stylebox_override("panel", chips_style)
		formula_row.add_child(chips_panel)

		var chips_label := Label.new()
		chips_label.text = str(total_chips)
		DesignSystem.apply_label_variant(chips_label, "stat")
		chips_label.modulate = Color.WHITE
		chips_panel.add_child(chips_label)

		var times_label := Label.new()
		times_label.text = "×"
		DesignSystem.apply_label_variant(times_label, "heading")
		times_label.modulate = Color(1.0, 1.0, 1.0, 0.8)
		times_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		formula_row.add_child(times_label)

		var mult_panel := PanelContainer.new()
		var mult_style := StyleBoxFlat.new()
		mult_style.bg_color = Color("#DC2626")
		mult_style.corner_radius_top_left = 10
		mult_style.corner_radius_top_right = 10
		mult_style.corner_radius_bottom_right = 10
		mult_style.corner_radius_bottom_left = 10
		mult_style.content_margin_left = 14
		mult_style.content_margin_right = 14
		mult_style.content_margin_top = 8
		mult_style.content_margin_bottom = 8
		mult_panel.add_theme_stylebox_override("panel", mult_style)
		formula_row.add_child(mult_panel)

		var mult_str: String
		if absf(effective_mult - round(effective_mult)) < 0.01:
			mult_str = str(int(round(effective_mult)))
		else:
			mult_str = "%.1f" % effective_mult
		var mult_label := Label.new()
		mult_label.text = mult_str
		DesignSystem.apply_label_variant(mult_label, "stat")
		mult_label.modulate = Color.WHITE
		mult_panel.add_child(mult_label)

	var score_label := Label.new()
	score_label.text = _format_popup_score(score, matched)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(score_label, "display")
	score_label.modulate = DesignSystem.get_color("accent_gold", Color("#FBBF24")) if matched else DesignSystem.get_color("danger", Color("#EF4444"))
	box.add_child(score_label)

	var total_label := Label.new()
	total_label.text = Localization.textf("ui.fx.popup.round_total", {
		"score": int(resolution.get("round_score", 0)),
		"enemy": str(resolution.get("enemy_label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
		"hp": int(resolution.get("enemy_hp_after", 0)),
		"hp_max": int(resolution.get("enemy_hp_max", 0))
	}, "Damage {score} | {enemy} {hp}/{hp_max} HP")
	total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(total_label, "small")
	total_label.modulate = Color(1.0, 1.0, 1.0, 0.76)
	box.add_child(total_label)

	var source_rows: Array = _build_source_rows(resolution)
	var source_labels: Array[Label] = []
	if not source_rows.is_empty():
		var source_box := VBoxContainer.new()
		source_box.add_theme_constant_override("separation", 4)
		box.add_child(source_box)
		for row_data in source_rows:
			if row_data is not Dictionary:
				continue
			var row_label := Label.new()
			row_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row_label.text = str(row_data.get("text", ""))
			DesignSystem.apply_label_variant(row_label, "small")
			var row_color: Color = row_data.get("color", Color.WHITE)
			row_label.modulate = Color(row_color.r, row_color.g, row_color.b, 0.0)
			row_label.scale = Vector2(0.96, 0.96)
			source_box.add_child(row_label)
			source_labels.append(row_label)

	panel.scale = Vector2(0.82, 0.82)
	panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var x_offset := _rng.randf_range(-96.0, 96.0)
	var start_position := size * Vector2(0.5, 0.56) + Vector2(x_offset - 180.0, 28.0)
	var end_position := start_position + Vector2(0.0, -132.0)
	panel.position = start_position
	if panel.get_tree() == null:
		panel.queue_free()
		return

	var tween := panel.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(panel, "modulate", Color.WHITE, 0.1)
	tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.14)
	tween.parallel().tween_property(panel, "position", end_position, 0.9)
	tween.parallel().tween_method(Callable(self, "_set_popup_score_text").bind(score_label, matched), 0.0, float(score), 0.52)
	var reveal_delay: float = 0.18
	var reveal_step: float = 0.12
	for index in source_labels.size():
		var row_label: Label = source_labels[index]
		var row_data: Dictionary = source_rows[index]
		var row_tween := row_label.create_tween()
		row_tween.set_trans(Tween.TRANS_CUBIC)
		row_tween.set_ease(Tween.EASE_OUT)
		row_tween.tween_interval(reveal_delay + (reveal_step * index))
		row_tween.tween_callback(Callable(self, "_reveal_source_row").bind(row_label, row_data))
	var linger: float = 0.68 + (reveal_step * max(0, source_labels.size() - 1))
	tween.tween_interval(linger)
	tween.parallel().tween_property(panel, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.26)
	tween.parallel().tween_property(panel, "scale", Vector2(1.02, 1.02), 0.26)
	tween.finished.connect(panel.queue_free)

func show_target_broken(round_score: int, round_target: int, reward_preview: Dictionary, chain_preview: Dictionary = {}, enemy_label: String = "") -> void:
	var vip_line: String = ""
	if int(reward_preview.get("vip_tokens", 0)) > 0:
		vip_line = Localization.textf("ui.fx.target_break.body.vip", {
			"vip": int(reward_preview.get("vip_tokens", 0))
		}, " | +{vip} VIP")
	show_banner(
		Localization.text("ui.fx.target_break.title", "Enemy Down"),
		Localization.textf("ui.fx.target_break.body", {
			"score": round_score,
			"target": round_target,
			"enemy": enemy_label,
			"gold": int(reward_preview.get("gold", 0)),
			"vip_line": vip_line
		}, "{enemy} drops at {score} damage on {target} HP. Kill shot secures {gold} gold{vip_line}."),
		"gold"
	)

func show_round_cleared(reward: Dictionary, next_target: int, next_enemy_label: String = "") -> void:
	var vip_line: String = ""
	if int(reward.get("vip_tokens", 0)) > 0:
		vip_line = Localization.textf("ui.fx.round_clear.body.vip", {
			"vip": int(reward.get("vip_tokens", 0))
		}, " | +{vip} VIP")
	var hook_line: String = ""
	if int(reward.get("overkill_bonus_gold", 0)) > 0 or int(reward.get("overkill_bonus_vip", 0)) > 0:
		hook_line = Localization.textf("ui.fx.round_clear.body.hooks", {
			"gold": int(reward.get("overkill_bonus_gold", 0)),
			"vip": int(reward.get("overkill_bonus_vip", 0))
		}, " | kill-shot hooks +{gold}G / +{vip} VIP")
	show_banner(
		Localization.text("ui.fx.round_clear.title", "Enemy Cleared"),
		Localization.textf("ui.fx.round_clear.body", {
			"gold": int(reward.get("gold", 0)),
			"next_target": next_target,
			"enemy": next_enemy_label,
			"vip_line": vip_line,
			"hook_line": hook_line
		}, "+{gold} gold secured{vip_line}{hook_line}. Next foe: {enemy} ({next_target} HP)."),
		"hero"
	)

func show_run_lost(round_number: int, round_score: int, round_target: int, enemy_label: String = "", enemy_hp_current: int = 0) -> void:
	show_banner(
		Localization.text("ui.fx.run_lost.title", "Table Burned"),
		Localization.textf("ui.fx.run_lost.body", {
			"round": round_number,
			"score": round_score,
			"target": round_target,
			"enemy": enemy_label,
			"hp": enemy_hp_current
		}, "Room {round} ends at {score} damage. {enemy} survives with {hp}/{target} HP."),
		"danger"
	)

func show_banner(title: String, body: String, variant: String = "hero") -> void:
	if _banner_panel == null:
		return
	DesignSystem.apply_panel_variant(_banner_panel, variant)
	_banner_title.text = title
	_banner_body.text = body
	_banner_panel.visible = true
	_banner_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_banner_panel.scale = Vector2(0.94, 0.94)
	if _banner_panel.get_tree() == null:
		_banner_panel.visible = false
		return
	var tween := _banner_panel.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_banner_panel, "modulate", Color.WHITE, 0.18)
	tween.parallel().tween_property(_banner_panel, "scale", Vector2.ONE, 0.18)
	tween.tween_interval(1.55)
	tween.parallel().tween_property(_banner_panel, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.22)
	tween.parallel().tween_property(_banner_panel, "scale", Vector2(1.02, 1.02), 0.22)
	tween.finished.connect(func() -> void:
		if is_instance_valid(_banner_panel):
			_banner_panel.visible = false
	)
	DesignSystem.play_flash(_banner_panel, _banner_flash_color(variant), 0.24)
	DesignSystem.play_pulse(_banner_panel, 1.03, 0.22)

func _popup_title(resolution: Dictionary) -> String:
	var matched: bool = bool(resolution.get("matched", false))
	var label: String = str(resolution.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	if matched:
		return label
	return Localization.textf("ui.fx.popup.miss", {
		"label": label
	}, "{label} missed")

func _popup_detail(resolution: Dictionary) -> String:
	return ScoreBreakdownFormatterClass.format_detail(
		int(resolution.get("base_chips", resolution.get("base_score", 0))),
		int(resolution.get("chip_bonus", resolution.get("bonus", 0))),
		int(resolution.get("mult", 1))
	)

func _build_source_rows(resolution: Dictionary) -> Array:
	var rows: Array = []
	for source in resolution.get("chip_sources", resolution.get("bonus_sources", [])):
		if source is not Dictionary:
			continue
		var retrigger_suffix: String = _build_retrigger_suffix(source)
		var row_text: String = Localization.textf("ui.fx.popup.source.chips", {
			"value": int(source.get("bonus", 0)),
			"type": _source_type_label(str(source.get("source_type", ""))),
			"label": str(source.get("label", "")),
			"suffix": retrigger_suffix
		}, "+{value} chips {type} {label}{suffix}")
		rows.append({
			"text": row_text,
			"color": _source_color(str(source.get("source_type", ""))),
			"source_type": str(source.get("source_type", "")),
			"source_id": str(source.get("id", "")),
			"trigger_source_type": str(source.get("retrigger_owner_type", "")),
			"trigger_source_id": str(source.get("retrigger_owner_id", ""))
		})
	for source in resolution.get("mult_sources", []):
		if source is not Dictionary:
			continue
		var mult_retrigger_suffix: String = _build_retrigger_suffix(source)
		var mult_row_text: String = Localization.textf("ui.fx.popup.source.mult", {
			"value": int(source.get("mult_bonus", 0)),
			"type": _source_type_label(str(source.get("source_type", ""))),
			"label": str(source.get("label", "")),
			"suffix": mult_retrigger_suffix
		}, "+{value} mult {type} {label}{suffix}")
		rows.append({
			"text": mult_row_text,
			"color": _source_color(str(source.get("source_type", ""))),
			"source_type": str(source.get("source_type", "")),
			"source_id": str(source.get("id", "")),
			"trigger_source_type": str(source.get("retrigger_owner_type", "")),
			"trigger_source_id": str(source.get("retrigger_owner_id", ""))
		})
	for source in resolution.get("enemy_sources", []):
		if source is not Dictionary:
			continue
		var enemy_row_text: String = ""
		var effect_kind: String = str(source.get("effect_kind", ""))
		match effect_kind:
			"armor_per_score", "armor_on_repeat_line":
				var blocked_damage: int = int(source.get("blocked_damage", 0))
				if blocked_damage <= 0:
					continue
				enemy_row_text = Localization.textf("ui.fx.popup.source.enemy_block", {
					"value": blocked_damage,
					"label": str(source.get("label", "")),
					"type": _source_type_label(str(source.get("source_type", "")))
				}, "-{value} damage from {type} {label}")
			"heal_on_miss", "heal_on_low_hit", "heal_on_repeat_line":
				var healed_amount: int = int(source.get("applied_heal_amount", source.get("heal_amount", 0)))
				if healed_amount <= 0:
					continue
				enemy_row_text = Localization.textf("ui.fx.popup.source.enemy_heal", {
					"value": healed_amount,
					"label": str(source.get("label", "")),
					"type": _source_type_label(str(source.get("source_type", "")))
				}, "{type} {label} heals {value} HP")
			_:
				continue
		rows.append({
			"text": enemy_row_text,
			"color": _source_color(str(source.get("source_type", ""))),
			"source_type": str(source.get("source_type", "")),
			"source_id": str(source.get("id", "")),
			"trigger_source_type": "",
			"trigger_source_id": ""
		})
	if rows.size() <= 4:
		return rows
	var visible_rows: Array = rows.slice(0, 4)
	visible_rows.append({
		"text": Localization.textf("ui.fx.popup.source.more", {
			"count": rows.size() - 4
		}, "+{count} more effects"),
		"color": DesignSystem.get_color("muted", Color("#9CA3AF")),
		"source_type": "",
		"source_id": ""
	})
	return visible_rows

func _source_type_label(source_type: String) -> String:
	match source_type:
		"die":
			return Localization.text("ui.fx.source_type.die", "Die")
		"relic":
			return Localization.text("ui.fx.source_type.relic", "Charm")
		"blessing":
			return Localization.text("ui.fx.source_type.blessing", "Blessing")
		"curse":
			return Localization.text("ui.fx.source_type.curse", "Curse")
		"special_rule":
			return Localization.text("ui.fx.source_type.special_rule", "Boss Rule")
		"enemy":
			return Localization.text("ui.fx.source_type.enemy", "Enemy")
		_:
			return Localization.text("ui.shop.offer_prefix.offer", "Effect")

func _source_color(source_type: String) -> Color:
	match source_type:
		"die":
			return DesignSystem.get_color("cream", Color("#F4EFE2"))
		"relic":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"blessing":
			return DesignSystem.get_color("accent_soft", Color("#A78BFA"))
		"curse":
			return DesignSystem.get_color("danger", Color("#EF4444"))
		"special_rule":
			return DesignSystem.get_color("warning", Color("#F59E0B"))
		"enemy":
			return DesignSystem.get_color("danger", Color("#EF4444"))
		_:
			return Color.WHITE

func _build_retrigger_suffix(source: Dictionary) -> String:
	if not bool(source.get("retriggered", false)):
		return ""
	var owner_label: String = str(source.get("retrigger_owner_label", ""))
	if owner_label == "":
		return ""
	return Localization.textf("ui.fx.popup.source.retrigger_suffix", {
		"type": _source_type_label(str(source.get("retrigger_owner_type", ""))),
		"label": owner_label
	}, " replayed via {type} {label}")

func _set_popup_score_text(value: float, score_label: Label, matched: bool) -> void:
	if score_label == null or not is_instance_valid(score_label):
		return
	score_label.text = _format_popup_score(int(round(value)), matched)

func _reveal_source_row(row_label: Label, row_data: Dictionary) -> void:
	if row_label == null or not is_instance_valid(row_label):
		return
	var row_color: Color = row_data.get("color", Color.WHITE)
	row_label.modulate = Color(row_color.r, row_color.g, row_color.b, 0.0)
	row_label.scale = Vector2(0.96, 0.96)
	var tween := row_label.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(row_label, "modulate", row_color, 0.12)
	tween.parallel().tween_property(row_label, "scale", Vector2.ONE, 0.14)
	var source_type: String = str(row_data.get("source_type", ""))
	var source_id: String = str(row_data.get("source_id", ""))
	if source_type != "" and source_id != "":
		source_revealed.emit(source_type, source_id)
	var trigger_source_type: String = str(row_data.get("trigger_source_type", ""))
	var trigger_source_id: String = str(row_data.get("trigger_source_id", ""))
	if trigger_source_type != "" and trigger_source_id != "":
		source_revealed.emit(trigger_source_type, trigger_source_id)

func _format_popup_score(score: int, matched: bool) -> String:
	if not matched:
		return "0"
	return Localization.textf("ui.fx.popup.score", {
		"score": score
	}, "+{score}")

func _popup_variant(score: int, matched: bool) -> String:
	if not matched or score <= 0:
		return "danger"
	if score >= 80:
		return "gold"
	if score >= 40:
		return "hero"
	return "accent"

func _banner_flash_color(variant: String) -> Color:
	match variant:
		"danger":
			return Color(1.0, 0.55, 0.55, 1.0)
		"gold":
			return Color(1.0, 0.92, 0.62, 1.0)
		_:
			return Color(0.86, 0.78, 1.0, 1.0)
