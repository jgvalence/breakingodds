class_name RunRelicRack
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")

var relics: Array = []

func reset() -> void:
	relics.clear()

func reset_round_charges() -> void:
	for index in range(relics.size()):
		relics[index] = _apply_runtime_presentation(Localization.localize_record(_reset_round_charge_state(relics[index])))

func consume_retrigger_charge(relic_id: String) -> bool:
	if relic_id == "":
		return false
	for index in range(relics.size()):
		var relic_data: Dictionary = relics[index].duplicate(true)
		if str(relic_data.get("id", "")) != relic_id:
			continue
		var charges_per_round: int = int(relic_data.get("retrigger_charges_per_round", 0))
		if charges_per_round <= 0:
			return false
		var charges_remaining: int = int(relic_data.get("retrigger_charges_remaining", charges_per_round))
		if charges_remaining <= 0:
			return false
		relic_data["retrigger_charges_remaining"] = charges_remaining - 1
		relics[index] = _apply_runtime_presentation(Localization.localize_record(relic_data))
		return true
	return false

func consume_burnout_activation(relic_id: String) -> bool:
	if relic_id == "":
		return false
	for index in range(relics.size()):
		var relic_data: Dictionary = relics[index].duplicate(true)
		if str(relic_data.get("id", "")) != relic_id:
			continue
		var burnout_total: int = int(relic_data.get("burnout_activations", 0))
		if burnout_total <= 0:
			return false
		var burnout_remaining: int = int(relic_data.get("burnout_activations_remaining", burnout_total))
		if burnout_remaining <= 0:
			return false
		burnout_remaining -= 1
		relic_data["burnout_activations_remaining"] = burnout_remaining
		relic_data["burned_out"] = burnout_remaining <= 0
		relics[index] = _apply_runtime_presentation(Localization.localize_record(relic_data))
		return true
	return false

func get_first_active_effect_record(effect_kind: String) -> Dictionary:
	if effect_kind == "":
		return {}
	for relic_data in relics:
		if bool(relic_data.get("burned_out", false)):
			continue
		if str(relic_data.get("effect_kind", "")) == effect_kind:
			return relic_data.duplicate(true)
	return {}

func get_relics() -> Array:
	var owned_relics: Array = []
	for relic in relics:
		owned_relics.append(relic.duplicate(true))
	return owned_relics

func get_owned_ids() -> Array[String]:
	var ids: Array[String] = []
	for relic_data in relics:
		var relic_id: String = str(relic_data.get("id", ""))
		if relic_id != "":
			ids.append(relic_id)
	return ids

func get_slotted_count() -> int:
	var count: int = 0
	for relic_data in relics:
		if bool(relic_data.get("counts_toward_cap", true)):
			count += 1
	return count

func get_save_data() -> Dictionary:
	return {
		"relics": get_relics()
	}

func load_from_save(data: Dictionary) -> void:
	reset()
	for relic_definition in data.get("relics", []):
		if relic_definition is Dictionary:
			add_relic(relic_definition)

func refresh_localized_strings() -> void:
	for index in range(relics.size()):
		relics[index] = _apply_runtime_presentation(Localization.localize_record(_normalize_runtime_state(relics[index])))

func advance_round_temporaries() -> void:
	var next_relics: Array = []
	for relic_data in relics:
		var normalized: Dictionary = _normalize_runtime_state(relic_data)
		var temporary_total: int = int(normalized.get("temporary_rounds_total", 0))
		if temporary_total > 0:
			var rounds_remaining: int = int(normalized.get("temporary_rounds_remaining", temporary_total))
			rounds_remaining -= 1
			if rounds_remaining <= 0:
				continue
			normalized["temporary_rounds_remaining"] = rounds_remaining
		next_relics.append(_apply_runtime_presentation(Localization.localize_record(normalized)))
	relics = next_relics

func has_relic(relic_id: String) -> bool:
	for relic_data in relics:
		if str(relic_data.get("id", "")) == relic_id:
			return true
	return false

func get_relic(relic_id: String) -> Dictionary:
	for relic_data in relics:
		if str(relic_data.get("id", "")) == relic_id:
			return relic_data.duplicate(true)
	return {}

func add_relic(relic_definition: Dictionary) -> String:
	var source_definition: Dictionary = relic_definition.duplicate(true)
	var latest_definition: Dictionary = ContentRegistry.get_relic(str(source_definition.get("id", "")))
	if not latest_definition.is_empty():
		for key in source_definition.keys():
			latest_definition[key] = source_definition[key]
		source_definition = latest_definition
	var relic_data: Dictionary = _apply_runtime_presentation(Localization.localize_record(CategoryAliasesClass.normalize_scoring_definition(source_definition)))
	relic_data = _apply_runtime_presentation(Localization.localize_record(_normalize_runtime_state(relic_data)))
	var relic_id: String = str(relic_data.get("id", ""))
	if relic_id == "":
		relic_id = "relic_%d" % relics.size()
		relic_data["id"] = relic_id
	if has_relic(relic_id):
		return relic_id
	relics.append(relic_data)
	return relic_id

func can_apply_edition(relic_id: String, edition_kind: String) -> bool:
	if relic_id == "" or edition_kind == "":
		return false
	for relic_data in relics:
		if str(relic_data.get("id", "")) != relic_id:
			continue
		return not _get_edition_kinds(relic_data).has(edition_kind)
	return false

func apply_edition(relic_id: String, edition_data: Dictionary) -> Dictionary:
	var edition_kind: String = str(edition_data.get("edition_kind", ""))
	if not can_apply_edition(relic_id, edition_kind):
		return {}
	for index in range(relics.size()):
		var relic_data: Dictionary = relics[index].duplicate(true)
		if str(relic_data.get("id", "")) != relic_id:
			continue
		var edition_kinds: Array = _get_edition_kinds(relic_data)
		edition_kinds.append(edition_kind)
		relic_data["edition_kinds"] = edition_kinds
		relic_data["flat_bonus"] = int(relic_data.get("flat_bonus", 0)) + int(edition_data.get("flat_bonus", 0))
		relic_data["mult_bonus"] = int(relic_data.get("mult_bonus", 0)) + int(edition_data.get("mult_bonus", 0))
		relic_data["mult_bonus"] += CategoryAliasesClass.multiplier_to_mult_bonus(float(edition_data.get("matched_multiplier", 1.0)))
		relic_data = _apply_runtime_presentation(Localization.localize_record(_normalize_runtime_state(relic_data)))
		relics[index] = relic_data
		return {
			"relic_id": relic_id,
			"relic_label": str(relic_data.get("label", Localization.text("common.relic", "Relic"))),
			"edition_kind": edition_kind,
			"edition_label": _edition_label(edition_kind)
		}
	return {}

func remove_relic(relic_id: String) -> Dictionary:
	if relic_id == "":
		return {}
	for index in range(relics.size()):
		var relic_data: Dictionary = relics[index]
		if str(relic_data.get("id", "")) != relic_id:
			continue
		var removed: Dictionary = relic_data.duplicate(true)
		relics.remove_at(index)
		return removed
	return {}

func get_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var total: int = 0
	var sources: Array = []
	for relic_data in relics:
		if bool(relic_data.get("burned_out", false)):
			continue
		var relic_bonus: int = ScoringModifierRulesClass.get_additive_bonus(relic_data, category_id, matched, context)
		if relic_bonus != 0:
			sources.append({
				"source_type": "relic",
				"id": str(relic_data.get("id", "")),
				"label": str(relic_data.get("label", Localization.text("common.relic", "Relic"))),
				"bonus": relic_bonus
			})
			total += relic_bonus
	return {
		"total": total,
		"sources": sources
	}

func get_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var total: int = 0
	var sources: Array = []
	for relic_data in relics:
		if bool(relic_data.get("burned_out", false)):
			continue
		var relic_mult_bonus: int = ScoringModifierRulesClass.get_mult_bonus(relic_data, category_id, matched, context)
		if relic_mult_bonus != 0:
			sources.append({
				"source_type": "relic",
				"id": str(relic_data.get("id", "")),
				"label": str(relic_data.get("label", Localization.text("common.relic", "Relic"))),
				"mult_bonus": relic_mult_bonus
			})
			total += relic_mult_bonus
	return {
		"total": total,
		"sources": sources
	}

func get_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_score_xmult(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_effect_total(effect_kind: String) -> int:
	var total: int = 0
	for relic_data in relics:
		if bool(relic_data.get("burned_out", false)):
			continue
		if str(relic_data.get("effect_kind", "")) == effect_kind:
			total += int(relic_data.get("value", 0))
	return total

func get_effect_records(effect_kind: String) -> Array:
	var records: Array = []
	for relic_data in relics:
		if bool(relic_data.get("burned_out", false)):
			continue
		if str(relic_data.get("effect_kind", "")) == effect_kind:
			records.append(relic_data.duplicate(true))
	return records

func has_effect_kind(effect_kind: String) -> bool:
	for relic_data in relics:
		if bool(relic_data.get("burned_out", false)):
			continue
		if str(relic_data.get("effect_kind", "")) == effect_kind:
			return true
	return false

func _get_edition_kinds(relic_data: Dictionary) -> Array:
	var kinds: Array = []
	for edition_kind in relic_data.get("edition_kinds", []):
		var normalized_kind: String = str(edition_kind)
		if normalized_kind != "" and not kinds.has(normalized_kind):
			kinds.append(normalized_kind)
	return kinds

func _apply_runtime_presentation(relic_data: Dictionary) -> Dictionary:
	var presented: Dictionary = relic_data.duplicate(true)
	var edition_kinds: Array = _get_edition_kinds(presented)
	var description: String = str(presented.get("description", ""))
	var extra_lines: Array[String] = []
	if not edition_kinds.is_empty():
		var edition_labels: Array[String] = []
		for edition_kind in edition_kinds:
			edition_labels.append(_edition_label(str(edition_kind)))
		var edition_suffix: String = " [%s]" % ", ".join(edition_labels)
		presented["label"] = "%s%s" % [str(presented.get("label", Localization.text("common.relic", "Relic"))), edition_suffix]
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
	var temporary_total: int = int(presented.get("temporary_rounds_total", 0))
	if temporary_total > 0:
		extra_lines.append(Localization.textf("ui.runtime.temporary_rounds", {
			"current": int(presented.get("temporary_rounds_remaining", temporary_total)),
			"max": temporary_total
		}, "Temporary {current}/{max}"))
	if not bool(presented.get("counts_toward_cap", true)):
		extra_lines.append(Localization.text("ui.runtime.no_slot", "No slot"))
	if extra_lines.is_empty():
		return presented
	presented["description"] = "\n".join(extra_lines) if description == "" else "%s\n%s" % [description, "\n".join(extra_lines)]
	return presented

func _normalize_runtime_state(record: Dictionary, reset_to_full: bool = false) -> Dictionary:
	var normalized: Dictionary = record.duplicate(true)
	normalized["counts_toward_cap"] = bool(normalized.get("counts_toward_cap", true))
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
	var temporary_total: int = max(0, int(normalized.get("temporary_rounds_total", normalized.get("temporary_rounds", 0))))
	if temporary_total <= 0:
		normalized.erase("temporary_rounds_total")
		normalized.erase("temporary_rounds_remaining")
	else:
		normalized["temporary_rounds_total"] = temporary_total
		if reset_to_full:
			normalized["temporary_rounds_remaining"] = temporary_total
		else:
			normalized["temporary_rounds_remaining"] = clampi(int(normalized.get("temporary_rounds_remaining", temporary_total)), 0, temporary_total)
	return normalized

func _reset_round_charge_state(record: Dictionary) -> Dictionary:
	var normalized: Dictionary = _normalize_runtime_state(record)
	var charges_per_round: int = max(0, int(normalized.get("retrigger_charges_per_round", 0)))
	if charges_per_round > 0:
		normalized["retrigger_charges_remaining"] = charges_per_round
	return normalized

func _edition_label(edition_kind: String) -> String:
	match edition_kind:
		"gilded":
			return Localization.text("ui.edition.gilded", "Gilded")
		"holo":
			return Localization.text("ui.edition.holo", "Holo")
		"prismatic":
			return Localization.text("ui.edition.prismatic", "Prismatic")
		_:
			return edition_kind.capitalize()
