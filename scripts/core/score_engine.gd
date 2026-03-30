class_name ScoreEngine
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")

static func evaluate_all(dice: Array[int], categories: Array) -> Array:
	var results: Array = []
	for category in categories:
		var category_id: String = str(category.get("id", ""))
		results.append(score_category(category_id, dice, category))
	return results

static func score_category(category_id: String, dice: Array[int], category: Dictionary = {}) -> Dictionary:
	var normalized_category_id: String = CategoryAliasesClass.normalize_category_id(category_id)
	var sorted_dice: Array[int] = []
	var total: int = 0
	for value in dice:
		var face: int = int(value)
		sorted_dice.append(face)
		total += face
	sorted_dice.sort()
	var counts: Dictionary = _build_counts(sorted_dice)
	var matched: bool = false
	var score_data: Dictionary = _build_manual_score(0, 1, false)

	match normalized_category_id:
		"ones":
			var ones_score: int = _score_face(sorted_dice, 1)
			matched = ones_score > 0
			score_data = _build_manual_score(ones_score, 1, matched)
		"twos":
			var twos_score: int = _score_face(sorted_dice, 2)
			matched = twos_score > 0
			score_data = _build_manual_score(twos_score, 1, matched)
		"threes":
			var threes_score: int = _score_face(sorted_dice, 3)
			matched = threes_score > 0
			score_data = _build_manual_score(threes_score, 1, matched)
		"fours":
			var fours_score: int = _score_face(sorted_dice, 4)
			matched = fours_score > 0
			score_data = _build_manual_score(fours_score, 1, matched)
		"fives":
			var fives_score: int = _score_face(sorted_dice, 5)
			matched = fives_score > 0
			score_data = _build_manual_score(fives_score, 1, matched)
		"sixes":
			var sixes_score: int = _score_face(sorted_dice, 6)
			matched = sixes_score > 0
			score_data = _build_manual_score(sixes_score, 1, matched)
		"three_of_a_kind":
			matched = _has_n_of_a_kind(counts, 3)
			score_data = _score_with_formula(total, matched, category)
		"four_of_a_kind":
			matched = _has_n_of_a_kind(counts, 4)
			score_data = _score_with_formula(total, matched, category)
		"full_house":
			matched = _has_full_house(counts)
			score_data = _score_with_formula(total, matched, category)
		"dirty_straight":
			matched = _has_distinct_values(sorted_dice, 4)
			score_data = _score_with_formula(total, matched, category)
		"low_chance":
			matched = true
			score_data = _score_with_formula(_score_low_faces(sorted_dice), matched, category)
		"small_straight":
			matched = _has_straight(sorted_dice, 4)
			score_data = _build_manual_score(30, 1, matched)
		"large_straight", "sequence_of_five":
			matched = _has_straight(sorted_dice, 5)
			score_data = _score_with_formula(total, matched, category)
		"five_of_a_kind":
			matched = _has_n_of_a_kind(counts, 5)
			score_data = _score_with_formula(total, matched, category)
		"chance":
			matched = true
			score_data = _score_with_formula(total, matched, category)
		_:
			matched = true
			score_data = _build_manual_score(total, 1, true)

	return {
		"id": normalized_category_id,
		"label": category.get("label", category_id.capitalize()),
		"description": category.get("description", ""),
		"base_chips": int(score_data.get("base_chips", 0)),
		"chips": int(score_data.get("chips", 0)),
		"base_mult": int(score_data.get("base_mult", 1)),
		"mult": int(score_data.get("mult", 1)),
		"xmult": 1.0,
		"score": int(score_data.get("score", 0)),
		"matched": matched,
		"dice": sorted_dice
	}

static func _score_face(dice: Array[int], face: int) -> int:
	var total: int = 0
	for value in dice:
		if value == face:
			total += face
	return total

static func _score_low_faces(dice: Array[int]) -> int:
	var total: int = 0
	for value in dice:
		var face: int = int(value)
		if face <= 3:
			total += face
	return total

static func _score_with_formula(total: int, matched: bool, category: Dictionary) -> Dictionary:
	if not matched:
		return _build_manual_score(0, 1, false)
	var base_chips: int = int(category.get("base_chips", category.get("base_score", 0)))
	var total_chips_multiplier: float = float(category.get("total_chips_multiplier", category.get("total_multiplier", 1.0)))
	var base_mult: int = max(1, int(category.get("base_mult", 1)))
	var chips: int = base_chips + int(round(float(total) * total_chips_multiplier))
	return _build_manual_score(chips, base_mult, true)

static func _build_manual_score(chips: int, mult: int, matched: bool, _xmult: float = 1.0, base_chips: int = -1) -> Dictionary:
	if not matched:
		return {
			"base_chips": 0,
			"chips": 0,
			"base_mult": 1,
			"mult": 1,
			"xmult": 1.0,
			"score": 0
		}
	var resolved_base_chips: int = chips if base_chips < 0 else base_chips
	var resolved_mult: int = max(1, mult)
	return {
		"base_chips": max(0, resolved_base_chips),
		"chips": max(0, chips),
		"base_mult": resolved_mult,
		"mult": resolved_mult,
		"xmult": 1.0,
		"score": int(round(float(max(0, chips) * resolved_mult)))
	}

static func _build_counts(dice: Array[int]) -> Dictionary:
	var counts: Dictionary = {}
	for value in dice:
		counts[value] = int(counts.get(value, 0)) + 1
	return counts

static func _has_n_of_a_kind(counts: Dictionary, amount: int) -> bool:
	for value in counts.values():
		if int(value) >= amount:
			return true
	return false

static func _has_full_house(counts: Dictionary) -> bool:
	if counts.size() != 2:
		return false
	var values: Array = counts.values()
	values.sort()
	return values == [2, 3]

static func _has_distinct_values(dice: Array[int], minimum: int) -> bool:
	var uniques: Array[int] = []
	for value in dice:
		if not uniques.has(value):
			uniques.append(value)
	return uniques.size() >= minimum

static func _has_straight(dice: Array[int], target_length: int) -> bool:
	var uniques: Array[int] = []
	for value in dice:
		if not uniques.has(value):
			uniques.append(value)
	uniques.sort()
	var streak: int = 1
	for index in range(1, uniques.size()):
		if uniques[index] == uniques[index - 1] + 1:
			streak += 1
			if streak >= target_length:
				return true
		else:
			streak = 1
	return target_length <= 1
