class_name RoundFeedView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const ScoreBreakdownFormatterClass = preload("res://scripts/core/score_breakdown_formatter.gd")

var _history_panel: PanelContainer
var _title_label: Label
var _detail_label: Label
var _history_label: Label

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.round_feed", "Table Flow"), "gold")

	_title_label = Label.new()
	DesignSystem.apply_label_variant(_title_label, "heading")
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section.add_child(_title_label)

	_detail_label = Label.new()
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_detail_label, "body")
	section.add_child(_detail_label)

	_history_panel = PanelContainer.new()
	DesignSystem.apply_panel_variant(_history_panel, "inset")
	section.add_child(_history_panel)

	var history_margin := MarginContainer.new()
	history_margin.add_theme_constant_override("margin_left", 12)
	history_margin.add_theme_constant_override("margin_top", 10)
	history_margin.add_theme_constant_override("margin_right", 12)
	history_margin.add_theme_constant_override("margin_bottom", 10)
	_history_panel.add_child(history_margin)

	_history_label = Label.new()
	_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_history_label, "small")
	history_margin.add_child(_history_label)

func update(snapshot: Dictionary) -> void:
	if _title_label == null or _detail_label == null or _history_panel == null or _history_label == null:
		return
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var last_resolution: Dictionary = snapshot.get("last_resolution", {})
	var reward_preview: Dictionary = snapshot.get("reward_preview", {})
	var categories_remaining: int = int(snapshot.get("categories_remaining", 0))
	var flow: String = str(snapshot.get("next_interstitial", "shop_only"))
	var next_target: int = int(snapshot.get("next_round_target", 0))

	if run_status == "lost":
		_title_label.text = Localization.text("ui.flow.title.lost", "Run Lost")
		_detail_label.text = Localization.text("ui.flow.detail.lost", "You ran out of scoring lines before beating the target. Start a fresh table from the menu.")
	elif current_room_kind == "hub":
		_title_label.text = Localization.text("ui.flow.title.hub", "Room Hub")
		_detail_label.text = Localization.text("ui.flow.detail.hub", "Pick the next room. Completed rooms stay behind you; available rooms can be entered now.")
	elif round_state == "curse":
		_title_label.text = Localization.text("ui.flow.title.curse", "House Penalty")
		_detail_label.text = Localization.text("ui.flow.detail.curse", "The house forces a new penalty onto the run. Take it, then return to the hub.")
	elif round_state == "cash_out":
		_title_label.text = Localization.text("ui.flow.title.cash_out", "Decision Point")
		_detail_label.text = Localization.textf("ui.flow.detail.cash_out", {
			"gold": int(reward_preview.get("gold", 0)),
			"categories": categories_remaining
		}, "You reached the target. Bank {gold} gold now, or keep pushing with {categories} categories left.")
	elif round_state == "event":
		_title_label.text = Localization.text("ui.flow.title.event", "House Deal")
		_detail_label.text = Localization.text("ui.flow.detail.event", "The house is offering a bargain. Resolve it first, then the market opens.")
	elif round_state == "shop":
		_title_label.text = Localization.text("ui.flow.title.shop", "Market Phase")
		_detail_label.text = Localization.textf("ui.flow.detail.shop", {
			"target": next_target
		}, "Buy upgrades, trim the bag, then start the next round at target {target}.")
	elif round_state == "between_rounds":
		_title_label.text = Localization.text("ui.flow.title.between_rounds", "Round Cleared")
		_detail_label.text = Localization.textf("ui.flow.detail.between_rounds", {
			"target": next_target
		}, "The table is clear. Start the next round when ready. Next target: {target}.")
	else:
		_title_label.text = Localization.text("ui.flow.title.playing", "Current Goal")
		var detail_key: String = "ui.flow.detail.playing_shop_only"
		var fallback: String = "Beat the target, then visit the market."
		match flow:
			"curse_event_shop":
				detail_key = "ui.flow.detail.playing_curse_event_shop"
				fallback = "Beat the target, then take a curse, resolve an event, and visit the market."
			"curse_shop_only":
				detail_key = "ui.flow.detail.playing_curse_shop_only"
				fallback = "Beat the target, then take a curse and visit the market."
			"event_shop":
				detail_key = "ui.flow.detail.playing_event_shop"
				fallback = "Beat the target, then resolve the House Deal and visit the market."
		_detail_label.text = Localization.text(detail_key, fallback)

	var history_text: String = _build_history_text(last_resolution)
	_history_panel.visible = history_text != ""
	_history_label.text = history_text

func _build_history_text(last_resolution: Dictionary) -> String:
	if not last_resolution.is_empty():
		var key: String = "ui.flow.history.scored"
		var fallback: String = "{label} scored {score}. Round total {round_score} / {round_target}."
		var breakdown: String = ScoreBreakdownFormatterClass.format_compact(
			int(last_resolution.get("base_chips", last_resolution.get("base_score", 0))),
			int(last_resolution.get("chip_bonus", last_resolution.get("bonus", 0))),
			int(last_resolution.get("mult", 1)),
			float(last_resolution.get("xmult", last_resolution.get("multiplier", 1.0)))
		)
		if int(last_resolution.get("chip_bonus", last_resolution.get("bonus", 0))) > 0 or int(last_resolution.get("mult_bonus", 0)) > 0 or absf(float(last_resolution.get("xmult", last_resolution.get("multiplier", 1.0))) - 1.0) > 0.001:
			key = "ui.flow.history.scored_bonus"
			fallback = "{label} scored {score} from {breakdown}. Round total {round_score} / {round_target}."
		return Localization.textf(key, {
			"label": str(last_resolution.get("label", "Unknown")),
			"score": int(last_resolution.get("score", 0)),
			"breakdown": breakdown,
			"round_score": int(last_resolution.get("round_score", 0)),
			"round_target": int(last_resolution.get("round_target", 0))
		}, fallback)
	return ""
