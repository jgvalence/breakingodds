class_name ShopPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _shop_intro_label: Label
var _prompt_label: Label
var _economy_row: HBoxContainer
var _gold_balance_label: Label
var _vip_balance_label: Label
var _hover_info_panel: PanelContainer
var _hover_info_title: Label
var _hover_info_body: Label
var _empty_label: Label
var _back_button: Button
var _offer_list: GridContainer
var _meta_offer_heading: Label
var _meta_offer_list: GridContainer
var _vip_offer_heading: Label
var _vip_offer_list: GridContainer
var _target_die_list: VBoxContainer
var _relic_list: VBoxContainer
var _slot_list: VBoxContainer
var _face_list: HFlowContainer
var _value_list: HFlowContainer
var _vip_row: HBoxContainer
var _vip_reroll_button: Button
var _vip_refresh_button: Button
var _footer_row: HBoxContainer
var _reroll_button: Button
var _sell_button: Button
var _leave_button: Button
var _offer_cards: Array[Control] = []
var _was_visible: bool = false
var _last_shop_signature: String = ""
var _last_shop_gold: int = 0
var _previous_offers: Array = []
var _last_stage: String = ""
var _hover_offer_key: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.shop", "Shop"), "gold")
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false

	_shop_intro_label = Label.new()
	_shop_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_shop_intro_label, "body")
	section.add_child(_shop_intro_label)

	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_prompt_label, "small")
	_prompt_label.visible = false
	section.add_child(_prompt_label)

	_economy_row = HBoxContainer.new()
	_economy_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_economy_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	section.add_child(_economy_row)

	_gold_balance_label = Label.new()
	DesignSystem.apply_label_variant(_gold_balance_label, "small")
	_economy_row.add_child(_gold_balance_label)

	_vip_balance_label = Label.new()
	DesignSystem.apply_label_variant(_vip_balance_label, "small")
	_economy_row.add_child(_vip_balance_label)

	_hover_info_panel = PanelContainer.new()
	_hover_info_panel.visible = false
	_hover_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hover_info_panel.custom_minimum_size = Vector2(0, 126)
	DesignSystem.apply_panel_variant(_hover_info_panel, "inset")
	section.add_child(_hover_info_panel)

	var hover_margin := MarginContainer.new()
	hover_margin.add_theme_constant_override("margin_left", 12)
	hover_margin.add_theme_constant_override("margin_top", 10)
	hover_margin.add_theme_constant_override("margin_right", 12)
	hover_margin.add_theme_constant_override("margin_bottom", 10)
	_hover_info_panel.add_child(hover_margin)

	var hover_box := VBoxContainer.new()
	hover_box.add_theme_constant_override("separation", 3)
	hover_margin.add_child(hover_box)

	_hover_info_title = Label.new()
	DesignSystem.apply_label_variant(_hover_info_title, "small")
	hover_box.add_child(_hover_info_title)

	_hover_info_body = Label.new()
	_hover_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_hover_info_body, "small")
	_hover_info_body.modulate = DesignSystem.get_color("text", Color.WHITE)
	hover_box.add_child(_hover_info_body)

	_empty_label = Label.new()
	_empty_label.visible = false
	_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_empty_label, "small")
	section.add_child(_empty_label)

	_back_button = Button.new()
	_back_button.visible = false
	_back_button.custom_minimum_size = Vector2(0, 42)
	DesignSystem.apply_button_variant(_back_button, "menu_secondary")
	_back_button.pressed.connect(_on_back_pressed)
	section.add_child(_back_button)

	_offer_list = GridContainer.new()
	_offer_list.columns = 4
	_offer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offer_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 10))
	_offer_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 10))
	section.add_child(_offer_list)

	_meta_offer_heading = Label.new()
	_meta_offer_heading.visible = false
	DesignSystem.apply_label_variant(_meta_offer_heading, "small")
	section.add_child(_meta_offer_heading)

	_meta_offer_list = GridContainer.new()
	_meta_offer_list.columns = 2
	_meta_offer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_meta_offer_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 10))
	_meta_offer_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 10))
	_meta_offer_list.visible = false
	section.add_child(_meta_offer_list)

	_vip_offer_heading = Label.new()
	_vip_offer_heading.visible = false
	DesignSystem.apply_label_variant(_vip_offer_heading, "small")
	section.add_child(_vip_offer_heading)

	_vip_offer_list = GridContainer.new()
	_vip_offer_list.columns = 2
	_vip_offer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vip_offer_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 10))
	_vip_offer_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 10))
	_vip_offer_list.visible = false
	section.add_child(_vip_offer_list)

	_target_die_list = VBoxContainer.new()
	_target_die_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	_target_die_list.visible = false
	section.add_child(_target_die_list)

	_relic_list = VBoxContainer.new()
	_relic_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	_relic_list.visible = false
	section.add_child(_relic_list)

	_slot_list = VBoxContainer.new()
	_slot_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	_slot_list.visible = false
	section.add_child(_slot_list)

	_face_list = HFlowContainer.new()
	_face_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 8))
	_face_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 8))
	_face_list.visible = false
	section.add_child(_face_list)

	_value_list = HFlowContainer.new()
	_value_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 8))
	_value_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 8))
	_value_list.visible = false
	section.add_child(_value_list)

	_vip_row = HBoxContainer.new()
	_vip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vip_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	_vip_row.visible = false
	section.add_child(_vip_row)

	_vip_reroll_button = Button.new()
	_vip_reroll_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vip_reroll_button.custom_minimum_size = Vector2(0, 44)
	DesignSystem.apply_button_variant(_vip_reroll_button, "menu_secondary")
	_vip_reroll_button.pressed.connect(_on_vip_reroll_pressed)
	_vip_row.add_child(_vip_reroll_button)

	_vip_refresh_button = Button.new()
	_vip_refresh_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vip_refresh_button.custom_minimum_size = Vector2(0, 44)
	DesignSystem.apply_button_variant(_vip_refresh_button, "menu_secondary")
	_vip_refresh_button.pressed.connect(_on_vip_refresh_pressed)
	_vip_row.add_child(_vip_refresh_button)

	_footer_row = HBoxContainer.new()
	_footer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	section.add_child(_footer_row)

	_reroll_button = Button.new()
	_reroll_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reroll_button.custom_minimum_size = Vector2(0, 52)
	DesignSystem.apply_button_variant(_reroll_button, "menu_primary")
	_reroll_button.pressed.connect(_on_reroll_pressed)
	_footer_row.add_child(_reroll_button)

	_sell_button = Button.new()
	_sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_button.custom_minimum_size = Vector2(0, 52)
	DesignSystem.apply_button_variant(_sell_button, "menu_secondary")
	_sell_button.pressed.connect(_on_sell_pressed)
	_footer_row.add_child(_sell_button)

	_leave_button = Button.new()
	_leave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leave_button.custom_minimum_size = Vector2(0, 52)
	_leave_button.text = Localization.text("ui.actions.leave_shop", "Leave Shop")
	DesignSystem.apply_button_variant(_leave_button, "menu_secondary")
	_leave_button.pressed.connect(_on_leave_pressed)
	_footer_row.add_child(_leave_button)

func update(snapshot: Dictionary) -> void:
	var run_status: String = str(snapshot.get("run_status", "idle"))
	var round_state: String = str(snapshot.get("round_state", "idle"))
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var shop_offers: Array = snapshot.get("shop_offers", [])
	var shop_main_offers: Array = snapshot.get("shop_main_offers", shop_offers)
	var shop_meta_offers: Array = snapshot.get("shop_meta_offers", [])
	var shop_vip_offers: Array = snapshot.get("shop_vip_offers", [])
	var selection_pending: bool = bool(snapshot.get("shop_selection_pending", false))
	var pending_stage: String = str(snapshot.get("shop_pending_stage", "idle"))
	var pending_offer: Dictionary = snapshot.get("shop_pending_offer", {})
	var selected_die: Dictionary = snapshot.get("shop_pending_selected_die", {})
	var selected_face: Dictionary = snapshot.get("shop_pending_selected_face", {})
	var value_options: Array = snapshot.get("shop_value_options", [])
	var target_dice: Array = snapshot.get("shop_target_dice", [])
	var target_relics: Array = snapshot.get("shop_target_relics", [])
	var target_slots: Array = snapshot.get("shop_target_slots", [])
	var shop_open: bool = round_state == "shop" and current_room_kind == "shop"
	var can_reroll_shop: bool = bool(snapshot.get("can_reroll_shop", false))
	var can_reroll_shop_with_vip: bool = bool(snapshot.get("can_reroll_shop_with_vip", false))
	var can_refresh_shop_meta_with_vip: bool = bool(snapshot.get("can_refresh_shop_meta_with_vip", false))
	var can_sell_shop_relics: bool = bool(snapshot.get("can_sell_shop_relics", false))
	var reroll_cost: int = int(snapshot.get("shop_reroll_cost", 0))
	var vip_reroll_cost: int = int(snapshot.get("shop_vip_reroll_cost", 1))
	var vip_refresh_cost: int = int(snapshot.get("shop_vip_meta_refresh_cost", 1))
	var gold: int = int(snapshot.get("gold", 0))
	var vip_tokens: int = int(snapshot.get("vip_tokens", 0))

	if _root_panel != null:
		_root_panel.visible = shop_open
	if not shop_open:
		_was_visible = false
		_last_stage = ""
		_clear_offer_hover()
		return
	if selection_pending:
		_clear_offer_hover()

	var stage: String = pending_stage if selection_pending else "offers"
	_shop_intro_label.text = _build_intro(selection_pending, pending_offer)
	_shop_intro_label.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	_shop_intro_label.visible = selection_pending
	_prompt_label.visible = selection_pending
	_prompt_label.text = _build_prompt(stage, pending_offer, selected_die, selected_face)
	_economy_row.visible = shop_open
	_gold_balance_label.text = Localization.textf("ui.shop.balance.gold", {
		"gold": gold
	}, "Or {gold}")
	_gold_balance_label.modulate = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	_vip_balance_label.text = Localization.textf("ui.shop.balance.vip", {
		"vip": vip_tokens
	}, "VIP {vip}")
	_vip_balance_label.modulate = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	_hover_info_panel.visible = not selection_pending
	if not selection_pending and _hover_offer_key == "":
		_set_default_hover_info()
	_empty_label.visible = false
	_back_button.visible = selection_pending
	_back_button.text = Localization.text("ui.shop.action.back", "Back to Offers")

	_offer_list.visible = not selection_pending
	_meta_offer_heading.visible = not selection_pending and not shop_meta_offers.is_empty()
	_meta_offer_heading.text = Localization.text("ui.shop.meta_section", "Upgrades boutique")
	_meta_offer_list.visible = not selection_pending and not shop_meta_offers.is_empty()
	_vip_offer_heading.visible = not selection_pending and not shop_vip_offers.is_empty()
	_vip_offer_heading.text = Localization.text("ui.shop.vip_section", "Offres VIP")
	_vip_offer_list.visible = not selection_pending and not shop_vip_offers.is_empty()
	_target_die_list.visible = selection_pending and stage == "die"
	_relic_list.visible = selection_pending and stage == "relic"
	_slot_list.visible = selection_pending and stage == "slot"
	_face_list.visible = selection_pending and stage == "face"
	_value_list.visible = selection_pending and stage == "value"
	_vip_row.visible = not selection_pending and shop_open and (can_reroll_shop_with_vip or can_refresh_shop_meta_with_vip)

	_rebuild_offer_cards(_offer_list, shop_main_offers, run_status, shop_open, selection_pending, 3)
	_rebuild_offer_cards(_meta_offer_list, shop_meta_offers, run_status, shop_open, selection_pending, 2)
	_rebuild_offer_cards(_vip_offer_list, shop_vip_offers, run_status, shop_open, selection_pending, 2)
	_rebuild_target_die_cards(target_dice, run_status, shop_open, selection_pending, pending_offer)
	_rebuild_relic_cards(target_relics, run_status, shop_open, selection_pending, pending_offer)
	_rebuild_slot_cards(target_slots, run_status, shop_open, selection_pending, pending_offer)
	_rebuild_face_cards(selected_die, run_status, shop_open, selection_pending, pending_offer)
	_rebuild_value_cards(value_options, selected_face, run_status, shop_open, selection_pending, pending_offer)

	if _target_die_list.visible and target_dice.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.die", "No valid die is available for this upgrade.")
	elif _relic_list.visible and target_relics.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.relic_upgrade", "No owned charm can take that premium finish right now.") if _is_relic_edition_offer(str(pending_offer.get("kind", ""))) else Localization.text("ui.shop.empty.relic", "No charm can be sold right now.")
	elif _slot_list.visible and target_slots.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.slot", "No score line can be rewritten right now.")
	elif _face_list.visible and not _has_face_options(selected_die, pending_offer):
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.face", "No editable face is available on that die.")
	elif _value_list.visible and value_options.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.value", "No valid value is available for that face.")

	_leave_button.text = Localization.text("ui.actions.leave_shop", "Leave Shop")
	DesignSystem.apply_button_variant(_leave_button, "menu_secondary")
	_leave_button.disabled = run_status != "active" or not shop_open
	_reroll_button.visible = not selection_pending
	_reroll_button.text = Localization.textf("ui.shop.action.reroll", {
		"cost": reroll_cost
	}, "Reroll {cost}G")
	DesignSystem.apply_button_variant(_reroll_button, "menu_primary")
	_reroll_button.disabled = run_status != "active" or not shop_open or not can_reroll_shop
	_sell_button.visible = not selection_pending and can_sell_shop_relics
	_sell_button.text = Localization.text("ui.shop.action.sell_relics", "Sell a Charm")
	DesignSystem.apply_button_variant(_sell_button, "menu_secondary")
	_sell_button.disabled = run_status != "active" or not shop_open or not can_sell_shop_relics
	_vip_reroll_button.visible = can_reroll_shop_with_vip
	_vip_reroll_button.text = Localization.textf("ui.shop.action.reroll_vip", {
		"cost": vip_reroll_cost
	}, "Reroll {cost} VIP")
	_vip_reroll_button.disabled = run_status != "active" or not shop_open or not can_reroll_shop_with_vip
	_vip_refresh_button.visible = can_refresh_shop_meta_with_vip
	_vip_refresh_button.text = Localization.textf("ui.shop.action.refresh_meta_vip", {
		"cost": vip_refresh_cost
	}, "Refresh upgrades {cost} VIP")
	_vip_refresh_button.disabled = run_status != "active" or not shop_open or not can_refresh_shop_meta_with_vip

	var pending_offer_id: String = str(pending_offer.get("id", ""))
	var selected_die_id: String = str(selected_die.get("id", ""))
	var current_signature: String = JSON.stringify(shop_main_offers) + "|" + JSON.stringify(shop_meta_offers) + "|" + JSON.stringify(shop_vip_offers) + "|" + str(vip_tokens) + "|" + str(selection_pending) + "|" + stage + "|" + pending_offer_id + "|" + selected_die_id + "|" + JSON.stringify(selected_face) + "|" + JSON.stringify(value_options)
	if not _was_visible:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.18)
	elif stage != _last_stage:
		DesignSystem.play_flash(_root_panel, Color(1.0, 0.93, 0.6, 1.0), 0.22)
	match stage:
		"offers":
			if _last_shop_signature != current_signature:
				DesignSystem.play_staggered_reveal(_offer_list, 0.0, 0.03)
				if _meta_offer_list.visible:
					DesignSystem.play_staggered_reveal(_meta_offer_list, 0.0, 0.03)
				if _vip_offer_list.visible:
					DesignSystem.play_staggered_reveal(_vip_offer_list, 0.0, 0.03)
		"die":
			DesignSystem.play_staggered_reveal(_target_die_list, 0.0, 0.03)
		"relic":
			DesignSystem.play_staggered_reveal(_relic_list, 0.0, 0.03)
		"face":
			DesignSystem.play_staggered_reveal(_face_list, 0.0, 0.03)
		"value":
			DesignSystem.play_staggered_reveal(_value_list, 0.0, 0.03)
	if int(snapshot.get("gold", 0)) < _last_shop_gold:
		DesignSystem.play_flash(_root_panel, Color(1.0, 0.93, 0.6, 1.0), 0.26)
	_was_visible = true
	_last_stage = stage
	_last_shop_signature = current_signature
	_last_shop_gold = int(snapshot.get("gold", 0))
	_previous_offers = shop_offers.duplicate(true)

func _build_intro(selection_pending: bool, pending_offer: Dictionary) -> String:
	if not selection_pending:
		return Localization.text("ui.shop.open", "Three offers. Buy one, shape the bag, or reroll the market.")
	var pending_kind: String = str(pending_offer.get("kind", ""))
	if pending_kind == "remove_standard":
		return Localization.textf("ui.shop.purge_pick", {
		"cost": int(pending_offer.get("cost", 0))
	}, "Choose exactly which die to purge for {cost}G.")
	if pending_kind == "sell_relic":
		return str(pending_offer.get("description", Localization.text("ui.shop.sell_relic_intro", "Choose one charm to liquidate.")))
	if pending_kind == "buy_relic":
		return Localization.textf("ui.shop.replace_relic_intro", {
			"label": str(pending_offer.get("label", Localization.text("common.relic", "Relic")))
		}, "{label} is waiting. Choose one owned charm to replace.")
	return str(pending_offer.get("description", Localization.text("ui.shop.open", "Three offers. Buy one, shape the bag, or reroll the market.")))

func _build_prompt(stage: String, pending_offer: Dictionary, selected_die: Dictionary, selected_face: Dictionary) -> String:
	var pending_label: String = str(pending_offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer")))
	var pending_kind: String = str(pending_offer.get("kind", ""))
	match stage:
		"die":
			match pending_kind:
				"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "remove_standard", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic":
					return Localization.textf("ui.shop.prompt.die", {
						"label": pending_label
					}, "{label}: choose one die from the bag.")
		"relic":
			return Localization.textf("ui.shop.prompt.relic", {
				"label": pending_label
			}, "{label}: choose one owned charm.")
		"slot":
			return Localization.textf("ui.shop.prompt.slot", {
				"label": pending_label
			}, "{label}: choose one score line to rewrite.")
		"face":
			var selected_label: String = str(selected_die.get("label", Localization.text("common.die", "Die")))
			if pending_kind == "upgrade_face_shift":
				return Localization.textf("ui.shop.prompt.face_shift", {
					"label": pending_label,
					"die": selected_label
				}, "{label}: choose one face on {die} to polish.")
			if pending_kind == "upgrade_face_to_six":
				return Localization.textf("ui.shop.prompt.face_to_six", {
					"label": pending_label,
					"die": selected_label
				}, "{label}: choose one face on {die} to rewrite to 6.")
			if pending_kind == "upgrade_face_set":
				return Localization.textf("ui.shop.prompt.face_set", {
					"label": pending_label,
					"die": selected_label
				}, "{label}: choose one face on {die} to rewrite.")
			return Localization.textf("ui.shop.prompt.face_plus_one", {
				"label": pending_label,
				"die": selected_label
			}, "{label}: choose one face on {die} to raise by +1.")
		"value":
			var value_selected_label: String = str(selected_die.get("label", Localization.text("common.die", "Die")))
			var face_number: int = int(selected_face.get("face_number", 0))
			if pending_kind == "upgrade_face_set":
				return Localization.textf("ui.shop.prompt.value_set", {
					"label": pending_label,
					"die": value_selected_label,
					"face": face_number
				}, "{label}: choose the new value for {die} face {face}.")
			if pending_kind == "upgrade_face_shift":
				return Localization.textf("ui.shop.prompt.value_shift", {
					"label": pending_label,
					"die": value_selected_label,
					"face": face_number
				}, "{label}: choose whether {die} face {face} goes up or down.")
			return Localization.textf("ui.shop.prompt.value_plus_one", {
				"label": pending_label,
				"die": value_selected_label,
				"face": face_number
			}, "{label}: confirm the polish on {die} face {face}.")
	return ""

func _rebuild_offer_cards(container: GridContainer, shop_offers: Array, run_status: String, shop_open: bool, selection_pending: bool, max_columns: int = 3) -> void:
	_clear_children(container)
	if selection_pending:
		return
	_hover_offer_key = ""
	_set_default_hover_info()
	container.columns = _offer_grid_columns(shop_offers.size(), max_columns)
	for index in range(shop_offers.size()):
		var offer = shop_offers[index]
		if not (offer is Dictionary):
			continue
		var card := _build_offer_card(offer, index, run_status, shop_open)
		container.add_child(card)

func _build_offer_card(offer: Dictionary, index: int, run_status: String, shop_open: bool) -> Control:
	var kind: String = str(offer.get("kind", ""))
	var sold: bool = bool(offer.get("sold", false))
	var can_buy: bool = bool(offer.get("can_buy", false))
	var offer_index: int = int(offer.get("offer_index", index))
	var accent_color: Color = _offer_display_color(kind, sold, can_buy)
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(168, 186)
	button.text = ""
	button.clip_contents = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if run_status == "active" and shop_open and can_buy and not sold else Control.CURSOR_ARROW
	_apply_offer_tile_style(button, kind, sold, can_buy)
	button.pressed.connect(_on_shop_offer_pressed.bind(offer_index))
	button.mouse_entered.connect(_on_offer_mouse_entered.bind(offer, sold, can_buy))
	button.mouse_exited.connect(_on_offer_mouse_exited)
	DesignSystem.bind_hover_lift(button, button, 1.025)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	button.add_child(margin)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	box.add_child(top_row)

	var prefix := Label.new()
	prefix.text = _offer_prefix(kind)
	prefix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_label_variant(prefix, "small")
	prefix.modulate = accent_color
	top_row.add_child(prefix)

	var rarity_badge := _build_offer_rarity_badge(offer)
	if rarity_badge != null:
		top_row.add_child(rarity_badge)

	var glyph_wrap := CenterContainer.new()
	glyph_wrap.custom_minimum_size = Vector2(0, 64)
	box.add_child(glyph_wrap)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = _offer_glyph(kind)
	if kind == "buy_relic":
		glyph.relic_art_key = str(offer.get("relic", {}).get("id", ""))
	glyph.custom_minimum_size = Vector2(54, 54)
	glyph.size = Vector2(54, 54)
	glyph.accent_color = accent_color
	glyph.line_color = accent_color
	glyph_wrap.add_child(glyph)

	var title_row := HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_theme_constant_override("separation", 8)
	box.add_child(title_row)

	var title := Label.new()
	title.text = str(offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer")))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.clip_text = true
	title.custom_minimum_size = Vector2(0, 32)
	DesignSystem.apply_label_variant(title, "body")
	title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF")) if sold or not can_buy else DesignSystem.get_color("text", Color.WHITE)
	title_row.add_child(title)

	var price_badge := DesignSystem.build_badge(_offer_price_text(offer), _offer_price_variant(offer, sold, can_buy), "small")
	title_row.add_child(price_badge)

	var meta_text: String = _offer_meta_line(offer)
	if meta_text != "":
		var meta := Label.new()
		meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		meta.custom_minimum_size = Vector2(0, 16)
		meta.autowrap_mode = TextServer.AUTOWRAP_OFF
		meta.text = meta_text
		DesignSystem.apply_label_variant(meta, "small")
		meta.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
		box.add_child(meta)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var footer := VBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 4)
	box.add_child(footer)

	var state_text: String = _offer_state_text(sold, can_buy)
	if state_text != "":
		var status := Label.new()
		status.text = state_text
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		DesignSystem.apply_label_variant(status, "small")
		status.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
		footer.add_child(status)

	_set_mouse_ignore_recursive(margin)
	return button

func _rebuild_target_die_cards(target_dice: Array, run_status: String, shop_open: bool, selection_pending: bool, pending_offer: Dictionary) -> void:
	_clear_children(_target_die_list)
	if not selection_pending or not _target_die_list.visible:
		return
	for die_data in target_dice:
		if not (die_data is Dictionary):
			continue
		_target_die_list.add_child(_build_target_die_card(die_data, run_status, shop_open, pending_offer))

func _build_target_die_card(die_data: Dictionary, run_status: String, shop_open: bool, pending_offer: Dictionary) -> Control:
	var die_id: String = str(die_data.get("id", ""))
	var pending_kind: String = str(pending_offer.get("kind", ""))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 94)
	DesignSystem.apply_panel_variant(panel, "danger" if pending_kind == "remove_standard" else ("table" if str(die_data.get("type", "standard")) == "standard" else "accent"))

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("card", 16))
	margin.add_child(row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "purge" if pending_kind == "remove_standard" else "die"
	glyph.accent_color = _offer_color(pending_kind)
	glyph.line_color = _offer_color(pending_kind)
	row.add_child(glyph)

	row.add_child(DesignSystem.build_badge(_format_die_zone(str(die_data.get("zone", "bag"))), "gold", "small"))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := Label.new()
	title.text = _build_die_label(die_data)
	DesignSystem.apply_label_variant(title, "body")
	info.add_child(title)

	var faces := Label.new()
	faces.text = _format_faces(die_data.get("faces", []))
	DesignSystem.apply_label_variant(faces, "small")
	info.add_child(faces)

	var button := Button.new()
	button.custom_minimum_size = Vector2(150, 0)
	button.text = _target_die_button_text(pending_kind)
	button.disabled = run_status != "active" or not shop_open
	DesignSystem.apply_button_variant(button, "danger" if pending_kind == "remove_standard" else "menu_secondary")
	button.pressed.connect(_on_target_die_pressed.bind(die_id))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	row.add_child(button)
	return panel

func _rebuild_relic_cards(target_relics: Array, run_status: String, shop_open: bool, selection_pending: bool, pending_offer: Dictionary) -> void:
	_clear_children(_relic_list)
	if not selection_pending or not _relic_list.visible:
		return
	for relic_data in target_relics:
		if not (relic_data is Dictionary):
			continue
		_relic_list.add_child(_build_relic_card(relic_data, run_status, shop_open, pending_offer))

func _build_relic_card(relic_data: Dictionary, run_status: String, shop_open: bool, pending_offer: Dictionary) -> Control:
	var relic_id: String = str(relic_data.get("id", ""))
	var pending_kind: String = str(pending_offer.get("kind", "sell_relic"))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 98)
	DesignSystem.apply_panel_variant(panel, "accent" if _is_relic_edition_offer(pending_kind) else "gold")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("card", 14))
	margin.add_child(row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "relic"
	glyph.relic_art_key = relic_id
	glyph.accent_color = _offer_color("buy_relic")
	glyph.line_color = _offer_color("buy_relic")
	row.add_child(glyph)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := Label.new()
	title.text = str(relic_data.get("label", Localization.text("common.relic", "Relic")))
	DesignSystem.apply_label_variant(title, "body")
	info.add_child(title)

	var description := Label.new()
	description.text = str(relic_data.get("description", ""))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(description, "small")
	info.add_child(description)

	if pending_kind == "buy_relic":
		info.add_child(DesignSystem.build_badge(Localization.textf("ui.shop.relic_replace_value", {
			"label": str(pending_offer.get("label", Localization.text("common.relic", "Relic")))
		}, "Contre {label}"), "gold", "small"))
	elif _is_relic_edition_offer(pending_kind):
		info.add_child(DesignSystem.build_badge(Localization.textf("ui.shop.relic_edition_value", {
			"edition": _edition_label(str(pending_offer.get("edition_kind", "")))
		}, "{edition}"), "accent", "small"))
	else:
		info.add_child(DesignSystem.build_badge(Localization.textf("ui.shop.relic_sale_value", {
			"gold": int(relic_data.get("sale_gold", 0))
		}, "+{gold}G"), "gold", "small"))

	var button := Button.new()
	button.custom_minimum_size = Vector2(132, 0)
	if pending_kind == "buy_relic":
		button.text = Localization.text("ui.shop.action.replace_relic", "Replace This Charm")
	elif _is_relic_edition_offer(pending_kind):
		button.text = Localization.text("ui.shop.action.apply_edition", "Apply Finish")
	else:
		button.text = Localization.text("ui.shop.action.sell_relic", "Sell This Charm")
	button.disabled = run_status != "active" or not shop_open
	DesignSystem.apply_button_variant(button, "menu_primary" if pending_kind == "buy_relic" or _is_relic_edition_offer(pending_kind) else "menu_secondary")
	button.pressed.connect(_on_relic_pressed.bind(relic_id))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	row.add_child(button)
	return panel

func _rebuild_slot_cards(target_slots: Array, run_status: String, shop_open: bool, selection_pending: bool, pending_offer: Dictionary) -> void:
	_clear_children(_slot_list)
	if not selection_pending or not _slot_list.visible:
		return
	for slot_data in target_slots:
		if not (slot_data is Dictionary):
			continue
		_slot_list.add_child(_build_slot_card(slot_data, run_status, shop_open, pending_offer))

func _build_slot_card(slot_data: Dictionary, run_status: String, shop_open: bool, pending_offer: Dictionary) -> Control:
	var slot_id: String = str(slot_data.get("slot_id", ""))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 96)
	DesignSystem.apply_panel_variant(panel, "table")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("card", 14))
	margin.add_child(row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "shop"
	glyph.accent_color = _offer_color(str(pending_offer.get("kind", "")))
	glyph.line_color = _offer_color(str(pending_offer.get("kind", "")))
	row.add_child(glyph)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)

	var title := Label.new()
	title.text = str(slot_data.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	DesignSystem.apply_label_variant(title, "body")
	info.add_child(title)

	var detail := Label.new()
	detail.text = Localization.textf("ui.shop.slot_replace_detail", {
		"label": str(pending_offer.get("new_category_label", pending_offer.get("label", Localization.text("ui.section.categories", "Score Sheet"))))
	}, "Devient {label}")
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(detail, "small")
	info.add_child(detail)

	var button := Button.new()
	button.custom_minimum_size = Vector2(132, 0)
	button.text = Localization.text("ui.shop.action.select_slot", "Rewrite This Line")
	button.disabled = run_status != "active" or not shop_open
	DesignSystem.apply_button_variant(button, "menu_primary")
	button.pressed.connect(_on_slot_pressed.bind(slot_id))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	row.add_child(button)
	return panel

func _rebuild_face_cards(selected_die: Dictionary, run_status: String, shop_open: bool, selection_pending: bool, pending_offer: Dictionary) -> void:
	_clear_children(_face_list)
	if not selection_pending or not _face_list.visible:
		return
	var faces: Array = selected_die.get("faces", [])
	for index in range(faces.size()):
		_face_list.add_child(_build_face_card(index, int(faces[index]), run_status, shop_open, pending_offer))

func _build_face_card(index: int, value: int, run_status: String, shop_open: bool, pending_offer: Dictionary) -> Control:
	var pending_kind: String = str(pending_offer.get("kind", ""))
	var options: Array = _build_face_value_options(value, pending_offer)
	var is_editable: bool = _has_valid_face_value_option(options)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(160, 88)
	DesignSystem.apply_panel_variant(panel, "gold" if is_editable else "inset")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "die"
	glyph.accent_color = _offer_color(pending_kind)
	glyph.line_color = _offer_color(pending_kind)
	box.add_child(glyph)

	var title := Label.new()
	title.text = _build_face_option_text(index, value, options)
	DesignSystem.apply_label_variant(title, "body")
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	var button := Button.new()
	button.text = _face_button_text(pending_kind)
	button.custom_minimum_size = Vector2(0, 38)
	button.disabled = run_status != "active" or not shop_open or not is_editable
	DesignSystem.apply_button_variant(button, "menu_primary" if is_editable else "quiet")
	button.pressed.connect(_on_face_pressed.bind(index))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	box.add_child(button)
	return panel

func _rebuild_value_cards(value_options: Array, selected_face: Dictionary, run_status: String, shop_open: bool, selection_pending: bool, pending_offer: Dictionary) -> void:
	_clear_children(_value_list)
	if not selection_pending or not _value_list.visible:
		return
	for index in range(value_options.size()):
		var option = value_options[index]
		if option is not Dictionary:
			continue
		_value_list.add_child(_build_value_card(option, index, selected_face, run_status, shop_open, pending_offer))

func _build_value_card(option: Dictionary, index: int, selected_face: Dictionary, run_status: String, shop_open: bool, pending_offer: Dictionary) -> Control:
	var pending_kind: String = str(pending_offer.get("kind", ""))
	var is_valid: bool = bool(option.get("valid", false))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(160, 96)
	DesignSystem.apply_panel_variant(panel, "gold" if is_valid else "inset")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = _offer_glyph(pending_kind)
	glyph.accent_color = _offer_color(pending_kind)
	glyph.line_color = _offer_color(pending_kind)
	box.add_child(glyph)

	var title := Label.new()
	title.text = _build_value_option_label(option, pending_kind)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(title, "body")
	box.add_child(title)

	var detail := Label.new()
	detail.text = Localization.textf("ui.shop.value_option.detail", {
		"previous": int(selected_face.get("previous_value", 0)),
		"value": int(option.get("value", selected_face.get("previous_value", 0)))
	}, "{previous} -> {value}")
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(detail, "small")
	detail.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	box.add_child(detail)

	var button := Button.new()
	button.text = Localization.text("ui.shop.action.select_value", "Choose Value")
	button.custom_minimum_size = Vector2(0, 38)
	button.disabled = run_status != "active" or not shop_open or not is_valid
	DesignSystem.apply_button_variant(button, "menu_primary" if is_valid else "quiet")
	button.pressed.connect(_on_value_pressed.bind(index))
	DesignSystem.bind_hover_lift(button, panel, 1.01)
	box.add_child(button)
	return panel

func _offer_prefix(kind: String) -> String:
	var prefix_key: String = "ui.shop.offer_prefix.offer"
	match kind:
		"buy_die":
			prefix_key = "ui.shop.offer_prefix.die"
		"buy_relic":
			prefix_key = "ui.shop.offer_prefix.relic"
		"remove_standard":
			prefix_key = "ui.shop.offer_prefix.purge"
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias", "upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic", "upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight", "grant_temp_relic_house_loaner":
			prefix_key = "ui.shop.offer_prefix.upgrade"
	return Localization.text(prefix_key, "Offer")

func _offer_variant(kind: String, sold: bool, can_buy: bool) -> String:
	if sold:
		return "inset"
	if not can_buy:
		return "default"
	match kind:
		"buy_relic":
			return "gold"
		"buy_die":
			return "accent"
		"remove_standard":
			return "danger"
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set":
			return "table"
		"upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
			return "default"
		"upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight":
			return "table"
		"grant_temp_relic_house_loaner":
			return "gold"
		_:
			return "default"

func _offer_glyph(kind: String) -> String:
	match kind:
		"buy_relic":
			return "relic"
		"buy_die":
			return "die"
		"upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic":
			return "relic"
		"grant_temp_relic_house_loaner":
			return "relic"
		"upgrade_face_plus_one":
			return "upgrade_plus"
		"upgrade_face_shift":
			return "upgrade_plus"
		"upgrade_face_to_six":
			return "upgrade_six"
		"upgrade_face_set":
			return "upgrade_six"
		"upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic":
			return "die"
		"upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
			return "shop"
		"upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight":
			return "shop"
		"remove_standard":
			return "purge"
		_:
			return "shop"

func _offer_color(kind: String) -> Color:
	match kind:
		"buy_relic":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"buy_die":
			return DesignSystem.get_color("accent", Color("#7C3AED"))
		"upgrade_relic_gilded":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"upgrade_relic_holo", "upgrade_relic_prismatic":
			return DesignSystem.get_color("accent_soft", Color("#A78BFA"))
		"remove_standard":
			return DesignSystem.get_color("danger", Color("#EF4444"))
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
			return DesignSystem.get_color("accent_soft", Color("#A78BFA"))
		"upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"grant_temp_relic_house_loaner":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		_:
			return DesignSystem.get_color("text", Color.WHITE)

func _offer_button_variant(sold: bool, can_buy: bool) -> String:
	if sold:
		return "locked"
	if not can_buy:
		return "quiet"
	return "menu_primary"

func _offer_button_text(sold: bool, can_buy: bool) -> String:
	if sold:
		return Localization.text("ui.hub.action.completed", "Done")
	if not can_buy:
		return Localization.text("ui.hub.action.locked", "Locked")
	return Localization.text("ui.shop.action.buy", "Buy")

func _offer_grid_columns(offer_count: int, max_columns: int = 3) -> int:
	if offer_count <= 0:
		return 1
	return min(offer_count, max_columns)

func _offer_display_color(kind: String, sold: bool, can_buy: bool) -> Color:
	if sold:
		return DesignSystem.get_color("muted", Color("#9CA3AF"))
	if not can_buy:
		return _offer_color(kind).lerp(DesignSystem.get_color("muted", Color("#9CA3AF")), 0.45)
	return _offer_color(kind)

func _apply_offer_tile_style(button: Button, kind: String, sold: bool, can_buy: bool) -> void:
	var base_variant: String = _offer_variant(kind, sold, can_buy)
	var normal := DesignSystem.create_panel_style(base_variant)
	var hover := DesignSystem.create_panel_style(base_variant)
	var pressed := DesignSystem.create_panel_style(base_variant)
	var disabled := DesignSystem.create_panel_style("inset")
	hover.border_color = hover.border_color.lerp(Color.WHITE, 0.18)
	hover.shadow_size += 2
	pressed.bg_color = pressed.bg_color.lerp(DesignSystem.get_color("shadow", Color("#07070A")), 0.16)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", disabled)

func _build_offer_tooltip(offer: Dictionary, sold: bool, can_buy: bool) -> String:
	var tooltip: String = Localization.textf("ui.shop.offer", {
		"prefix": _offer_prefix(str(offer.get("kind", ""))),
		"label": str(offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer"))),
		"cost": _offer_price_text(offer),
		"description": str(offer.get("description", ""))
	}, "{prefix} | {label} | {cost}\n{description}")
	var state_text: String = _offer_state_text(sold, can_buy)
	if state_text != "":
		tooltip += "\n" + state_text
	return tooltip

func _build_offer_hover_title(offer: Dictionary) -> String:
	return "%s | %s | %s" % [
		_offer_prefix(str(offer.get("kind", ""))),
		str(offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer"))),
		_offer_price_text(offer)
	]

func _build_offer_rarity_badge(offer: Dictionary) -> PanelContainer:
	var rarity: String = _offer_rarity(offer)
	if rarity == "":
		return null
	return DesignSystem.build_badge(_offer_rarity_label(rarity), _offer_rarity_variant(rarity), "small")

func _offer_rarity(offer: Dictionary) -> String:
	var rarity: String = str(offer.get("rarity", ""))
	if rarity != "":
		return rarity
	var cost: int = int(offer.get("cost", 0))
	if cost >= 11:
		return "legendary"
	if cost >= 10:
		return "rare"
	if cost >= 8:
		return "uncommon"
	return "common"

func _offer_rarity_variant(rarity: String) -> String:
	match rarity:
		"legendary":
			return "danger"
		"rare":
			return "gold"
		"uncommon":
			return "accent"
		_:
			return "inset"

func _offer_rarity_label(rarity: String) -> String:
	match rarity:
		"legendary":
			return Localization.text("ui.shop.rarity.legendary", "Legendary")
		"rare":
			return Localization.text("ui.shop.rarity.rare", "Rare")
		"uncommon":
			return Localization.text("ui.shop.rarity.uncommon", "Uncommon")
		_:
			return Localization.text("ui.shop.rarity.common", "Common")

func _build_offer_hover_body(offer: Dictionary, sold: bool, can_buy: bool) -> String:
	var body: String = str(offer.get("description", ""))
	var state_text: String = _offer_state_text(sold, can_buy)
	if state_text != "":
		if body != "":
			body += "\n"
		body += state_text
	return body

func _on_offer_mouse_entered(offer: Dictionary, sold: bool, can_buy: bool) -> void:
	var hover_key: String = str(offer.get("id", "")) + "|" + str(sold) + "|" + str(can_buy)
	_hover_offer_key = hover_key
	if _hover_info_title != null:
		_hover_info_title.text = _build_offer_hover_title(offer)
		_hover_info_title.modulate = _offer_display_color(str(offer.get("kind", "")), sold, can_buy)
	if _hover_info_body != null:
		_hover_info_body.text = _build_offer_hover_body(offer, sold, can_buy)
	if _hover_info_panel != null:
		_hover_info_panel.visible = true

func _on_offer_mouse_exited() -> void:
	_hover_offer_key = ""
	_set_default_hover_info()

func _clear_offer_hover() -> void:
	_hover_offer_key = ""
	if _hover_info_panel != null:
		_hover_info_panel.visible = false
	if _hover_info_title != null:
		_hover_info_title.text = ""
	if _hover_info_body != null:
		_hover_info_body.text = ""

func _set_default_hover_info() -> void:
	if _hover_info_title != null:
		_hover_info_title.text = Localization.text("ui.shop.hover_idle.title", "Infos offre")
		_hover_info_title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	if _hover_info_body != null:
		_hover_info_body.text = Localization.text("ui.shop.hover_idle.body", "Survole une offre pour voir sa description.")
		_hover_info_body.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))

func _offer_meta_line(offer: Dictionary) -> String:
	if str(offer.get("kind", "")) != "buy_die":
		if str(offer.get("kind", "")) == "upgrade_face_plus_one":
			return "+1"
		if str(offer.get("kind", "")) == "upgrade_face_shift":
			return "-1 / +1"
		if str(offer.get("kind", "")) == "upgrade_face_to_six":
			return "->6"
		if str(offer.get("kind", "")) == "upgrade_face_set":
			return _format_inline_values(offer.get("value_options", []))
		if str(offer.get("kind", "")) == "upgrade_shop_offer_bonus":
			return "+1 offre"
		if str(offer.get("kind", "")) == "upgrade_shop_reroll_discount":
			return "-1 reroll"
		if str(offer.get("kind", "")) == "unlock_shop_sell_relics":
			return "vente"
		if str(offer.get("kind", "")) == "upgrade_shop_family_die_bias":
			return "des +"
		if str(offer.get("kind", "")) == "upgrade_shop_family_relic_bias":
			return "charmes +"
		if str(offer.get("kind", "")) == "upgrade_shop_family_upgrade_bias":
			return "services +"
		if str(offer.get("kind", "")) == "upgrade_relic_gilded":
			return Localization.text("ui.edition.gilded", "Gilded")
		if str(offer.get("kind", "")) == "upgrade_relic_holo":
			return Localization.text("ui.edition.holo", "Holo")
		if str(offer.get("kind", "")) == "upgrade_relic_prismatic":
			return Localization.text("ui.edition.prismatic", "Prismatic")
		if str(offer.get("kind", "")) == "upgrade_die_foil":
			return Localization.text("ui.edition.foil", "Foil")
		if str(offer.get("kind", "")) == "upgrade_die_holo":
			return Localization.text("ui.edition.holo", "Holo")
		if str(offer.get("kind", "")) == "upgrade_die_prismatic":
			return Localization.text("ui.edition.prismatic", "Prismatic")
		if str(offer.get("kind", "")) == "upgrade_sheet_three_of_a_kind":
			return Localization.text("category.three_of_a_kind.label", "Brelan")
		if str(offer.get("kind", "")) == "upgrade_sheet_four_of_a_kind":
			return Localization.text("category.four_of_a_kind.label", "Carre")
		if str(offer.get("kind", "")) == "upgrade_sheet_full_house":
			return Localization.text("category.full_house.label", "Full House")
		if str(offer.get("kind", "")) == "upgrade_sheet_sequence_of_five":
			return Localization.text("category.sequence_of_five.label", "Suite de 5")
		if str(offer.get("kind", "")) == "upgrade_sheet_five_of_a_kind":
			return Localization.text("category.five_of_a_kind.label", "Cinq identiques")
		if str(offer.get("kind", "")) == "upgrade_sheet_low_chance":
			return Localization.text("category.low_chance.label", "Chance basse")
		if str(offer.get("kind", "")) == "upgrade_sheet_dirty_straight":
			return Localization.text("category.dirty_straight.label", "Suite sale")
		if str(offer.get("kind", "")) == "grant_temp_relic_house_loaner":
			return "2 manches"
		return ""
	var die_data: Dictionary = offer.get("die", {})
	return _format_faces(die_data.get("faces", []))

func _offer_price_text(offer: Dictionary) -> String:
	var cost: int = int(offer.get("cost", 0))
	if str(offer.get("currency", "gold")) == "vip":
		return Localization.textf("ui.shop.price.vip", {
			"cost": cost
		}, "{cost} VIP")
	return Localization.textf("ui.shop.price.gold", {
		"cost": cost
	}, "{cost}G")

func _offer_price_variant(offer: Dictionary, sold: bool, can_buy: bool) -> String:
	if sold or not can_buy:
		return "inset"
	if str(offer.get("currency", "gold")) == "vip":
		return "accent"
	return "gold"

func _offer_state_text(sold: bool, can_buy: bool) -> String:
	if sold:
		return Localization.text("ui.hub.action.completed", "Done")
	if not can_buy:
		return Localization.text("ui.hub.action.locked", "Locked")
	return ""

func _find_purchased_offer_index(shop_offers: Array) -> int:
	var limit: int = min(shop_offers.size(), _offer_cards.size())
	for index in range(limit):
		var offer = shop_offers[index]
		if not (offer is Dictionary):
			continue
		if bool(offer.get("sold", false)) and not _offer_was_sold(index):
			return index
	return -1

func _offer_was_sold(index: int) -> bool:
	if index < 0 or index >= _previous_offers.size():
		return false
	var offer = _previous_offers[index]
	if not (offer is Dictionary):
		return false
	return bool(offer.get("sold", false))

func _build_die_label(die_data: Dictionary) -> String:
	var label: String = str(die_data.get("label", Localization.text("common.standard_die", "Standard")))
	if bool(die_data.get("is_modified", false)):
		return Localization.textf("ui.bag.modified_standard", {
			"label": label
		}, "{label} *")
	return label

func _target_die_button_text(pending_kind: String) -> String:
	if pending_kind == "remove_standard":
		return Localization.text("ui.shop.action.purge", "Purge This Die")
	if pending_kind in ["upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic"]:
		return Localization.text("ui.shop.action.apply_edition", "Apply Finish")
	return Localization.text("ui.shop.action.select_die", "Select This Die")

func _is_relic_edition_offer(kind: String) -> bool:
	return kind in ["upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic"]

func _edition_label(edition_kind: String) -> String:
	match edition_kind:
		"gilded":
			return Localization.text("ui.edition.gilded", "Gilded")
		"foil":
			return Localization.text("ui.edition.foil", "Foil")
		"holo":
			return Localization.text("ui.edition.holo", "Holo")
		"prismatic":
			return Localization.text("ui.edition.prismatic", "Prismatic")
		_:
			return edition_kind.capitalize()

func _face_button_text(pending_kind: String) -> String:
	if pending_kind == "upgrade_face_to_six":
		return Localization.text("ui.shop.action.select_face_to_six", "Rewrite to 6")
	if pending_kind == "upgrade_face_set":
		return Localization.text("ui.shop.action.select_face_set", "Choose Face")
	if pending_kind == "upgrade_face_shift":
		return Localization.text("ui.shop.action.select_face_shift", "Polish This Face")
	return Localization.text("ui.shop.action.select_face_plus_one", "Add +1")

func _has_face_options(selected_die: Dictionary, pending_offer: Dictionary) -> bool:
	for face_value in selected_die.get("faces", []):
		if _has_valid_face_value_option(_build_face_value_options(int(face_value), pending_offer)):
			return true
	return false

func _build_face_value_options(value: int, pending_offer: Dictionary) -> Array:
	var options: Array = []
	match str(pending_offer.get("kind", "")):
		"upgrade_face_plus_one":
			var upgraded_value: int = clampi(value + int(pending_offer.get("delta", 1)), 1, 6)
			options.append({
				"value": upgraded_value,
				"valid": upgraded_value != value,
				"label": "+1"
			})
		"upgrade_face_shift":
			for delta in pending_offer.get("delta_options", [-1, 1]):
				var shifted_value: int = clampi(value + int(delta), 1, 6)
				options.append({
					"value": shifted_value,
					"valid": shifted_value != value,
					"label": "%+d" % int(delta)
				})
		"upgrade_face_to_six":
			options.append({
				"value": 6,
				"valid": value != 6,
				"label": "6"
			})
		"upgrade_face_set":
			for option_value in pending_offer.get("value_options", []):
				var rewritten_value: int = int(option_value)
				options.append({
					"value": rewritten_value,
					"valid": rewritten_value != value,
					"label": str(rewritten_value)
				})
	return options

func _has_valid_face_value_option(options: Array) -> bool:
	for option in options:
		if option is Dictionary and bool(option.get("valid", false)):
			return true
	return false

func _build_face_option_text(index: int, value: int, options: Array) -> String:
	var valid_values: Array[String] = []
	for option in options:
		if option is not Dictionary or not bool(option.get("valid", false)):
			continue
		valid_values.append(str(int(option.get("value", value))))
	if valid_values.size() <= 1:
		var target_value: int = value
		if not valid_values.is_empty():
			target_value = int(valid_values[0])
		return Localization.textf("ui.shop.face_option", {
			"face": index + 1,
			"previous": value,
			"value": target_value
		}, "Face {face}: {previous} -> {value}")
	return Localization.textf("ui.shop.face_option.choices", {
		"face": index + 1,
		"previous": value,
		"choices": " / ".join(valid_values)
	}, "Face {face}: {previous} -> {choices}")

func _build_value_option_label(option: Dictionary, pending_kind: String) -> String:
	if pending_kind == "upgrade_face_shift":
		return str(option.get("label", "+1"))
	if pending_kind == "upgrade_face_plus_one":
		return Localization.text("ui.shop.action.select_face_plus_one", "Add +1")
	return str(option.get("value", 0))

func _format_faces(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return " ".join(parts)

func _format_inline_values(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return " / ".join(parts)

func _format_die_zone(zone: String) -> String:
	match zone:
		"active":
			return Localization.text("ui.bag.zone.active", "A")
		"reserve":
			return Localization.text("ui.bag.zone.reserve", "R")
		_:
			return Localization.text("ui.bag.zone.bag", "B")

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()

func _set_mouse_ignore_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_mouse_ignore_recursive(child)

func _on_shop_offer_pressed(index: int) -> void:
	AppState.buy_shop_offer(index)

func _on_target_die_pressed(die_id: String) -> void:
	AppState.select_shop_die(die_id)

func _on_relic_pressed(relic_id: String) -> void:
	AppState.select_shop_relic(relic_id)

func _on_slot_pressed(slot_id: String) -> void:
	AppState.select_shop_slot(slot_id)

func _on_face_pressed(index: int) -> void:
	AppState.select_shop_face(index)

func _on_value_pressed(index: int) -> void:
	AppState.select_shop_value(index)

func _on_back_pressed() -> void:
	AppState.cancel_shop_selection()

func _on_leave_pressed() -> void:
	AppState.call_deferred("leave_shop_to_hub")

func _on_reroll_pressed() -> void:
	AppState.reroll_shop()

func _on_sell_pressed() -> void:
	AppState.begin_shop_relic_sale()

func _on_vip_reroll_pressed() -> void:
	AppState.reroll_shop_with_vip()

func _on_vip_refresh_pressed() -> void:
	AppState.refresh_shop_meta_with_vip()
