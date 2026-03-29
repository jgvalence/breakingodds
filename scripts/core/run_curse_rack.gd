class_name RunCurseRack
extends RefCounted

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")

var curses: Array = []

func reset() -> void:
	curses.clear()

func get_curses() -> Array:
	var owned_curses: Array = []
	for curse in curses:
		owned_curses.append(curse.duplicate(true))
	return owned_curses

func get_owned_ids() -> Array[String]:
	var ids: Array[String] = []
	for curse_data in curses:
		var curse_id: String = str(curse_data.get("id", ""))
		if curse_id != "":
			ids.append(curse_id)
	return ids

func get_save_data() -> Dictionary:
	return {
		"curses": get_curses()
	}

func load_from_save(data: Dictionary) -> void:
	reset()
	for curse_definition in data.get("curses", []):
		if curse_definition is Dictionary:
			add_curse(curse_definition)

func refresh_localized_strings() -> void:
	for index in range(curses.size()):
		curses[index] = Localization.localize_record(curses[index])

func has_curse(curse_id: String) -> bool:
	for curse_data in curses:
		if str(curse_data.get("id", "")) == curse_id:
			return true
	return false

func add_curse(curse_definition: Dictionary) -> String:
	var source_definition: Dictionary = curse_definition.duplicate(true)
	var latest_definition: Dictionary = ContentRegistry.get_curse(str(source_definition.get("id", "")))
	if not latest_definition.is_empty():
		source_definition = latest_definition
	var curse_data: Dictionary = Localization.localize_record(CategoryAliasesClass.normalize_scoring_definition(source_definition))
	var curse_id: String = str(curse_data.get("id", ""))
	if curse_id == "":
		curse_id = "curse_%d" % curses.size()
		curse_data["id"] = curse_id
	if has_curse(curse_id):
		return curse_id
	curses.append(curse_data)
	return curse_id

func add_random_curse(curse_catalog: Array, rng: RandomNumberGenerator) -> Dictionary:
	var available: Array = []
	for curse_definition in curse_catalog:
		if not curse_definition is Dictionary:
			continue
		var curse_id: String = str(curse_definition.get("id", ""))
		if curse_id == "" or has_curse(curse_id):
			continue
		available.append(curse_definition)
	if available.is_empty():
		return {}
	var total_weight: float = 0.0
	for curse_definition in available:
		total_weight += max(0.0, float(curse_definition.get("weight", 1.0)))
	if total_weight <= 0.0:
		var fallback: Dictionary = available[rng.randi_range(0, available.size() - 1)]
		add_curse(fallback)
		return Localization.localize_record(fallback.duplicate(true))
	var roll: float = rng.randf_range(0.0, total_weight)
	var cursor: float = 0.0
	for curse_definition in available:
		cursor += max(0.0, float(curse_definition.get("weight", 1.0)))
		if roll <= cursor:
			add_curse(curse_definition)
			return Localization.localize_record(curse_definition.duplicate(true))
	var final_definition: Dictionary = available[available.size() - 1]
	add_curse(final_definition)
	return Localization.localize_record(final_definition.duplicate(true))

func get_round_target_bonus() -> int:
	return get_effect_total("round_target_bonus")

func get_rolls_per_turn_delta() -> int:
	return get_effect_total("rolls_per_turn_delta")

func get_reward_gold_delta() -> int:
	return get_effect_total("reward_gold_delta")

func get_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var total: int = 0
	var sources: Array = []
	for curse_data in curses:
		var curse_bonus: int = ScoringModifierRulesClass.get_additive_bonus(curse_data, category_id, matched, context)
		if curse_bonus != 0:
			sources.append({
				"source_type": "curse",
				"id": str(curse_data.get("id", "")),
				"label": str(curse_data.get("label", Localization.text("common.curse", "Curse"))),
				"bonus": curse_bonus
			})
			total += curse_bonus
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
	for curse_data in curses:
		var curse_mult_bonus: int = ScoringModifierRulesClass.get_mult_bonus(curse_data, category_id, matched, context)
		if curse_mult_bonus != 0:
			sources.append({
				"source_type": "curse",
				"id": str(curse_data.get("id", "")),
				"label": str(curse_data.get("label", Localization.text("common.curse", "Curse"))),
				"mult_bonus": curse_mult_bonus
			})
			total += curse_mult_bonus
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
	for curse_data in curses:
		var curse_multiplier: float = ScoringModifierRulesClass.get_x_multiplier(curse_data, category_id, matched, context)
		if absf(curse_multiplier - 1.0) > 0.001:
			sources.append({
				"source_type": "curse",
				"id": str(curse_data.get("id", "")),
				"label": str(curse_data.get("label", Localization.text("common.curse", "Curse"))),
				"multiplier": curse_multiplier
			})
			total_multiplier *= curse_multiplier
	return {
		"total": total_multiplier,
		"sources": sources
	}

func get_effect_total(effect_kind: String) -> int:
	var total: int = 0
	for curse_data in curses:
		if str(curse_data.get("effect_kind", "")) == effect_kind:
			total += int(curse_data.get("value", 0))
	return total

func get_effect_records(effect_kind: String) -> Array:
	var records: Array = []
	for curse_data in curses:
		if str(curse_data.get("effect_kind", "")) == effect_kind:
			records.append(curse_data.duplicate(true))
	return records

func has_effect_kind(effect_kind: String) -> bool:
	for curse_data in curses:
		if str(curse_data.get("effect_kind", "")) == effect_kind:
			return true
	return false

func get_rule_threshold(effect_kind: String, fallback: int = 0) -> int:
	for curse_data in curses:
		if str(curse_data.get("effect_kind", "")) == effect_kind:
			return int(curse_data.get("threshold", fallback))
	return fallback
