class_name RunEventState
extends RefCounted

var current_event: Dictionary = {}
var selected_choice: Dictionary = {}
var selected_die_id: String = ""
var selected_slot_id: String = ""
var stage: String = "idle"

func reset() -> void:
	clear()

func clear() -> void:
	current_event.clear()
	selected_choice.clear()
	selected_die_id = ""
	selected_slot_id = ""
	stage = "idle"

func is_active() -> bool:
	return stage != "idle" and not current_event.is_empty()

func get_save_data() -> Dictionary:
	return {
		"current_event": current_event.duplicate(true),
		"selected_choice": selected_choice.duplicate(true),
		"selected_die_id": selected_die_id,
		"selected_slot_id": selected_slot_id,
		"stage": stage
	}

func load_from_save(data: Dictionary) -> void:
	current_event = _copy_dictionary(data.get("current_event", {}))
	selected_choice = _copy_dictionary(data.get("selected_choice", {}))
	selected_die_id = str(data.get("selected_die_id", ""))
	selected_slot_id = str(data.get("selected_slot_id", ""))
	stage = str(data.get("stage", "idle"))
	if current_event.is_empty():
		clear()

func refresh_localized_strings() -> void:
	if not current_event.is_empty():
		current_event = Localization.localize_record(current_event)
	if not selected_choice.is_empty():
		selected_choice = Localization.localize_record(selected_choice)

func open_event(event_definition: Dictionary, pool_dice: Array, active_target: int, sheet_slots: Array = []) -> Dictionary:
	clear()
	var normalized_event: Dictionary = _normalize_event(event_definition)
	if normalized_event.is_empty():
		return {}
	if not _has_any_available_choice(normalized_event, pool_dice, active_target, sheet_slots):
		return {}
	current_event = normalized_event
	stage = "choice"
	return current_event.duplicate(true)

func open_random_event(event_catalog: Array, rng: RandomNumberGenerator, pool_dice: Array, active_target: int, sheet_slots: Array = []) -> Dictionary:
	clear()
	var viable_events: Array = []
	for event_definition in event_catalog:
		if event_definition is not Dictionary:
			continue
		var normalized_event: Dictionary = _normalize_event(event_definition)
		if _has_any_available_choice(normalized_event, pool_dice, active_target, sheet_slots):
			viable_events.append(normalized_event)
	if viable_events.is_empty():
		return {}
	var event_index: int = 0
	if viable_events.size() > 1:
		event_index = rng.randi_range(0, viable_events.size() - 1)
	return open_event(viable_events[event_index], pool_dice, active_target, sheet_slots)

func choose_choice(index: int, pool_dice: Array, active_target: int, sheet_slots: Array = []) -> Dictionary:
	if stage != "choice":
		return {}
	var choices: Array = current_event.get("choices", [])
	if index < 0 or index >= choices.size():
		return {}
	var choice_data: Dictionary = choices[index].duplicate(true)
	if not _is_choice_available(choice_data, pool_dice, active_target, sheet_slots):
		return {}
	selected_choice = choice_data
	selected_die_id = ""
	selected_slot_id = ""
	match _choice_target_mode(selected_choice):
		"none":
			var resolution: Dictionary = build_resolution_shell()
			for key in selected_choice.keys():
				if not resolution.has(key):
					resolution[key] = selected_choice[key]
			resolution["resolved"] = true
			return resolution
		"slot":
			stage = "slot"
			return selected_choice.duplicate(true)
		_:
			stage = "die"
			return selected_choice.duplicate(true)

func prepare_die_selection(die_id: String, pool_dice: Array, active_target: int) -> Dictionary:
	if stage != "die" or selected_choice.is_empty() or die_id == "":
		return {}
	var die_data: Dictionary = _find_die(pool_dice, die_id)
	if die_data.is_empty():
		return {}
	if not _is_target_die_valid(selected_choice, die_data, pool_dice, active_target):
		return {}
	selected_die_id = die_id
	selected_slot_id = ""
	var target_mode: String = _choice_target_mode(selected_choice)
	if target_mode == "face":
		stage = "face"
		die_data["resolved"] = false
		die_data["stage"] = "face"
		return die_data
	die_data["resolved"] = true
	die_data["stage"] = "die"
	return die_data

func prepare_slot_selection(slot_id: String, sheet_slots: Array) -> Dictionary:
	if stage != "slot" or selected_choice.is_empty() or slot_id == "":
		return {}
	var slot_data: Dictionary = _find_slot(sheet_slots, slot_id)
	if slot_data.is_empty():
		return {}
	if not _is_target_slot_valid(selected_choice, slot_data, sheet_slots):
		return {}
	selected_slot_id = slot_id
	selected_die_id = ""
	slot_data["resolved"] = true
	slot_data["stage"] = "slot"
	return slot_data

func get_selected_choice() -> Dictionary:
	return selected_choice.duplicate(true)

func get_selected_die_id() -> String:
	return selected_die_id

func get_selected_slot_id() -> String:
	return selected_slot_id

func build_resolution_shell(extra_data: Dictionary = {}) -> Dictionary:
	if selected_choice.is_empty():
		return {}
	var resolution: Dictionary = {
		"event_id": str(current_event.get("id", "")),
		"event_label": str(current_event.get("label", "Event")),
		"choice_id": str(selected_choice.get("id", "")),
		"choice_label": str(selected_choice.get("label", "Choice")),
		"effect_kind": str(selected_choice.get("effect_kind", "")),
		"gold_delta": int(selected_choice.get("gold_delta", 0))
	}
	for key in extra_data.keys():
		resolution[key] = extra_data[key]
	return resolution

func step_back(pool_dice: Array, active_target: int, sheet_slots: Array = []) -> Dictionary:
	match stage:
		"face":
			selected_die_id = ""
			stage = "die"
		"slot":
			selected_slot_id = ""
			stage = "choice"
		"die":
			selected_choice.clear()
			selected_die_id = ""
			selected_slot_id = ""
			stage = "choice"
		_:
			return {}
	return get_snapshot(pool_dice, active_target, sheet_slots)

func get_snapshot(pool_dice: Array, active_target: int, sheet_slots: Array = []) -> Dictionary:
	_sanitize_stage(pool_dice, active_target, sheet_slots)
	if not is_active():
		return {
			"active": false,
			"stage": "idle"
		}
	return {
		"active": true,
		"id": str(current_event.get("id", "")),
		"label": str(current_event.get("label", "Event")),
		"description": str(current_event.get("description", "")),
		"stage": stage,
		"choices": _decorate_choices(current_event.get("choices", []), pool_dice, active_target, sheet_slots),
		"selected_choice_id": str(selected_choice.get("id", "")),
		"selected_choice_label": str(selected_choice.get("label", "")),
		"selected_choice_description": str(selected_choice.get("description", "")),
		"selected_die_id": selected_die_id,
		"selected_slot_id": selected_slot_id,
		"selected_die": _find_die(pool_dice, selected_die_id),
		"selected_slot": _find_slot(sheet_slots, selected_slot_id),
		"target_dice": _build_target_dice(pool_dice, active_target),
		"target_slots": _build_target_slots(sheet_slots)
	}

func _sanitize_stage(pool_dice: Array, active_target: int, sheet_slots: Array = []) -> void:
	match stage:
		"face":
			if selected_choice.is_empty():
				stage = "choice"
				selected_die_id = ""
				selected_slot_id = ""
				return
			if _choice_target_mode(selected_choice) != "face":
				stage = "die"
				selected_die_id = ""
				selected_slot_id = ""
				return
			if _find_die(pool_dice, selected_die_id).is_empty():
				stage = "die"
				selected_die_id = ""
		"slot":
			if selected_choice.is_empty():
				stage = "choice"
				selected_slot_id = ""
				return
			if _choice_target_mode(selected_choice) != "slot":
				stage = "choice"
				selected_slot_id = ""
				return
			if not _build_target_slots(sheet_slots).is_empty() and _find_slot(sheet_slots, selected_slot_id).is_empty():
				selected_slot_id = ""
		"die":
			if selected_choice.is_empty():
				stage = "choice"
				selected_die_id = ""
				selected_slot_id = ""
				return
			if _build_target_dice(pool_dice, active_target).is_empty():
				stage = "choice"
				selected_choice.clear()
				selected_die_id = ""
				selected_slot_id = ""

func _normalize_event(source) -> Dictionary:
	if source is not Dictionary:
		return {}
	return Localization.localize_record(source.duplicate(true))

func _decorate_choices(choices: Array, pool_dice: Array, active_target: int, sheet_slots: Array = []) -> Array:
	var decorated: Array = []
	for choice_data in choices:
		if choice_data is not Dictionary:
			continue
		var entry: Dictionary = choice_data.duplicate(true)
		entry["available"] = _is_choice_available(entry, pool_dice, active_target, sheet_slots)
		decorated.append(entry)
	return decorated

func _build_target_dice(pool_dice: Array, active_target: int) -> Array:
	if selected_choice.is_empty():
		return []
	var targets: Array = []
	for die_data in pool_dice:
		if die_data is not Dictionary:
			continue
		if _is_target_die_valid(selected_choice, die_data, pool_dice, active_target):
			targets.append(die_data.duplicate(true))
	return targets

func _build_target_slots(sheet_slots: Array) -> Array:
	if selected_choice.is_empty():
		return []
	var targets: Array = []
	for slot_data in sheet_slots:
		if slot_data is not Dictionary:
			continue
		if _is_target_slot_valid(selected_choice, slot_data, sheet_slots):
			targets.append(slot_data.duplicate(true))
	return targets

func _has_any_available_choice(event_data: Dictionary, pool_dice: Array, active_target: int, sheet_slots: Array = []) -> bool:
	for choice_data in event_data.get("choices", []):
		if choice_data is Dictionary and _is_choice_available(choice_data, pool_dice, active_target, sheet_slots):
			return true
	return false

func _is_choice_available(choice_data: Dictionary, pool_dice: Array, active_target: int, sheet_slots: Array = []) -> bool:
	var effect_kind: String = str(choice_data.get("effect_kind", ""))
	match effect_kind:
		"take_deal", "skip_event", "gain_gold", "gain_die", "gain_relic", "upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics":
			return true
		"redraw_from_reserve":
			return _has_active_and_reserve(pool_dice)
		"purge_standard":
			return _find_target_dice(effect_kind, pool_dice, active_target).size() > 0
		"shift_face", "set_face", "replace_faces":
			return not pool_dice.is_empty()
		"replace_sheet_slot":
			return _find_target_slots(effect_kind, sheet_slots).size() > 0
		_:
			return _find_target_dice(effect_kind, pool_dice, active_target).size() > 0

func _is_target_die_valid(choice_data: Dictionary, die_data: Dictionary, pool_dice: Array, active_target: int) -> bool:
	var die_id: String = str(die_data.get("id", ""))
	if die_id == "":
		return false
	for candidate in _find_target_dice(str(choice_data.get("effect_kind", "")), pool_dice, active_target):
		if str(candidate.get("id", "")) == die_id:
			return true
	return false

func _is_target_slot_valid(choice_data: Dictionary, slot_data: Dictionary, sheet_slots: Array) -> bool:
	var slot_id: String = str(slot_data.get("slot_id", ""))
	if slot_id == "":
		return false
	for candidate in _find_target_slots(str(choice_data.get("effect_kind", "")), sheet_slots):
		if str(candidate.get("slot_id", "")) == slot_id:
			return true
	return false

func _find_target_dice(effect_kind: String, pool_dice: Array, active_target: int) -> Array:
	var targets: Array = []
	match effect_kind:
		"redraw_from_reserve":
			for die_data in pool_dice:
				if die_data is Dictionary and str(die_data.get("zone", "")) == "active":
					targets.append(die_data)
		"purge_standard":
			if pool_dice.size() <= active_target:
				return targets
			for die_data in pool_dice:
				if die_data is Dictionary:
					targets.append(die_data)
		_:
			for die_data in pool_dice:
				if die_data is Dictionary:
					targets.append(die_data)
	return targets

func _find_target_slots(effect_kind: String, sheet_slots: Array) -> Array:
	var targets: Array = []
	match effect_kind:
		"replace_sheet_slot":
			for slot_data in sheet_slots:
				if slot_data is Dictionary:
					targets.append(slot_data)
	return targets

func _has_active_and_reserve(pool_dice: Array) -> bool:
	var has_active: bool = false
	var has_reserve: bool = false
	for die_data in pool_dice:
		if die_data is not Dictionary:
			continue
		var zone: String = str(die_data.get("zone", ""))
		if zone == "active":
			has_active = true
		elif zone == "reserve":
			has_reserve = true
	return has_active and has_reserve

func _choice_target_mode(choice_data: Dictionary) -> String:
	match str(choice_data.get("effect_kind", "")):
		"take_deal", "skip_event", "gain_gold", "gain_die", "gain_relic", "upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics":
			return "none"
		"shift_face", "set_face":
			return "face"
		"replace_sheet_slot":
			return "slot"
		_:
			return "die"

func _find_die(pool_dice: Array, die_id: String) -> Dictionary:
	if die_id == "":
		return {}
	for die_data in pool_dice:
		if die_data is not Dictionary:
			continue
		if str(die_data.get("id", "")) == die_id:
			return die_data.duplicate(true)
	return {}

func _find_slot(sheet_slots: Array, slot_id: String) -> Dictionary:
	if slot_id == "":
		return {}
	for slot_data in sheet_slots:
		if slot_data is not Dictionary:
			continue
		if str(slot_data.get("slot_id", "")) == slot_id:
			return slot_data.duplicate(true)
	return {}

func _copy_dictionary(value) -> Dictionary:
	if value is Dictionary:
		return value.duplicate(true)
	return {}
