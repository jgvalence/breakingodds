class_name ScoreFxOverlay
extends Control

const ScoreBreakdownFormatterClass = preload("res://scripts/core/score_breakdown_formatter.gd")

var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_body: Label
var _popup_layer: Control
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	_rng.randomize()

	_popup_layer = Control.new()
	_popup_layer.anchor_right = 1.0
	_popup_layer.anchor_bottom = 1.0
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)

	var banner_host := CenterContainer.new()
	banner_host.anchor_right = 1.0
	banner_host.offset_top = 22.0
	banner_host.offset_bottom = 180.0
	banner_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(356, 0)
	DesignSystem.apply_panel_variant(panel, _popup_variant(score, matched))
	_popup_layer.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var score_label := Label.new()
	score_label.text = _format_popup_score(score, matched)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(score_label, "display")
	box.add_child(score_label)

	var title_label := Label.new()
	title_label.text = _popup_title(resolution)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(title_label, "body")
	box.add_child(title_label)

	var detail_label := Label.new()
	detail_label.text = _popup_detail(resolution)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(detail_label, "small")
	box.add_child(detail_label)

	var total_label := Label.new()
	total_label.text = Localization.textf("ui.fx.popup.round_total", {
		"score": int(resolution.get("round_score", 0)),
		"target": int(resolution.get("round_target", 0))
	}, "Round {score} / {target}")
	total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(total_label, "small")
	total_label.modulate = Color(1.0, 1.0, 1.0, 0.76)
	box.add_child(total_label)

	var source_rows: Array = _build_source_rows(resolution)
	var source_labels: Array[Label] = []
	if not source_rows.is_empty():
		var divider := ColorRect.new()
		divider.custom_minimum_size = Vector2(0, 1)
		divider.color = Color(1.0, 1.0, 1.0, 0.14)
		box.add_child(divider)

		var source_box := VBoxContainer.new()
		source_box.add_theme_constant_override("separation", 2)
		box.add_child(source_box)

		for source_row in source_rows:
			if source_row is not Dictionary:
				continue
			var source_label := Label.new()
			source_label.text = str(source_row.get("text", ""))
			source_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			source_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			DesignSystem.apply_label_variant(source_label, "small")
			var row_color: Color = source_row.get("color", Color.WHITE)
			source_label.modulate = Color(row_color.r, row_color.g, row_color.b, 0.0)
			source_box.add_child(source_label)
			source_labels.append(source_label)

	panel.scale = Vector2(0.82, 0.82)
	panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var x_offset := _rng.randf_range(-96.0, 96.0)
	var start_position := size * Vector2(0.5, 0.56) + Vector2(x_offset - 178.0, 28.0)
	var end_position := start_position + Vector2(0.0, -132.0)
	panel.position = start_position
	if panel.get_tree() == null:
		panel.queue_free()
		return

	var tween := panel.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(panel, "modulate", Color.WHITE, 0.12)
	tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.16)
	tween.parallel().tween_property(panel, "position", end_position, 0.84)
	tween.parallel().tween_method(Callable(self, "_set_popup_score_text").bind(score_label, matched), 0.0, float(score), 0.22)
	for index in range(source_labels.size()):
		var source_tweener := tween.parallel().tween_property(source_labels[index], "modulate", source_rows[index].get("color", Color.WHITE), 0.14)
		source_tweener.set_delay(0.08 + (float(index) * 0.04))
	tween.tween_interval(0.28)
	tween.parallel().tween_property(panel, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.24)
	tween.parallel().tween_property(panel, "scale", Vector2(1.04, 1.04), 0.24)
	tween.finished.connect(panel.queue_free)

func show_target_broken(round_score: int, round_target: int, reward_preview: Dictionary) -> void:
	var vip_line: String = ""
	if int(reward_preview.get("vip_tokens", 0)) > 0:
		vip_line = Localization.textf("ui.fx.target_break.body.vip", {
			"vip": int(reward_preview.get("vip_tokens", 0))
		}, " | +{vip} VIP")
	show_banner(
		Localization.text("ui.fx.target_break.title", "Target Broken"),
		Localization.textf("ui.fx.target_break.body", {
			"score": round_score,
			"target": round_target,
			"gold": int(reward_preview.get("gold", 0)),
			"vip_line": vip_line
		}, "{score} / {target}. Bank {gold} gold now{vip_line} or keep pushing."),
		"gold"
	)

func show_round_cleared(reward: Dictionary, next_target: int) -> void:
	var vip_line: String = ""
	if int(reward.get("vip_tokens", 0)) > 0:
		vip_line = Localization.textf("ui.fx.round_clear.body.vip", {
			"vip": int(reward.get("vip_tokens", 0))
		}, " | +{vip} VIP")
	show_banner(
		Localization.text("ui.fx.round_clear.title", "Round Cleared"),
		Localization.textf("ui.fx.round_clear.body", {
			"gold": int(reward.get("gold", 0)),
			"next_target": next_target,
			"vip_line": vip_line
		}, "+{gold} gold secured{vip_line}. Next target {next_target}."),
		"hero"
	)

func show_run_lost(round_number: int, round_score: int, round_target: int) -> void:
	show_banner(
		Localization.text("ui.fx.run_lost.title", "Table Burned"),
		Localization.textf("ui.fx.run_lost.body", {
			"round": round_number,
			"score": round_score,
			"target": round_target
		}, "Round {round} ended at {score} / {target}."),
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
		int(resolution.get("mult", 1)),
		float(resolution.get("xmult", resolution.get("multiplier", 1.0)))
	)

func _build_source_rows(resolution: Dictionary) -> Array:
	var rows: Array = []
	for source in resolution.get("chip_sources", resolution.get("bonus_sources", [])):
		if source is not Dictionary:
			continue
		rows.append({
			"text": Localization.textf("ui.fx.popup.source.chips", {
				"value": int(source.get("bonus", 0)),
				"type": _source_type_label(str(source.get("source_type", ""))),
				"label": str(source.get("label", ""))
			}, "+{value} chips {type} {label}"),
			"color": _source_color(str(source.get("source_type", "")))
		})
	for source in resolution.get("mult_sources", []):
		if source is not Dictionary:
			continue
		rows.append({
			"text": Localization.textf("ui.fx.popup.source.mult", {
				"value": int(source.get("mult_bonus", 0)),
				"type": _source_type_label(str(source.get("source_type", ""))),
				"label": str(source.get("label", ""))
			}, "+{value} mult {type} {label}"),
			"color": _source_color(str(source.get("source_type", "")))
		})
	for source in resolution.get("xmult_sources", resolution.get("multiplier_sources", [])):
		if source is not Dictionary:
			continue
		rows.append({
			"text": Localization.textf("ui.fx.popup.source.xmult", {
				"multiplier": "x%.2f" % float(source.get("multiplier", 1.0)),
				"type": _source_type_label(str(source.get("source_type", ""))),
				"label": str(source.get("label", ""))
			}, "{multiplier} {type} {label}"),
			"color": _source_color(str(source.get("source_type", "")))
		})
	if rows.size() <= 4:
		return rows
	var visible_rows: Array = rows.slice(0, 4)
	visible_rows.append({
		"text": Localization.textf("ui.fx.popup.source.more", {
			"count": rows.size() - 4
		}, "+{count} more effects"),
		"color": DesignSystem.get_color("muted", Color("#9CA3AF"))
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
		_:
			return Color.WHITE

func _set_popup_score_text(value: float, score_label: Label, matched: bool) -> void:
	if score_label == null or not is_instance_valid(score_label):
		return
	score_label.text = _format_popup_score(int(round(value)), matched)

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
