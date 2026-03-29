class_name CategoryAliases
extends RefCounted

const LEGACY_CATEGORY_ID := "yah" + "tzee"
const GENERIC_CATEGORY_ID := "five_of_a_kind"
const LEGACY_CATEGORY_LABEL_KEY := "category." + LEGACY_CATEGORY_ID + ".label"
const GENERIC_CATEGORY_LABEL_KEY := "category.five_of_a_kind.label"
const LEGACY_CATEGORY_DESCRIPTION_KEY := "category." + LEGACY_CATEGORY_ID + ".description"
const GENERIC_CATEGORY_DESCRIPTION_KEY := "category.five_of_a_kind.description"

static func normalize_category_id(category_id: String) -> String:
	if category_id == LEGACY_CATEGORY_ID:
		return GENERIC_CATEGORY_ID
	return category_id

static func normalize_stat_key(stat_key: String) -> String:
	if stat_key == LEGACY_CATEGORY_ID + "_scored_total":
		return GENERIC_CATEGORY_ID + "_scored_total"
	if stat_key == LEGACY_CATEGORY_ID + "_burned_total":
		return GENERIC_CATEGORY_ID + "_burned_total"
	return stat_key

static func category_ids_for_lookup(category_id: String) -> Array[String]:
	var normalized_id: String = normalize_category_id(category_id)
	if normalized_id == GENERIC_CATEGORY_ID:
		return [GENERIC_CATEGORY_ID, LEGACY_CATEGORY_ID]
	return [normalized_id]

static func get_category_bonus(category_bonuses: Dictionary, category_id: String) -> int:
	var total: int = 0
	for candidate_id in category_ids_for_lookup(category_id):
		total += int(category_bonuses.get(candidate_id, 0))
	return total

static func get_category_mult_bonus(category_mult_bonuses: Dictionary, category_id: String) -> int:
	var total: int = 0
	for candidate_id in category_ids_for_lookup(category_id):
		total += int(category_mult_bonuses.get(candidate_id, 0))
	return total

static func get_category_multiplier(category_multipliers: Dictionary, category_id: String) -> float:
	var total_multiplier: float = 1.0
	for candidate_id in category_ids_for_lookup(category_id):
		if category_multipliers.has(candidate_id):
			total_multiplier *= float(category_multipliers.get(candidate_id, 1.0))
	return total_multiplier

static func normalize_category_bonuses(category_bonuses: Dictionary) -> Dictionary:
	var normalized: Dictionary = category_bonuses.duplicate(true)
	if normalized.has(LEGACY_CATEGORY_ID):
		normalized[GENERIC_CATEGORY_ID] = int(normalized.get(GENERIC_CATEGORY_ID, 0)) + int(normalized.get(LEGACY_CATEGORY_ID, 0))
		normalized.erase(LEGACY_CATEGORY_ID)
	return normalized

static func normalize_category_mult_bonuses(category_mult_bonuses: Dictionary) -> Dictionary:
	var normalized: Dictionary = category_mult_bonuses.duplicate(true)
	if normalized.has(LEGACY_CATEGORY_ID):
		normalized[GENERIC_CATEGORY_ID] = int(normalized.get(GENERIC_CATEGORY_ID, 0)) + int(normalized.get(LEGACY_CATEGORY_ID, 0))
		normalized.erase(LEGACY_CATEGORY_ID)
	return normalized

static func normalize_category_multipliers(category_multipliers: Dictionary) -> Dictionary:
	var normalized: Dictionary = category_multipliers.duplicate(true)
	if normalized.has(LEGACY_CATEGORY_ID):
		var existing: float = float(normalized.get(GENERIC_CATEGORY_ID, 1.0))
		normalized[GENERIC_CATEGORY_ID] = existing * float(normalized.get(LEGACY_CATEGORY_ID, 1.0))
		normalized.erase(LEGACY_CATEGORY_ID)
	return normalized

static func normalize_unlock_condition(condition):
	if condition is Dictionary:
		var normalized_condition: Dictionary = condition.duplicate(true)
		if normalized_condition.has("stat"):
			normalized_condition["stat"] = normalize_stat_key(str(normalized_condition.get("stat", "")))
		if normalized_condition.has("conditions"):
			var normalized_conditions: Array = []
			for sub_condition in normalized_condition.get("conditions", []):
				normalized_conditions.append(normalize_unlock_condition(sub_condition))
			normalized_condition["conditions"] = normalized_conditions
		return normalized_condition
	if condition is Array:
		var normalized_array: Array = []
		for entry in condition:
			normalized_array.append(normalize_unlock_condition(entry))
		return normalized_array
	return condition

static func normalize_scoring_definition(record: Dictionary) -> Dictionary:
	var normalized: Dictionary = record.duplicate(true)
	if normalized.has("category_bonuses"):
		normalized["category_bonuses"] = normalize_category_bonuses(normalized.get("category_bonuses", {}))
	if normalized.has("category_mult_bonuses"):
		normalized["category_mult_bonuses"] = normalize_category_mult_bonuses(normalized.get("category_mult_bonuses", {}))
	if normalized.has("category_multipliers"):
		normalized["category_multipliers"] = normalize_category_multipliers(normalized.get("category_multipliers", {}))
	if normalized.has("conditional_rules"):
		var normalized_rules: Array = []
		for rule_entry in normalized.get("conditional_rules", []):
			if rule_entry is not Dictionary:
				continue
			var normalized_rule: Dictionary = rule_entry.duplicate(true)
			if normalized_rule.has("category_bonuses"):
				normalized_rule["category_bonuses"] = normalize_category_bonuses(normalized_rule.get("category_bonuses", {}))
			if normalized_rule.has("category_mult_bonuses"):
				normalized_rule["category_mult_bonuses"] = normalize_category_mult_bonuses(normalized_rule.get("category_mult_bonuses", {}))
			if normalized_rule.has("category_multipliers"):
				normalized_rule["category_multipliers"] = normalize_category_multipliers(normalized_rule.get("category_multipliers", {}))
			normalized_rules.append(normalized_rule)
		normalized["conditional_rules"] = normalized_rules
	if normalized.has("unlock"):
		normalized["unlock"] = normalize_unlock_condition(normalized.get("unlock", {}))
	return normalized

static func normalize_score_category_record(record: Dictionary) -> Dictionary:
	var normalized: Dictionary = record.duplicate(true)
	var category_id: String = str(normalized.get("id", ""))
	if category_id == LEGACY_CATEGORY_ID:
		normalized["id"] = GENERIC_CATEGORY_ID
		normalized["label_key"] = GENERIC_CATEGORY_LABEL_KEY
		normalized["description_key"] = GENERIC_CATEGORY_DESCRIPTION_KEY
	return normalized
