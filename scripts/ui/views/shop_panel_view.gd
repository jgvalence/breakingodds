class_name ShopPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _shop_intro_label: Label
var _prompt_label: Label
var _hover_info_panel: PanelContainer
var _hover_info_title: Label
var _hover_info_body: Label
var _empty_label: Label
var _back_button: Button
var _offer_list: GridContainer
var _meta_offer_heading: Label
var _meta_offer_list: GridContainer
var _target_die_list: VBoxContainer
var _relic_list: VBoxContainer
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

	_hover_info_panel = PanelContainer.new()
	_hover_info_panel.visible = false
	_hover_info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

	_target_die_list = VBoxContainer.new()
	_target_die_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	_target_die_list.visible = false
	section.add_child(_target_die_list)

	_relic_list = VBoxContainer.new()
	_relic_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	_relic_list.visible = false
	section.add_child(_relic_list)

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
	var selection_pending: bool = bool(snapshot.get("shop_selection_pending", false))
	var pending_stage: String = str(snapshot.get("shop_pending_stage", "idle"))
	var pending_offer: Dictionary = snapshot.get("shop_pending_offer", {})
	var selected_die: Dictionary = snapshot.get("shop_pending_selected_die", {})
	var selected_face: Dictionary = snapshot.get("shop_pending_selected_face", {})
	var value_options: Array = snapshot.get("shop_value_options", [])
	var target_dice: Array = snapshot.get("shop_target_dice", [])
	var target_relics: Array = snapshot.get("shop_target_relics", [])
	var shop_open: bool = round_state == "shop" and current_room_kind == "shop"
	var can_reroll_shop: bool = bool(snapshot.get("can_reroll_shop", false))
	var can_reroll_shop_with_vip: bool = bool(snapshot.get("can_reroll_shop_with_vip", false))
	var can_refresh_shop_meta_with_vip: bool = bool(snapshot.get("can_refresh_shop_meta_with_vip", false))
	var can_sell_shop_relics: bool = bool(snapshot.get("can_sell_shop_relics", false))
	var reroll_cost: int = int(snapshot.get("shop_reroll_cost", 0))
	var vip_reroll_cost: int = int(snapshot.get("shop_vip_reroll_cost", 1))
	var vip_refresh_cost: int = int(snapshot.get("shop_vip_meta_refresh_cost", 1))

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
	_hover_info_panel.visible = not selection_pending and _hover_offer_key != ""
	_empty_label.visible = false
	_back_button.visible = selection_pending
	_back_button.text = Localization.text("ui.shop.action.back", "Back to Offers")

	_offer_list.visible = not selection_pending
	_meta_offer_heading.visible = not selection_pending and not shop_meta_offers.is_empty()
	_meta_offer_heading.text = Localization.text("ui.shop.meta_section", "Upgrades boutique")
	_meta_offer_list.visible = not selection_pending and not shop_meta_offers.is_empty()
	_target_die_list.visible = selection_pending and stage == "die"
	_relic_list.visible = selection_pending and stage == "relic"
	_face_list.visible = selection_pending and stage == "face"
	_value_list.visible = selection_pending and stage == "value"
	_vip_row.visible = not selection_pending and shop_open and (can_reroll_shop_with_vip or can_refresh_shop_meta_with_vip)

	_rebuild_offer_cards(_offer_list, shop_main_offers, run_status, shop_open, selection_pending, 3)
	_rebuild_offer_cards(_meta_offer_list, shop_meta_offers, run_status, shop_open, selection_pending, 2)
	_rebuild_target_die_cards(target_dice, run_status, shop_open, selection_pending, pending_offer)
	_rebuild_relic_cards(target_relics, run_status, shop_open, selection_pending)
	_rebuild_face_cards(selected_die, run_status, shop_open, selection_pending, pending_offer)
	_rebuild_value_cards(value_options, selected_face, run_status, shop_open, selection_pending, pending_offer)

	if _target_die_list.visible and target_dice.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.die", "No valid die is available for this upgrade.")
	elif _relic_list.visible and target_relics.is_empty():
		_empty_label.visible = true
		_empty_label.text = Localization.text("ui.shop.empty.relic", "No charm can be sold right now.")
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
	var current_signature: String = JSON.stringify(shop_main_offers) + "|" + JSON.stringify(shop_meta_offers) + "|" + str(selection_pending) + "|" + stage + "|" + pending_offer_id + "|" + selected_die_id + "|" + JSON.stringify(selected_face) + "|" + JSON.stringify(value_options)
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
	return str(pending_offer.get("description", Localization.text("ui.shop.open", "Three offers. Buy one, shape the bag, or reroll the market.")))

func _build_prompt(stage: String, pending_offer: Dictionary, selected_die: Dictionary, selected_face: Dictionary) -> String:
	var pending_label: String = str(pending_offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer")))
	var pending_kind: String = str(pending_offer.get("kind", ""))
	match stage:
		"die":
			match pending_kind:
				"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "remove_standard":
					return Localization.textf("ui.shop.prompt.die", {
						"label": pending_label
					}, "{label}: choose one die from the bag.")
		"relic":
			return Localization.textf("ui.shop.prompt.relic_sell", {
				"label": pending_label
			}, "{label}: choose one owned charm to sell.")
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
	_clear_offer_hover()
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
	button.custom_minimum_size = Vector2(168, 154)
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
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var prefix := Label.new()
	prefix.text = _offer_prefix(kind)
	prefix.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	DesignSystem.apply_label_variant(prefix, "small")
	prefix.modulate = accent_color
	box.add_child(prefix)

	var glyph_wrap := CenterContainer.new()
	glyph_wrap.custom_minimum_size = Vector2(0, 66)
	box.add_child(glyph_wrap)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = _offer_glyph(kind)
	glyph.custom_minimum_size = Vector2(60, 60)
	glyph.accent_color = accent_color
	glyph.line_color = accent_color
	glyph_wrap.add_child(glyph)

	var title := Label.new()
	title.text = str(offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer")))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.clip_text = true
	title.custom_minimum_size = Vector2(0, 38)
	DesignSystem.apply_label_variant(title, "body")
	title.modulate = DesignSystem.get_color("muted", Color("#9CA3AF")) if sold or not can_buy else DesignSystem.get_color("text", Color.WHITE)
	box.add_child(title)

	var meta_text: String = _offer_meta_line(offer)
	if meta_text != "":
		var meta := Label.new()
		meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meta.custom_minimum_size = Vector2(0, 18)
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

	var price_badge := DesignSystem.build_badge("%sG" % int(offer.get("cost", 0)), "gold" if not sold and can_buy else "inset", "small")
	footer.add_child(price_badge)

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

func _rebuild_relic_cards(target_relics: Array, run_status: String, shop_open: bool, selection_pending: bool) -> void:
	_clear_children(_relic_list)
	if not selection_pending or not _relic_list.visible:
		return
	for relic_data in target_relics:
		if not (relic_data is Dictionary):
			continue
		_relic_list.add_child(_build_relic_card(relic_data, run_status, shop_open))

func _build_relic_card(relic_data: Dictionary, run_status: String, shop_open: bool) -> Control:
	var relic_id: String = str(relic_data.get("id", ""))
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 98)
	DesignSystem.apply_panel_variant(panel, "gold")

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

	info.add_child(DesignSystem.build_badge(Localization.textf("ui.shop.relic_sale_value", {
		"gold": int(relic_data.get("sale_gold", 0))
	}, "+{gold}G"), "gold", "small"))

	var button := Button.new()
	button.custom_minimum_size = Vector2(132, 0)
	button.text = Localization.text("ui.shop.action.sell_relic", "Sell This Charm")
	button.disabled = run_status != "active" or not shop_open
	DesignSystem.apply_button_variant(button, "menu_secondary")
	button.pressed.connect(_on_relic_pressed.bind(relic_id))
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
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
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
		_:
			return "default"

func _offer_glyph(kind: String) -> String:
	match kind:
		"buy_relic":
			return "relic"
		"buy_die":
			return "die"
		"upgrade_face_plus_one":
			return "upgrade_plus"
		"upgrade_face_shift":
			return "upgrade_plus"
		"upgrade_face_to_six":
			return "upgrade_six"
		"upgrade_face_set":
			return "upgrade_six"
		"upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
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
		"remove_standard":
			return DesignSystem.get_color("danger", Color("#EF4444"))
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set":
			return DesignSystem.get_color("accent_gold", Color("#FBBF24"))
		"upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
			return DesignSystem.get_color("accent_soft", Color("#A78BFA"))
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
		"cost": int(offer.get("cost", 0)),
		"description": str(offer.get("description", ""))
	}, "{prefix} | {label} | {cost}G\n{description}")
	var state_text: String = _offer_state_text(sold, can_buy)
	if state_text != "":
		tooltip += "\n" + state_text
	return tooltip

func _build_offer_hover_title(offer: Dictionary) -> String:
	return "%s | %s | %sG" % [
		_offer_prefix(str(offer.get("kind", ""))),
		str(offer.get("label", Localization.text("ui.shop.offer_prefix.offer", "Offer"))),
		int(offer.get("cost", 0))
	]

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
	_clear_offer_hover()

func _clear_offer_hover() -> void:
	_hover_offer_key = ""
	if _hover_info_panel != null:
		_hover_info_panel.visible = false
	if _hover_info_title != null:
		_hover_info_title.text = ""
	if _hover_info_body != null:
		_hover_info_body.text = ""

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
		return ""
	var die_data: Dictionary = offer.get("die", {})
	return _format_faces(die_data.get("faces", []))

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
	return Localization.text("ui.shop.action.select_die", "Select This Die")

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
