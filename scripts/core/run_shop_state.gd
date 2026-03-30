class_name RunShopState
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")

var offers: Array = []
var _next_offer_serial: int = 1
var _pending_offer_id: String = ""
var _pending_stage: String = "idle"
var _selected_die_id: String = ""
var _selected_face_index: int = -1
var _selected_face_previous_value: int = 0

func reset() -> void:
	offers.clear()
	_next_offer_serial = 1
	_pending_offer_id = ""
	_pending_stage = "idle"
	_selected_die_id = ""
	_selected_face_index = -1
	_selected_face_previous_value = 0

func clear_offers() -> void:
	offers.clear()
	cancel_pending_selection()

func open_shop(blueprint: Dictionary, special_dice_catalog: Array, relic_catalog: Array, owned_relic_ids: Array[String], can_offer_purge: bool, shop_state: Dictionary = {}) -> void:
	offers = _generate_offers(blueprint, special_dice_catalog, relic_catalog, owned_relic_ids, can_offer_purge, shop_state)

func reroll_offers(blueprint: Dictionary, special_dice_catalog: Array, relic_catalog: Array, owned_relic_ids: Array[String], can_offer_purge: bool, shop_state: Dictionary = {}) -> void:
	cancel_pending_selection()
	offers = _generate_offers(blueprint, special_dice_catalog, relic_catalog, owned_relic_ids, can_offer_purge, shop_state)

func reroll_meta_offers(blueprint: Dictionary, shop_state: Dictionary = {}) -> int:
	cancel_pending_selection()
	var meta_candidates: Array = _build_meta_upgrade_candidates(blueprint, shop_state)
	if meta_candidates.is_empty():
		return 0
	var refreshed_offers: Array = []
	var meta_offer_count: int = max(0, int(blueprint.get("shop_meta_offer_count", 2)))
	for _meta_index in range(min(meta_offer_count, meta_candidates.size())):
		var meta_offer: Dictionary = _pop_weighted_upgrade_offer(meta_candidates, blueprint.get("shop_meta_upgrade_weights", {
			"upgrade_shop_offer_bonus": 2,
			"upgrade_shop_reroll_discount": 2,
			"unlock_shop_sell_relics": 1,
			"upgrade_shop_family_die_bias": 2,
			"upgrade_shop_family_relic_bias": 2,
			"upgrade_shop_family_upgrade_bias": 2
		}))
		if meta_offer.is_empty():
			continue
		refreshed_offers.append(_decorate_offer(meta_offer, "meta", "shop_upgrade"))
	if refreshed_offers.is_empty():
		return 0
	var kept_offers: Array = []
	for offer_data in offers:
		if not (offer_data is Dictionary):
			continue
		if str(offer_data.get("shop_section", "main")) != "meta":
			kept_offers.append(offer_data.duplicate(true))
	offers = kept_offers
	for meta_offer in refreshed_offers:
		offers.append(meta_offer)
	return refreshed_offers.size()

func can_buy_offer(index: int, gold: int, vip_tokens: int, can_purge_die: bool) -> bool:
	if index < 0 or index >= offers.size():
		return false
	if _pending_offer_id != "":
		return false
	var offer: Dictionary = offers[index]
	if bool(offer.get("sold", false)):
		return false
	var currency: String = str(offer.get("currency", "gold"))
	var price: int = int(offer.get("cost", 0))
	if currency == "vip":
		if vip_tokens < price:
			return false
	elif gold < price:
		return false
	match str(offer.get("kind", "")):
		"buy_die", "buy_relic", "upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics", "upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias", "upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic", "upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight":
			return true
		"remove_standard":
			return can_purge_die
		_:
			return false

func consume_offer(index: int) -> Dictionary:
	if index < 0 or index >= offers.size():
		return {}
	var offer: Dictionary = offers[index].duplicate(true)
	offers[index]["sold"] = true
	if str(offer.get("id", "")) == _pending_offer_id:
		cancel_pending_selection()
	return offer

func begin_target_selection(index: int, gold: int, vip_tokens: int, can_purge_die: bool) -> Dictionary:
	if index < 0 or index >= offers.size():
		return {}
	if _pending_offer_id != "":
		return {}
	var offer: Dictionary = offers[index]
	if bool(offer.get("sold", false)):
		return {}
	var currency: String = str(offer.get("currency", "gold"))
	var price: int = int(offer.get("cost", 0))
	if currency == "vip":
		if vip_tokens < price:
			return {}
	elif gold < price:
		return {}
	var kind: String = str(offer.get("kind", ""))
	if kind == "remove_standard" and not can_purge_die:
		return {}
	if not _requires_target_selection(kind):
		return {}
	_pending_offer_id = str(offer.get("id", ""))
	_pending_stage = _selection_stage_for_kind(kind)
	_selected_die_id = ""
	_selected_face_index = -1
	_selected_face_previous_value = 0
	return offer.duplicate(true)

func is_waiting_for_selection() -> bool:
	return _pending_offer_id != ""

func has_meta_offers() -> bool:
	for offer_data in offers:
		if offer_data is Dictionary and str(offer_data.get("shop_section", "main")) == "meta":
			return true
	return false

func is_waiting_for_purge_target() -> bool:
	return is_waiting_for_selection() and str(get_pending_offer().get("kind", "")) == "remove_standard" and _pending_stage == "die"

func get_pending_offer() -> Dictionary:
	if _pending_offer_id == "":
		return {}
	for offer in offers:
		if str(offer.get("id", "")) == _pending_offer_id:
			return offer.duplicate(true)
	return {}

func get_pending_stage() -> String:
	return _pending_stage

func get_selected_die_id() -> String:
	return _selected_die_id

func get_selected_die(pool_dice: Array) -> Dictionary:
	return _find_die(pool_dice, _selected_die_id)

func get_selected_face_selection() -> Dictionary:
	if _selected_face_index < 0:
		return {}
	return {
		"face_index": _selected_face_index,
		"face_number": _selected_face_index + 1,
		"previous_value": _selected_face_previous_value
	}

func get_target_dice(pool_dice: Array, active_target: int) -> Array:
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		return []
	return _build_target_dice(str(pending_offer.get("kind", "")), pool_dice, active_target)

func get_target_slots(sheet_slots: Array) -> Array:
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		return []
	return _build_target_slots(str(pending_offer.get("kind", "")), sheet_slots)

func get_pending_value_options(pool_dice: Array) -> Array:
	if _pending_offer_id == "" or _pending_stage != "value":
		return []
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		return []
	var selected_die: Dictionary = _find_die(pool_dice, _selected_die_id)
	if selected_die.is_empty():
		return []
	return _build_value_options(pending_offer, _selected_face_previous_value)

func select_pending_die(die_id: String, pool_dice: Array, active_target: int) -> Dictionary:
	if _pending_offer_id == "" or _pending_stage != "die" or die_id == "":
		return {}
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		cancel_pending_selection()
		return {}
	var target_dice: Array = _build_target_dice(str(pending_offer.get("kind", "")), pool_dice, active_target)
	var selected_die: Dictionary = _find_die(target_dice, die_id)
	if selected_die.is_empty():
		return {}
	_selected_die_id = die_id
	match str(pending_offer.get("kind", "")):
		"remove_standard":
			return {
				"resolved": true,
				"kind": "remove_standard",
				"offer_id": str(pending_offer.get("id", "")),
				"cost": int(pending_offer.get("cost", 0)),
				"die_id": die_id,
				"die_label": str(selected_die.get("label", Localization.text("common.die", "Die")))
			}
		"upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic":
			return {
				"resolved": true,
				"kind": str(pending_offer.get("kind", "")),
				"offer_id": str(pending_offer.get("id", "")),
				"cost": int(pending_offer.get("cost", 0)),
				"currency": str(pending_offer.get("currency", "vip")),
				"die_id": die_id,
				"die_label": str(selected_die.get("label", Localization.text("common.die", "Die"))),
				"edition_kind": str(pending_offer.get("edition_kind", "")),
				"flat_bonus": int(pending_offer.get("flat_bonus", 0)),
				"mult_bonus": int(pending_offer.get("mult_bonus", 0)),
				"matched_multiplier": 1.0
			}
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set":
			_pending_stage = "face"
			_selected_face_index = -1
			_selected_face_previous_value = 0
			selected_die["resolved"] = false
			selected_die["stage"] = "face"
			return selected_die
		_:
			return {}

func select_pending_face(face_index: int, pool_dice: Array) -> Dictionary:
	if _pending_offer_id == "" or _pending_stage != "face":
		return {}
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		cancel_pending_selection()
		return {}
	var selected_die: Dictionary = _find_die(pool_dice, _selected_die_id)
	if selected_die.is_empty():
		cancel_pending_selection()
		return {}
	var faces: Array = selected_die.get("faces", [])
	if face_index < 0 or face_index >= faces.size():
		return {}
	var previous_value: int = int(faces[face_index])
	match str(pending_offer.get("kind", "")):
		"upgrade_face_plus_one":
			if previous_value >= 6:
				return {}
		"upgrade_face_to_six":
			if previous_value >= int(pending_offer.get("value", 6)):
				return {}
		"upgrade_face_shift":
			if not _has_valid_value_option(pending_offer, previous_value):
				return {}
		"upgrade_face_set":
			if not _has_valid_value_option(pending_offer, previous_value):
				return {}
	if _offer_requires_value_choice(str(pending_offer.get("kind", ""))):
		_selected_face_index = face_index
		_selected_face_previous_value = previous_value
		_pending_stage = "value"
		return {
			"resolved": false,
			"kind": str(pending_offer.get("kind", "")),
			"stage": "value",
			"face_index": face_index,
			"face_number": face_index + 1,
			"previous_value": previous_value
		}
	return {
		"resolved": true,
		"kind": str(pending_offer.get("kind", "")),
		"offer_id": str(pending_offer.get("id", "")),
		"cost": int(pending_offer.get("cost", 0)),
		"die_id": _selected_die_id,
		"die_label": str(selected_die.get("label", Localization.text("common.die", "Die"))),
		"face_index": face_index,
		"face_number": face_index + 1,
		"previous_value": previous_value,
		"value": int(pending_offer.get("value", 6)),
		"delta": int(pending_offer.get("delta", 0))
	}

func select_pending_value(option_index: int, pool_dice: Array) -> Dictionary:
	if _pending_offer_id == "" or _pending_stage != "value":
		return {}
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		cancel_pending_selection()
		return {}
	var selected_die: Dictionary = _find_die(pool_dice, _selected_die_id)
	if selected_die.is_empty() or _selected_face_index < 0:
		cancel_pending_selection()
		return {}
	var options: Array = _build_value_options(pending_offer, _selected_face_previous_value)
	if option_index < 0 or option_index >= options.size():
		return {}
	var option: Dictionary = options[option_index]
	if not bool(option.get("valid", false)):
		return {}
	return {
		"resolved": true,
		"kind": str(pending_offer.get("kind", "")),
		"offer_id": str(pending_offer.get("id", "")),
		"cost": int(pending_offer.get("cost", 0)),
		"die_id": _selected_die_id,
		"die_label": str(selected_die.get("label", Localization.text("common.die", "Die"))),
		"face_index": _selected_face_index,
		"face_number": _selected_face_index + 1,
		"previous_value": _selected_face_previous_value,
		"value": int(option.get("value", _selected_face_previous_value)),
		"delta": int(option.get("delta", 0))
	}

func select_pending_slot(slot_id: String, sheet_slots: Array) -> Dictionary:
	if _pending_offer_id == "" or _pending_stage != "slot" or slot_id == "":
		return {}
	var pending_offer: Dictionary = get_pending_offer()
	if pending_offer.is_empty():
		cancel_pending_selection()
		return {}
	for slot_data in _build_target_slots(str(pending_offer.get("kind", "")), sheet_slots):
		if str(slot_data.get("slot_id", "")) != slot_id:
			continue
		return {
			"resolved": true,
			"kind": str(pending_offer.get("kind", "")),
			"offer_id": str(pending_offer.get("id", "")),
			"cost": int(pending_offer.get("cost", 0)),
			"currency": str(pending_offer.get("currency", "gold")),
			"slot_id": slot_id,
			"slot_label": str(slot_data.get("label", Localization.text("ui.section.categories", "Score Sheet"))),
			"new_category_id": str(pending_offer.get("new_category_id", "")),
			"new_category_label": str(pending_offer.get("new_category_label", pending_offer.get("label", Localization.text("ui.section.categories", "Score Sheet"))))
		}
	return {}

func cancel_pending_selection() -> void:
	_pending_offer_id = ""
	_pending_stage = "idle"
	_selected_die_id = ""
	_selected_face_index = -1
	_selected_face_previous_value = 0

func get_offers() -> Array:
	var shop_copy: Array = []
	for offer in offers:
		shop_copy.append(offer.duplicate(true))
	return shop_copy

func get_save_data() -> Dictionary:
	return {
		"offers": get_offers(),
		"next_offer_serial": _next_offer_serial,
		"pending_offer_id": _pending_offer_id,
		"pending_stage": _pending_stage,
		"selected_die_id": _selected_die_id,
		"selected_face_index": _selected_face_index,
		"selected_face_previous_value": _selected_face_previous_value
	}

func load_from_save(data: Dictionary) -> void:
	offers.clear()
	for offer in data.get("offers", []):
		if offer is Dictionary:
			offers.append(offer.duplicate(true))
	_next_offer_serial = max(int(data.get("next_offer_serial", 1)), 1)
	_pending_offer_id = str(data.get("pending_offer_id", data.get("pending_purge_offer_id", "")))
	_pending_stage = str(data.get("pending_stage", "die" if _pending_offer_id != "" else "idle"))
	_selected_die_id = str(data.get("selected_die_id", ""))
	_selected_face_index = int(data.get("selected_face_index", -1))
	_selected_face_previous_value = int(data.get("selected_face_previous_value", 0))

func refresh_localized_strings() -> void:
	for index in range(offers.size()):
		var offer: Dictionary = offers[index].duplicate(true)
		match str(offer.get("kind", "")):
			"buy_die":
				var die_source: Dictionary = offer.get("die", {}).duplicate(true)
				var latest_die: Dictionary = ContentRegistry.get_special_die(str(die_source.get("id", "")))
				if not latest_die.is_empty():
					die_source = latest_die
				var die_data: Dictionary = Localization.localize_record(die_source)
				offer["die"] = die_data
				offer["label"] = str(die_data.get("label", Localization.text("common.special_die", "Special Die")))
				offer["description"] = str(die_data.get("description", ""))
				offer["rarity"] = _resolve_catalog_rarity(die_data)
			"buy_relic":
				var relic_source: Dictionary = offer.get("relic", {}).duplicate(true)
				var latest_relic: Dictionary = ContentRegistry.get_relic(str(relic_source.get("id", "")))
				if not latest_relic.is_empty():
					relic_source = latest_relic
				var relic_data: Dictionary = Localization.localize_record(relic_source)
				offer["relic"] = relic_data
				offer["label"] = str(relic_data.get("label", Localization.text("common.relic", "Relic")))
				offer["description"] = str(relic_data.get("description", ""))
				offer["rarity"] = _resolve_catalog_rarity(relic_data)
			"remove_standard":
				offer["label"] = Localization.text("shop.purge_standard.label", "Purge a Die")
				offer["description"] = Localization.text("shop.purge_standard.description", "Choose one die to remove from the run pool.")
			"upgrade_face_plus_one":
				offer["label"] = Localization.text("shop.face_plus_one.label", "Polish a Pip")
				offer["description"] = Localization.text("shop.face_plus_one.description", "Choose one die, then add +1 to one face.")
			"upgrade_face_to_six":
				offer["label"] = Localization.text("shop.face_to_six.label", "Load a Face")
				offer["description"] = Localization.text("shop.face_to_six.description", "Choose one die, then rewrite one face to 6.")
			"upgrade_face_shift":
				offer["label"] = Localization.text("shop.face_shift.label", "Polish a Face")
				offer["description"] = Localization.text("shop.face_shift.description", "Choose one die, then shift one face by +1 or -1.")
			"upgrade_face_set":
				var value_choices: Array = offer.get("value_options", [])
				offer["label"] = Localization.text("shop.face_set.label", "Change a Face")
				offer["description"] = Localization.textf("shop.face_set.description", {
					"values": _format_value_options(value_choices)
				}, "Choose one die, then rewrite one face to one of {values}.")
			"upgrade_shop_offer_bonus":
				offer["label"] = Localization.text("shop.upgrade_offer_bonus.label", "Widen the Shelf")
				offer["description"] = Localization.text("shop.upgrade_offer_bonus.description", "Future shop rerolls and visits show one extra offer.")
			"upgrade_shop_reroll_discount":
				offer["label"] = Localization.text("shop.upgrade_reroll_discount.label", "Dealer Coupon")
				offer["description"] = Localization.text("shop.upgrade_reroll_discount.description", "Future shop rerolls cost 1 less gold.")
			"unlock_shop_sell_relics":
				offer["label"] = Localization.text("shop.unlock_sell_relics.label", "Broker Counter")
				offer["description"] = Localization.text("shop.unlock_sell_relics.description", "Unlock selling charms in shops for half their price.")
			"upgrade_shop_family_die_bias":
				offer["label"] = Localization.text("shop.upgrade_family_die_bias.label", "Favoriser les des")
				offer["description"] = Localization.text("shop.upgrade_family_die_bias.description", "Les futures offres bonus de boutique penchent davantage vers les des.")
			"upgrade_shop_family_relic_bias":
				offer["label"] = Localization.text("shop.upgrade_family_relic_bias.label", "Favoriser les charmes")
				offer["description"] = Localization.text("shop.upgrade_family_relic_bias.description", "Les futures offres bonus de boutique penchent davantage vers les charmes.")
			"upgrade_shop_family_upgrade_bias":
				offer["label"] = Localization.text("shop.upgrade_family_upgrade_bias.label", "Favoriser les services")
				offer["description"] = Localization.text("shop.upgrade_family_upgrade_bias.description", "Les futures offres bonus de boutique penchent davantage vers les services.")
			"upgrade_relic_gilded":
				offer["label"] = Localization.text("shop.upgrade_relic_gilded.label", "Gild a Charm")
				offer["description"] = Localization.text("shop.upgrade_relic_gilded.description", "Choose one owned charm. It gains a gilded finish: +12 chips.")
			"upgrade_relic_holo":
				offer["label"] = Localization.text("shop.upgrade_relic_holo.label", "Holo a Charm")
				offer["description"] = Localization.text("shop.upgrade_relic_holo.description", "Choose one owned charm. It gains a holo finish: +2 Mult.")
			"upgrade_relic_prismatic":
				offer["label"] = Localization.text("shop.upgrade_relic_prismatic.label", "Prism a Charm")
				offer["description"] = Localization.text("shop.upgrade_relic_prismatic.description", "Choose one owned charm. It gains a prismatic finish: +3 Mult.")
			"upgrade_die_foil":
				offer["label"] = Localization.text("shop.upgrade_die_foil.label", "Foil a Die")
				offer["description"] = Localization.text("shop.upgrade_die_foil.description", "Choose one die from the bag. It gains a foil finish: +8 chips.")
			"upgrade_die_holo":
				offer["label"] = Localization.text("shop.upgrade_die_holo.label", "Holo a Die")
				offer["description"] = Localization.text("shop.upgrade_die_holo.description", "Choose one die from the bag. It gains a holo finish: +1 Mult.")
			"upgrade_die_prismatic":
				offer["label"] = Localization.text("shop.upgrade_die_prismatic.label", "Prism a Die")
				offer["description"] = Localization.text("shop.upgrade_die_prismatic.description", "Choose one die from the bag. It gains a prismatic finish: +2 Mult.")
			"upgrade_sheet_three_of_a_kind":
				offer["label"] = Localization.text("shop.upgrade_sheet_three_of_a_kind.label", "Rig the Sheet: Brelan")
				offer["description"] = Localization.text("shop.upgrade_sheet_three_of_a_kind.description", "Choose one score line. It becomes another Brelan for future rounds.")
			"upgrade_sheet_four_of_a_kind":
				offer["label"] = Localization.text("shop.upgrade_sheet_four_of_a_kind.label", "Rig the Sheet: Carre")
				offer["description"] = Localization.text("shop.upgrade_sheet_four_of_a_kind.description", "Choose one score line. It becomes another Carre for future rounds.")
			"upgrade_sheet_full_house":
				offer["label"] = Localization.text("shop.upgrade_sheet_full_house.label", "Rig the Sheet: Full")
				offer["description"] = Localization.text("shop.upgrade_sheet_full_house.description", "Choose one score line. It becomes another Full House for future rounds.")
			"upgrade_sheet_sequence_of_five":
				offer["label"] = Localization.text("shop.upgrade_sheet_sequence_of_five.label", "Rig the Sheet: Suite")
				offer["description"] = Localization.text("shop.upgrade_sheet_sequence_of_five.description", "Choose one score line. It becomes another Suite de 5 for future rounds.")
			"upgrade_sheet_five_of_a_kind":
				offer["label"] = Localization.text("shop.upgrade_sheet_five_of_a_kind.label", "Rig the Sheet: Jackpot")
				offer["description"] = Localization.text("shop.upgrade_sheet_five_of_a_kind.description", "Choose one score line. It becomes another Cinq identiques for future rounds.")
			"upgrade_sheet_low_chance":
				offer["label"] = Localization.text("shop.upgrade_sheet_low_chance.label", "Deep Surgery: Low Chance")
				offer["description"] = Localization.text("shop.upgrade_sheet_low_chance.description", "Choose one score line. It becomes Low Chance for future rounds.")
			"upgrade_sheet_dirty_straight":
				offer["label"] = Localization.text("shop.upgrade_sheet_dirty_straight.label", "Deep Surgery: Dirty Straight")
				offer["description"] = Localization.text("shop.upgrade_sheet_dirty_straight.description", "Choose one score line. It becomes Dirty Straight for future rounds.")
		offers[index] = offer

func _generate_offers(blueprint: Dictionary, special_dice_catalog: Array, relic_catalog: Array, owned_relic_ids: Array[String], can_offer_purge: bool, shop_state: Dictionary = {}) -> Array:
	var offer_bonus: int = int(shop_state.get("offer_bonus", 0))
	var desired_main_offer_count: int = max(0, int(blueprint.get("shop_offer_count", 3)) + offer_bonus)
	var relic_rack_full: bool = bool(shop_state.get("relic_rack_full", false))
	var die_candidates: Array = _build_die_offer_candidates(blueprint, special_dice_catalog)
	var relic_candidates: Array = _build_relic_offer_candidates(blueprint, relic_catalog, owned_relic_ids)
	var service_candidates: Array = _build_service_offer_candidates(blueprint, can_offer_purge)
	var meta_candidates: Array = _build_meta_upgrade_candidates(blueprint, shop_state)
	var generated: Array = []
	if not die_candidates.is_empty():
		generated.append(_decorate_offer(die_candidates.pop_back(), "main", "buy_die"))
	if not relic_candidates.is_empty():
		generated.append(_decorate_offer(relic_candidates.pop_back(), "main", "buy_relic"))
	if not service_candidates.is_empty():
		generated.append(_decorate_offer(_pop_weighted_upgrade_offer(service_candidates, blueprint.get("shop_upgrade_weights", {
				"upgrade_face_shift": 5,
				"upgrade_face_set": 4,
				"remove_standard": 1,
				"upgrade_sheet_three_of_a_kind": 2,
				"upgrade_sheet_four_of_a_kind": 2,
				"upgrade_sheet_full_house": 2,
				"upgrade_sheet_sequence_of_five": 1,
				"upgrade_sheet_five_of_a_kind": 1
			})), "main", "upgrade"))

	var family_weights: Dictionary = _build_effective_family_weights(blueprint, shop_state)
	var main_offer_count: int = generated.size()
	while main_offer_count < desired_main_offer_count:
		var available_families: Dictionary = {}
		if not die_candidates.is_empty():
			available_families["buy_die"] = die_candidates
		if not relic_candidates.is_empty():
			available_families["buy_relic"] = relic_candidates
		if not service_candidates.is_empty():
			available_families["upgrade"] = service_candidates
		if available_families.is_empty():
			break
		var selected_family: String = _pick_weighted_family(available_families, family_weights)
		if selected_family == "":
			break
		match selected_family:
			"buy_die":
				generated.append(_decorate_offer(die_candidates.pop_back(), "main", selected_family))
			"buy_relic":
				generated.append(_decorate_offer(relic_candidates.pop_back(), "main", selected_family))
			"upgrade":
				generated.append(_decorate_offer(_pop_weighted_upgrade_offer(service_candidates, blueprint.get("shop_upgrade_weights", {
					"upgrade_face_shift": 5,
					"upgrade_face_set": 4,
					"remove_standard": 1,
					"upgrade_sheet_three_of_a_kind": 2,
					"upgrade_sheet_four_of_a_kind": 2,
					"upgrade_sheet_full_house": 2,
					"upgrade_sheet_sequence_of_five": 1,
					"upgrade_sheet_five_of_a_kind": 1
				})), "main", selected_family))
		main_offer_count += 1

	var meta_offer_count: int = max(0, int(blueprint.get("shop_meta_offer_count", 2)) + int(shop_state.get("meta_offer_bonus", 0)))
	for _meta_index in range(min(meta_offer_count, meta_candidates.size())):
		var meta_offer: Dictionary = _pop_weighted_upgrade_offer(meta_candidates, blueprint.get("shop_meta_upgrade_weights", {
			"upgrade_shop_offer_bonus": 2,
			"upgrade_shop_reroll_discount": 2,
			"unlock_shop_sell_relics": 1,
			"upgrade_shop_family_die_bias": 2,
			"upgrade_shop_family_relic_bias": 2,
			"upgrade_shop_family_upgrade_bias": 2
		}))
		if meta_offer.is_empty():
			continue
		generated.append(_decorate_offer(meta_offer, "meta", "shop_upgrade"))

	var selected_die_ids: Array[String] = []
	var selected_relic_ids: Array[String] = []
	for offer_data in generated:
		if offer_data is not Dictionary:
			continue
		match str(offer_data.get("kind", "")):
			"buy_die":
				var die_id: String = str(offer_data.get("die", {}).get("id", ""))
				if die_id != "":
					selected_die_ids.append(die_id)
			"buy_relic":
				var relic_id: String = str(offer_data.get("relic", {}).get("id", ""))
				if relic_id != "":
					selected_relic_ids.append(relic_id)

	var vip_candidates: Array = _build_vip_offer_candidates(
		blueprint,
		special_dice_catalog,
		relic_catalog,
		owned_relic_ids,
		selected_die_ids,
		selected_relic_ids,
		relic_rack_full,
		shop_state
	)
	var vip_offer_count: int = max(0, int(blueprint.get("shop_vip_offer_count", 2)) + int(shop_state.get("vip_offer_bonus", 0)))
	for _vip_index in range(min(vip_offer_count, vip_candidates.size())):
		var vip_offer: Dictionary = _pop_weighted_upgrade_offer(vip_candidates, blueprint.get("shop_vip_family_weights", {
			"buy_die": 40,
			"buy_relic": 35,
			"vip_service": 25
		}))
		if vip_offer.is_empty():
			continue
		generated.append(_decorate_offer(vip_offer, "vip", str(vip_offer.get("shop_family", vip_offer.get("kind", "buy_die")))))
	return generated

func _build_die_offer_candidates(blueprint: Dictionary, special_dice_catalog: Array, rarity_weights_override: Dictionary = {}, excluded_ids: Array[String] = []) -> Array:
	var candidates: Array = []
	var rarity_weights: Dictionary = rarity_weights_override if not rarity_weights_override.is_empty() else blueprint.get("shop_die_rarity_weights", blueprint.get("shop_rarity_weights", {
		"common": 12,
		"uncommon": 7,
		"rare": 3,
		"legendary": 1
	}))
	var limit: int = min(int(blueprint.get("shop_special_offer_count", 3)), special_dice_catalog.size())
	var filtered_catalog: Array = []
	for die_definition in special_dice_catalog:
		if die_definition is not Dictionary:
			continue
		if excluded_ids.has(str(die_definition.get("id", ""))):
			continue
		filtered_catalog.append(die_definition)
	limit = min(limit, filtered_catalog.size())
	for die_definition in _pick_weighted_catalog_records(filtered_catalog, limit, rarity_weights):
		candidates.append({
			"id": _next_offer_id(),
			"kind": "buy_die",
			"label": str(die_definition.get("label", Localization.text("common.special_die", "Special Die"))),
			"description": str(die_definition.get("description", "")),
			"cost": int(die_definition.get("cost", 0)),
			"rarity": _resolve_catalog_rarity(die_definition),
			"die": die_definition.duplicate(true),
			"sold": false
		})
	return candidates

func _build_relic_offer_candidates(blueprint: Dictionary, relic_catalog: Array, owned_relic_ids: Array[String], rarity_weights_override: Dictionary = {}, excluded_ids: Array[String] = []) -> Array:
	var candidates: Array = []
	for relic_definition in relic_catalog:
		if str(relic_definition.get("shop_exclusive", "")) != "":
			continue
		var relic_id: String = str(relic_definition.get("id", ""))
		if relic_id != "" and not owned_relic_ids.has(relic_id) and not excluded_ids.has(relic_id):
			candidates.append(relic_definition.duplicate(true))
	var rarity_weights: Dictionary = rarity_weights_override if not rarity_weights_override.is_empty() else blueprint.get("shop_relic_rarity_weights", blueprint.get("shop_rarity_weights", {
		"common": 12,
		"uncommon": 7,
		"rare": 3,
		"legendary": 1
	}))
	var limit: int = min(int(blueprint.get("shop_relic_offer_count", 3)), candidates.size())
	var offers_by_relic: Array = []
	for relic_definition in _pick_weighted_catalog_records(candidates, limit, rarity_weights):
		offers_by_relic.append({
			"id": _next_offer_id(),
			"kind": "buy_relic",
			"label": str(relic_definition.get("label", Localization.text("common.relic", "Relic"))),
			"description": str(relic_definition.get("description", "")),
			"cost": int(relic_definition.get("cost", 0)),
			"rarity": _resolve_catalog_rarity(relic_definition),
			"relic": relic_definition.duplicate(true),
			"sold": false
		})
	return offers_by_relic

func _build_service_offer_candidates(blueprint: Dictionary, can_offer_purge: bool) -> Array:
	var candidates: Array = [{
		"id": _next_offer_id(),
		"kind": "upgrade_face_shift",
		"label": Localization.text("shop.face_shift.label", "Polish a Face"),
		"description": Localization.text("shop.face_shift.description", "Choose one die, then shift one face by +1 or -1."),
		"cost": int(blueprint.get("shop_face_shift_cost", blueprint.get("shop_face_plus_one_cost", 4))),
		"delta_options": [-1, 1],
		"sold": false
	}]
	var set_target_options: Array = blueprint.get("shop_face_set_values", [2, 3, 4, 5, 6])
	if set_target_options.is_empty():
		set_target_options = [2, 3, 4, 5, 6]
	var chosen_value_options: Array = _take_distinct_random_values(set_target_options, int(blueprint.get("shop_face_set_choice_count", 3)))
	candidates.append({
		"id": _next_offer_id(),
		"kind": "upgrade_face_set",
		"label": Localization.text("shop.face_set.label", "Change a Face"),
		"description": Localization.textf("shop.face_set.description", {
			"values": _format_value_options(chosen_value_options)
		}, "Choose one die, then rewrite one face to one of {values}."),
		"cost": int(blueprint.get("shop_face_set_cost", blueprint.get("shop_face_to_six_cost", 6))),
		"value_options": chosen_value_options,
		"sold": false
	})
	candidates.append({
		"id": _next_offer_id(),
		"kind": "upgrade_sheet_three_of_a_kind",
		"label": Localization.text("shop.upgrade_sheet_three_of_a_kind.label", "Rig the Sheet: Brelan"),
		"description": Localization.text("shop.upgrade_sheet_three_of_a_kind.description", "Choose one score line. It becomes another Brelan for future rounds."),
		"cost": int(blueprint.get("shop_upgrade_sheet_three_of_a_kind_cost", 14)),
		"new_category_id": "three_of_a_kind",
		"new_category_label": Localization.text("category.three_of_a_kind.label", "Brelan"),
		"rarity": "uncommon",
		"sold": false
	})
	candidates.append({
		"id": _next_offer_id(),
		"kind": "upgrade_sheet_four_of_a_kind",
		"label": Localization.text("shop.upgrade_sheet_four_of_a_kind.label", "Rig the Sheet: Carre"),
		"description": Localization.text("shop.upgrade_sheet_four_of_a_kind.description", "Choose one score line. It becomes another Carre for future rounds."),
		"cost": int(blueprint.get("shop_upgrade_sheet_four_of_a_kind_cost", 16)),
		"new_category_id": "four_of_a_kind",
		"new_category_label": Localization.text("category.four_of_a_kind.label", "Carre"),
		"rarity": "rare",
		"sold": false
	})
	candidates.append({
		"id": _next_offer_id(),
		"kind": "upgrade_sheet_full_house",
		"label": Localization.text("shop.upgrade_sheet_full_house.label", "Rig the Sheet: Full"),
		"description": Localization.text("shop.upgrade_sheet_full_house.description", "Choose one score line. It becomes another Full House for future rounds."),
		"cost": int(blueprint.get("shop_upgrade_sheet_full_house_cost", 18)),
		"new_category_id": "full_house",
		"new_category_label": Localization.text("category.full_house.label", "Full House"),
		"rarity": "rare",
		"sold": false
	})
	candidates.append({
		"id": _next_offer_id(),
		"kind": "upgrade_sheet_sequence_of_five",
		"label": Localization.text("shop.upgrade_sheet_sequence_of_five.label", "Rig the Sheet: Suite"),
		"description": Localization.text("shop.upgrade_sheet_sequence_of_five.description", "Choose one score line. It becomes another Suite de 5 for future rounds."),
		"cost": int(blueprint.get("shop_upgrade_sheet_sequence_of_five_cost", 20)),
		"new_category_id": "sequence_of_five",
		"new_category_label": Localization.text("category.sequence_of_five.label", "Suite de 5"),
		"rarity": "legendary",
		"sold": false
	})
	candidates.append({
		"id": _next_offer_id(),
		"kind": "upgrade_sheet_five_of_a_kind",
		"label": Localization.text("shop.upgrade_sheet_five_of_a_kind.label", "Rig the Sheet: Jackpot"),
		"description": Localization.text("shop.upgrade_sheet_five_of_a_kind.description", "Choose one score line. It becomes another Cinq identiques for future rounds."),
		"cost": int(blueprint.get("shop_upgrade_sheet_five_of_a_kind_cost", 24)),
		"new_category_id": "five_of_a_kind",
		"new_category_label": Localization.text("category.five_of_a_kind.label", "Cinq identiques"),
		"rarity": "legendary",
		"sold": false
	})
	if can_offer_purge:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "remove_standard",
			"label": Localization.text("shop.purge_standard.label", "Purge a Die"),
			"description": Localization.text("shop.purge_standard.description", "Choose one die to remove from the run pool."),
			"cost": int(blueprint.get("shop_purge_standard_cost", 4)),
			"sold": false
		})
	return candidates

func _build_meta_upgrade_candidates(blueprint: Dictionary, shop_state: Dictionary) -> Array:
	var candidates: Array = []
	var offer_bonus: int = int(shop_state.get("offer_bonus", 0))
	var offer_bonus_max: int = int(shop_state.get("offer_bonus_max", 2))
	var reroll_discount: int = int(shop_state.get("reroll_discount", 0))
	var reroll_discount_max: int = int(shop_state.get("reroll_discount_max", 2))
	var sell_relics_unlocked: bool = bool(shop_state.get("sell_relics_unlocked", false))
	var family_weight_bonus_max: int = int(shop_state.get("family_weight_bonus_max", 2))
	var family_die_bias: int = int(shop_state.get("family_die_bias", 0))
	var family_relic_bias: int = int(shop_state.get("family_relic_bias", 0))
	var family_upgrade_bias: int = int(shop_state.get("family_upgrade_bias", 0))
	if offer_bonus < offer_bonus_max:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_shop_offer_bonus",
			"label": Localization.text("shop.upgrade_offer_bonus.label", "Widen the Shelf"),
			"description": Localization.text("shop.upgrade_offer_bonus.description", "Future shop rerolls and visits show one extra offer."),
			"cost": int(blueprint.get("shop_upgrade_offer_bonus_cost", 5)),
			"value": 1,
			"sold": false
		})
	if reroll_discount < reroll_discount_max:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_shop_reroll_discount",
			"label": Localization.text("shop.upgrade_reroll_discount.label", "Dealer Coupon"),
			"description": Localization.text("shop.upgrade_reroll_discount.description", "Future shop rerolls cost 1 less gold."),
			"cost": int(blueprint.get("shop_upgrade_reroll_discount_cost", 4)),
			"value": 1,
			"sold": false
		})
	if not sell_relics_unlocked:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "unlock_shop_sell_relics",
			"label": Localization.text("shop.unlock_sell_relics.label", "Broker Counter"),
			"description": Localization.text("shop.unlock_sell_relics.description", "Unlock selling charms in shops for half their price."),
			"cost": int(blueprint.get("shop_unlock_sell_relics_cost", 4)),
			"value": 1,
			"sold": false
		})
	if family_die_bias < family_weight_bonus_max:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_shop_family_die_bias",
			"label": Localization.text("shop.upgrade_family_die_bias.label", "Favoriser les des"),
			"description": Localization.text("shop.upgrade_family_die_bias.description", "Les futures offres bonus de boutique penchent davantage vers les des."),
			"cost": int(blueprint.get("shop_upgrade_family_die_bias_cost", 4)),
			"value": 1,
			"sold": false
		})
	if family_relic_bias < family_weight_bonus_max:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_shop_family_relic_bias",
			"label": Localization.text("shop.upgrade_family_relic_bias.label", "Favoriser les charmes"),
			"description": Localization.text("shop.upgrade_family_relic_bias.description", "Les futures offres bonus de boutique penchent davantage vers les charmes."),
			"cost": int(blueprint.get("shop_upgrade_family_relic_bias_cost", 4)),
			"value": 1,
			"sold": false
		})
	if family_upgrade_bias < family_weight_bonus_max:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_shop_family_upgrade_bias",
			"label": Localization.text("shop.upgrade_family_upgrade_bias.label", "Favoriser les services"),
			"description": Localization.text("shop.upgrade_family_upgrade_bias.description", "Les futures offres bonus de boutique penchent davantage vers les services."),
			"cost": int(blueprint.get("shop_upgrade_family_upgrade_bias_cost", 4)),
			"value": 1,
			"sold": false
		})
	return candidates

func _build_effective_family_weights(blueprint: Dictionary, shop_state: Dictionary) -> Dictionary:
	var weights: Dictionary = blueprint.get("shop_family_weights", {
		"buy_die": 40,
		"buy_relic": 35,
		"upgrade": 25
	}).duplicate(true)
	var weight_step: int = int(shop_state.get("family_weight_bonus_step", 12))
	weights["buy_die"] = int(weights.get("buy_die", 0)) + (int(shop_state.get("family_die_bias", 0)) * weight_step)
	weights["buy_relic"] = int(weights.get("buy_relic", 0)) + (int(shop_state.get("family_relic_bias", 0)) * weight_step)
	weights["upgrade"] = int(weights.get("upgrade", 0)) + (int(shop_state.get("family_upgrade_bias", 0)) * weight_step)
	return weights

func _build_vip_offer_candidates(blueprint: Dictionary, special_dice_catalog: Array, relic_catalog: Array, owned_relic_ids: Array[String], excluded_die_ids: Array[String], excluded_relic_ids: Array[String], relic_rack_full: bool, shop_state: Dictionary = {}) -> Array:
	var vip_candidates: Array = []
	var vip_die_rarity_weights: Dictionary = blueprint.get("shop_vip_die_rarity_weights", {
		"common": 0,
		"uncommon": 5,
		"rare": 4,
		"legendary": 2
	})
	for offer in _build_die_offer_candidates(blueprint, special_dice_catalog, vip_die_rarity_weights, excluded_die_ids):
		var vip_offer: Dictionary = offer.duplicate(true)
		vip_offer["currency"] = "vip"
		vip_offer["cost"] = _resolve_vip_cost(vip_offer.get("die", {}), blueprint)
		vip_offer["shop_family"] = "buy_die"
		vip_candidates.append(vip_offer)
	var vip_relic_rarity_weights: Dictionary = blueprint.get("shop_vip_relic_rarity_weights", {
		"common": 0,
		"uncommon": 5,
		"rare": 4,
		"legendary": 2
	})
	for offer in _build_relic_offer_candidates(blueprint, relic_catalog, owned_relic_ids, vip_relic_rarity_weights, excluded_relic_ids):
		var vip_offer: Dictionary = offer.duplicate(true)
		vip_offer["currency"] = "vip"
		vip_offer["cost"] = _resolve_vip_cost(vip_offer.get("relic", {}), blueprint)
		vip_offer["shop_family"] = "buy_relic"
		vip_candidates.append(vip_offer)
	for offer in _build_vip_service_candidates(blueprint, shop_state):
		vip_candidates.append(offer)
	return vip_candidates

func _build_vip_service_candidates(blueprint: Dictionary, shop_state: Dictionary = {}) -> Array:
	var candidates: Array = []
	var relic_count: int = int(shop_state.get("relic_count", 0))
	var bag_count: int = max(0, int(shop_state.get("pool_count", shop_state.get("pool_size", 0))))
	var sheet_slot_count: int = max(0, int(shop_state.get("sheet_slot_count", 0)))
	var owned_relic_ids: Array = shop_state.get("owned_relic_ids", [])
	if relic_count > 0:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_relic_gilded",
			"label": Localization.text("shop.upgrade_relic_gilded.label", "Gild a Charm"),
			"description": Localization.text("shop.upgrade_relic_gilded.description", "Choose one owned charm. It gains a gilded finish: +12 chips."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_relic_gilded_cost", 3)),
			"rarity": "rare",
			"shop_family": "vip_service",
			"edition_kind": "gilded",
			"flat_bonus": int(blueprint.get("shop_upgrade_relic_gilded_bonus", 12)),
			"sold": false
		})
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_relic_holo",
			"label": Localization.text("shop.upgrade_relic_holo.label", "Holo a Charm"),
			"description": Localization.text("shop.upgrade_relic_holo.description", "Choose one owned charm. It gains a holo finish: +2 Mult."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_relic_holo_cost", 3)),
			"rarity": "rare",
			"shop_family": "vip_service",
			"edition_kind": "holo",
			"mult_bonus": int(blueprint.get("shop_upgrade_relic_holo_mult_bonus", 2)),
			"sold": false
		})
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_relic_prismatic",
			"label": Localization.text("shop.upgrade_relic_prismatic.label", "Prism a Charm"),
			"description": Localization.text("shop.upgrade_relic_prismatic.description", "Choose one owned charm. It gains a prismatic finish: +3 Mult."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_relic_prismatic_cost", 5)),
			"rarity": "legendary",
			"shop_family": "vip_service",
			"edition_kind": "prismatic",
			"mult_bonus": int(blueprint.get("shop_upgrade_relic_prismatic_mult_bonus", CategoryAliasesClass.multiplier_to_mult_bonus(float(blueprint.get("shop_upgrade_relic_prismatic_multiplier", 1.25))))),
			"sold": false
		})
	if bag_count > 0:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_die_foil",
			"label": Localization.text("shop.upgrade_die_foil.label", "Foil a Die"),
			"description": Localization.text("shop.upgrade_die_foil.description", "Choose one die from the bag. It gains a foil finish: +8 chips."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_die_foil_cost", 2)),
			"rarity": "uncommon",
			"shop_family": "vip_service",
			"edition_kind": "foil",
			"flat_bonus": int(blueprint.get("shop_upgrade_die_foil_bonus", 8)),
			"sold": false
		})
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_die_holo",
			"label": Localization.text("shop.upgrade_die_holo.label", "Holo a Die"),
			"description": Localization.text("shop.upgrade_die_holo.description", "Choose one die from the bag. It gains a holo finish: +1 Mult."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_die_holo_cost", 3)),
			"rarity": "rare",
			"shop_family": "vip_service",
			"edition_kind": "holo",
			"mult_bonus": int(blueprint.get("shop_upgrade_die_holo_mult_bonus", 1)),
			"sold": false
		})
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_die_prismatic",
			"label": Localization.text("shop.upgrade_die_prismatic.label", "Prism a Die"),
			"description": Localization.text("shop.upgrade_die_prismatic.description", "Choose one die from the bag. It gains a prismatic finish: +2 Mult."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_die_prismatic_cost", 4)),
			"rarity": "legendary",
			"shop_family": "vip_service",
			"edition_kind": "prismatic",
			"mult_bonus": int(blueprint.get("shop_upgrade_die_prismatic_mult_bonus", CategoryAliasesClass.multiplier_to_mult_bonus(float(blueprint.get("shop_upgrade_die_prismatic_multiplier", 1.15))))),
			"sold": false
		})
	if sheet_slot_count > 0:
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_sheet_low_chance",
			"label": Localization.text("shop.upgrade_sheet_low_chance.label", "Deep Surgery: Low Chance"),
			"description": Localization.text("shop.upgrade_sheet_low_chance.description", "Choose one score line. It becomes Low Chance for future rounds."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_sheet_low_chance_cost", 5)),
			"rarity": "rare",
			"shop_family": "vip_service",
			"new_category_id": "low_chance",
			"new_category_label": Localization.text("category.low_chance.label", "Low Chance"),
			"sold": false
		})
		candidates.append({
			"id": _next_offer_id(),
			"kind": "upgrade_sheet_dirty_straight",
			"label": Localization.text("shop.upgrade_sheet_dirty_straight.label", "Deep Surgery: Dirty Straight"),
			"description": Localization.text("shop.upgrade_sheet_dirty_straight.description", "Choose one score line. It becomes Dirty Straight for future rounds."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_upgrade_sheet_dirty_straight_cost", 6)),
			"rarity": "legendary",
			"shop_family": "vip_service",
			"new_category_id": "dirty_straight",
			"new_category_label": Localization.text("category.dirty_straight.label", "Dirty Straight"),
			"sold": false
		})
	if not owned_relic_ids.has("house_loaner"):
		candidates.append({
			"id": _next_offer_id(),
			"kind": "grant_temp_relic_house_loaner",
			"label": Localization.text("shop.grant_temp_relic_house_loaner.label", "Private Loaner"),
			"description": Localization.text("shop.grant_temp_relic_house_loaner.description", "Gain House Loaner for the next 2 rounds. It does not use a charm slot."),
			"currency": "vip",
			"cost": int(blueprint.get("shop_grant_temp_relic_house_loaner_cost", 4)),
			"rarity": "rare",
			"shop_family": "vip_service",
			"relic_id": "house_loaner",
			"sold": false
		})
	return candidates

func _resolve_vip_cost(record: Dictionary, blueprint: Dictionary) -> int:
	var rarity: String = _resolve_catalog_rarity(record)
	var vip_costs: Dictionary = blueprint.get("shop_vip_cost_by_rarity", {
		"common": 1,
		"uncommon": 1,
		"rare": 2,
		"legendary": 3
	})
	return max(1, int(vip_costs.get(rarity, vip_costs.get("common", 1))))

func _decorate_offer(offer: Dictionary, section: String, family: String) -> Dictionary:
	var decorated: Dictionary = offer.duplicate(true)
	decorated["shop_section"] = section
	decorated["shop_family"] = family
	return decorated

func _requires_target_selection(kind: String) -> bool:
	return kind in ["buy_relic", "remove_standard", "upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic", "upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight"]

func _selection_stage_for_kind(kind: String) -> String:
	if kind in ["buy_relic", "upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic"]:
		return "relic"
	if kind in ["upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight"]:
		return "slot"
	return "die"

func _offer_requires_value_choice(kind: String) -> bool:
	return kind in ["upgrade_face_plus_one", "upgrade_face_shift", "upgrade_face_set"]

func _build_target_dice(kind: String, pool_dice: Array, active_target: int) -> Array:
	var targets: Array = []
	match kind:
		"remove_standard":
			if pool_dice.size() <= active_target:
				return targets
			for die_data in pool_dice:
				if die_data is Dictionary:
					targets.append(die_data.duplicate(true))
		"upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic":
			for die_data in pool_dice:
				if die_data is Dictionary and _can_target_die_for_offer(kind, die_data):
					targets.append(die_data.duplicate(true))
	return targets

func _build_target_slots(kind: String, sheet_slots: Array) -> Array:
	var targets: Array = []
	if kind not in ["upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind", "upgrade_sheet_low_chance", "upgrade_sheet_dirty_straight"]:
		return targets
	for slot_data in sheet_slots:
		if slot_data is Dictionary:
			targets.append(slot_data.duplicate(true))
	return targets

func _can_target_die_for_offer(kind: String, die_data: Dictionary) -> bool:
	if kind in ["upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic"]:
		return not _die_has_edition_kind(die_data, _edition_kind_for_offer(kind))
	return true

func _die_has_edition_kind(die_data: Dictionary, edition_kind: String) -> bool:
	for existing_kind in die_data.get("edition_kinds", []):
		if str(existing_kind) == edition_kind:
			return true
	return false

func _edition_kind_for_offer(kind: String) -> String:
	match kind:
		"upgrade_relic_gilded":
			return "gilded"
		"upgrade_relic_holo", "upgrade_die_holo":
			return "holo"
		"upgrade_relic_prismatic", "upgrade_die_prismatic":
			return "prismatic"
		"upgrade_die_foil":
			return "foil"
		_:
			return ""

func _build_value_options(pending_offer: Dictionary, previous_value: int) -> Array:
	var options: Array = []
	match str(pending_offer.get("kind", "")):
		"upgrade_face_plus_one", "upgrade_face_shift":
			var delta_options: Array = pending_offer.get("delta_options", [int(pending_offer.get("delta", 1))])
			for delta_value in delta_options:
				var delta: int = int(delta_value)
				var new_value: int = clampi(previous_value + delta, 1, 6)
				options.append({
					"delta": delta,
					"value": new_value,
					"valid": new_value != previous_value,
					"label": _format_delta(delta)
				})
		"upgrade_face_to_six":
			var target_value: int = int(pending_offer.get("value", 6))
			options.append({
				"delta": target_value - previous_value,
				"value": target_value,
				"valid": target_value != previous_value,
				"label": str(target_value)
			})
		"upgrade_face_set":
			for value_option in pending_offer.get("value_options", []):
				var rewritten_value: int = int(value_option)
				options.append({
					"delta": rewritten_value - previous_value,
					"value": rewritten_value,
					"valid": rewritten_value != previous_value,
					"label": str(rewritten_value)
				})
	return options

func _has_valid_value_option(pending_offer: Dictionary, previous_value: int) -> bool:
	for option in _build_value_options(pending_offer, previous_value):
		if bool(option.get("valid", false)):
			return true
	return false

func _take_distinct_random_values(values: Array, count: int) -> Array:
	var pool: Array = values.duplicate(true)
	pool.shuffle()
	var limit: int = min(max(1, count), pool.size())
	var picked: Array = []
	for index in range(limit):
		picked.append(int(pool[index]))
	picked.sort()
	return picked

func _pick_weighted_family(available_families: Dictionary, weights: Dictionary) -> String:
	var total_weight: float = 0.0
	for family_key in available_families.keys():
		total_weight += max(0.0, float(weights.get(str(family_key), 1.0)))
	if total_weight <= 0.0:
		return str(available_families.keys()[0])
	var roll: float = randf() * total_weight
	var cursor: float = 0.0
	for family_key in available_families.keys():
		cursor += max(0.0, float(weights.get(str(family_key), 1.0)))
		if roll <= cursor:
			return str(family_key)
	return str(available_families.keys()[0])

func _pop_weighted_upgrade_offer(upgrade_candidates: Array, weights: Dictionary) -> Dictionary:
	if upgrade_candidates.is_empty():
		return {}
	var total_weight: float = 0.0
	for offer_data in upgrade_candidates:
		if offer_data is Dictionary:
			total_weight += max(0.0, float(weights.get(str(offer_data.get("kind", "")), 1.0)))
	if total_weight <= 0.0:
		return upgrade_candidates.pop_back()
	var roll: float = randf() * total_weight
	var cursor: float = 0.0
	for index in range(upgrade_candidates.size()):
		var offer_data = upgrade_candidates[index]
		if offer_data is not Dictionary:
			continue
		cursor += max(0.0, float(weights.get(str(offer_data.get("kind", "")), 1.0)))
		if roll <= cursor:
			var selected_offer: Dictionary = upgrade_candidates[index]
			upgrade_candidates.remove_at(index)
			return selected_offer
	return upgrade_candidates.pop_back()

func _format_value_options(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return ", ".join(parts)

func _format_delta(delta: int) -> String:
	return "%+d" % delta

func _pick_weighted_catalog_records(records: Array, count: int, rarity_weights: Dictionary) -> Array:
	var pool: Array = []
	for record in records:
		if record is Dictionary:
			pool.append(record.duplicate(true))
	var picked: Array = []
	while not pool.is_empty() and picked.size() < count:
		var total_weight: float = 0.0
		for record in pool:
			total_weight += _get_catalog_weight(record, rarity_weights)
		var picked_index: int = 0
		if total_weight > 0.0:
			var roll: float = randf() * total_weight
			var cursor: float = 0.0
			for index in range(pool.size()):
				cursor += _get_catalog_weight(pool[index], rarity_weights)
				if roll <= cursor:
					picked_index = index
					break
		else:
			picked_index = randi_range(0, pool.size() - 1)
		picked.append(pool[picked_index].duplicate(true))
		pool.remove_at(picked_index)
	return picked

func _get_catalog_weight(record: Dictionary, rarity_weights: Dictionary) -> float:
	var explicit_weight: float = float(record.get("weight", -1.0))
	if explicit_weight > 0.0:
		return explicit_weight
	var rarity: String = _resolve_catalog_rarity(record)
	return max(0.0, float(rarity_weights.get(rarity, rarity_weights.get("common", 1.0))))

func _resolve_catalog_rarity(record: Dictionary) -> String:
	var explicit_rarity: String = str(record.get("rarity", ""))
	if explicit_rarity != "":
		return explicit_rarity
	var cost: int = int(record.get("cost", 0))
	if cost >= 11:
		return "legendary"
	if cost >= 10:
		return "rare"
	if cost >= 8:
		return "uncommon"
	return "common"

func _find_die(pool_dice: Array, die_id: String) -> Dictionary:
	if die_id == "":
		return {}
	for die_data in pool_dice:
		if die_data is not Dictionary:
			continue
		if str(die_data.get("id", "")) == die_id:
			return die_data.duplicate(true)
	return {}

func _next_offer_id() -> String:
	var offer_id: String = "offer_%d" % _next_offer_serial
	_next_offer_serial += 1
	return offer_id
