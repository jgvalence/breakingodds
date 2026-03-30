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
	return 1.0

static func get_x_multiplier(record: Dictionary, category_id: String, matched: bool, context: Dictionary = {}) -> float:
	return 1.0

static func _get_contextual_chip_bonus(record: Dictionary, context: Dictionary) -> int:
	var total: int = 0
	var category_play_count: int = int(context.get("category_play_count", 0))
	var categories_used: int = int(context.get("categories_used", 0))
	var category_id: String = CategoryAliasesClass.normalize_category_id(str(context.get("category_id", "")))
	total += int(record.get("active_even_bonus_per_die", 0)) * int(context.get("active_even_count", 0))
	total += int(record.get("active_odd_bonus_per_die", 0)) * int(context.get("active_odd_count", 0))
	total += int(record.get("matched_chip_bonus_per_play", 0)) * category_play_count
	total += int(record.get("categories_used_chip_bonus_per_line", 0)) * categories_used
	if bool(context.get("round_target_met", false)):
		total += int(record.get("after_target_chip_bonus", 0))
	if bool(context.get("previous_score_exists", false)):
		total += int(record.get("previous_score_chip_bonus", 0))
		total += int(round(float(int(context.get("previous_score_chips", 0))) * float(record.get("previous_score_chip_percent", 0.0))))
	var category_play_bonus_map: Dictionary = record.get("category_play_bonus_per_play", {})
	if category_id != "":
		total += int(category_play_bonus_map.get(category_id, 0)) * category_play_count
	var face_bonus_map: Dictionary = record.get("active_face_bonus_per_occurrence", {})
	var active_face_counts: Dictionary = context.get("active_face_counts", {})
	for face_key in face_bonus_map.keys():
		var bonus_per_occurrence: int = int(face_bonus_map.get(face_key, 0))
		var face_count: int = int(active_face_counts.get(str(face_key), 0))
		total += bonus_per_occurrence * face_count
	return total

static func _get_contextual_mult_bonus(record: Dictionary, context: Dictionary) -> int:
	var total: int = 0
	var category_play_count: int = int(context.get("category_play_count", 0))
	var categories_used: int = int(context.get("categories_used", 0))
	var category_id: String = CategoryAliasesClass.normalize_category_id(str(context.get("category_id", "")))
	total += int(record.get("active_even_mult_per_die", 0)) * int(context.get("active_even_count", 0))
	total += int(record.get("active_odd_mult_per_die", 0)) * int(context.get("active_odd_count", 0))
	total += int(record.get("matched_mult_bonus_per_play", 0)) * category_play_count
	total += int(record.get("categories_used_mult_bonus_per_line", 0)) * categories_used
	if bool(context.get("round_target_met", false)):
		total += int(record.get("after_target_mult_bonus", 0))
	if bool(context.get("previous_score_exists", false)):
		total += int(record.get("previous_score_mult_bonus", 0))
	var category_play_bonus_map: Dictionary = record.get("category_play_mult_bonus_per_play", {})
	if category_id != "":
		total += int(category_play_bonus_map.get(category_id, 0)) * category_play_count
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
	if when.has("category_play_count_at_least") and int(context.get("category_play_count", 0)) < int(when.get("category_play_count_at_least", 0)):
		return false
	if when.has("round_target_met"):
		var requires_target_met: bool = bool(when.get("round_target_met", false))
		if requires_target_met != bool(context.get("round_target_met", false)):
			return false
	if when.has("previous_score_exists"):
		var requires_previous_score: bool = bool(when.get("previous_score_exists", false))
		if requires_previous_score != bool(context.get("previous_score_exists", false)):
			return false
	if when.has("previous_score_category_is"):
		var expected_category_id: String = CategoryAliasesClass.normalize_category_id(str(when.get("previous_score_category_is", "")))
		var previous_category_id: String = CategoryAliasesClass.normalize_category_id(str(context.get("previous_score_category_id", "")))
		if expected_category_id != previous_category_id:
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
