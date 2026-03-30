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
	var current_enemy: Dictionary = snapshot.get("current_enemy", {})
	var enemy_label: String = str(current_enemy.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
	var enemy_hp_current: int = int(snapshot.get("enemy_hp_current", 0))
	var enemy_hp_max: int = int(snapshot.get("enemy_hp_max", 0))

	if run_status == "lost":
		_title_label.text = Localization.text("ui.flow.title.lost", "Run Lost")
		_detail_label.text = Localization.textf("ui.flow.detail.lost", {
			"enemy": enemy_label,
			"hp": enemy_hp_current,
			"max_hp": enemy_hp_max
		}, "{enemy} survived at {hp}/{max_hp} HP. Start a fresh table from the menu.")
	elif current_room_kind == "hub":
		_title_label.text = Localization.text("ui.flow.title.hub", "Room Hub")
		_detail_label.text = Localization.text("ui.flow.detail.hub", "Pick the next room. Completed rooms stay behind you; available rooms can be entered now.")
	elif round_state == "curse":
		_title_label.text = Localization.text("ui.flow.title.curse", "House Penalty")
		_detail_label.text = Localization.text("ui.flow.detail.curse", "The house forces a new penalty onto the run. Take it, then return to the hub.")
	elif round_state == "event":
		_title_label.text = Localization.text("ui.flow.title.event", "House Deal")
		_detail_label.text = Localization.text("ui.flow.detail.event", "The house is offering a bargain. Resolve it first, then the market opens.")
	elif round_state == "shop":
		_title_label.text = Localization.text("ui.flow.title.shop", "Market Phase")
		_detail_label.text = Localization.textf("ui.flow.detail.shop", {
			"target": next_target
		}, "Buy upgrades, trim the bag, then start the next fight at {target} HP.")
	elif round_state == "between_rounds":
		_title_label.text = Localization.text("ui.flow.title.between_rounds", "Round Cleared")
		_detail_label.text = Localization.textf("ui.flow.detail.between_rounds", {
			"target": next_target,
			"gold": int(snapshot.get("last_reward", {}).get("gold", 0)),
			"overkill": int(snapshot.get("enemy_overkill_damage", 0))
		}, "The enemy is down. +{gold} gold secured. Overkill on the kill shot: {overkill}. Next foe: {target} HP.")
	else:
		_title_label.text = Localization.text("ui.flow.title.playing", "Current Goal")
		var detail_key: String = "ui.flow.detail.playing_shop_only"
		var fallback: String = "Kill the enemy, then visit the market."
		match flow:
			"curse_event_shop":
				detail_key = "ui.flow.detail.playing_curse_event_shop"
				fallback = "Kill the enemy, then take a curse, resolve an event, and visit the market."
			"curse_shop_only":
				detail_key = "ui.flow.detail.playing_curse_shop_only"
				fallback = "Kill the enemy, then take a curse and visit the market."
			"event_shop":
				detail_key = "ui.flow.detail.playing_event_shop"
				fallback = "Kill the enemy, then resolve the House Deal and visit the market."
		_detail_label.text = Localization.text(detail_key, fallback)

	var history_text: String = _build_history_text(last_resolution, snapshot)
	_history_panel.visible = history_text != ""
	_history_label.text = history_text

func _build_history_text(last_resolution: Dictionary, snapshot: Dictionary) -> String:
	if not last_resolution.is_empty():
		var snapshot_enemy: Dictionary = snapshot.get("current_enemy", {})
		var key: String = "ui.flow.history.scored"
		var fallback: String = "{label} hits for {score}. Damage {round_score}. {enemy} {enemy_hp}/{enemy_hp_max} HP."
		var breakdown: String = ScoreBreakdownFormatterClass.format_compact(
			int(last_resolution.get("base_chips", last_resolution.get("base_score", 0))),
			int(last_resolution.get("chip_bonus", last_resolution.get("bonus", 0))),
			int(last_resolution.get("mult", 1))
		)
		if int(last_resolution.get("chip_bonus", last_resolution.get("bonus", 0))) > 0 or int(last_resolution.get("mult_bonus", 0)) > 0:
			key = "ui.flow.history.scored_bonus"
			fallback = "{label} hits for {score} from {breakdown}. Damage {round_score}. {enemy} {enemy_hp}/{enemy_hp_max} HP."
		return Localization.textf(key, {
			"label": str(last_resolution.get("label", "Unknown")),
			"score": int(last_resolution.get("score", 0)),
			"breakdown": breakdown,
			"round_score": int(last_resolution.get("round_score", 0)),
			"round_target": int(last_resolution.get("round_target", 0)),
			"enemy": str(last_resolution.get("enemy_label", snapshot_enemy.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))),
			"enemy_hp": int(last_resolution.get("enemy_hp_after", snapshot.get("enemy_hp_current", 0))),
			"enemy_hp_max": int(last_resolution.get("enemy_hp_max", snapshot.get("enemy_hp_max", 0)))
		}, fallback)
	return ""
