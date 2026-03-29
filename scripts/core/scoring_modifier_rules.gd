class_name ScoringModifierRules
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")

static func get_additive_bonus(record: Dictionary, category_id: String, matched: bool, context: Dictionary = {}) -> int:
	return get_chip_bonus(record, category_id, matched, context)

static func get_chip_bonus(record: Dictionary, category_id: String, matched: bool, context: Dictionary = {}) -> int:
	if not matched:
		return 0
	var total: int = 0
	total += int(record.get("flat_bonus", 0))
	total += _get_contextual_chip_bonus(record, context)
	total += CategoryAliasesClass.get_category_bonus(record.get("category_bonuses", {}), category_id)
	total += int(record.get("matched_bonus", 0))
	for rule_data in record.get("conditional_rules", []):
		if not (rule_data is Dictionary):
			continue
		if not _matches_condition(rule_data.get("when", {}), context):
			continue
		total += int(rule_data.get("flat_bonus", 0))
		total += _get_contextual_chip_bonus(rule_data, context)
		total += CategoryAliasesClass.get_category_bonus(rule_data.get("category_bonuses", {}), category_id)
		total += int(rule_data.get("matched_bonus", 0))
	return total

static func get_mult_bonus(record: Dictionary, category_id: String, matched: bool, context: Dictionary = {}) -> int:
	if not matched:
		return 0
	var total: int = 0
	total += int(record.get("mult_bonus", 0))
	total += _get_contextual_mult_bonus(record, context)
	total += CategoryAliasesClass.get_category_mult_bonus(record.get("category_mult_bonuses", {}), category_id)
	total += int(record.get("matched_mult_bonus", 0))
	for rule_data in record.get("conditional_rules", []):
		if not (rule_data is Dictionary):
			continue
		if not _matches_condition(rule_data.get("when", {}), context):
			continue
		total += int(rule_data.get("mult_bonus", 0))
		total += _get_contextual_mult_bonus(rule_data, context)
		total += CategoryAliasesClass.get_category_mult_bonus(rule_data.get("category_mult_bonuses", {}), category_id)
		total += int(rule_data.get("matched_mult_bonus", 0))
	return total

static func get_multiplier(record: Dictionary, category_id: String, matched: bool, context: Dictionary = {}) -> float:
	return get_x_multiplier(record, category_id, matched, context)

static func get_x_multiplier(record: Dictionary, category_id: String, matched: bool, context: Dictionary = {}) -> float:
	if not matched:
		return 1.0
	var total: float = 1.0
	total *= float(record.get("multiplier", 1.0))
	total *= CategoryAliasesClass.get_category_multiplier(record.get("category_multipliers", {}), category_id)
	total *= float(record.get("matched_multiplier", 1.0))
	for rule_data in record.get("conditional_rules", []):
		if not (rule_data is Dictionary):
			continue
		if not _matches_condition(rule_data.get("when", {}), context):
			continue
		total *= float(rule_data.get("multiplier", 1.0))
		total *= CategoryAliasesClass.get_category_multiplier(rule_data.get("category_multipliers", {}), category_id)
		total *= float(rule_data.get("matched_multiplier", 1.0))
	return total

static func _get_contextual_chip_bonus(record: Dictionary, context: Dictionary) -> int:
	var total: int = 0
	total += int(record.get("active_even_bonus_per_die", 0)) * int(context.get("active_even_count", 0))
	total += int(record.get("active_odd_bonus_per_die", 0)) * int(context.get("active_odd_count", 0))
	var face_bonus_map: Dictionary = record.get("active_face_bonus_per_occurrence", {})
	var active_face_counts: Dictionary = context.get("active_face_counts", {})
	for face_key in face_bonus_map.keys():
		var bonus_per_occurrence: int = int(face_bonus_map.get(face_key, 0))
		var face_count: int = int(active_face_counts.get(str(face_key), 0))
		total += bonus_per_occurrence * face_count
	return total

static func _get_contextual_mult_bonus(record: Dictionary, context: Dictionary) -> int:
	var total: int = 0
	total += int(record.get("active_even_mult_per_die", 0)) * int(context.get("active_even_count", 0))
	total += int(record.get("active_odd_mult_per_die", 0)) * int(context.get("active_odd_count", 0))
	var face_mult_map: Dictionary = record.get("active_face_mult_per_occurrence", {})
	var active_face_counts: Dictionary = context.get("active_face_counts", {})
	for face_key in face_mult_map.keys():
		var mult_per_occurrence: int = int(face_mult_map.get(face_key, 0))
		var face_count: int = int(active_face_counts.get(str(face_key), 0))
		total += mult_per_occurrence * face_count
	return total

static func _matches_condition(condition, context: Dictionary) -> bool:
	if condition is not Dictionary:
		return true
	var when: Dictionary = condition
	if when.is_empty():
		return true
	if when.has("reserve_at_least") and int(context.get("reserve_count", 0)) < int(when.get("reserve_at_least", 0)):
		return false
	if when.has("active_even_at_least") and int(context.get("active_even_count", 0)) < int(when.get("active_even_at_least", 0)):
		return false
	if when.has("active_odd_at_least") and int(context.get("active_odd_count", 0)) < int(when.get("active_odd_at_least", 0)):
		return false
	if when.has("modified_pool_at_least") and int(context.get("modified_pool_count", 0)) < int(when.get("modified_pool_at_least", 0)):
		return false
	if when.has("modified_active_at_least") and int(context.get("modified_active_count", 0)) < int(when.get("modified_active_at_least", 0)):
		return false
	if when.has("pool_size_at_least") and int(context.get("pool_size", 0)) < int(when.get("pool_size_at_least", 0)):
		return false
	if when.has("reserve_exactly") and int(context.get("reserve_count", 0)) != int(when.get("reserve_exactly", 0)):
		return false
	if when.has("active_count_at_least") and int(context.get("active_count", 0)) < int(when.get("active_count_at_least", 0)):
		return false
	if when.has("held_count_at_least") and int(context.get("held_count", 0)) < int(when.get("held_count_at_least", 0)):
		return false
	if when.has("attempt_index_at_least") and int(context.get("attempt_index", 0)) < int(when.get("attempt_index_at_least", 0)):
		return false
	if when.has("rolls_left_at_most") and int(context.get("rolls_left", 0)) > int(when.get("rolls_left_at_most", 0)):
		return false
	if when.has("categories_remaining_at_most") and int(context.get("categories_remaining", 0)) > int(when.get("categories_remaining_at_most", 0)):
		return false
	if when.has("categories_used_at_least") and int(context.get("categories_used", 0)) < int(when.get("categories_used_at_least", 0)):
		return false
	if when.has("active_face_count_at_least"):
		var active_face_counts: Dictionary = context.get("active_face_counts", {})
		for face_key in when.get("active_face_count_at_least", {}).keys():
			if int(active_face_counts.get(str(face_key), 0)) < int(when.get("active_face_count_at_least", {}).get(face_key, 0)):
				return false
	if when.has("has_reserve"):
		var requires_reserve: bool = bool(when.get("has_reserve", false))
		if requires_reserve != (int(context.get("reserve_count", 0)) > 0):
			return false
	return true
