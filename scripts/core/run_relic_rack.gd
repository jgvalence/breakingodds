class_name RunRelicRack
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")

var relics: Array = []

func reset() -> void:
	relics.clear()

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
		relics[index] = Localization.localize_record(relics[index])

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
		source_definition = latest_definition
	var relic_data: Dictionary = Localization.localize_record(CategoryAliasesClass.normalize_scoring_definition(source_definition))
	var relic_id: String = str(relic_data.get("id", ""))
	if relic_id == "":
		relic_id = "relic_%d" % relics.size()
		relic_data["id"] = relic_id
	if has_relic(relic_id):
		return relic_id
	relics.append(relic_data)
	return relic_id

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
	return get_score_xmult(category_id, matched, context)

func get_score_xmult(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 1.0,
			"sources": []
		}
	var total_multiplier: float = 1.0
	var sources: Array = []
	for relic_data in relics:
		var relic_multiplier: float = ScoringModifierRulesClass.get_x_multiplier(relic_data, category_id, matched, context)
		if absf(relic_multiplier - 1.0) > 0.001:
			sources.append({
				"source_type": "relic",
				"id": str(relic_data.get("id", "")),
				"label": str(relic_data.get("label", Localization.text("common.relic", "Relic"))),
				"multiplier": relic_multiplier
			})
			total_multiplier *= relic_multiplier
	return {
		"total": total_multiplier,
		"sources": sources
	}

func get_effect_total(effect_kind: String) -> int:
	var total: int = 0
	for relic_data in relics:
		if str(relic_data.get("effect_kind", "")) == effect_kind:
			total += int(relic_data.get("value", 0))
	return total

func has_effect_kind(effect_kind: String) -> bool:
	for relic_data in relics:
		if str(relic_data.get("effect_kind", "")) == effect_kind:
			return true
	return false
