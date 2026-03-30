class_name RunDiceBag
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")

var dice_pool: Array = []
var active_dice_ids: Array[String] = []
var reserve_dice_ids: Array[String] = []
var _next_die_serial: int = 1

func reset(starting_pool_size: int) -> void:
	dice_pool.clear()
	active_dice_ids.clear()
	reserve_dice_ids.clear()
	_next_die_serial = 1
	for _index in range(starting_pool_size):
		add_die_to_pool(_build_standard_die())

func reset_round_charges() -> void:
	for index in range(dice_pool.size()):
		dice_pool[index] = _apply_runtime_presentation(_localize_die_record(_reset_round_charge_state(dice_pool[index])))

func consume_retrigger_charge(die_id: String) -> bool:
	if die_id == "":
		return false
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return false
	var die_data: Dictionary = dice_pool[die_index].duplicate(true)
	var charges_per_round: int = int(die_data.get("retrigger_charges_per_round", 0))
	if charges_per_round <= 0:
		return false
	var charges_remaining: int = int(die_data.get("retrigger_charges_remaining", charges_per_round))
	if charges_remaining <= 0:
		return false
	die_data["retrigger_charges_remaining"] = charges_remaining - 1
	dice_pool[die_index] = _apply_runtime_presentation(_localize_die_record(die_data))
	return true

func consume_burnout_activation(die_id: String) -> bool:
	if die_id == "":
		return false
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return false
	var die_data: Dictionary = dice_pool[die_index].duplicate(true)
	var burnout_total: int = int(die_data.get("burnout_activations", 0))
	if burnout_total <= 0:
		return false
	var burnout_remaining: int = int(die_data.get("burnout_activations_remaining", burnout_total))
	if burnout_remaining <= 0:
		return false
	burnout_remaining -= 1
	die_data["burnout_activations_remaining"] = burnout_remaining
	die_data["burned_out"] = burnout_remaining <= 0
	dice_pool[die_index] = _apply_runtime_presentation(_localize_die_record(die_data))
	return true

func has_enough_dice(active_target: int) -> bool:
	return dice_pool.size() >= active_target

func has_reserve_dice() -> bool:
	return not reserve_dice_ids.is_empty()

func get_pool_size() -> int:
	return dice_pool.size()

func get_active_count() -> int:
	return active_dice_ids.size()

func get_reserve_dice_count() -> int:
	return max(0, dice_pool.size() - active_dice_ids.size())

func get_active_dice() -> Array:
	var active_dice: Array = []
	for die_id in active_dice_ids:
		active_dice.append(get_die_by_id(die_id))
	return active_dice

func get_reserve_dice() -> Array:
	var reserve_dice: Array = []
	for die_id in reserve_dice_ids:
		reserve_dice.append(get_die_by_id(die_id))
	return reserve_dice

func get_pool_dice() -> Array:
	var pool_view: Array = []
	for die_data in dice_pool:
		var entry: Dictionary = die_data.duplicate(true)
		var die_id: String = str(entry.get("id", ""))
		if active_dice_ids.has(die_id):
			entry["zone"] = "active"
		elif reserve_dice_ids.has(die_id):
			entry["zone"] = "reserve"
		else:
			entry["zone"] = "bag"
		pool_view.append(entry)
	return pool_view

func get_save_data() -> Dictionary:
	return {
		"dice_pool": dice_pool.duplicate(true),
		"active_dice_ids": active_dice_ids.duplicate(),
		"reserve_dice_ids": reserve_dice_ids.duplicate(),
		"next_die_serial": _next_die_serial
	}

func load_from_save(data: Dictionary) -> void:
	dice_pool.clear()
	for die_data in data.get("dice_pool", []):
		if die_data is Dictionary:
			dice_pool.append(_normalize_die_definition(die_data))
	active_dice_ids = _normalize_zone_ids(data.get("active_dice_ids", []))
	reserve_dice_ids = _normalize_zone_ids(data.get("reserve_dice_ids", []))
	_next_die_serial = max(int(data.get("next_die_serial", 1)), 1)
	_sanitize_zone_state()

func refresh_localized_strings() -> void:
	for index in range(dice_pool.size()):
		dice_pool[index] = _apply_runtime_presentation(_localize_die_record(_normalize_runtime_state(dice_pool[index])))

func draw_active_dice(active_target: int) -> void:
	active_dice_ids.clear()
	reserve_dice_ids.clear()
	var shuffled_pool: Array = dice_pool.duplicate(true)
	shuffled_pool.shuffle()
	for index in range(shuffled_pool.size()):
		var die_data: Dictionary = shuffled_pool[index]
		var die_id: String = str(die_data.get("id", ""))
		if index < active_target:
			active_dice_ids.append(die_id)
		else:
			reserve_dice_ids.append(die_id)

func roll_active_values(current_values: Array, held: Array, rng: RandomNumberGenerator) -> Array:
	var next_values: Array = []
	for value in current_values:
		next_values.append(int(value))
	while next_values.size() < active_dice_ids.size():
		next_values.append(1)
	var active_dice: Array = get_active_dice()
	for index in range(active_dice.size()):
		if index < held.size() and bool(held[index]):
			continue
		next_values[index] = _roll_face_value(active_dice[index], rng)
	return next_values

func roll_die_value_by_id(die_id: String, rng: RandomNumberGenerator) -> int:
	var die_data: Dictionary = get_die_by_id(die_id)
	if die_data.is_empty():
		return rng.randi_range(1, 6)
	return _roll_face_value(die_data, rng)

func get_active_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var modifier_context: Dictionary = build_modifier_context()
	for key in context.keys():
		modifier_context[key] = context[key]
	var total: int = 0
	var sources: Array = []
	for die_data in get_active_dice():
		if bool(die_data.get("burned_out", false)):
			continue
		var die_bonus: int = ScoringModifierRulesClass.get_additive_bonus(die_data, category_id, matched, modifier_context)
		if die_bonus != 0:
			sources.append({
				"source_type": "die",
				"id": str(die_data.get("id", "")),
				"label": str(die_data.get("label", Localization.text("common.die", "Die"))),
				"bonus": die_bonus
			})
			total += die_bonus
	return {
		"total": total,
		"sources": sources
	}

func get_active_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var modifier_context: Dictionary = build_modifier_context()
	for key in context.keys():
		modifier_context[key] = context[key]
	var total: int = 0
	var sources: Array = []
	for die_data in get_active_dice():
		if bool(die_data.get("burned_out", false)):
			continue
		var die_mult_bonus: int = ScoringModifierRulesClass.get_mult_bonus(die_data, category_id, matched, modifier_context)
		if die_mult_bonus != 0:
			sources.append({
				"source_type": "die",
				"id": str(die_data.get("id", "")),
				"label": str(die_data.get("label", Localization.text("common.die", "Die"))),
				"mult_bonus": die_mult_bonus
			})
			total += die_mult_bonus
	return {
		"total": total,
		"sources": sources
	}

func get_active_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_active_score_xmult(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func build_modifier_context() -> Dictionary:
	return {
		"pool_size": get_pool_size(),
		"active_count": get_active_count(),
		"reserve_count": get_reserve_dice_count(),
		"modified_pool_count": _count_modified_dice(dice_pool),
		"modified_active_count": _count_modified_dice(get_active_dice())
	}

func get_active_index_by_id(die_id: String) -> int:
	return active_dice_ids.find(die_id)

func add_die_to_pool(die_definition: Dictionary) -> String:
	var die_data: Dictionary = _normalize_die_definition(die_definition)
	var die_id: String = str(die_data.get("id", ""))
	if die_id == "":
		die_id = "die_%d" % _next_die_serial
		_next_die_serial += 1
		die_data["id"] = die_id
	else:
		die_data["id"] = "die_%d_%s" % [_next_die_serial, die_id]
		_next_die_serial += 1
	dice_pool.append(die_data)
	return str(die_data.get("id", die_id))

func can_purge_die(active_target: int) -> bool:
	return get_pool_size() > active_target and _find_purgeable_die_id() != ""

func get_purgeable_dice(active_target: int) -> Array:
	var purgeable: Array = []
	if get_pool_size() <= active_target:
		return purgeable
	for die_data in dice_pool:
		purgeable.append(die_data.duplicate(true))
	return purgeable

func purge_die() -> Dictionary:
	var die_id: String = _find_purgeable_die_id()
	if die_id == "":
		return {}
	var removed: Dictionary = get_die_by_id(die_id)
	_remove_die_from_pool(die_id)
	return removed

func purge_die_by_id(die_id: String, active_target: int) -> Dictionary:
	if die_id == "":
		return {}
	if get_pool_size() <= active_target:
		return {}
	var removed: Dictionary = get_die_by_id(die_id)
	if removed.is_empty():
		return {}
	_remove_die_from_pool(die_id)
	return removed

func can_purge_standard_die(active_target: int) -> bool:
	return can_purge_die(active_target)

func get_purgeable_standard_dice(active_target: int) -> Array:
	return get_purgeable_dice(active_target)

func purge_standard_die() -> Dictionary:
	return purge_die()

func purge_standard_die_by_id(die_id: String, active_target: int) -> Dictionary:
	return purge_die_by_id(die_id, active_target)

func can_swap_active_with_reserve(active_index: int, reserve_die_id: String) -> bool:
	if active_index < 0 or active_index >= active_dice_ids.size():
		return false
	if reserve_die_id == "":
		return false
	return reserve_dice_ids.has(reserve_die_id)

func swap_active_with_reserve(active_index: int, reserve_die_id: String) -> Dictionary:
	if not can_swap_active_with_reserve(active_index, reserve_die_id):
		return {}
	var reserve_index: int = reserve_dice_ids.find(reserve_die_id)
	if reserve_index < 0:
		return {}
	var outgoing_die_id: String = active_dice_ids[active_index]
	var outgoing_die: Dictionary = get_die_by_id(outgoing_die_id)
	var incoming_die: Dictionary = get_die_by_id(reserve_die_id)
	active_dice_ids[active_index] = reserve_die_id
	reserve_dice_ids[reserve_index] = outgoing_die_id
	return {
		"active_index": active_index,
		"outgoing_die_id": outgoing_die_id,
		"outgoing_die": outgoing_die,
		"incoming_die_id": reserve_die_id,
		"incoming_die": incoming_die,
		"active_dice": get_active_dice(),
		"reserve_dice": get_reserve_dice()
	}

func swap_active_with_random_reserve(active_index: int, rng: RandomNumberGenerator) -> Dictionary:
	if active_index < 0 or active_index >= active_dice_ids.size() or reserve_dice_ids.is_empty():
		return {}
	var reserve_die_id: String = reserve_dice_ids[rng.randi_range(0, reserve_dice_ids.size() - 1)]
	return swap_active_with_reserve(active_index, reserve_die_id)

func modify_die_face_value(die_id: String, face_index: int, delta: int) -> Dictionary:
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return {}
	var faces: Array = _normalize_faces(dice_pool[die_index].get("faces", []))
	if face_index < 0 or face_index >= faces.size():
		return {}
	var previous_value: int = int(faces[face_index])
	var updated_value: int = _sanitize_face_value(previous_value + delta)
	faces[face_index] = updated_value
	dice_pool[die_index]["faces"] = faces
	_mark_die_as_modified(die_index)
	return {
		"die_id": die_id,
		"die_label": str(dice_pool[die_index].get("label", Localization.text("common.die", "Die"))),
		"face_index": face_index,
		"face_number": face_index + 1,
		"previous_value": previous_value,
		"new_value": updated_value,
		"die": dice_pool[die_index].duplicate(true)
	}

func set_die_face_value(die_id: String, face_index: int, value: int) -> Dictionary:
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return {}
	var faces: Array = _normalize_faces(dice_pool[die_index].get("faces", []))
	if face_index < 0 or face_index >= faces.size():
		return {}
	var previous_value: int = int(faces[face_index])
	var updated_value: int = _sanitize_face_value(value)
	faces[face_index] = updated_value
	dice_pool[die_index]["faces"] = faces
	_mark_die_as_modified(die_index)
	return {
		"die_id": die_id,
		"die_label": str(dice_pool[die_index].get("label", Localization.text("common.die", "Die"))),
		"face_index": face_index,
		"face_number": face_index + 1,
		"previous_value": previous_value,
		"new_value": updated_value,
		"die": dice_pool[die_index].duplicate(true)
	}

func replace_die_faces(die_id: String, new_faces: Array) -> Dictionary:
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return {}
	var normalized_faces: Array = _normalize_faces(new_faces)
	dice_pool[die_index]["faces"] = normalized_faces
	_mark_die_as_modified(die_index)
	return {
		"die_id": die_id,
		"die_label": str(dice_pool[die_index].get("label", Localization.text("common.die", "Die"))),
		"faces": normalized_faces.duplicate(true),
		"die": dice_pool[die_index].duplicate(true)
	}

func can_apply_edition(die_id: String, edition_kind: String) -> bool:
	if die_id == "" or edition_kind == "":
		return false
	for die_data in dice_pool:
		if str(die_data.get("id", "")) != die_id:
			continue
		return not _get_edition_kinds(die_data).has(edition_kind)
	return false

func apply_edition(die_id: String, edition_data: Dictionary) -> Dictionary:
	var edition_kind: String = str(edition_data.get("edition_kind", ""))
	if not can_apply_edition(die_id, edition_kind):
		return {}
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return {}
	var die_data: Dictionary = dice_pool[die_index].duplicate(true)
	var edition_kinds: Array = _get_edition_kinds(die_data)
	edition_kinds.append(edition_kind)
	die_data["edition_kinds"] = edition_kinds
	die_data["flat_bonus"] = int(die_data.get("flat_bonus", 0)) + int(edition_data.get("flat_bonus", 0))
	die_data["mult_bonus"] = int(die_data.get("mult_bonus", 0)) + int(edition_data.get("mult_bonus", 0))
	die_data["mult_bonus"] += CategoryAliasesClass.multiplier_to_mult_bonus(float(edition_data.get("matched_multiplier", 1.0)))
	die_data = _apply_runtime_presentation(_localize_die_record(die_data))
	dice_pool[die_index] = die_data
	return {
		"die_id": die_id,
		"die_label": str(die_data.get("label", Localization.text("common.die", "Die"))),
		"edition_kind": edition_kind,
		"edition_label": _edition_label(edition_kind)
	}

func get_die_by_id(die_id: String) -> Dictionary:
	var die_index: int = _find_die_index(die_id)
	if die_index < 0:
		return {}
	return dice_pool[die_index].duplicate(true)

func _find_die_index(die_id: String) -> int:
	for index in range(dice_pool.size()):
		var die_data: Dictionary = dice_pool[index]
		if str(die_data.get("id", "")) == die_id:
			return index
	return -1

func _build_standard_die() -> Dictionary:
	return {
		"type": "standard",
		"label": Localization.text("common.standard_die", "Standard"),
		"faces": [1, 2, 3, 4, 5, 6],
		"is_modified": false,
		"tags": ["base"]
	}

func _find_purgeable_die_id() -> String:
	for die_id in reserve_dice_ids:
		if not get_die_by_id(die_id).is_empty():
			return die_id
	for die_data in dice_pool:
		var die_id: String = str(die_data.get("id", ""))
		if die_id != "":
			return die_id
	return ""

func _remove_die_from_pool(die_id: String) -> void:
	for index in range(dice_pool.size()):
		var die_data: Dictionary = dice_pool[index]
		if str(die_data.get("id", "")) == die_id:
			dice_pool.remove_at(index)
			break
	active_dice_ids.erase(die_id)
	reserve_dice_ids.erase(die_id)

func _roll_face_value(die_data: Dictionary, rng: RandomNumberGenerator) -> int:
	var faces: Array = die_data.get("faces", [1, 2, 3, 4, 5, 6])
	if faces.is_empty():
		return rng.randi_range(1, 6)
	var face_index: int = rng.randi_range(0, faces.size() - 1)
	return int(faces[face_index])

func _normalize_die_definition(die_definition: Dictionary) -> Dictionary:
	var source_definition: Dictionary = die_definition.duplicate(true)
	if str(source_definition.get("type", "")) != "standard":
		source_definition = _refresh_special_die_definition(source_definition)
	var die_data: Dictionary = CategoryAliasesClass.normalize_scoring_definition(source_definition)
	if str(die_data.get("label", "")) == "":
		die_data["label"] = Localization.text("common.special_die", "Special Die")
	if not die_data.has("type"):
		die_data["type"] = "special"
	die_data["faces"] = _normalize_faces(die_data.get("faces", []))
	die_data["is_modified"] = bool(die_data.get("is_modified", false))
	if not die_data.has("tags"):
		die_data["tags"] = []
	die_data = _normalize_runtime_state(die_data)
	return _apply_runtime_presentation(_localize_die_record(die_data))

func _refresh_special_die_definition(source_definition: Dictionary) -> Dictionary:
	var template_id: String = _resolve_special_die_template_id(source_definition)
	if template_id == "":
		return source_definition
	var latest_definition: Dictionary = ContentRegistry.get_special_die(template_id)
	if latest_definition.is_empty():
		var fallback_definition: Dictionary = source_definition.duplicate(true)
		fallback_definition["template_id"] = template_id
		return fallback_definition
	var resolved_definition: Dictionary = latest_definition.duplicate(true)
	for key in source_definition.keys():
		resolved_definition[key] = source_definition[key]
	resolved_definition["template_id"] = template_id
	resolved_definition["id"] = str(source_definition.get("id", template_id))
	resolved_definition["faces"] = _normalize_faces(source_definition.get("faces", resolved_definition.get("faces", [])))
	resolved_definition["is_modified"] = bool(source_definition.get("is_modified", false))
	return resolved_definition

func _resolve_special_die_template_id(source_definition: Dictionary) -> String:
	var template_id: String = str(source_definition.get("template_id", ""))
	if template_id != "":
		return template_id
	if str(source_definition.get("type", "")) == "standard":
		return ""
	var die_id: String = str(source_definition.get("id", ""))
	if die_id.begins_with("die_"):
		var parts: PackedStringArray = die_id.split("_", false, 2)
		if parts.size() >= 3:
			return str(parts[2])
	return die_id

func _mark_die_as_modified(die_index: int) -> void:
	if die_index < 0 or die_index >= dice_pool.size():
		return
	dice_pool[die_index]["is_modified"] = true

func _normalize_faces(source_faces: Array) -> Array:
	var faces: Array = []
	for value in source_faces:
		faces.append(_sanitize_face_value(int(value)))
	if faces.size() == 6:
		return faces
	if faces.is_empty():
		return [1, 2, 3, 4, 5, 6]
	while faces.size() < 6:
		faces.append(_sanitize_face_value(int(faces[faces.size() - 1])))
	while faces.size() > 6:
		faces.remove_at(faces.size() - 1)
	return faces

func _sanitize_face_value(value: int) -> int:
	return clamp(value, 1, 6)

func _normalize_zone_ids(values: Array) -> Array[String]:
	var ids: Array[String] = []
	for value in values:
		var die_id: String = str(value)
		if die_id != "" and not ids.has(die_id):
			ids.append(die_id)
	return ids

func _sanitize_zone_state() -> void:
	var known_ids: Array[String] = []
	for die_data in dice_pool:
		var die_id: String = str(die_data.get("id", ""))
		if die_id != "":
			known_ids.append(die_id)
	var sanitized_active: Array[String] = []
	for die_id in active_dice_ids:
		if known_ids.has(die_id) and not sanitized_active.has(die_id):
			sanitized_active.append(die_id)
	active_dice_ids = sanitized_active
	var sanitized_reserve: Array[String] = []
	for die_id in reserve_dice_ids:
		if known_ids.has(die_id) and not active_dice_ids.has(die_id) and not sanitized_reserve.has(die_id):
			sanitized_reserve.append(die_id)
	for die_id in known_ids:
		if not active_dice_ids.has(die_id) and not sanitized_reserve.has(die_id):
			sanitized_reserve.append(die_id)
	reserve_dice_ids = sanitized_reserve

func _count_modified_dice(dice_list: Array) -> int:
	var total: int = 0
	for die_data in dice_list:
		if not (die_data is Dictionary):
			continue
		if bool(die_data.get("is_modified", false)):
			total += 1
	return total

func _localize_die_record(die_data: Dictionary) -> Dictionary:
	var localized: Dictionary = die_data.duplicate(true)
	if str(localized.get("type", "")) == "standard":
		localized["label"] = Localization.text("common.standard_die", "Standard")
	else:
		localized = Localization.localize_record(localized)
	return localized

func _get_edition_kinds(die_data: Dictionary) -> Array:
	var kinds: Array = []
	for edition_kind in die_data.get("edition_kinds", []):
		var normalized_kind: String = str(edition_kind)
		if normalized_kind != "" and not kinds.has(normalized_kind):
			kinds.append(normalized_kind)
	return kinds

func _apply_runtime_presentation(die_data: Dictionary) -> Dictionary:
	var presented: Dictionary = die_data.duplicate(true)
	var edition_kinds: Array = _get_edition_kinds(presented)
	var description: String = str(presented.get("description", ""))
	var extra_lines: Array[String] = []
	if not edition_kinds.is_empty():
		var edition_labels: Array[String] = []
		for edition_kind in edition_kinds:
			edition_labels.append(_edition_label(str(edition_kind)))
		var edition_suffix: String = " [%s]" % ", ".join(edition_labels)
		presented["label"] = "%s%s" % [str(presented.get("label", Localization.text("common.die", "Die"))), edition_suffix]
		extra_lines.append(Localization.textf("ui.edition.list", {
			"editions": ", ".join(edition_labels)
		}, "Editions: {editions}"))
	var charges_per_round: int = int(presented.get("retrigger_charges_per_round", 0))
	if charges_per_round > 0:
		extra_lines.append(Localization.textf("ui.runtime.charge_line", {
			"current": int(presented.get("retrigger_charges_remaining", charges_per_round)),
			"max": charges_per_round
		}, "Charges {current}/{max}"))
	var burnout_total: int = int(presented.get("burnout_activations", 0))
	if bool(presented.get("burned_out", false)):
		extra_lines.append(Localization.text("ui.runtime.burned_out", "Burned out"))
	elif burnout_total > 0:
		extra_lines.append(Localization.textf("ui.runtime.fuse_line", {
			"current": int(presented.get("burnout_activations_remaining", burnout_total)),
			"max": burnout_total
		}, "Fuse {current}/{max}"))
	if extra_lines.is_empty():
		return presented
	presented["description"] = "\n".join(extra_lines) if description == "" else "%s\n%s" % [description, "\n".join(extra_lines)]
	return presented

func _normalize_runtime_state(record: Dictionary, reset_to_full: bool = false) -> Dictionary:
	var normalized: Dictionary = record.duplicate(true)
	var charges_per_round: int = max(0, int(normalized.get("retrigger_charges_per_round", 0)))
	if charges_per_round <= 0:
		normalized.erase("retrigger_charges_remaining")
	else:
		if reset_to_full:
			normalized["retrigger_charges_remaining"] = charges_per_round
		else:
			normalized["retrigger_charges_remaining"] = clampi(int(normalized.get("retrigger_charges_remaining", charges_per_round)), 0, charges_per_round)
	var burnout_total: int = max(0, int(normalized.get("burnout_activations", 0)))
	if burnout_total <= 0:
		normalized.erase("burnout_activations_remaining")
		normalized.erase("burned_out")
	else:
		if reset_to_full:
			normalized["burnout_activations_remaining"] = burnout_total
			normalized["burned_out"] = false
		else:
			var burnout_remaining: int = clampi(int(normalized.get("burnout_activations_remaining", burnout_total)), 0, burnout_total)
			normalized["burnout_activations_remaining"] = burnout_remaining
			normalized["burned_out"] = bool(normalized.get("burned_out", false)) or burnout_remaining <= 0
	return normalized

func _reset_round_charge_state(record: Dictionary) -> Dictionary:
	var normalized: Dictionary = _normalize_runtime_state(record)
	var charges_per_round: int = max(0, int(normalized.get("retrigger_charges_per_round", 0)))
	if charges_per_round > 0:
		normalized["retrigger_charges_remaining"] = charges_per_round
	return normalized

func _edition_label(edition_kind: String) -> String:
	match edition_kind:
		"foil":
			return Localization.text("ui.edition.foil", "Foil")
		"holo":
			return Localization.text("ui.edition.holo", "Holo")
		"prismatic":
			return Localization.text("ui.edition.prismatic", "Prismatic")
		_:
			return edition_kind.capitalize()
