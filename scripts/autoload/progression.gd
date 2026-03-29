extends Node

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")

signal profile_changed(snapshot: Dictionary)
signal unlocks_changed(new_unlocks: Dictionary)

const PROFILE_VERSION := 2
const DEFAULT_STATS := {
	"runs_started": 0,
	"runs_failed": 0,
	"runs_resumed": 0,
	"rounds_cleared_total": 0,
	"times_banked_early": 0,
	"categories_scored_total": 0,
	"categories_burned_total": 0,
	"best_round": 0,
	"best_round_score": 0,
	"best_category_score": 0,
	"face_mutations_total": 0,
	"events_resolved_total": 0,
	"relics_bought_total": 0,
	"special_dice_bought_total": 0,
	"dice_purged_total": 0
}

var _profile: Dictionary = {}
var _stats: Dictionary = {}
var _unlocked_relic_ids: Array[String] = []
var _unlocked_die_ids: Array[String] = []

func _ready() -> void:
	load_profile()

func load_profile() -> void:
	_profile = _normalize_profile(SaveManager.load_profile())
	_sync_profile_state()
	var new_unlocks: Dictionary = _reevaluate_unlocks()
	_save_profile()
	profile_changed.emit(get_profile_snapshot())
	if _has_any_unlocks(new_unlocks):
		unlocks_changed.emit(new_unlocks)

func reset_profile() -> void:
	_profile = _build_default_profile()
	_sync_profile_state()
	var new_unlocks: Dictionary = _reevaluate_unlocks()
	_save_profile()
	profile_changed.emit(get_profile_snapshot())
	if _has_any_unlocks(new_unlocks):
		unlocks_changed.emit(new_unlocks)

func unlock_all_content() -> void:
	var new_relic_ids: Array[String] = []
	var new_die_ids: Array[String] = []
	for relic_definition in ContentRegistry.get_relics():
		var relic_id: String = str(relic_definition.get("id", ""))
		if relic_id != "" and not _unlocked_relic_ids.has(relic_id):
			_unlocked_relic_ids.append(relic_id)
			new_relic_ids.append(relic_id)
	for die_definition in ContentRegistry.get_special_dice():
		var die_id: String = str(die_definition.get("id", ""))
		if die_id != "" and not _unlocked_die_ids.has(die_id):
			_unlocked_die_ids.append(die_id)
			new_die_ids.append(die_id)
	if new_relic_ids.is_empty() and new_die_ids.is_empty():
		return
	_save_profile()
	profile_changed.emit(get_profile_snapshot())
	unlocks_changed.emit({
		"relic_ids": new_relic_ids,
		"die_ids": new_die_ids
	})

func add_stat(stat_key: String, amount: int = 1) -> void:
	_increment_stat(stat_key, amount)
	_commit_profile_changes()

func record_run_started() -> void:
	_increment_stat("runs_started")
	_commit_profile_changes()

func record_run_resumed() -> void:
	_increment_stat("runs_resumed")
	_commit_profile_changes()

func record_round_cleared(round_number: int, round_score: int, banked_early: bool) -> void:
	_increment_stat("rounds_cleared_total")
	_set_stat_max("best_round", round_number)
	_set_stat_max("best_round_score", round_score)
	if banked_early:
		_increment_stat("times_banked_early")
	_commit_profile_changes()

func record_round_failed(round_number: int, round_score: int) -> void:
	_increment_stat("runs_failed")
	_set_stat_max("best_round", round_number)
	_set_stat_max("best_round_score", round_score)
	_commit_profile_changes()

func record_category_result(category_id: String, matched: bool, score: int) -> void:
	var normalized_category_id: String = CategoryAliasesClass.normalize_category_id(category_id)
	if matched:
		_increment_stat("categories_scored_total")
		_set_stat_max("best_category_score", score)
		if normalized_category_id != "":
			_increment_stat("%s_scored_total" % normalized_category_id)
	else:
		_increment_stat("categories_burned_total")
		if normalized_category_id != "":
			_increment_stat("%s_burned_total" % normalized_category_id)
	_commit_profile_changes()

func record_face_mutation(effect_kind: String = "") -> void:
	_increment_stat("face_mutations_total")
	if effect_kind != "":
		_increment_stat("mutation_%s_total" % effect_kind)
	_commit_profile_changes()

func record_event_resolved(event_id: String) -> void:
	_increment_stat("events_resolved_total")
	if event_id != "":
		_increment_stat("event_%s_resolved_total" % event_id)
	_commit_profile_changes()

func record_shop_purchase(kind: String) -> void:
	match kind:
		"buy_die":
			_increment_stat("special_dice_bought_total")
		"buy_relic":
			_increment_stat("relics_bought_total")
		"remove_standard":
			_increment_stat("dice_purged_total")
	_commit_profile_changes()

func get_profile_snapshot() -> Dictionary:
	return {
		"save_version": int(_profile.get("save_version", PROFILE_VERSION)),
		"stats": _stats.duplicate(true),
		"unlocked_relic_ids": _unlocked_relic_ids.duplicate(),
		"unlocked_die_ids": _unlocked_die_ids.duplicate(),
		"unlocked_relic_count": _unlocked_relic_ids.size(),
		"unlocked_die_count": _unlocked_die_ids.size()
	}

func get_unlocked_special_dice() -> Array:
	return _filter_catalog(ContentRegistry.get_special_dice(), _unlocked_die_ids)

func get_unlocked_relics() -> Array:
	return _filter_catalog(ContentRegistry.get_relics(), _unlocked_relic_ids)

func get_stats() -> Dictionary:
	return _stats.duplicate(true)

func is_special_die_unlocked(die_id: String) -> bool:
	return _unlocked_die_ids.has(die_id)

func is_relic_unlocked(relic_id: String) -> bool:
	return _unlocked_relic_ids.has(relic_id)

func _commit_profile_changes() -> void:
	var new_unlocks: Dictionary = _reevaluate_unlocks()
	_save_profile()
	profile_changed.emit(get_profile_snapshot())
	if _has_any_unlocks(new_unlocks):
		unlocks_changed.emit(new_unlocks)

func _build_default_profile() -> Dictionary:
	return {
		"save_version": PROFILE_VERSION,
		"stats": DEFAULT_STATS.duplicate(true),
		"unlocked_relic_ids": [],
		"unlocked_die_ids": []
	}

func _normalize_profile(source: Dictionary) -> Dictionary:
	var profile: Dictionary = _build_default_profile()
	for key in source.keys():
		profile[key] = source[key]
	var stats_source: Dictionary = source.get("stats", {})
	var stats: Dictionary = DEFAULT_STATS.duplicate(true)
	for stat_key in stats_source.keys():
		var normalized_key: String = CategoryAliasesClass.normalize_stat_key(str(stat_key))
		stats[normalized_key] = int(stats.get(normalized_key, 0)) + int(stats_source[stat_key])
	profile["stats"] = stats
	profile["unlocked_relic_ids"] = _normalize_string_array(source.get("unlocked_relic_ids", []))
	profile["unlocked_die_ids"] = _normalize_string_array(source.get("unlocked_die_ids", []))
	profile["save_version"] = PROFILE_VERSION
	return profile

func _sync_profile_state() -> void:
	_stats = _profile.get("stats", {}).duplicate(true)
	_unlocked_relic_ids = _normalize_string_array(_profile.get("unlocked_relic_ids", []))
	_unlocked_die_ids = _normalize_string_array(_profile.get("unlocked_die_ids", []))

func _store_profile_arrays() -> void:
	_profile["stats"] = _stats.duplicate(true)
	_profile["unlocked_relic_ids"] = _unlocked_relic_ids.duplicate()
	_profile["unlocked_die_ids"] = _unlocked_die_ids.duplicate()
	_profile["save_version"] = PROFILE_VERSION

func _save_profile() -> void:
	_store_profile_arrays()
	SaveManager.save_profile(_profile)

func _increment_stat(stat_key: String, amount: int = 1) -> void:
	var normalized_key: String = CategoryAliasesClass.normalize_stat_key(stat_key)
	_stats[normalized_key] = int(_stats.get(normalized_key, 0)) + amount

func _set_stat_max(stat_key: String, value: int) -> void:
	_stats[stat_key] = max(int(_stats.get(stat_key, 0)), value)

func _reevaluate_unlocks() -> Dictionary:
	var new_relic_ids: Array[String] = []
	var new_die_ids: Array[String] = []
	for relic_definition in ContentRegistry.get_relics():
		var relic_id: String = str(relic_definition.get("id", ""))
		if relic_id == "" or _unlocked_relic_ids.has(relic_id):
			continue
		if _is_definition_unlocked(relic_definition):
			_unlocked_relic_ids.append(relic_id)
			new_relic_ids.append(relic_id)
	for die_definition in ContentRegistry.get_special_dice():
		var die_id: String = str(die_definition.get("id", ""))
		if die_id == "" or _unlocked_die_ids.has(die_id):
			continue
		if _is_definition_unlocked(die_definition):
			_unlocked_die_ids.append(die_id)
			new_die_ids.append(die_id)
	_store_profile_arrays()
	return {
		"relic_ids": new_relic_ids,
		"die_ids": new_die_ids
	}

func _is_definition_unlocked(definition: Dictionary) -> bool:
	return _is_unlock_condition_met(definition.get("unlock", {}))

func _is_unlock_condition_met(condition) -> bool:
	if not (condition is Dictionary) or condition.is_empty():
		return true
	var condition_type: String = str(condition.get("type", "always"))
	match condition_type:
		"", "always":
			return true
		"stat_at_least":
			var stat_key: String = CategoryAliasesClass.normalize_stat_key(str(condition.get("stat", "")))
			var required_value: int = int(condition.get("value", 0))
			return int(_stats.get(stat_key, 0)) >= required_value
		"all_of":
			for sub_condition in condition.get("conditions", []):
				if not _is_unlock_condition_met(sub_condition):
					return false
			return true
		"any_of":
			for sub_condition in condition.get("conditions", []):
				if _is_unlock_condition_met(sub_condition):
					return true
			return false
		_:
			return true

func _filter_catalog(catalog: Array, unlocked_ids: Array[String]) -> Array:
	var filtered: Array = []
	for definition in catalog:
		if not (definition is Dictionary):
			continue
		var definition_id: String = str(definition.get("id", ""))
		if definition_id != "" and unlocked_ids.has(definition_id):
			filtered.append(definition.duplicate(true))
	return filtered

func _normalize_string_array(values: Array) -> Array[String]:
	var normalized: Array[String] = []
	for value in values:
		var text: String = str(value)
		if text != "" and not normalized.has(text):
			normalized.append(text)
	return normalized

func _has_any_unlocks(new_unlocks: Dictionary) -> bool:
	var relic_ids: Array = new_unlocks.get("relic_ids", [])
	var die_ids: Array = new_unlocks.get("die_ids", [])
	return not relic_ids.is_empty() or not die_ids.is_empty()
