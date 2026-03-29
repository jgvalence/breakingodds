class_name RunBlessingRack
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")

var blessings: Array = []

func reset() -> void:
	blessings.clear()

func get_blessings() -> Array:
	var owned_blessings: Array = []
	for blessing in blessings:
		owned_blessings.append(blessing.duplicate(true))
	return owned_blessings

func get_owned_ids() -> Array[String]:
	var ids: Array[String] = []
	for blessing_data in blessings:
		var blessing_id: String = str(blessing_data.get("id", ""))
		if blessing_id != "":
			ids.append(blessing_id)
	return ids

func get_save_data() -> Dictionary:
	return {
		"blessings": get_blessings()
	}

func load_from_save(data: Dictionary) -> void:
	reset()
	for blessing_definition in data.get("blessings", []):
		if blessing_definition is Dictionary:
			add_blessing(blessing_definition)

func refresh_localized_strings() -> void:
	for index in range(blessings.size()):
		blessings[index] = Localization.localize_record(blessings[index])

func has_blessing(blessing_id: String) -> bool:
	for blessing_data in blessings:
		if str(blessing_data.get("id", "")) == blessing_id:
			return true
	return false

func add_blessing(blessing_definition: Dictionary) -> String:
	var source_definition: Dictionary = blessing_definition.duplicate(true)
	var latest_definition: Dictionary = ContentRegistry.get_blessing(str(source_definition.get("id", "")))
	if not latest_definition.is_empty():
		source_definition = latest_definition
	var blessing_data: Dictionary = Localization.localize_record(CategoryAliasesClass.normalize_scoring_definition(source_definition))
	var blessing_id: String = str(blessing_data.get("id", ""))
	if blessing_id == "":
		blessing_id = "blessing_%d" % blessings.size()
		blessing_data["id"] = blessing_id
	if has_blessing(blessing_id):
		return blessing_id
	blessings.append(blessing_data)
	return blessing_id

func get_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var total: int = 0
	var sources: Array = []
	for blessing_data in blessings:
		var blessing_bonus: int = ScoringModifierRulesClass.get_additive_bonus(blessing_data, category_id, matched, context)
		if blessing_bonus != 0:
			sources.append({
				"source_type": "blessing",
				"id": str(blessing_data.get("id", "")),
				"label": str(blessing_data.get("label", Localization.text("common.blessing", "Blessing"))),
				"bonus": blessing_bonus
			})
			total += blessing_bonus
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
	for blessing_data in blessings:
		var blessing_mult_bonus: int = ScoringModifierRulesClass.get_mult_bonus(blessing_data, category_id, matched, context)
		if blessing_mult_bonus != 0:
			sources.append({
				"source_type": "blessing",
				"id": str(blessing_data.get("id", "")),
				"label": str(blessing_data.get("label", Localization.text("common.blessing", "Blessing"))),
				"mult_bonus": blessing_mult_bonus
			})
			total += blessing_mult_bonus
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
	for blessing_data in blessings:
		var blessing_multiplier: float = ScoringModifierRulesClass.get_x_multiplier(blessing_data, category_id, matched, context)
		if absf(blessing_multiplier - 1.0) > 0.001:
			sources.append({
				"source_type": "blessing",
				"id": str(blessing_data.get("id", "")),
				"label": str(blessing_data.get("label", Localization.text("common.blessing", "Blessing"))),
				"multiplier": blessing_multiplier
			})
			total_multiplier *= blessing_multiplier
	return {
		"total": total_multiplier,
		"sources": sources
	}

func get_effect_total(effect_kind: String) -> int:
	var total: int = 0
	for blessing_data in blessings:
		if str(blessing_data.get("effect_kind", "")) == effect_kind:
			total += int(blessing_data.get("value", 0))
	return total

func get_effect_records(effect_kind: String) -> Array:
	var records: Array = []
	for blessing_data in blessings:
		if str(blessing_data.get("effect_kind", "")) == effect_kind:
			records.append(blessing_data.duplicate(true))
	return records

func has_effect_kind(effect_kind: String) -> bool:
	for blessing_data in blessings:
		if str(blessing_data.get("effect_kind", "")) == effect_kind:
			return true
	return false
