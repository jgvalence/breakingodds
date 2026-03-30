extends Node

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")

const RUN_BLUEPRINT_PATH := "res://data/game/run_blueprint.json"
const SCORE_CATEGORIES_PATH := "res://data/game/score_categories.json"
const SPECIAL_DICE_PATH := "res://data/game/special_dice.json"
const RELICS_PATH := "res://data/game/relics.json"
const BLESSINGS_PATH := "res://data/game/blessings.json"
const CURSES_PATH := "res://data/game/curses.json"
const EVENTS_PATH := "res://data/game/events.json"
const HOUSE_DEALS_PATH := "res://data/game/house_deals.json"
const SPECIAL_ROUND_RULES_PATH := "res://data/game/special_round_rules.json"
const ENCOUNTERS_PATH := "res://data/game/encounters.json"
const MUSIC_STATES_PATH := "res://data/audio/music_states.json"
const SFX_CATALOG_PATH := "res://data/audio/sfx_catalog.json"

var _run_blueprint: Dictionary = {}
var _score_categories: Array = []
var _special_dice: Array = []
var _relics: Array = []
var _blessings: Array = []
var _curses: Array = []
var _events: Array = []
var _house_deals: Array = []
var _special_round_rules: Array = []
var _encounters: Array = []
var _music_states: Array = []
var _sfx_catalog: Array = []
var _score_lookup: Dictionary = {}
var _special_dice_lookup: Dictionary = {}
var _relic_lookup: Dictionary = {}
var _blessing_lookup: Dictionary = {}
var _curse_lookup: Dictionary = {}
var _event_lookup: Dictionary = {}
var _house_deal_lookup: Dictionary = {}
var _special_round_rule_lookup: Dictionary = {}
var _music_lookup: Dictionary = {}
var _sfx_lookup: Dictionary = {}

func _ready() -> void:
	reload_content()

func reload_content() -> void:
	_run_blueprint = _load_json(RUN_BLUEPRINT_PATH, {})
	_score_categories = []
	for category in _load_json(SCORE_CATEGORIES_PATH, []):
		if category is Dictionary:
			_score_categories.append(CategoryAliasesClass.normalize_score_category_record(category))
		else:
			_score_categories.append(category)
	_special_dice = _load_json(SPECIAL_DICE_PATH, [])
	_relics = _load_json(RELICS_PATH, [])
	_blessings = _load_json(BLESSINGS_PATH, [])
	_curses = _load_json(CURSES_PATH, [])
	_events = _load_json(EVENTS_PATH, [])
	_house_deals = _load_json(HOUSE_DEALS_PATH, [])
	_special_round_rules = _load_json(SPECIAL_ROUND_RULES_PATH, [])
	_encounters = _load_json(ENCOUNTERS_PATH, [])
	_music_states = _load_json(MUSIC_STATES_PATH, [])
	_sfx_catalog = _load_json(SFX_CATALOG_PATH, [])
	_score_lookup.clear()
	for category in _score_categories:
		var category_id: String = str(category.get("id", ""))
		if category_id != "":
			_score_lookup[category_id] = category
	_special_dice_lookup.clear()
	for die_definition in _special_dice:
		var die_id: String = str(die_definition.get("id", ""))
		if die_id != "":
			_special_dice_lookup[die_id] = die_definition
	_relic_lookup.clear()
	for relic_definition in _relics:
		var relic_id: String = str(relic_definition.get("id", ""))
		if relic_id != "":
			_relic_lookup[relic_id] = relic_definition
	_blessing_lookup.clear()
	for blessing_definition in _blessings:
		var blessing_id: String = str(blessing_definition.get("id", ""))
		if blessing_id != "":
			_blessing_lookup[blessing_id] = blessing_definition
	_curse_lookup.clear()
	for curse_definition in _curses:
		var curse_id: String = str(curse_definition.get("id", ""))
		if curse_id != "":
			_curse_lookup[curse_id] = curse_definition
	_event_lookup.clear()
	for event_definition in _events:
		var event_id: String = str(event_definition.get("id", ""))
		if event_id != "":
			_event_lookup[event_id] = event_definition
	_house_deal_lookup.clear()
	for deal_definition in _house_deals:
		var deal_id: String = str(deal_definition.get("id", ""))
		if deal_id != "":
			_house_deal_lookup[deal_id] = deal_definition
	_special_round_rule_lookup.clear()
	for rule_definition in _special_round_rules:
		var rule_id: String = str(rule_definition.get("id", ""))
		if rule_id != "":
			_special_round_rule_lookup[rule_id] = rule_definition
	_music_lookup.clear()
	for state in _music_states:
		var state_id: String = str(state.get("id", ""))
		if state_id != "":
			_music_lookup[state_id] = state
	_sfx_lookup.clear()
	for sfx_definition in _sfx_catalog:
		var sfx_id: String = str(sfx_definition.get("id", ""))
		if sfx_id != "":
			_sfx_lookup[sfx_id] = sfx_definition

func get_run_blueprint() -> Dictionary:
	return _run_blueprint.duplicate(true)

func get_score_categories() -> Array:
	return _localize_array(_score_categories)

func get_score_category(category_id: String) -> Dictionary:
	var normalized_id: String = CategoryAliasesClass.normalize_category_id(category_id)
	if not _score_lookup.has(normalized_id):
		return {}
	return _localize_record(_score_lookup[normalized_id])

func get_special_dice() -> Array:
	return _localize_array(_special_dice)

func get_special_die(die_id: String) -> Dictionary:
	if not _special_dice_lookup.has(die_id):
		return {}
	return _localize_record(_special_dice_lookup[die_id])

func get_relics() -> Array:
	return _localize_array(_relics)

func get_relic(relic_id: String) -> Dictionary:
	if not _relic_lookup.has(relic_id):
		return {}
	return _localize_record(_relic_lookup[relic_id])

func get_blessings() -> Array:
	return _localize_array(_blessings)

func get_blessing(blessing_id: String) -> Dictionary:
	if not _blessing_lookup.has(blessing_id):
		return {}
	return _localize_record(_blessing_lookup[blessing_id])

func get_curses() -> Array:
	return _localize_array(_curses)

func get_curse(curse_id: String) -> Dictionary:
	if not _curse_lookup.has(curse_id):
		return {}
	return _localize_record(_curse_lookup[curse_id])

func get_events() -> Array:
	return _localize_array(_events)

func get_event(event_id: String) -> Dictionary:
	if not _event_lookup.has(event_id):
		return {}
	return _localize_record(_event_lookup[event_id])

func get_house_deals() -> Array:
	return _localize_array(_house_deals)

func get_house_deal(deal_id: String) -> Dictionary:
	if not _house_deal_lookup.has(deal_id):
		return {}
	return _localize_record(_house_deal_lookup[deal_id])

func get_special_round_rules() -> Array:
	return _localize_array(_special_round_rules)

func get_special_round_rule(rule_id: String) -> Dictionary:
	if not _special_round_rule_lookup.has(rule_id):
		return {}
	return _localize_record(_special_round_rule_lookup[rule_id])

func get_encounters() -> Array:
	return _localize_array(_encounters)

func get_music_states() -> Array:
	return _music_states.duplicate(true)

func get_music_states_by_id() -> Dictionary:
	var lookup: Dictionary = {}
	for key in _music_lookup.keys():
		lookup[key] = _music_lookup[key].duplicate(true)
	return lookup

func get_sfx_catalog() -> Array:
	return _sfx_catalog.duplicate(true)

func get_sfx_by_id() -> Dictionary:
	var lookup: Dictionary = {}
	for key in _sfx_lookup.keys():
		lookup[key] = _sfx_lookup[key].duplicate(true)
	return lookup

func _localize_record(record: Dictionary) -> Dictionary:
	return Localization.localize_record(record)

func _localize_array(records: Array) -> Array:
	return Localization.localize_array(records)

func _load_json(path: String, fallback):
	if not FileAccess.file_exists(path):
		push_error("ContentRegistry missing data file: %s" % path)
		return fallback
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("ContentRegistry failed to open data file: %s" % path)
		return fallback
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("ContentRegistry failed to parse JSON: %s" % path)
		return fallback
	return parsed
