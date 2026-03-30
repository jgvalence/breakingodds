class_name ActionPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")

var _root_panel: Control
var _roll_button: Button
var _bank_button: Button
var _continue_button: Button
var _next_round_button: Button
var _button_stack: VBoxContainer
var _was_visible: bool = false

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.actions", "Actions"), "hero")
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false

	_button_stack = VBoxContainer.new()
	_button_stack.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(_button_stack)

	_roll_button = Button.new()
	_roll_button.text = Localization.text("ui.actions.roll", "Roll")
	_roll_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roll_button.custom_minimum_size = Vector2(0, 54)
	DesignSystem.apply_button_variant(_roll_button, "menu_primary")
	_roll_button.pressed.connect(_on_roll_button_pressed)
	DesignSystem.bind_hover_lift(_roll_button, _roll_button, 1.02)
	_button_stack.add_child(_roll_button)

	_bank_button = Button.new()
	_bank_button.text = Localization.text("ui.actions.bank_reward", "Bank Reward")
	_bank_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bank_button.custom_minimum_size = Vector2(0, 50)
	DesignSystem.apply_button_variant(_bank_button, "menu_primary")
	_bank_button.pressed.connect(_on_bank_button_pressed)
	DesignSystem.bind_hover_lift(_bank_button, _bank_button, 1.02)
	_button_stack.add_child(_bank_button)

	_continue_button = Button.new()
	_continue_button.text = Localization.text("ui.actions.continue_round", "Continue Round")
	_continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_button.custom_minimum_size = Vector2(0, 50)
	DesignSystem.apply_button_variant(_continue_button, "menu_secondary")
	_continue_button.pressed.connect(_on_continue_button_pressed)
	DesignSystem.bind_hover_lift(_continue_button, _continue_button, 1.02)
	_button_stack.add_child(_continue_button)

	_next_round_button = Button.new()
	_next_round_button.text = Localization.text("ui.actions.start_next_round", "Start Next Round")
	_next_round_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_round_button.custom_minimum_size = Vector2(0, 48)
	DesignSystem.apply_button_variant(_next_round_button, "primary")
	_next_round_button.pressed.connect(_on_next_round_button_pressed)
	DesignSystem.bind_hover_lift(_next_round_button, _next_round_button, 1.02)
	_button_stack.add_child(_next_round_button)

func update(snapshot: Dictionary) -> void:
	if _root_panel == null or _roll_button == null or _bank_button == null or _continue_button == null or _next_round_button == null:
		return
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var show_roll: bool = current_room_kind == "round" and round_state == "playing" and int(snapshot.get("rolls_left", 0)) > 0
	var show_bank: bool = false
	var show_continue: bool = false
	var show_next_round: bool = bool(snapshot.get("can_start_next_round", false))
	var show_restart: bool = run_status == "lost"
	_root_panel.visible = show_restart or (current_room_kind == "round" and (show_roll or show_bank or show_continue or show_next_round))
	if not _root_panel.visible:
		_was_visible = false
		return
	if not _was_visible and _root_panel != null:
		DesignSystem.play_reveal(_root_panel, 0.99, 0.18)
		_was_visible = true
	DesignSystem.apply_button_variant(_roll_button, "menu_primary")
	DesignSystem.apply_button_variant(_bank_button, "menu_primary")
	DesignSystem.apply_button_variant(_continue_button, "menu_secondary")
	DesignSystem.apply_button_variant(_next_round_button, "primary")
	_roll_button.text = Localization.text("ui.actions.roll", "Roll")
	_roll_button.tooltip_text = _build_roll_tooltip(snapshot)
	_bank_button.text = Localization.text("ui.actions.bank_reward", "Bank Reward")
	_bank_button.tooltip_text = _build_bank_tooltip(snapshot)
	_continue_button.text = Localization.text("ui.actions.continue_round", "Continue Round")
	if show_restart:
		_next_round_button.text = Localization.text("ui.actions.restart_run", "Restart Run")
	else:
		_next_round_button.text = Localization.text("ui.actions.leave_shop", "Leave Shop") if round_state == "shop" else Localization.text("ui.actions.start_next_round", "Start Next Round")
	_roll_button.visible = show_roll
	_bank_button.visible = show_bank
	_continue_button.visible = show_continue
	_next_round_button.visible = show_next_round or show_restart
	_roll_button.disabled = not bool(snapshot.get("can_roll", false))
	_bank_button.disabled = not show_bank
	_continue_button.disabled = not show_continue
	_next_round_button.disabled = not (show_next_round or show_restart)

func _on_roll_button_pressed() -> void:
	AppState.roll_dice()

func _on_bank_button_pressed() -> void:
	AppState.bank_round()

func _on_continue_button_pressed() -> void:
	AppState.continue_round()

func _on_next_round_button_pressed() -> void:
	var snapshot: Dictionary = AppState.get_snapshot()
	if str(snapshot.get("run_status", "idle")) == "lost":
		AppState.call_deferred("start_new_run")
		return
	AppState.start_next_round()

func _build_bank_tooltip(snapshot: Dictionary) -> String:
	if not bool(snapshot.get("can_bank_round", false)):
		return ""
	var reward_preview: Dictionary = snapshot.get("reward_preview", {})
	if reward_preview.is_empty():
		return ""
	var blessing_gold_delta: int = int(reward_preview.get("blessing_gold_delta", 0))
	var curse_gold_delta: int = int(reward_preview.get("curse_gold_delta", 0))
	var modifier_lines: String = ""
	if blessing_gold_delta > 0:
		modifier_lines += Localization.textf("ui.actions.bank_reward.tooltip.blessing_plus", {
			"gold": blessing_gold_delta
		}, "\nBlessing bonus: +{gold}")
	if curse_gold_delta > 0:
		modifier_lines += Localization.textf("ui.actions.bank_reward.tooltip.curse_plus", {
			"gold": curse_gold_delta
		}, "\nCurse modifier: +{gold}")
	elif curse_gold_delta < 0:
		modifier_lines += Localization.textf("ui.actions.bank_reward.tooltip.curse_minus", {
			"gold": abs(curse_gold_delta)
		}, "\nCurse modifier: -{gold}")
	var vip_tokens: int = int(reward_preview.get("vip_tokens", 0))
	if vip_tokens > 0:
		modifier_lines += Localization.textf("ui.actions.bank_reward.tooltip.vip", {
			"vip": vip_tokens,
			"surplus": int(reward_preview.get("surplus_score", 0)),
			"step": int(reward_preview.get("vip_step_score", 0))
		}, "\nJetons VIP: +{vip} depuis {surplus} surplus ({step} par jeton)")
	var chain_preview: Dictionary = snapshot.get("round_chain_preview", {})
	if bool(snapshot.get("can_continue_round", false)) and bool(chain_preview.get("active", false)):
		modifier_lines += Localization.textf("ui.actions.bank_reward.tooltip.chain", {
			"chips": int(chain_preview.get("chip_bonus", 0)),
			"mult": int(chain_preview.get("mult_bonus", 0))
		}, "\nSi tu continues: prochain score +{chips} jetons et +{mult} Mult")
	return Localization.textf("ui.actions.bank_reward.tooltip", {
		"gold": int(reward_preview.get("gold", 0)),
		"base": int(reward_preview.get("base_gold", 0)),
		"bonus": int(reward_preview.get("bonus_gold", 0)),
		"unused": int(reward_preview.get("unused_categories", 0)),
		"curse_line": modifier_lines
	}, "Bank now for {gold} gold.\nBase clear: {base}\nEfficiency: +{bonus} from {unused} unused lines{curse_line}")

func _build_roll_tooltip(snapshot: Dictionary) -> String:
	if bool(snapshot.get("can_roll", false)):
		return ""
	if str(snapshot.get("round_state", "idle")) != "playing":
		return ""
	if int(snapshot.get("rolls_left", 0)) <= 0:
		return ""
	for held_value in snapshot.get("held", []):
		if bool(held_value):
			return ""
	var source_label: String = ""
	var special_rule: Dictionary = snapshot.get("special_round_rule", {})
	if str(special_rule.get("effect_kind", "")) == "must_hold_one_to_reroll":
		source_label = str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
	else:
		for curse_data in snapshot.get("curses", []):
			if curse_data is Dictionary and (str(curse_data.get("effect_kind", "")) == "must_hold_one_to_reroll" or str(curse_data.get("id", "")) == "pit_boss_grip"):
				source_label = str(curse_data.get("label", Localization.text("common.curse", "Curse")))
				break
	if source_label == "":
		return ""
	return Localization.textf("ui.actions.roll.tooltip.require_hold", {
		"label": source_label
	}, "{label}: garde au moins 1 de avant de relancer.")
