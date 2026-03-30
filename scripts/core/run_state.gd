class_name RunState
extends RefCounted

const SAVE_VERSION := 12

const CategoryAliasesClass = preload("res://scripts/core/category_aliases.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")
const RunDiceBagClass = preload("res://scripts/core/run_dice_bag.gd")
const RunRelicRackClass = preload("res://scripts/core/run_relic_rack.gd")
const RunBlessingRackClass = preload("res://scripts/core/run_blessing_rack.gd")
const RunShopStateClass = preload("res://scripts/core/run_shop_state.gd")
const RunEventStateClass = preload("res://scripts/core/run_event_state.gd")
const RunCurseRackClass = preload("res://scripts/core/run_curse_rack.gd")
const RunCurseRoomStateClass = preload("res://scripts/core/run_curse_room_state.gd")
const RunRoomRouteClass = preload("res://scripts/core/run_room_route.gd")

var blueprint: Dictionary = {}
var sheet_categories: Array = []
var round_number: int = 0
var round_target: int = 0
var round_score: int = 0
var gold: int = 0
var rolls_left: int = 0
var attempt_index: int = 0
var attempt_roll_number: int = 0
var dice: Array[int] = []
var held: Array[bool] = []
var run_log: Array[String] = []
var last_resolution: Dictionary = {}
var last_reward: Dictionary = {}
var filled_categories: Dictionary = {}
var status: String = "idle"
var round_state: String = "idle"
var special_round_rules: Array = []
var current_enemy: Dictionary = {}
var enemy_hp_max: int = 0
var enemy_hp_current: int = 0
var enemy_overkill_damage: int = 0
var enemy_healing_received: int = 0
var encounters: Array = []
var encounter_choice_rows: Dictionary = {}
var selected_encounter_choices: Dictionary = {}

var _rng := RandomNumberGenerator.new()
var _bag = RunDiceBagClass.new()
var _relic_rack = RunRelicRackClass.new()
var _blessing_rack = RunBlessingRackClass.new()
var _shop = RunShopStateClass.new()
var _event = RunEventStateClass.new()
var _curse_rack = RunCurseRackClass.new()
var _curse_room = RunCurseRoomStateClass.new()
var _route = RunRoomRouteClass.new()
var _pending_bonus_rolls_next_attempt: int = 0
var _reserve_keep_best_used_this_round: bool = false
var _reserve_swap_uses_this_round: int = 0
var _reserve_redraw_uses_this_round: int = 0
var _miss_bonus_triggered_this_round: bool = false
var _miss_extra_burn_triggered_this_round: bool = false
var _auto_hold_triggered_this_attempt: bool = false
var _shop_offer_bonus: int = 0
var _shop_reroll_discount: int = 0
var _shop_sell_relics_unlocked: bool = false
var _shop_rerolls_this_visit: int = 0
var _shop_relic_sale_active: bool = false
var _shop_family_die_bias: int = 0
var _shop_family_relic_bias: int = 0
var _shop_family_upgrade_bias: int = 0
var vip_tokens: int = 0
var category_play_counts: Dictionary = {}

func setup(run_blueprint: Dictionary, category_definitions: Array, special_round_rule_definitions: Array = [], encounter_definitions: Array = []) -> void:
	blueprint = run_blueprint.duplicate(true)
	sheet_categories = _normalize_sheet_categories(category_definitions)
	special_round_rules = _normalize_special_round_rules(special_round_rule_definitions)
	encounters = _normalize_encounters(encounter_definitions)
	gold = int(blueprint.get("starting_gold", blueprint.get("starting_shards", 0)))
	_rng.randomize()
	status = "active"
	round_state = "idle"
	round_number = 0
	round_target = 0
	round_score = 0
	rolls_left = 0
	attempt_index = 0
	attempt_roll_number = 0
	run_log.clear()
	last_resolution.clear()
	last_reward.clear()
	filled_categories.clear()
	current_enemy.clear()
	enemy_hp_max = 0
	enemy_hp_current = 0
	enemy_overkill_damage = 0
	enemy_healing_received = 0
	encounter_choice_rows.clear()
	selected_encounter_choices.clear()
	dice.clear()
	held.clear()
	_bag = RunDiceBagClass.new()
	_relic_rack = RunRelicRackClass.new()
	_blessing_rack = RunBlessingRackClass.new()
	_shop = RunShopStateClass.new()
	_event = RunEventStateClass.new()
	_curse_rack = RunCurseRackClass.new()
	_curse_room = RunCurseRoomStateClass.new()
	_route = RunRoomRouteClass.new()
	_route.setup_pre_run()
	_pending_bonus_rolls_next_attempt = 0
	_reserve_keep_best_used_this_round = false
	_reserve_swap_uses_this_round = 0
	_reserve_redraw_uses_this_round = 0
	_miss_bonus_triggered_this_round = false
	_miss_extra_burn_triggered_this_round = false
	_auto_hold_triggered_this_attempt = false
	_shop_offer_bonus = 0
	_shop_reroll_discount = 0
	_shop_sell_relics_unlocked = false
	_shop_rerolls_this_visit = 0
	_shop_relic_sale_active = false
	_shop_family_die_bias = 0
	_shop_family_relic_bias = 0
	_shop_family_upgrade_bias = 0
	vip_tokens = 0
	category_play_counts.clear()
	var starting_pool_size: int = int(blueprint.get("starting_dice_pool_size", 7))
	_bag.reset(starting_pool_size)
	_relic_rack.reset()
	_blessing_rack.reset()
	_shop.reset()
	_event.reset()
	_curse_rack.reset()
	_curse_room.reset()
	_route.reset()
	begin_next_round()

func load_from_save(save_data: Dictionary) -> bool:
	if save_data.is_empty():
		return false
	blueprint = _copy_dictionary(save_data.get("blueprint", {}))
	if blueprint.is_empty():
		return false
	sheet_categories = _normalize_sheet_categories(save_data.get("sheet_categories", []))
	special_round_rules = _normalize_special_round_rules(save_data.get("special_round_rules", []))
	round_number = int(save_data.get("round_number", 0))
	round_target = int(save_data.get("round_target", 0))
	round_score = int(save_data.get("round_score", 0))
	current_enemy = _copy_dictionary(save_data.get("current_enemy", {}))
	enemy_hp_max = int(save_data.get("enemy_hp_max", round_target))
	enemy_hp_current = int(save_data.get("enemy_hp_current", max(0, enemy_hp_max - min(round_score, enemy_hp_max))))
	enemy_healing_received = int(save_data.get("enemy_healing_received", 0))
	enemy_overkill_damage = int(save_data.get("enemy_overkill_damage", max(0, round_score - (enemy_hp_max + enemy_healing_received))))
	gold = int(save_data.get("gold", 0))
	rolls_left = int(save_data.get("rolls_left", 0))
	attempt_index = int(save_data.get("attempt_index", 0))
	attempt_roll_number = int(save_data.get("attempt_roll_number", 0))
	dice = _normalize_int_array(save_data.get("dice", []))
	held = _normalize_bool_array(save_data.get("held", []))
	run_log = _normalize_string_array(save_data.get("run_log", []))
	last_resolution = _normalize_category_resolution(_copy_dictionary(save_data.get("last_resolution", {})))
	last_reward = _copy_dictionary(save_data.get("last_reward", {}))
	filled_categories = _normalize_filled_categories(save_data.get("filled_categories", {}))
	status = str(save_data.get("status", "active"))
	round_state = str(save_data.get("round_state", "playing"))
	_pending_bonus_rolls_next_attempt = int(save_data.get("pending_bonus_rolls_next_attempt", 0))
	_reserve_keep_best_used_this_round = bool(save_data.get("reserve_keep_best_used_this_round", false))
	_reserve_swap_uses_this_round = int(save_data.get("reserve_swap_uses_this_round", 0))
	_reserve_redraw_uses_this_round = int(save_data.get("reserve_redraw_uses_this_round", 0))
	_miss_bonus_triggered_this_round = bool(save_data.get("miss_bonus_triggered_this_round", false))
	_miss_extra_burn_triggered_this_round = bool(save_data.get("miss_extra_burn_triggered_this_round", false))
	_auto_hold_triggered_this_attempt = bool(save_data.get("auto_hold_triggered_this_attempt", false))
	_shop_offer_bonus = int(save_data.get("shop_offer_bonus", 0))
	_shop_reroll_discount = int(save_data.get("shop_reroll_discount", 0))
	_shop_sell_relics_unlocked = bool(save_data.get("shop_sell_relics_unlocked", false))
	_shop_rerolls_this_visit = int(save_data.get("shop_rerolls_this_visit", 0))
	_shop_relic_sale_active = bool(save_data.get("shop_relic_sale_active", false))
	_shop_family_die_bias = int(save_data.get("shop_family_die_bias", 0))
	_shop_family_relic_bias = int(save_data.get("shop_family_relic_bias", 0))
	_shop_family_upgrade_bias = int(save_data.get("shop_family_upgrade_bias", 0))
	vip_tokens = int(save_data.get("vip_tokens", 0))
	category_play_counts = _normalize_category_play_counts(save_data.get("category_play_counts", {}))
	encounter_choice_rows = _normalize_encounter_choice_rows(save_data.get("encounter_choice_rows", {}))
	selected_encounter_choices = _normalize_string_dictionary(save_data.get("selected_encounter_choices", {}))
	_rng.randomize()
	_bag = RunDiceBagClass.new()
	_bag.load_from_save(_copy_dictionary(save_data.get("bag", {})))
	_relic_rack = RunRelicRackClass.new()
	_relic_rack.load_from_save(_copy_dictionary(save_data.get("relic_rack", {})))
	_blessing_rack = RunBlessingRackClass.new()
	_blessing_rack.load_from_save(_copy_dictionary(save_data.get("blessing_rack", {})))
	_shop = RunShopStateClass.new()
	_shop.load_from_save(_copy_dictionary(save_data.get("shop", {})))
	_event = RunEventStateClass.new()
	_event.load_from_save(_copy_dictionary(save_data.get("event", {})))
	_curse_rack = RunCurseRackClass.new()
	_curse_rack.load_from_save(_copy_dictionary(save_data.get("curse_rack", {})))
	_curse_room = RunCurseRoomStateClass.new()
	_curse_room.load_from_save(_copy_dictionary(save_data.get("curse_room", {})))
	_route = RunRoomRouteClass.new()
	_route.load_from_save(_copy_dictionary(save_data.get("route", {})))
	_sanitize_loaded_state()
	return true

func get_save_data() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"blueprint": blueprint.duplicate(true),
		"sheet_categories": sheet_categories.duplicate(true),
		"special_round_rules": special_round_rules.duplicate(true),
		"round_number": round_number,
		"round_target": round_target,
		"round_score": round_score,
		"current_enemy": current_enemy.duplicate(true),
		"enemy_hp_max": enemy_hp_max,
		"enemy_hp_current": enemy_hp_current,
		"enemy_overkill_damage": enemy_overkill_damage,
		"enemy_healing_received": enemy_healing_received,
		"gold": gold,
		"rolls_left": rolls_left,
		"attempt_index": attempt_index,
		"attempt_roll_number": attempt_roll_number,
		"dice": dice.duplicate(),
		"held": held.duplicate(),
		"run_log": run_log.duplicate(),
		"last_resolution": last_resolution.duplicate(true),
		"last_reward": last_reward.duplicate(true),
		"filled_categories": filled_categories.duplicate(true),
		"status": status,
		"round_state": round_state,
		"pending_bonus_rolls_next_attempt": _pending_bonus_rolls_next_attempt,
		"reserve_keep_best_used_this_round": _reserve_keep_best_used_this_round,
		"reserve_swap_uses_this_round": _reserve_swap_uses_this_round,
		"reserve_redraw_uses_this_round": _reserve_redraw_uses_this_round,
		"miss_bonus_triggered_this_round": _miss_bonus_triggered_this_round,
		"miss_extra_burn_triggered_this_round": _miss_extra_burn_triggered_this_round,
		"auto_hold_triggered_this_attempt": _auto_hold_triggered_this_attempt,
		"shop_offer_bonus": _shop_offer_bonus,
		"shop_reroll_discount": _shop_reroll_discount,
		"shop_sell_relics_unlocked": _shop_sell_relics_unlocked,
		"shop_rerolls_this_visit": _shop_rerolls_this_visit,
		"shop_relic_sale_active": _shop_relic_sale_active,
		"shop_family_die_bias": _shop_family_die_bias,
		"shop_family_relic_bias": _shop_family_relic_bias,
		"shop_family_upgrade_bias": _shop_family_upgrade_bias,
		"vip_tokens": vip_tokens,
		"category_play_counts": category_play_counts.duplicate(true),
		"encounter_choice_rows": encounter_choice_rows.duplicate(true),
		"selected_encounter_choices": selected_encounter_choices.duplicate(true),
		"bag": _bag.get_save_data(),
		"relic_rack": _relic_rack.get_save_data(),
		"blessing_rack": _blessing_rack.get_save_data(),
		"shop": _shop.get_save_data(),
		"event": _event.get_save_data(),
		"curse_rack": _curse_rack.get_save_data(),
		"curse_room": _curse_room.get_save_data(),
		"route": _route.get_save_data()
	}

func refresh_localized_strings(category_definitions: Array, encounter_definitions: Array = []) -> void:
	var category_lookup: Dictionary = {}
	for category_definition in category_definitions:
		if category_definition is Dictionary:
			var category_id: String = str(category_definition.get("id", ""))
			if category_id != "":
				category_lookup[category_id] = category_definition
	for index in range(sheet_categories.size()):
		var category_data: Dictionary = sheet_categories[index]
		var category_id: String = str(category_data.get("category_id", category_data.get("id", "")))
		var slot_id: String = str(category_data.get("slot_id", ""))
		if category_lookup.has(category_id):
			var localized_slot: Dictionary = Localization.localize_record(category_lookup[category_id].duplicate(true))
			localized_slot["id"] = category_id
			localized_slot["category_id"] = category_id
			localized_slot["slot_id"] = slot_id if slot_id != "" else _build_sheet_slot_id(category_id, index)
			sheet_categories[index] = localized_slot
		else:
			sheet_categories[index] = _normalize_sheet_slot_record(category_data, index)
	for slot_id in filled_categories.keys():
		var filled_entry: Dictionary = _copy_dictionary(filled_categories[slot_id])
		var entry_category_id: String = str(filled_entry.get("category_id", filled_entry.get("id", "")))
		if category_lookup.has(entry_category_id):
			var localized_category: Dictionary = category_lookup[entry_category_id]
			filled_categories[slot_id]["label"] = str(localized_category.get("label", entry_category_id))
			filled_categories[slot_id]["category_id"] = entry_category_id
			filled_categories[slot_id]["slot_id"] = slot_id
	if last_resolution.has("category_id"):
		var last_category_id: String = str(last_resolution.get("category_id", ""))
		if category_lookup.has(last_category_id):
			last_resolution["label"] = str(category_lookup[last_category_id].get("label", last_category_id))
		if last_resolution.has("slot_id"):
			last_resolution["slot_id"] = _resolve_sheet_slot_id(str(last_resolution.get("slot_id", "")))
	special_round_rules = _normalize_special_round_rules(special_round_rules)
	if not encounter_definitions.is_empty():
		encounters = _normalize_encounters(encounter_definitions)
	_refresh_current_enemy_from_catalog()
	_migrate_filled_entries_to_sheet_slots()
	_bag.refresh_localized_strings()
	_relic_rack.refresh_localized_strings()
	_blessing_rack.refresh_localized_strings()
	_shop.refresh_localized_strings()
	_event.refresh_localized_strings()
	_curse_rack.refresh_localized_strings()
	_curse_room.refresh_localized_strings()

func set_encounters(definitions: Array) -> void:
	encounters = _normalize_encounters(definitions)
	_refresh_current_enemy_from_catalog()

func apply_live_balance_blueprint(live_blueprint: Dictionary) -> void:
	if live_blueprint.is_empty():
		return
	for raw_key in live_blueprint.keys():
		var key: String = str(raw_key)
		if not key.begins_with("shop_") and not key.begins_with("surplus_"):
			continue
		var live_value = live_blueprint[raw_key]
		if live_value is Dictionary or live_value is Array:
			blueprint[key] = live_value.duplicate(true)
		else:
			blueprint[key] = live_value
	_sanitize_loaded_state()

func begin_next_round(selected_choice_id: String = "") -> void:
	if status != "active":
		return
	_event.clear()
	if not _bag.has_enough_dice(get_active_dice_target_count()):
		status = "lost"
		round_state = "lost"
		return
	round_number += 1
	_ensure_encounter_choices_for_floor(round_number)
	_select_encounter_choice_for_round(round_number, selected_choice_id)
	round_target = _get_round_target(round_number)
	round_score = 0
	_set_current_enemy_for_round(round_number)
	rolls_left = 0
	attempt_index = 0
	attempt_roll_number = 0
	last_resolution.clear()
	last_reward.clear()
	filled_categories.clear()
	_shop.clear_offers()
	_curse_room.reset()
	_pending_bonus_rolls_next_attempt = 0
	_reserve_keep_best_used_this_round = false
	_reserve_swap_uses_this_round = 0
	_reserve_redraw_uses_this_round = 0
	_miss_bonus_triggered_this_round = false
	_miss_extra_burn_triggered_this_round = false
	_auto_hold_triggered_this_attempt = false
	_shop_rerolls_this_visit = 0
	_shop_relic_sale_active = false
	_relic_rack.reset_round_charges()
	_bag.reset_round_charges()
	_bag.draw_active_dice(get_active_dice_target_count())
	_route.setup_cycle(round_number, should_open_event(), should_add_curse())
	round_state = "playing"
	start_attempt()

func start_attempt() -> void:
	if status != "active" or round_state != "playing":
		return
	if get_remaining_category_count() <= 0:
		return
	attempt_index += 1
	attempt_roll_number = 0
	_auto_hold_triggered_this_attempt = false
	rolls_left = get_rolls_per_turn() + _pending_bonus_rolls_next_attempt
	_pending_bonus_rolls_next_attempt = 0
	_reset_active_roll_state()

func enter_event(event_catalog: Array, rng: RandomNumberGenerator) -> Dictionary:
	if status != "active":
		return {}
	var opened: Dictionary = _event.open_random_event(event_catalog, rng, _bag.get_pool_dice(), get_active_dice_target_count(), get_sheet_categories())
	if opened.is_empty():
		return {}
	if _route.enter_available_room_kind("event").is_empty():
		_event.clear()
		return {}
	round_state = "event"
	return opened

func enter_reward_event(special_dice_catalog: Array, relic_catalog: Array, rng: RandomNumberGenerator) -> Dictionary:
	if status != "active":
		return {}
	var choices: Array = _build_reward_event_choices(special_dice_catalog, relic_catalog, rng)
	if choices.is_empty():
		return {}
	var event_data: Dictionary = {
		"id": "break_room",
		"label": Localization.text("event.break_room.label", "Backroom Break"),
		"description": Localization.text("event.break_room.description", "The house leaves a tray of freebies on the felt. Take one, or keep moving."),
		"prompt_choice": Localization.text("ui.event.prompt.break_room", "Choose one free reward, or walk away clean."),
		"choices": choices
	}
	var opened: Dictionary = _event.open_event(event_data, _bag.get_pool_dice(), get_active_dice_target_count(), get_sheet_categories())
	if opened.is_empty():
		return {}
	if _route.enter_available_room_kind("event").is_empty():
		_event.clear()
		return {}
	round_state = "event"
	return opened

func enter_house_deal(deal_catalog: Array, blessing_catalog: Array, curse_catalog: Array, rng: RandomNumberGenerator) -> Dictionary:
	if status != "active":
		return {}
	var choices: Array = _build_house_deal_choices(deal_catalog, blessing_catalog, curse_catalog, rng)
	if choices.is_empty():
		return {}
	var event_data: Dictionary = {
		"id": "house_deal",
		"label": Localization.text("event.house_deal.label", "House Deal"),
		"description": Localization.text("event.house_deal.description", "The house offers a crooked bargain: power for a price."),
		"prompt_choice": Localization.text("ui.event.prompt.house_deal", "Choose one crooked bargain, or walk away."),
		"choices": choices
	}
	var opened: Dictionary = _event.open_event(event_data, _bag.get_pool_dice(), get_active_dice_target_count())
	if opened.is_empty():
		return {}
	if _route.enter_available_room_kind("event").is_empty():
		_event.clear()
		return {}
	round_state = "event"
	return opened

func enter_shop(special_dice_catalog: Array, relic_catalog: Array = []) -> void:
	if status != "active":
		return
	if _route.enter_available_room_kind("shop").is_empty():
		return
	_shop_rerolls_this_visit = 0
	_shop_relic_sale_active = false
	_shop.open_shop(
		blueprint,
		special_dice_catalog,
		relic_catalog,
		_relic_rack.get_owned_ids(),
		_bag.can_purge_die(get_active_dice_target_count()),
		get_shop_state_snapshot()
	)
	round_state = "shop"

func prepare_curse_room(curse_catalog: Array, rng: RandomNumberGenerator) -> Dictionary:
	if status != "active":
		return {}
	var revealed: Dictionary = _curse_room.prepare_random_curse(curse_catalog, _curse_rack.get_owned_ids(), rng)
	if revealed.is_empty():
		return {}
	if _route.enter_available_room_kind("curse").is_empty():
		_curse_room.reset()
		return {}
	round_state = "curse"
	return revealed

func resolve_curse_room() -> Dictionary:
	if status != "active" or round_state != "curse":
		return {}
	var curse_data: Dictionary = _curse_room.take_curse()
	if curse_data.is_empty():
		return {}
	_curse_rack.add_curse(curse_data)
	round_state = "between_rounds"
	return curse_data

func should_open_event(target_round_number: int = -1) -> bool:
	return should_open_reward_event(target_round_number) or should_open_house_deal(target_round_number)

func should_open_reward_event(target_round_number: int = -1) -> bool:
	var effective_round: int = round_number if target_round_number < 0 else target_round_number
	if effective_round <= 0 or is_special_round(effective_round):
		return false
	var cycle_length: int = max(1, int(blueprint.get("special_round_interval", 4)))
	var reward_step: int = clampi(int(blueprint.get("reward_event_cycle_step", 2)), 1, cycle_length)
	return ((effective_round - 1) % cycle_length) + 1 == reward_step

func should_open_house_deal(target_round_number: int = -1) -> bool:
	var effective_round: int = round_number if target_round_number < 0 else target_round_number
	var first_round: int = int(blueprint.get("event_first_round", 0))
	var interval: int = int(blueprint.get("event_round_interval", 0))
	if first_round <= 0 or interval <= 0:
		return false
	if effective_round < first_round:
		return false
	return (effective_round - first_round) % interval == 0

func should_add_curse() -> bool:
	if not bool(blueprint.get("forced_curse_rooms_enabled", true)):
		return false
	var first_round: int = int(blueprint.get("curse_first_round", 0))
	var interval: int = int(blueprint.get("curse_round_interval", 0))
	if first_round <= 0 or interval <= 0:
		return false
	if round_number < first_round:
		return false
	return (round_number - first_round) % interval == 0

func is_special_round(target_round_number: int = -1) -> bool:
	var effective_round: int = round_number if target_round_number < 0 else target_round_number
	var first_round: int = int(blueprint.get("special_round_first_round", 0))
	var interval: int = int(blueprint.get("special_round_interval", 0))
	if first_round <= 0 or interval <= 0:
		return false
	if effective_round < first_round:
		return false
	return (effective_round - first_round) % interval == 0

func set_special_round_rules(definitions: Array) -> void:
	special_round_rules = _normalize_special_round_rules(definitions)

func get_special_round_rule(target_round_number: int = -1) -> Dictionary:
	var effective_round: int = round_number if target_round_number < 0 else target_round_number
	var available_rules: Array = _get_available_special_round_rules(effective_round)
	if available_rules.is_empty():
		return {}
	var rule_index: int = _get_special_round_rule_index(effective_round, available_rules.size())
	if rule_index < 0 or rule_index >= available_rules.size():
		return {}
	return _copy_dictionary(available_rules[rule_index])

func is_special_rule_effect_active(effect_kind: String, target_round_number: int = -1) -> bool:
	if effect_kind == "":
		return false
	return str(get_special_round_rule(target_round_number).get("effect_kind", "")) == effect_kind

func try_add_round_curse(curse_catalog: Array, rng: RandomNumberGenerator) -> Dictionary:
	if not should_add_curse():
		return {}
	return _curse_rack.add_random_curse(curse_catalog, rng)

func can_roll() -> bool:
	if not (status == "active" and _route.get_current_room_kind() == "round" and round_state == "playing" and rolls_left > 0):
		return false
	if _requires_held_die_before_reroll() and attempt_roll_number > 0 and not _has_any_held_dice():
		return false
	return true

func can_use_reserve_interactions() -> bool:
	return can_use_reserve_swap() or can_use_reserve_redraw()

func can_use_reserve_swap() -> bool:
	return status == "active" and _route.get_current_room_kind() == "round" and round_state == "playing" and _bag.has_reserve_dice() and get_remaining_reserve_swap_uses() > 0 and not is_special_rule_effect_active("reserve_locked")

func can_use_reserve_redraw() -> bool:
	return status == "active" and _route.get_current_room_kind() == "round" and round_state == "playing" and _bag.has_reserve_dice() and get_remaining_reserve_redraw_uses() > 0 and not is_special_rule_effect_active("reserve_locked")

func can_continue_round() -> bool:
	return false

func can_bank_round() -> bool:
	return false

func can_start_next_round() -> bool:
	return status == "active" and _route.get_current_room_kind() == "hub" and _route.has_available_room_kind("next_round")

func can_buy_shop_offer(index: int) -> bool:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return false
	if _shop_relic_sale_active:
		return false
	var offers: Array = _shop.get_offers()
	if index < 0 or index >= offers.size():
		return false
	var offer: Dictionary = offers[index]
	if str(offer.get("kind", "")) != "buy_relic" and _is_relic_target_shop_offer(str(offer.get("kind", ""))) and not _has_shop_relic_edition_target(offer):
		return false
	if _is_die_target_shop_offer(str(offer.get("kind", ""))) and not _has_shop_die_edition_target(offer):
		return false
	return _shop.can_buy_offer(index, gold, vip_tokens, _bag.can_purge_die(get_active_dice_target_count()))

func can_reroll_shop() -> bool:
	return status == "active" and _route.get_current_room_kind() == "shop" and round_state == "shop" and not is_waiting_for_shop_selection() and gold >= get_shop_reroll_cost()

func can_reroll_shop_with_vip() -> bool:
	return status == "active" and _route.get_current_room_kind() == "shop" and round_state == "shop" and not is_waiting_for_shop_selection() and vip_tokens >= get_shop_vip_reroll_cost()

func can_refresh_shop_meta_with_vip() -> bool:
	return status == "active" and _route.get_current_room_kind() == "shop" and round_state == "shop" and not is_waiting_for_shop_selection() and vip_tokens >= get_shop_vip_meta_refresh_cost() and _shop.has_meta_offers()

func is_waiting_for_shop_selection() -> bool:
	return _shop.is_waiting_for_selection() or _shop_relic_sale_active

func is_waiting_for_purge_target() -> bool:
	return _shop.is_waiting_for_purge_target()

func get_pending_shop_offer() -> Dictionary:
	if _shop_relic_sale_active:
		return _build_shop_relic_sale_offer()
	return _shop.get_pending_offer()

func get_pending_purge_offer() -> Dictionary:
	return get_pending_shop_offer()

func get_pending_shop_stage() -> String:
	if _shop_relic_sale_active:
		return "relic"
	return _shop.get_pending_stage()

func get_pending_shop_selected_die() -> Dictionary:
	return _shop.get_selected_die(_bag.get_pool_dice())

func get_pending_shop_selected_face() -> Dictionary:
	return _shop.get_selected_face_selection()

func get_pending_shop_target_dice() -> Array:
	return _shop.get_target_dice(_bag.get_pool_dice(), get_active_dice_target_count())

func get_pending_shop_target_relics() -> Array:
	if not _shop_relic_sale_active and get_pending_shop_stage() != "relic":
		return []
	var targets: Array = []
	var pending_offer: Dictionary = get_pending_shop_offer()
	var edition_kind: String = str(pending_offer.get("edition_kind", ""))
	var offer_kind: String = str(pending_offer.get("kind", ""))
	for relic_data in _relic_rack.get_relics():
		if relic_data is not Dictionary:
			continue
		var target: Dictionary = relic_data.duplicate(true)
		if _shop_relic_sale_active:
			target["sale_gold"] = _calculate_relic_sale_value(target)
		elif offer_kind == "buy_relic":
			target["replace_label"] = str(pending_offer.get("label", Localization.text("common.relic", "Relic")))
		elif edition_kind != "" and not _relic_rack.can_apply_edition(str(target.get("id", "")), edition_kind):
			continue
		targets.append(target)
	return targets

func get_pending_shop_target_slots() -> Array:
	if get_pending_shop_stage() != "slot":
		return []
	return _shop.get_target_slots(get_sheet_categories())

func get_pending_shop_value_options() -> Array:
	return _shop.get_pending_value_options(_bag.get_pool_dice())

func get_purgeable_standard_dice() -> Array:
	return _bag.get_purgeable_dice(get_active_dice_target_count())

func cancel_pending_shop_selection() -> void:
	_shop.cancel_pending_selection()
	_shop_relic_sale_active = false

func get_shop_reroll_cost() -> int:
	var base_cost: int = max(0, int(blueprint.get("shop_reroll_cost", 2)))
	var step_cost: int = max(0, int(blueprint.get("shop_reroll_cost_step", 2)))
	return max(1, base_cost + (_shop_rerolls_this_visit * step_cost) - _shop_reroll_discount)

func get_shop_vip_reroll_cost() -> int:
	var base_cost: int = max(1, int(blueprint.get("shop_vip_reroll_cost", 2)))
	var step_cost: int = max(0, int(blueprint.get("shop_vip_reroll_cost_step", 1)))
	return max(1, base_cost + (_shop_rerolls_this_visit * step_cost))

func get_shop_vip_meta_refresh_cost() -> int:
	var base_cost: int = max(1, int(blueprint.get("shop_vip_meta_refresh_cost", 2)))
	var step_cost: int = max(0, int(blueprint.get("shop_vip_meta_refresh_cost_step", 1)))
	return max(1, base_cost + (_shop_rerolls_this_visit * step_cost))

func can_sell_shop_relics() -> bool:
	return status == "active" and _route.get_current_room_kind() == "shop" and round_state == "shop" and not _shop.is_waiting_for_selection() and not _shop_relic_sale_active and _shop_sell_relics_unlocked and not _relic_rack.get_relics().is_empty()

func get_shop_state_snapshot() -> Dictionary:
	var passive_offer_bonus: int = _relic_rack.get_effect_total("shop_offer_bonus")
	var passive_meta_offer_bonus: int = _relic_rack.get_effect_total("shop_meta_offer_bonus")
	var passive_vip_offer_bonus: int = _relic_rack.get_effect_total("shop_vip_offer_bonus")
	return {
		"offer_bonus": _shop_offer_bonus + passive_offer_bonus,
		"offer_bonus_max": int(blueprint.get("shop_offer_bonus_max", 2)),
		"meta_offer_bonus": passive_meta_offer_bonus,
		"vip_offer_bonus": passive_vip_offer_bonus,
		"reroll_discount": _shop_reroll_discount,
		"reroll_discount_max": int(blueprint.get("shop_reroll_discount_max", 2)),
		"sell_relics_unlocked": _shop_sell_relics_unlocked,
		"can_sell_relics": _shop_sell_relics_unlocked and not _relic_rack.get_relics().is_empty(),
		"family_weight_bonus_step": int(blueprint.get("shop_family_weight_bonus_step", 12)),
		"family_weight_bonus_max": int(blueprint.get("shop_family_weight_bonus_max", 2)),
		"family_die_bias": _shop_family_die_bias,
		"family_relic_bias": _shop_family_relic_bias,
		"family_upgrade_bias": _shop_family_upgrade_bias,
		"vip_tokens": vip_tokens,
		"pool_count": get_pool_size(),
		"sheet_slot_count": get_total_category_count(),
		"relic_count": get_relic_count(),
		"owned_relic_ids": _relic_rack.get_owned_ids(),
		"max_relics": get_max_relics(),
		"relic_slots_left": get_relic_slots_left(),
		"relic_rack_full": is_relic_rack_full()
	}

func clear_holds() -> void:
	for index in range(held.size()):
		held[index] = false

func set_dice(values: Array) -> void:
	dice.clear()
	for value in values:
		dice.append(int(value))

func roll_active_values(rng: RandomNumberGenerator) -> Array:
	return _bag.roll_active_values(dice, held, rng)

func consume_roll() -> void:
	if rolls_left > 0:
		rolls_left -= 1
		attempt_roll_number += 1

func toggle_hold(index: int) -> void:
	if status != "active" or round_state != "playing":
		return
	if index < 0 or index >= held.size():
		return
	held[index] = not held[index]

func is_category_available(category_slot_id: String) -> bool:
	var resolved_slot_id: String = _resolve_sheet_slot_id(category_slot_id)
	return status == "active" and _route.get_current_room_kind() == "round" and round_state == "playing" and resolved_slot_id != "" and not filled_categories.has(resolved_slot_id)

func apply_category_result(category_slot_id: String, result: Dictionary) -> void:
	var resolved_slot_id: String = _resolve_sheet_slot_id(category_slot_id)
	var sheet_slot: Dictionary = get_sheet_slot(resolved_slot_id)
	if sheet_slot.is_empty() or not is_category_available(resolved_slot_id):
		return
	var normalized_category_id: String = str(sheet_slot.get("category_id", sheet_slot.get("id", "")))
	var score: int = int(result.get("score", 0))
	var pre_enemy_score: int = int(result.get("pre_enemy_score", score))
	var matched: bool = bool(result.get("matched", false))
	var base_chips: int = int(result.get("base_chips", 0))
	var chip_bonus: int = int(result.get("chip_bonus", result.get("bonus", 0)))
	var chips: int = int(result.get("chips", base_chips + chip_bonus))
	var base_mult: int = int(result.get("base_mult", 1))
	var mult_bonus: int = int(result.get("mult_bonus", 0))
	var mult: int = int(result.get("mult", max(1, base_mult + mult_bonus)))
	var chip_sources: Array = _copy_array(result.get("chip_sources", result.get("bonus_sources", [])))
	var mult_sources: Array = _copy_array(result.get("mult_sources", []))
	var enemy_sources: Array = _copy_array(result.get("enemy_sources", []))
	var enemy_blocked_damage: int = max(0, int(result.get("enemy_blocked_damage", 0)))
	var requested_enemy_heal: int = max(0, int(result.get("enemy_heal_amount", 0)))
	var enemy_hp_before: int = enemy_hp_current
	var enemy_hp_after_damage: int = max(0, enemy_hp_before - score)
	var kill_overkill_damage: int = max(0, score - enemy_hp_before) if enemy_hp_after_damage <= 0 else 0
	var enemy_heal_applied: int = 0
	category_play_counts[normalized_category_id] = get_category_play_count(normalized_category_id) + 1
	round_score += score
	enemy_hp_current = enemy_hp_after_damage
	if requested_enemy_heal > 0 and enemy_hp_current > 0:
		var healed_hp: int = min(enemy_hp_max, enemy_hp_current + requested_enemy_heal)
		enemy_heal_applied = max(0, healed_hp - enemy_hp_current)
		enemy_hp_current = healed_hp
	enemy_healing_received += enemy_heal_applied
	enemy_overkill_damage = kill_overkill_damage
	if not current_enemy.is_empty():
		current_enemy["current_hp"] = enemy_hp_current
		current_enemy["overkill_damage"] = enemy_overkill_damage
		current_enemy["healing_received"] = enemy_healing_received
	var remaining_enemy_heal: int = enemy_heal_applied
	for index in range(enemy_sources.size()):
		var enemy_source: Dictionary = _copy_dictionary(enemy_sources[index])
		var source_requested_heal: int = max(0, int(enemy_source.get("heal_amount", 0)))
		if source_requested_heal > 0:
			var applied_heal: int = min(source_requested_heal, remaining_enemy_heal)
			enemy_source["applied_heal_amount"] = applied_heal
			remaining_enemy_heal -= applied_heal
		enemy_sources[index] = enemy_source
	filled_categories[resolved_slot_id] = {
		"slot_id": resolved_slot_id,
		"category_id": normalized_category_id,
		"label": str(result.get("label", normalized_category_id)),
		"pre_enemy_score": pre_enemy_score,
		"base_chips": base_chips,
		"chip_bonus": chip_bonus,
		"chips": chips,
		"base_mult": base_mult,
		"mult_bonus": mult_bonus,
		"mult": mult,
		"xmult": 1.0,
		"base_score": base_chips,
		"bonus": chip_bonus,
		"multiplier": mult,
		"score": score,
		"matched": matched,
		"attempt_index": attempt_index,
		"enemy_hp_before": enemy_hp_before,
		"enemy_hp_after_damage": enemy_hp_after_damage,
		"enemy_hp_after": enemy_hp_current,
		"enemy_hp_max": enemy_hp_max,
		"enemy_overkill_damage": enemy_overkill_damage,
		"kill_overkill_damage": kill_overkill_damage,
		"enemy_blocked_damage": enemy_blocked_damage,
		"enemy_heal_amount": enemy_heal_applied,
		"chip_sources": chip_sources,
		"mult_sources": mult_sources,
		"enemy_sources": enemy_sources,
		"xmult_sources": [],
		"bonus_sources": chip_sources,
		"multiplier_sources": mult_sources
	}
	last_resolution = {
		"slot_id": resolved_slot_id,
		"category_id": normalized_category_id,
		"label": str(result.get("label", normalized_category_id)),
		"base_chips": base_chips,
		"chip_bonus": chip_bonus,
		"chips": chips,
		"base_mult": base_mult,
		"mult_bonus": mult_bonus,
		"mult": mult,
		"xmult": 1.0,
		"base_score": base_chips,
		"pre_enemy_score": pre_enemy_score,
		"score": score,
		"matched": matched,
		"bonus": chip_bonus,
		"multiplier": mult,
		"round_score": round_score,
		"round_target": round_target,
		"enemy_label": str(current_enemy.get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
		"enemy_id": str(current_enemy.get("id", "")),
		"enemy_hp_before": enemy_hp_before,
		"enemy_hp_after_damage": enemy_hp_after_damage,
		"enemy_hp_after": enemy_hp_current,
		"enemy_hp_max": enemy_hp_max,
		"enemy_overkill_damage": enemy_overkill_damage,
		"kill_overkill_damage": kill_overkill_damage,
		"enemy_blocked_damage": enemy_blocked_damage,
		"enemy_heal_amount": enemy_heal_applied,
		"attempt_index": attempt_index,
		"categories_used": get_used_category_count(),
		"categories_remaining": get_remaining_category_count(),
		"chip_sources": chip_sources,
		"mult_sources": mult_sources,
		"enemy_sources": enemy_sources,
		"xmult_sources": [],
		"bonus_sources": chip_sources,
		"multiplier_sources": mult_sources
	}
	rolls_left = 0
	clear_holds()
	_apply_after_score_rules(resolved_slot_id, matched)

	if is_enemy_defeated():
		bank_round_reward()
		return

	if get_remaining_category_count() <= 0:
		if _try_consume_emergency_save():
			last_resolution["emergency_save"] = true
			bank_round_reward()
			return
		status = "lost"
		round_state = "lost"
		return

	round_state = "playing"

func continue_round() -> void:
	return

func bank_round_reward() -> Dictionary:
	if status != "active" or not is_enemy_defeated():
		return {}
	var reward: Dictionary = _build_round_reward()
	gold += int(reward.get("gold", 0))
	vip_tokens += int(reward.get("vip_tokens", 0))
	last_reward = reward.duplicate(true)
	_relic_rack.advance_round_temporaries()
	round_state = "between_rounds"
	return reward.duplicate(true)

func _try_consume_emergency_save() -> bool:
	var rescue_relic: Dictionary = _relic_rack.get_first_active_effect_record("save_bust_once")
	if rescue_relic.is_empty():
		return false
	var rescue_id: String = str(rescue_relic.get("id", ""))
	if rescue_id == "":
		return false
	if not _relic_rack.consume_burnout_activation(rescue_id):
		return false
	round_score = max(round_score, round_target)
	enemy_hp_current = 0
	enemy_overkill_damage = max(0, round_score - (enemy_hp_max + enemy_healing_received))
	last_resolution["emergency_save_label"] = str(rescue_relic.get("label", Localization.text("common.relic", "Relic")))
	return true

func buy_shop_offer(index: int) -> Dictionary:
	if not can_buy_shop_offer(index):
		return {}
	var offer_preview: Dictionary = _shop.get_offers()[index]
	var currency: String = str(offer_preview.get("currency", "gold"))
	var preview_kind: String = str(offer_preview.get("kind", ""))
	if (preview_kind == "buy_relic" and is_relic_rack_full()) or preview_kind in ["remove_standard", "upgrade_face_plus_one", "upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set", "upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic", "upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic", "upgrade_sheet_three_of_a_kind", "upgrade_sheet_four_of_a_kind", "upgrade_sheet_full_house", "upgrade_sheet_sequence_of_five", "upgrade_sheet_five_of_a_kind"]:
		var pending_offer: Dictionary = _shop.begin_target_selection(index, gold, vip_tokens, _bag.can_purge_die(get_active_dice_target_count()))
		if pending_offer.is_empty():
			return {}
		return {
			"kind": "shop_selection_pending",
			"pending_kind": str(pending_offer.get("kind", "")),
			"label": str(pending_offer.get("label", "Offer")),
			"cost": int(pending_offer.get("cost", 0)),
			"currency": currency
		}
	var offer: Dictionary = _shop.consume_offer(index)
	currency = str(offer.get("currency", currency))
	var purchase_cost: int = int(offer.get("cost", 0))
	if currency == "vip":
		vip_tokens -= purchase_cost
	else:
		gold -= purchase_cost
	var result: Dictionary = {
		"kind": str(offer.get("kind", "")),
		"label": str(offer.get("label", "Offer")),
		"cost": purchase_cost,
		"currency": currency
	}
	match str(offer.get("kind", "")):
		"buy_die":
			var die_data: Dictionary = offer.get("die", {}).duplicate(true)
			var added_id: String = _bag.add_die_to_pool(die_data)
			result["die_id"] = added_id
			result["die_label"] = str(die_data.get("label", "Special Die"))
		"buy_relic":
			var relic_data: Dictionary = offer.get("relic", {}).duplicate(true)
			var relic_id: String = _relic_rack.add_relic(relic_data)
			result["relic_id"] = relic_id
			result["relic_label"] = str(relic_data.get("label", "Relic"))
		"grant_temp_relic_house_loaner":
			var temp_relic_data: Dictionary = ContentRegistry.get_relic(str(offer.get("relic_id", "house_loaner")))
			if temp_relic_data.is_empty():
				return {}
			var temp_relic_id: String = _relic_rack.add_relic(temp_relic_data)
			result["kind"] = "buy_temp_relic"
			result["relic_id"] = temp_relic_id
			result["relic_label"] = str(temp_relic_data.get("label", Localization.text("common.relic", "Relic")))
		"upgrade_shop_offer_bonus":
			_shop_offer_bonus = min(_shop_offer_bonus + int(offer.get("value", 1)), int(blueprint.get("shop_offer_bonus_max", 2)))
			result["value"] = _shop_offer_bonus
		"upgrade_shop_reroll_discount":
			_shop_reroll_discount = min(_shop_reroll_discount + int(offer.get("value", 1)), int(blueprint.get("shop_reroll_discount_max", 2)))
			result["value"] = _shop_reroll_discount
		"unlock_shop_sell_relics":
			_shop_sell_relics_unlocked = true
			result["value"] = 1
		"upgrade_shop_family_die_bias":
			result["value"] = _apply_shop_family_bias("buy_die", int(offer.get("value", 1)))
		"upgrade_shop_family_relic_bias":
			result["value"] = _apply_shop_family_bias("buy_relic", int(offer.get("value", 1)))
		"upgrade_shop_family_upgrade_bias":
			result["value"] = _apply_shop_family_bias("upgrade", int(offer.get("value", 1)))
		"remove_standard":
			var removed: Dictionary = _bag.purge_die()
			result["removed_die"] = removed
			result["die_label"] = str(removed.get("label", Localization.text("common.die", "Die")))
	return result

func begin_shop_relic_sale() -> Dictionary:
	if not can_sell_shop_relics():
		return {}
	_shop_relic_sale_active = true
	return _build_shop_relic_sale_offer()

func select_shop_die(die_id: String) -> Dictionary:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return {}
	var selection: Dictionary = _shop.select_pending_die(die_id, _bag.get_pool_dice(), get_active_dice_target_count())
	if selection.is_empty():
		return {}
	if not bool(selection.get("resolved", false)):
		return selection
	match str(selection.get("kind", "")):
		"remove_standard":
			return confirm_purge_standard_die(die_id)
		"upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic":
			return _finalize_shop_die_edition_selection(selection)
		_:
			return selection

func select_shop_face(face_index: int) -> Dictionary:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return {}
	var selection: Dictionary = _shop.select_pending_face(face_index, _bag.get_pool_dice())
	if selection.is_empty():
		return {}
	if not bool(selection.get("resolved", false)):
		return selection
	return _finalize_shop_face_selection(selection)

func select_shop_value(option_index: int) -> Dictionary:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return {}
	var selection: Dictionary = _shop.select_pending_value(option_index, _bag.get_pool_dice())
	if selection.is_empty():
		return {}
	if not bool(selection.get("resolved", false)):
		return selection
	return _finalize_shop_face_selection(selection)

func select_shop_relic(relic_id: String) -> Dictionary:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return {}
	if not _shop_relic_sale_active:
		var pending_offer: Dictionary = _shop.get_pending_offer()
		if pending_offer.is_empty() or not _is_relic_target_shop_offer(str(pending_offer.get("kind", ""))):
			return {}
		if str(pending_offer.get("kind", "")) == "buy_relic":
			var replacement_offer_index: int = _find_shop_offer_index_by_id(str(pending_offer.get("id", "")))
			if replacement_offer_index < 0:
				_shop.cancel_pending_selection()
				return {}
			var replacement_currency: String = str(pending_offer.get("currency", "gold"))
			var replacement_cost: int = int(pending_offer.get("cost", 0))
			if replacement_currency == "vip":
				if vip_tokens < replacement_cost:
					_shop.cancel_pending_selection()
					return {}
			elif gold < replacement_cost:
				_shop.cancel_pending_selection()
				return {}
			var removed_relic: Dictionary = _relic_rack.remove_relic(relic_id)
			if removed_relic.is_empty():
				_shop.cancel_pending_selection()
				return {}
			var finalized_replacement_offer: Dictionary = _shop.consume_offer(replacement_offer_index)
			if finalized_replacement_offer.is_empty():
				_relic_rack.add_relic(removed_relic)
				return {}
			var incoming_relic: Dictionary = finalized_replacement_offer.get("relic", {}).duplicate(true)
			var added_relic_id: String = _relic_rack.add_relic(incoming_relic)
			if replacement_currency == "vip":
				vip_tokens -= replacement_cost
			else:
				gold -= replacement_cost
			return {
				"kind": "buy_relic",
				"replacement": true,
				"label": str(finalized_replacement_offer.get("label", "Offer")),
				"cost": replacement_cost,
				"currency": replacement_currency,
				"relic_id": added_relic_id,
				"relic_label": str(incoming_relic.get("label", Localization.text("common.relic", "Relic"))),
				"replaced_relic_id": str(removed_relic.get("id", "")),
				"replaced_relic_label": str(removed_relic.get("label", Localization.text("common.relic", "Relic")))
			}
		var edition_kind: String = str(pending_offer.get("edition_kind", ""))
		if not _relic_rack.can_apply_edition(relic_id, edition_kind):
			return {}
		var offer_index: int = _find_shop_offer_index_by_id(str(pending_offer.get("id", "")))
		if offer_index < 0:
			_shop.cancel_pending_selection()
			return {}
		var currency: String = str(pending_offer.get("currency", "vip"))
		var cost: int = int(pending_offer.get("cost", 0))
		if currency == "vip":
			if vip_tokens < cost:
				_shop.cancel_pending_selection()
				return {}
		elif gold < cost:
			_shop.cancel_pending_selection()
			return {}
		var edition_result: Dictionary = _relic_rack.apply_edition(relic_id, _build_shop_edition_data(pending_offer))
		if edition_result.is_empty():
			_shop.cancel_pending_selection()
			return {}
		var finalized_offer: Dictionary = _shop.consume_offer(offer_index)
		if finalized_offer.is_empty():
			return {}
		if currency == "vip":
			vip_tokens -= cost
		else:
			gold -= cost
		return {
			"kind": str(pending_offer.get("kind", "")),
			"label": str(finalized_offer.get("label", "Offer")),
			"cost": cost,
			"currency": currency,
			"relic_id": relic_id,
			"relic_label": str(edition_result.get("relic_label", Localization.text("common.relic", "Relic"))),
			"edition_kind": str(edition_result.get("edition_kind", edition_kind)),
			"edition_label": str(edition_result.get("edition_label", edition_kind.capitalize()))
		}
	var removed: Dictionary = _relic_rack.remove_relic(relic_id)
	if removed.is_empty():
		return {}
	var sale_gold: int = _calculate_relic_sale_value(removed)
	gold += sale_gold
	_shop_relic_sale_active = false
	return {
		"kind": "sell_relic",
		"relic_id": str(removed.get("id", "")),
		"relic_label": str(removed.get("label", Localization.text("common.relic", "Relic"))),
		"gold": sale_gold
	}

func select_shop_slot(slot_id: String) -> Dictionary:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return {}
	var selection: Dictionary = _shop.select_pending_slot(slot_id, get_sheet_categories())
	if selection.is_empty():
		return {}
	if not bool(selection.get("resolved", false)):
		return selection
	return _finalize_shop_slot_selection(selection)

func _finalize_shop_die_edition_selection(selection: Dictionary) -> Dictionary:
	var pending_offer_id: String = str(selection.get("offer_id", ""))
	var offer_index: int = _find_shop_offer_index_by_id(pending_offer_id)
	if offer_index < 0:
		_shop.cancel_pending_selection()
		return {}
	var currency: String = str(selection.get("currency", "vip"))
	var cost: int = int(selection.get("cost", 0))
	if currency == "vip":
		if vip_tokens < cost:
			_shop.cancel_pending_selection()
			return {}
	elif gold < cost:
		_shop.cancel_pending_selection()
		return {}
	var edition_result: Dictionary = _bag.apply_edition(str(selection.get("die_id", "")), _build_shop_edition_data(selection))
	if edition_result.is_empty():
		_shop.cancel_pending_selection()
		return {}
	var finalized_offer: Dictionary = _shop.consume_offer(offer_index)
	if finalized_offer.is_empty():
		return {}
	if currency == "vip":
		vip_tokens -= cost
	else:
		gold -= cost
	return {
		"kind": str(selection.get("kind", "")),
		"label": str(finalized_offer.get("label", "Offer")),
		"cost": cost,
		"currency": currency,
		"die_id": str(selection.get("die_id", "")),
		"die_label": str(edition_result.get("die_label", Localization.text("common.die", "Die"))),
		"edition_kind": str(edition_result.get("edition_kind", str(selection.get("edition_kind", "")))),
		"edition_label": str(edition_result.get("edition_label", str(selection.get("edition_kind", "")).capitalize()))
	}

func _finalize_shop_face_selection(selection: Dictionary) -> Dictionary:
	var pending_offer_id: String = str(selection.get("offer_id", ""))
	var offer_index: int = _find_shop_offer_index_by_id(pending_offer_id)
	if offer_index < 0:
		_shop.cancel_pending_selection()
		return {}
	var cost: int = int(selection.get("cost", 0))
	if gold < cost:
		_shop.cancel_pending_selection()
		return {}
	var mutation: Dictionary = {}
	match str(selection.get("kind", "")):
		"upgrade_face_plus_one":
			mutation = _bag.modify_die_face_value(str(selection.get("die_id", "")), int(selection.get("face_index", -1)), int(selection.get("delta", 0)))
		"upgrade_face_to_six", "upgrade_face_shift", "upgrade_face_set":
			mutation = _bag.set_die_face_value(str(selection.get("die_id", "")), int(selection.get("face_index", -1)), int(selection.get("value", 6)))
		_:
			_shop.cancel_pending_selection()
			return {}
	if mutation.is_empty():
		_shop.cancel_pending_selection()
		return {}
	var finalized_offer: Dictionary = _shop.consume_offer(offer_index)
	if finalized_offer.is_empty():
		return {}
	gold -= cost
	return {
		"kind": str(selection.get("kind", "")),
		"label": str(finalized_offer.get("label", "Offer")),
		"cost": cost,
		"die_id": str(selection.get("die_id", "")),
		"die_label": str(mutation.get("die_label", Localization.text("common.die", "Die"))),
		"face_index": int(mutation.get("face_index", -1)),
		"face_number": int(mutation.get("face_number", 0)),
		"previous_value": int(mutation.get("previous_value", selection.get("previous_value", 0))),
		"new_value": int(mutation.get("new_value", selection.get("value", 0)))
	}

func _finalize_shop_slot_selection(selection: Dictionary) -> Dictionary:
	var pending_offer_id: String = str(selection.get("offer_id", ""))
	var offer_index: int = _find_shop_offer_index_by_id(pending_offer_id)
	if offer_index < 0:
		_shop.cancel_pending_selection()
		return {}
	var currency: String = str(selection.get("currency", "gold"))
	var cost: int = int(selection.get("cost", 0))
	if currency == "vip":
		if vip_tokens < cost:
			_shop.cancel_pending_selection()
			return {}
	elif gold < cost:
		_shop.cancel_pending_selection()
		return {}
	var new_category_id: String = str(selection.get("new_category_id", ""))
	if new_category_id == "":
		_shop.cancel_pending_selection()
		return {}
	var replacement: Dictionary = replace_sheet_slot(str(selection.get("slot_id", "")), {
		"id": new_category_id
	})
	if replacement.is_empty():
		_shop.cancel_pending_selection()
		return {}
	var finalized_offer: Dictionary = _shop.consume_offer(offer_index)
	if finalized_offer.is_empty():
		return {}
	if currency == "vip":
		vip_tokens -= cost
	else:
		gold -= cost
	return {
		"kind": str(selection.get("kind", "")),
		"label": str(finalized_offer.get("label", "Offer")),
		"cost": cost,
		"currency": currency,
		"slot_id": str(selection.get("slot_id", "")),
		"slot_label": str(replacement.get("previous_label", selection.get("slot_label", Localization.text("ui.section.categories", "Score Sheet")))),
		"previous_label": str(replacement.get("previous_label", "")),
		"new_label": str(replacement.get("new_label", selection.get("new_category_label", ""))),
		"new_category_id": new_category_id
	}

func reroll_shop(special_dice_catalog: Array, relic_catalog: Array = []) -> Dictionary:
	if not can_reroll_shop():
		return {}
	var cost: int = get_shop_reroll_cost()
	gold -= cost
	_shop_rerolls_this_visit += 1
	_shop.reroll_offers(
		blueprint,
		special_dice_catalog,
		relic_catalog,
		_relic_rack.get_owned_ids(),
		_bag.can_purge_die(get_active_dice_target_count()),
		get_shop_state_snapshot()
	)
	return {
		"kind": "shop_reroll",
		"cost": cost
	}

func reroll_shop_with_vip(special_dice_catalog: Array, relic_catalog: Array = []) -> Dictionary:
	if not can_reroll_shop_with_vip():
		return {}
	var cost: int = get_shop_vip_reroll_cost()
	vip_tokens -= cost
	_shop_rerolls_this_visit += 1
	_shop.reroll_offers(
		blueprint,
		special_dice_catalog,
		relic_catalog,
		_relic_rack.get_owned_ids(),
		_bag.can_purge_die(get_active_dice_target_count()),
		get_shop_state_snapshot()
	)
	return {
		"kind": "shop_reroll_vip",
		"cost": cost
	}

func refresh_shop_meta_with_vip() -> Dictionary:
	if not can_refresh_shop_meta_with_vip():
		return {}
	var cost: int = get_shop_vip_meta_refresh_cost()
	var refreshed_count: int = _shop.reroll_meta_offers(blueprint, get_shop_state_snapshot())
	if refreshed_count <= 0:
		return {}
	vip_tokens -= cost
	_shop_rerolls_this_visit += 1
	return {
		"kind": "shop_refresh_meta_vip",
		"cost": cost,
		"count": refreshed_count
	}

func confirm_purge_standard_die(die_id: String) -> Dictionary:
	if status != "active" or _route.get_current_room_kind() != "shop" or round_state != "shop":
		return {}
	var pending_offer: Dictionary = _shop.get_pending_offer()
	if pending_offer.is_empty():
		return {}
	var cost: int = int(pending_offer.get("cost", 0))
	if gold < cost:
		_shop.cancel_pending_selection()
		return {}
	var removed: Dictionary = _bag.purge_die_by_id(die_id, get_active_dice_target_count())
	if removed.is_empty():
		return {}
	var finalized_offer: Dictionary = _shop.consume_offer(_find_shop_offer_index_by_id(str(pending_offer.get("id", ""))))
	if finalized_offer.is_empty():
		return {}
	gold -= cost
	return {
		"kind": "remove_standard",
		"label": str(finalized_offer.get("label", "Offer")),
		"cost": cost,
		"removed_die": removed,
		"die_label": str(removed.get("label", Localization.text("common.die", "Die")))
	}

func select_event_choice(index: int, blessing_catalog: Array = [], curse_catalog: Array = [], special_dice_catalog: Array = [], relic_catalog: Array = []) -> Dictionary:
	if status != "active" or round_state != "event":
		return {}
	var choice: Dictionary = _event.choose_choice(index, _bag.get_pool_dice(), get_active_dice_target_count(), get_sheet_categories())
	if choice.is_empty():
		return {}
	if not bool(choice.get("resolved", false)):
		return choice
	var resolution: Dictionary = _resolve_instant_event_choice(choice, blessing_catalog, curse_catalog, special_dice_catalog, relic_catalog)
	if resolution.is_empty():
		return {}
	resolution["resolved"] = true
	_event.clear()
	round_state = "between_rounds"
	return resolution

func select_event_die(die_id: String, rng: RandomNumberGenerator) -> Dictionary:
	if status != "active" or round_state != "event":
		return {}
	var selection: Dictionary = _event.prepare_die_selection(die_id, _bag.get_pool_dice(), get_active_dice_target_count())
	if selection.is_empty():
		return {}
	if not bool(selection.get("resolved", false)):
		return selection
	var resolution: Dictionary = _resolve_selected_event_die_effect(die_id, rng)
	if resolution.is_empty():
		return {}
	resolution["resolved"] = true
	_event.clear()
	round_state = "between_rounds"
	return resolution

func select_event_slot(slot_id: String, category_catalog: Array) -> Dictionary:
	if status != "active" or round_state != "event":
		return {}
	var selection: Dictionary = _event.prepare_slot_selection(slot_id, get_sheet_categories())
	if selection.is_empty():
		return {}
	if not bool(selection.get("resolved", false)):
		return selection
	var resolution: Dictionary = _resolve_selected_event_slot_effect(slot_id, category_catalog)
	if resolution.is_empty():
		return {}
	resolution["resolved"] = true
	_event.clear()
	round_state = "between_rounds"
	return resolution

func resolve_event_face_choice(face_index: int) -> Dictionary:
	if status != "active" or round_state != "event":
		return {}
	var choice_data: Dictionary = _event.get_selected_choice()
	var selected_die_id: String = _event.get_selected_die_id()
	if choice_data.is_empty() or selected_die_id == "":
		return {}
	var resolution: Dictionary = _resolve_selected_event_face_effect(choice_data, selected_die_id, face_index)
	if resolution.is_empty():
		return {}
	resolution["resolved"] = true
	_event.clear()
	round_state = "between_rounds"
	return resolution

func step_back_event() -> Dictionary:
	if status != "active" or round_state != "event":
		return {}
	return _event.step_back(_bag.get_pool_dice(), get_active_dice_target_count(), get_sheet_categories())

func swap_active_with_reserve(active_index: int, reserve_die_id: String, rng: RandomNumberGenerator, reroll_incoming: bool = true) -> Dictionary:
	if not can_use_reserve_swap():
		return {}
	var previous_value: int = int(dice[active_index]) if active_index >= 0 and active_index < dice.size() else 0
	var swap: Dictionary = _bag.swap_active_with_reserve(active_index, reserve_die_id)
	swap = _finalize_reserve_swap(swap, active_index, rng, reroll_incoming, previous_value)
	if not swap.is_empty():
		_reserve_swap_uses_this_round += 1
	return swap

func redraw_active_from_reserve(active_index: int, rng: RandomNumberGenerator, reroll_incoming: bool = true) -> Dictionary:
	if not can_use_reserve_redraw():
		return {}
	var previous_value: int = int(dice[active_index]) if active_index >= 0 and active_index < dice.size() else 0
	var swap: Dictionary = _bag.swap_active_with_random_reserve(active_index, rng)
	swap = _finalize_reserve_swap(swap, active_index, rng, reroll_incoming, previous_value)
	if not swap.is_empty():
		_reserve_redraw_uses_this_round += 1
	return swap

func get_reward_preview() -> Dictionary:
	if not is_enemy_defeated():
		return {}
	return _build_round_reward()

func get_vip_progress_preview() -> Dictionary:
	return _build_vip_progress_preview()

func get_round_chain_preview() -> Dictionary:
	var chain_chip_percent: float = max(0.0, float(blueprint.get("round_chain_chip_percent", 0.0)))
	var chain_mult_per_line: int = max(0, int(blueprint.get("round_chain_mult_per_used_line_after_target", 0)))
	var chain_mult_cap: int = max(0, int(blueprint.get("round_chain_mult_cap", 0)))
	var categories_used: int = get_used_category_count()
	var chip_bonus: int = 0
	if not last_resolution.is_empty() and chain_chip_percent > 0.0:
		chip_bonus = max(0, int(round(float(int(last_resolution.get("chips", 0))) * chain_chip_percent)))
	var mult_bonus: int = 0
	if is_enemy_defeated() and categories_used > 0 and chain_mult_per_line > 0:
		mult_bonus = categories_used * chain_mult_per_line
		if chain_mult_cap > 0:
			mult_bonus = min(mult_bonus, chain_mult_cap)
	return {
		"chip_bonus": chip_bonus,
		"mult_bonus": mult_bonus,
		"categories_used": categories_used,
		"previous_score_exists": not last_resolution.is_empty(),
		"target_broken": is_enemy_defeated(),
		"active": chip_bonus > 0 or mult_bonus > 0
	}

func get_remaining_category_count() -> int:
	return max(0, sheet_categories.size() - filled_categories.size())

func get_used_category_count() -> int:
	return filled_categories.size()

func get_total_category_count() -> int:
	return sheet_categories.size()

func get_sheet_categories() -> Array:
	return sheet_categories.duplicate(true)

func get_category_play_counts() -> Dictionary:
	return category_play_counts.duplicate(true)

func get_category_play_count(category_id: String) -> int:
	var normalized_category_id: String = CategoryAliasesClass.normalize_category_id(category_id)
	return int(category_play_counts.get(normalized_category_id, 0))

func get_sheet_slot(category_slot_id: String) -> Dictionary:
	var resolved_slot_id: String = _resolve_sheet_slot_id(category_slot_id)
	var slot_index: int = _find_sheet_slot_index(resolved_slot_id)
	if slot_index < 0 or slot_index >= sheet_categories.size():
		return {}
	return _copy_dictionary(sheet_categories[slot_index])

func get_filled_category(category_slot_id: String) -> Dictionary:
	var resolved_slot_id: String = _resolve_sheet_slot_id(category_slot_id)
	if resolved_slot_id == "" or not filled_categories.has(resolved_slot_id):
		return {}
	var entry: Dictionary = filled_categories[resolved_slot_id]
	return entry.duplicate(true)

func replace_sheet_slot(category_slot_id: String, category_definition: Dictionary) -> Dictionary:
	var resolved_slot_id: String = _resolve_sheet_slot_id(category_slot_id)
	var slot_index: int = _find_sheet_slot_index(resolved_slot_id)
	if slot_index < 0:
		return {}
	var replacement_slot: Dictionary = _normalize_sheet_slot_record(category_definition, slot_index)
	if replacement_slot.is_empty():
		return {}
	replacement_slot["slot_id"] = resolved_slot_id
	var previous_slot: Dictionary = _copy_dictionary(sheet_categories[slot_index])
	sheet_categories[slot_index] = replacement_slot
	if filled_categories.has(resolved_slot_id):
		var filled_entry: Dictionary = _copy_dictionary(filled_categories[resolved_slot_id])
		filled_entry["slot_id"] = resolved_slot_id
		filled_entry["category_id"] = str(replacement_slot.get("category_id", replacement_slot.get("id", "")))
		filled_entry["label"] = str(replacement_slot.get("label", filled_entry.get("label", "")))
		filled_categories[resolved_slot_id] = filled_entry
	return {
		"slot_id": resolved_slot_id,
		"previous_category_id": str(previous_slot.get("category_id", previous_slot.get("id", ""))),
		"previous_label": str(previous_slot.get("label", Localization.text("ui.section.categories", "Score Sheet"))),
		"new_category_id": str(replacement_slot.get("category_id", replacement_slot.get("id", ""))),
		"new_label": str(replacement_slot.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	}

func get_next_round_target() -> int:
	return _get_round_target(round_number + 1)

func get_roll_number_for_display() -> int:
	return attempt_roll_number

func get_target_for_round(target_round_number: int) -> int:
	return _get_round_target(target_round_number)

func get_current_enemy() -> Dictionary:
	var enemy_view: Dictionary = current_enemy.duplicate(true)
	if not enemy_view.is_empty():
		enemy_view["max_hp"] = enemy_hp_max
		enemy_view["current_hp"] = enemy_hp_current
		enemy_view["overkill_damage"] = enemy_overkill_damage
		enemy_view["healing_received"] = enemy_healing_received
	return enemy_view

func get_enemy_primary_passive(target_round_number: int = -1) -> Dictionary:
	var effective_round_number: int = target_round_number
	if effective_round_number <= 0:
		effective_round_number = round_number
	if effective_round_number == round_number and not current_enemy.is_empty():
		return _get_primary_enemy_passive(current_enemy)
	return _get_primary_enemy_passive(_build_enemy_for_round(effective_round_number))

func get_enemy_for_round(target_round_number: int) -> Dictionary:
	if target_round_number == round_number and not current_enemy.is_empty():
		return get_current_enemy()
	return _build_enemy_for_round(target_round_number)

func get_enemy_hp_max() -> int:
	return enemy_hp_max

func get_enemy_hp_current() -> int:
	return enemy_hp_current

func get_enemy_overkill_damage() -> int:
	return enemy_overkill_damage

func get_enemy_healing_received() -> int:
	return enemy_healing_received

func is_enemy_defeated() -> bool:
	return enemy_hp_max > 0 and enemy_hp_current <= 0

func build_enemy_damage_preview(category_id: String, matched: bool, raw_damage: int, context: Dictionary = {}, target_round_number: int = -1) -> Dictionary:
	var effective_round_number: int = target_round_number if target_round_number > 0 else round_number
	var enemy_data: Dictionary = get_current_enemy() if effective_round_number == round_number and not current_enemy.is_empty() else get_enemy_for_round(effective_round_number)
	var adjusted_damage: int = max(0, raw_damage)
	var blocked_damage: int = 0
	var heal_amount: int = 0
	var enemy_sources: Array = []
	if enemy_data.is_empty():
		return {
			"damage": adjusted_damage,
			"blocked_damage": blocked_damage,
			"heal_amount": heal_amount,
			"sources": enemy_sources
		}
	for passive_effect in enemy_data.get("passive_effects", []):
		if passive_effect is not Dictionary:
			continue
		var passive_record: Dictionary = passive_effect
		var effect_kind: String = str(passive_record.get("effect_kind", ""))
		var passive_label: String = str(passive_record.get("label", enemy_data.get("passive_label", enemy_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))))
		var source_id: String = str(passive_record.get("id", "%s_%s" % [str(enemy_data.get("id", "enemy")), effect_kind]))
		match effect_kind:
			"armor_per_score":
				if matched and adjusted_damage > 0:
					var armor_value: int = max(0, int(passive_record.get("value", 0)))
					var blocked: int = min(adjusted_damage, armor_value)
					if blocked > 0:
						adjusted_damage -= blocked
						blocked_damage += blocked
						enemy_sources.append({
							"source_type": "enemy",
							"id": source_id,
							"label": passive_label,
							"effect_kind": effect_kind,
							"blocked_damage": blocked
						})
			"armor_on_repeat_line":
				if matched and adjusted_damage > 0 and int(context.get("category_play_count", 0)) > 0:
					var repeat_block: int = min(adjusted_damage, max(0, int(passive_record.get("value", 0))))
					if repeat_block > 0:
						adjusted_damage -= repeat_block
						blocked_damage += repeat_block
						enemy_sources.append({
							"source_type": "enemy",
							"id": source_id,
							"label": passive_label,
							"effect_kind": effect_kind,
							"blocked_damage": repeat_block
						})
			"heal_on_miss":
				if not matched:
					var miss_heal: int = max(0, int(passive_record.get("value", 0)))
					if miss_heal > 0:
						heal_amount += miss_heal
						enemy_sources.append({
							"source_type": "enemy",
							"id": source_id,
							"label": passive_label,
							"effect_kind": effect_kind,
							"heal_amount": miss_heal
						})
			"heal_on_low_hit":
				var threshold: int = max(0, int(passive_record.get("threshold", 0)))
				if matched and adjusted_damage > 0 and adjusted_damage <= threshold:
					var low_hit_heal: int = max(0, int(passive_record.get("value", 0)))
					if low_hit_heal > 0:
						heal_amount += low_hit_heal
						enemy_sources.append({
							"source_type": "enemy",
							"id": source_id,
							"label": passive_label,
							"effect_kind": effect_kind,
							"heal_amount": low_hit_heal
						})
			"heal_on_repeat_line":
				if matched and int(context.get("category_play_count", 0)) > 0:
					var repeat_heal: int = max(0, int(passive_record.get("value", 0)))
					if repeat_heal > 0:
						heal_amount += repeat_heal
						enemy_sources.append({
							"source_type": "enemy",
							"id": source_id,
							"label": passive_label,
							"effect_kind": effect_kind,
							"heal_amount": repeat_heal
						})
	return {
		"damage": adjusted_damage,
		"blocked_damage": blocked_damage,
		"heal_amount": heal_amount,
		"sources": enemy_sources
	}

func get_current_room_kind() -> String:
	return _route.get_current_room_kind()

func get_room_route() -> Array:
	return _route.get_rooms()

func has_available_room_kind(kind: String) -> bool:
	return _route.has_available_room_kind(kind)

func has_selected_encounter_choice(target_round_number: int) -> bool:
	return selected_encounter_choices.has(str(target_round_number))

func get_hub_encounter_choices(target_round_number: int) -> Array:
	_ensure_encounter_choices_for_floor(target_round_number)
	var choices: Array = []
	var round_key: String = str(target_round_number)
	var selected_choice_id: String = str(selected_encounter_choices.get(round_key, ""))
	var row_is_active: bool = (
	_route.get_current_room_kind() == "hub"
	and (
		(target_round_number == round_number and _route.has_available_room_kind("round"))
		or (target_round_number == round_number + 1 and _route.has_available_room_kind("next_round"))
	)
)
	var row_is_completed: bool = target_round_number < round_number
	var row_is_current: bool = _route.get_current_room_kind() == "round" and target_round_number == round_number

	print("HUB CHOICES:", {
		"target_round_number": target_round_number,
		"round_number": round_number,
		"current_room_kind": _route.get_current_room_kind(),
		"has_next_round": _route.has_available_room_kind("next_round"),
		"row_is_active": row_is_active
	})

	for choice_data in encounter_choice_rows.get(round_key, []):
		if not (choice_data is Dictionary):
			continue
		var choice_record: Dictionary = choice_data
		var enemy_data: Dictionary = _build_enemy_from_encounter_id(str(choice_record.get("encounter_id", "")), target_round_number)
		if enemy_data.is_empty():
			continue
		var choice_id: String = str(choice_record.get("choice_id", ""))
		choices.append({
			"id": choice_id,
			"round_number": target_round_number,
			"enemy": enemy_data,
			"label": str(enemy_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
			"family_label": str(enemy_data.get("family_label", "")),
			"intent_summary": str(enemy_data.get("intent_summary", "")),
			"clickable": row_is_active,
			"selected": choice_id == selected_choice_id,
			"current": row_is_current and choice_id == selected_choice_id,
			"completed": row_is_completed and choice_id == selected_choice_id,
			"skipped": (row_is_completed or row_is_current) and choice_id != selected_choice_id
		})
	return choices

func skip_available_room_kind(kind: String) -> Dictionary:
	return _route.skip_available_room_kind(kind)

func enter_route_room(room_id: String) -> Dictionary:
	var room_data: Dictionary = _route.get_room(room_id)
	if room_data.is_empty():
		return {}
	if str(room_data.get("kind", "")) == "next_round":
		if str(room_data.get("state", "")) != "available":
			return {}
		begin_next_round()
		var entered_round: Dictionary = _route.enter_available_room_kind("round")
		if not entered_round.is_empty():
			return entered_round
		return {
			"kind": "next_round",
			"transition": "next_cycle"
		}
	return _route.enter_room(room_id)

func enter_hub_encounter_choice(choice_id: String) -> Dictionary:
	if choice_id == "":
		return {}
	if status != "active" or _route.get_current_room_kind() != "hub":
		return {}

	var current_round_prefix := "round_%d_" % round_number
	if choice_id.begins_with(current_round_prefix) and _route.has_available_room_kind("round"):
		var selected_choice: Dictionary = _select_encounter_choice_for_round(round_number, choice_id)
		if selected_choice.is_empty():
			return {}

		_set_current_enemy_for_round(round_number)

		var entered_round: Dictionary = _route.enter_available_room_kind("round")
		if entered_round.is_empty():
			return {}

		entered_round["choice_id"] = str(selected_choice.get("choice_id", ""))
		entered_round["encounter_id"] = str(selected_choice.get("encounter_id", ""))
		return entered_round

	if _route.has_available_room_kind("next_round"):
		var target_round_number: int = round_number + 1
		var selected_choice: Dictionary = _select_encounter_choice_for_round(target_round_number, choice_id)
		if selected_choice.is_empty():
			return {}

		begin_next_round(str(selected_choice.get("choice_id", "")))

		var entered_round: Dictionary = _route.enter_available_room_kind("round")
		if entered_round.is_empty():
			return {}

		entered_round["choice_id"] = str(selected_choice.get("choice_id", ""))
		entered_round["encounter_id"] = str(selected_choice.get("encounter_id", ""))
		return entered_round

	return {}
func complete_current_room() -> Dictionary:
	return _route.complete_current_room()

func get_active_dice_target_count() -> int:
	return int(blueprint.get("active_dice_count", int(blueprint.get("dice_count", 5))))

func get_pool_size() -> int:
	return _bag.get_pool_size()

func get_reserve_dice_count() -> int:
	return _bag.get_reserve_dice_count()

func get_active_dice() -> Array:
	return _bag.get_active_dice()

func get_reserve_dice() -> Array:
	return _bag.get_reserve_dice()

func get_pool_dice() -> Array:
	return _bag.get_pool_dice()

func get_relics() -> Array:
	return _relic_rack.get_relics()

func consume_retrigger_charges_from_resolution(resolution: Dictionary) -> void:
	if resolution.is_empty():
		return
	var consumed_keys: Dictionary = {}
	var burnout_keys: Dictionary = {}
	for source_list_key in ["chip_sources", "mult_sources"]:
		for source in resolution.get(source_list_key, []):
			if not (source is Dictionary):
				continue
			if not bool(source.get("retriggered", false)):
				continue
			var owner_type: String = str(source.get("retrigger_owner_type", ""))
			var owner_id: String = str(source.get("retrigger_owner_id", ""))
			if owner_type == "" or owner_id == "":
				continue
			var consumed_key: String = "%s:%s" % [owner_type, owner_id]
			if consumed_keys.has(consumed_key):
				continue
			_consume_retrigger_charge(owner_type, owner_id)
			consumed_keys[consumed_key] = true
			if bool(source.get("retrigger_random", false)) and not burnout_keys.has(consumed_key):
				_consume_burnout_activation(owner_type, owner_id)
				burnout_keys[consumed_key] = true

func get_relic_count() -> int:
	return _relic_rack.get_slotted_count()

func _consume_retrigger_charge(owner_type: String, owner_id: String) -> void:
	match owner_type:
		"relic":
			_relic_rack.consume_retrigger_charge(owner_id)
		"die":
			_bag.consume_retrigger_charge(owner_id)

func _consume_burnout_activation(owner_type: String, owner_id: String) -> void:
	match owner_type:
		"relic":
			_relic_rack.consume_burnout_activation(owner_id)
		"die":
			_bag.consume_burnout_activation(owner_id)

func get_max_relics() -> int:
	return max(1, int(blueprint.get("max_relics", 7)))

func get_relic_slots_left() -> int:
	return max(0, get_max_relics() - get_relic_count())

func is_relic_rack_full() -> bool:
	return get_relic_count() >= get_max_relics()

func _is_relic_target_shop_offer(kind: String) -> bool:
	return kind in ["buy_relic", "upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic"]

func _is_die_target_shop_offer(kind: String) -> bool:
	return kind in ["upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic"]

func _has_shop_relic_edition_target(offer: Dictionary) -> bool:
	var edition_kind: String = str(offer.get("edition_kind", ""))
	if edition_kind == "":
		return false
	for relic_data in _relic_rack.get_relics():
		if relic_data is Dictionary and _relic_rack.can_apply_edition(str(relic_data.get("id", "")), edition_kind):
			return true
	return false

func _has_shop_die_edition_target(offer: Dictionary) -> bool:
	var edition_kind: String = str(offer.get("edition_kind", ""))
	if edition_kind == "":
		return false
	for die_data in _bag.get_pool_dice():
		if die_data is Dictionary and _bag.can_apply_edition(str(die_data.get("id", "")), edition_kind):
			return true
	return false

func _build_shop_edition_data(offer_data: Dictionary) -> Dictionary:
	return {
		"edition_kind": str(offer_data.get("edition_kind", "")),
		"flat_bonus": int(offer_data.get("flat_bonus", 0)),
		"mult_bonus": int(offer_data.get("mult_bonus", 0)),
		"matched_multiplier": float(offer_data.get("matched_multiplier", 1.0))
	}

func _build_shop_relic_sale_offer() -> Dictionary:
	return {
		"id": "sell_relic_service",
		"kind": "sell_relic",
		"label": Localization.text("shop.sell_relic.label", "Liquidate a Charm"),
		"description": Localization.textf("shop.sell_relic.description", {
			"rate": int(roundi(get_shop_relic_sale_rate() * 100.0))
		}, "Choose one owned charm and sell it back for {rate}% of its cost."),
		"sale_rate": get_shop_relic_sale_rate()
	}

func get_shop_relic_sale_rate() -> float:
	return clampf(float(blueprint.get("shop_relic_sale_rate", 0.5)), 0.1, 1.0)

func _calculate_relic_sale_value(relic_data: Dictionary) -> int:
	var relic_cost: int = int(relic_data.get("cost", 0))
	return max(1, int(roundi(float(relic_cost) * get_shop_relic_sale_rate())))

func _apply_shop_family_bias(family: String, amount: int) -> int:
	var applied_amount: int = max(0, amount)
	var max_bias: int = max(0, int(blueprint.get("shop_family_weight_bonus_max", 2)))
	match family:
		"buy_die":
			_shop_family_die_bias = clampi(_shop_family_die_bias + applied_amount, 0, max_bias)
			return _shop_family_die_bias
		"buy_relic":
			_shop_family_relic_bias = clampi(_shop_family_relic_bias + applied_amount, 0, max_bias)
			return _shop_family_relic_bias
		"upgrade":
			_shop_family_upgrade_bias = clampi(_shop_family_upgrade_bias + applied_amount, 0, max_bias)
			return _shop_family_upgrade_bias
		_:
			return 0

func get_blessings() -> Array:
	return _blessing_rack.get_blessings()

func get_curses() -> Array:
	return _curse_rack.get_curses()

func get_rolls_per_turn() -> int:
	var base_rolls: int = int(blueprint.get("rolls_per_turn", 3))
	var special_rule_roll_delta: int = 0
	var special_rule: Dictionary = get_special_round_rule()
	if str(special_rule.get("effect_kind", "")) == "rolls_per_turn_delta":
		special_rule_roll_delta = int(special_rule.get("value", 0))
	return max(1, base_rolls + _blessing_rack.get_effect_total("rolls_per_turn_delta") + _curse_rack.get_rolls_per_turn_delta() + special_rule_roll_delta)

func has_reserve_tools() -> bool:
	return get_total_reserve_swap_uses() > 0 or get_total_reserve_redraw_uses() > 0

func get_total_reserve_swap_uses() -> int:
	var total: int = 0
	for relic_data in _relic_rack.get_relics():
		total += int(relic_data.get("reserve_swap_uses", 0))
	for blessing_data in _blessing_rack.get_blessings():
		total += int(blessing_data.get("reserve_swap_uses", 0))
	return total

func get_total_reserve_redraw_uses() -> int:
	var total: int = 0
	for relic_data in _relic_rack.get_relics():
		total += int(relic_data.get("reserve_redraw_uses", 0))
	for blessing_data in _blessing_rack.get_blessings():
		total += int(blessing_data.get("reserve_redraw_uses", 0))
	return total

func get_remaining_reserve_swap_uses() -> int:
	return max(0, get_total_reserve_swap_uses() - _reserve_swap_uses_this_round)

func get_remaining_reserve_redraw_uses() -> int:
	return max(0, get_total_reserve_redraw_uses() - _reserve_redraw_uses_this_round)

func get_shop_offers() -> Array:
	return _shop.get_offers()

func get_event_snapshot() -> Dictionary:
	return _event.get_snapshot(_bag.get_pool_dice(), get_active_dice_target_count(), get_sheet_categories())

func get_curse_room_snapshot() -> Dictionary:
	return _curse_room.get_snapshot()

func get_active_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _bag.get_active_score_bonus(category_id, matched, context)

func get_active_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _bag.get_active_score_mult_bonus(category_id, matched, context)

func get_relic_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _relic_rack.get_score_bonus(category_id, matched, context)

func get_relic_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _relic_rack.get_score_mult_bonus(category_id, matched, context)

func get_blessing_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _blessing_rack.get_score_bonus(category_id, matched, context)

func get_blessing_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _blessing_rack.get_score_mult_bonus(category_id, matched, context)

func get_curse_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _curse_rack.get_score_bonus(category_id, matched, context)

func get_curse_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return _curse_rack.get_score_mult_bonus(category_id, matched, context)

func get_active_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_relic_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_blessing_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_curse_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_special_rule_score_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var special_rule: Dictionary = get_special_round_rule()
	if special_rule.is_empty():
		return {
			"total": 0,
			"sources": []
		}
	var bonus: int = ScoringModifierRulesClass.get_chip_bonus(special_rule, category_id, matched, context)
	if bonus == 0:
		return {
			"total": 0,
			"sources": []
		}
	return {
		"total": bonus,
		"sources": [{
			"source_type": "special_rule",
			"id": str(special_rule.get("id", "")),
			"label": str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule"))),
			"bonus": bonus
		}]
	}

func get_special_rule_score_mult_bonus(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	if not matched:
		return {
			"total": 0,
			"sources": []
		}
	var special_rule: Dictionary = get_special_round_rule()
	if special_rule.is_empty():
		return {
			"total": 0,
			"sources": []
		}
	var mult_bonus: int = ScoringModifierRulesClass.get_mult_bonus(special_rule, category_id, matched, context)
	if mult_bonus == 0:
		return {
			"total": 0,
			"sources": []
		}
	return {
		"total": mult_bonus,
		"sources": [{
			"source_type": "special_rule",
			"id": str(special_rule.get("id", "")),
			"label": str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule"))),
			"mult_bonus": mult_bonus
		}]
	}

func get_special_rule_score_multiplier(category_id: String, matched: bool, context: Dictionary = {}) -> Dictionary:
	return {
		"total": 1.0,
		"sources": []
	}

func get_modifier_context() -> Dictionary:
	var context: Dictionary = _bag.build_modifier_context()
	context["attempt_index"] = attempt_index
	context["rolls_left"] = rolls_left
	context["rolls_per_turn"] = get_rolls_per_turn()
	context["categories_remaining"] = get_remaining_category_count()
	context["categories_used"] = get_used_category_count()
	context["round_target_met"] = is_enemy_defeated()
	context["enemy_defeated"] = is_enemy_defeated()
	context["enemy_hp_max"] = enemy_hp_max
	context["enemy_hp_current"] = enemy_hp_current
	context["enemy_overkill_damage"] = enemy_overkill_damage
	context["current_round_score"] = round_score
	context["previous_score_exists"] = not last_resolution.is_empty()
	context["previous_score_chips"] = int(last_resolution.get("chips", 0))
	context["previous_score_mult"] = int(last_resolution.get("mult", 1))
	context["previous_score_category_id"] = str(last_resolution.get("category_id", ""))
	context["held_count"] = 0
	var active_even_count: int = 0
	var active_odd_count: int = 0
	var active_face_counts: Dictionary = {}
	for index in range(dice.size()):
		var value = dice[index]
		var face_value: int = int(value)
		if index < held.size() and bool(held[index]):
			context["held_count"] = int(context.get("held_count", 0)) + 1
		if face_value % 2 == 0:
			active_even_count += 1
		else:
			active_odd_count += 1
		var face_key: String = str(face_value)
		active_face_counts[face_key] = int(active_face_counts.get(face_key, 0)) + 1
	context["active_even_count"] = active_even_count
	context["active_odd_count"] = active_odd_count
	context["active_face_counts"] = active_face_counts
	return context

func modify_die_face_value(die_id: String, face_index: int, delta: int) -> Dictionary:
	return _bag.modify_die_face_value(die_id, face_index, delta)

func set_die_face_value(die_id: String, face_index: int, value: int) -> Dictionary:
	return _bag.set_die_face_value(die_id, face_index, value)

func replace_die_faces(die_id: String, new_faces: Array) -> Dictionary:
	return _bag.replace_die_faces(die_id, new_faces)

func append_log(message: String) -> void:
	run_log.append(message)
	if run_log.size() > 24:
		run_log.remove_at(0)

func get_log_tail(limit: int = 10) -> Array[String]:
	var start_index: int = max(0, run_log.size() - limit)
	var tail: Array[String] = []
	for index in range(start_index, run_log.size()):
		tail.append(run_log[index])
	return tail

func _resolve_selected_event_die_effect(die_id: String, rng: RandomNumberGenerator) -> Dictionary:
	var choice_data: Dictionary = _event.get_selected_choice()
	if choice_data.is_empty() or die_id == "":
		return {}
	var effect_kind: String = str(choice_data.get("effect_kind", ""))
	var die_data: Dictionary = _bag.get_die_by_id(die_id)
	if die_data.is_empty():
		return {}
	var resolution: Dictionary = _event.build_resolution_shell({
		"die_id": die_id,
		"die_label": str(die_data.get("label", Localization.text("common.die", "Die")))
	})
	match effect_kind:
		"replace_faces":
			var mutation: Dictionary = _bag.replace_die_faces(die_id, choice_data.get("faces", []))
			if mutation.is_empty():
				return {}
			for key in mutation.keys():
				resolution[key] = mutation[key]
		"redraw_from_reserve":
			var active_index: int = _bag.get_active_index_by_id(die_id)
			if active_index < 0:
				return {}
			var previous_value: int = int(dice[active_index]) if active_index >= 0 and active_index < dice.size() else 0
			var swap: Dictionary = _bag.swap_active_with_random_reserve(active_index, rng)
			swap = _finalize_reserve_swap(swap, active_index, rng, true, previous_value)
			if swap.is_empty():
				return {}
			for key in swap.keys():
				resolution[key] = swap[key]
		"purge_standard":
			var removed: Dictionary = _bag.purge_die_by_id(die_id, get_active_dice_target_count())
			if removed.is_empty():
				return {}
			resolution["removed_die"] = removed
			resolution["die_label"] = str(removed.get("label", Localization.text("common.die", "Die")))
		_:
			return {}
	_apply_event_gold_delta(resolution)
	return resolution

func _resolve_selected_event_slot_effect(slot_id: String, category_catalog: Array) -> Dictionary:
	var choice_data: Dictionary = _event.get_selected_choice()
	if choice_data.is_empty() or slot_id == "":
		return {}
	var effect_kind: String = str(choice_data.get("effect_kind", ""))
	var selected_slot: Dictionary = get_sheet_slot(slot_id)
	if selected_slot.is_empty():
		return {}
	var resolution: Dictionary = _event.build_resolution_shell({
		"slot_id": slot_id,
		"slot_label": str(selected_slot.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	})
	match effect_kind:
		"replace_sheet_slot":
			var new_category_id: String = str(choice_data.get("new_category_id", ""))
			var new_category: Dictionary = _find_record_by_id(category_catalog, new_category_id)
			if new_category.is_empty():
				return {}
			var replacement: Dictionary = replace_sheet_slot(slot_id, new_category)
			if replacement.is_empty():
				return {}
			for key in replacement.keys():
				resolution[key] = replacement[key]
		_:
			return {}
	_apply_event_gold_delta(resolution)
	return resolution

func _resolve_selected_event_face_effect(choice_data: Dictionary, die_id: String, face_index: int) -> Dictionary:
	var effect_kind: String = str(choice_data.get("effect_kind", ""))
	var mutation: Dictionary = {}
	match effect_kind:
		"shift_face":
			mutation = _bag.modify_die_face_value(die_id, face_index, int(choice_data.get("delta", 0)))
		"set_face":
			mutation = _bag.set_die_face_value(die_id, face_index, int(choice_data.get("value", 1)))
		_:
			return {}
	if mutation.is_empty():
		return {}
	var resolution: Dictionary = _event.build_resolution_shell({
		"face_index": face_index,
		"face_number": face_index + 1
	})
	for key in mutation.keys():
		resolution[key] = mutation[key]
	_apply_event_gold_delta(resolution)
	return resolution

func _apply_event_gold_delta(resolution: Dictionary) -> void:
	var gold_delta: int = int(resolution.get("gold_delta", 0))
	if gold_delta == 0:
		return
	gold = max(0, gold + gold_delta)
	resolution["gold_after"] = gold

func process_post_roll_effects() -> Dictionary:
	if status != "active" or round_state != "playing":
		return {}
	if _auto_hold_triggered_this_attempt:
		return {}
	var special_rule: Dictionary = get_special_round_rule()
	if str(special_rule.get("effect_kind", "")) == "auto_hold_random_after_roll":
		var special_effect: Dictionary = _try_apply_auto_hold_after_roll(special_rule, str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule"))))
		if not special_effect.is_empty():
			return special_effect
	for curse_data in _curse_rack.get_effect_records("auto_hold_random_after_roll"):
		if str(curse_data.get("id", "")) == "pit_boss_grip":
			continue
		var curse_effect: Dictionary = _try_apply_auto_hold_after_roll(curse_data, str(curse_data.get("label", Localization.text("common.curse", "Curse"))))
		if not curse_effect.is_empty():
			return curse_effect
	return {}

func _resolve_instant_event_choice(choice: Dictionary, blessing_catalog: Array, curse_catalog: Array, special_dice_catalog: Array, relic_catalog: Array) -> Dictionary:
	var effect_kind: String = str(choice.get("effect_kind", ""))
	var resolution: Dictionary = choice.duplicate(true)
	match effect_kind:
		"take_deal":
			var blessing_id: String = str(choice.get("blessing_id", ""))
			var curse_id: String = str(choice.get("curse_id", ""))
			var blessing_data: Dictionary = _find_record_by_id(blessing_catalog, blessing_id)
			var curse_data: Dictionary = _find_record_by_id(curse_catalog, curse_id)
			if blessing_data.is_empty() or curse_data.is_empty():
				return {}
			_blessing_rack.add_blessing(blessing_data)
			_curse_rack.add_curse(curse_data)
			resolution["blessing_label"] = str(blessing_data.get("label", Localization.text("common.blessing", "Blessing")))
			resolution["blessing_description"] = str(blessing_data.get("description", ""))
			resolution["curse_label"] = str(curse_data.get("label", Localization.text("common.curse", "Curse")))
			resolution["curse_description"] = str(curse_data.get("description", ""))
		"gain_gold":
			pass
		"gain_die":
			var die_id: String = str(choice.get("special_die_id", ""))
			var die_data: Dictionary = _find_record_by_id(special_dice_catalog, die_id)
			if die_data.is_empty():
				return {}
			_bag.add_die_to_pool(die_data)
			resolution["die_id"] = die_id
			resolution["die_label"] = str(die_data.get("label", Localization.text("common.special_die", "Special Die")))
		"gain_relic":
			var relic_id: String = str(choice.get("relic_id", ""))
			var relic_data: Dictionary = _find_record_by_id(relic_catalog, relic_id)
			if relic_data.is_empty():
				return {}
			if is_relic_rack_full():
				resolution["effect_kind"] = "gain_relic_full"
				resolution["relic_label"] = str(relic_data.get("label", Localization.text("common.relic", "Relic")))
				resolution["max_relics"] = get_max_relics()
				_apply_event_gold_delta(resolution)
				return resolution
			_relic_rack.add_relic(relic_data)
			resolution["relic_id"] = relic_id
			resolution["relic_label"] = str(relic_data.get("label", Localization.text("common.relic", "Relic")))
		"upgrade_shop_offer_bonus":
			_shop_offer_bonus = min(_shop_offer_bonus + int(choice.get("value", 1)), int(blueprint.get("shop_offer_bonus_max", 2)))
			resolution["value"] = _shop_offer_bonus
		"upgrade_shop_reroll_discount":
			_shop_reroll_discount = min(_shop_reroll_discount + int(choice.get("value", 1)), int(blueprint.get("shop_reroll_discount_max", 2)))
			resolution["value"] = _shop_reroll_discount
		"unlock_shop_sell_relics":
			_shop_sell_relics_unlocked = true
			resolution["value"] = 1
		"upgrade_shop_family_die_bias":
			resolution["value"] = _apply_shop_family_bias("buy_die", int(choice.get("value", 1)))
		"upgrade_shop_family_relic_bias":
			resolution["value"] = _apply_shop_family_bias("buy_relic", int(choice.get("value", 1)))
		"upgrade_shop_family_upgrade_bias":
			resolution["value"] = _apply_shop_family_bias("upgrade", int(choice.get("value", 1)))
		"skip_event":
			pass
		_:
			return {}
	_apply_event_gold_delta(resolution)
	return resolution

func _build_reward_event_choices(special_dice_catalog: Array, relic_catalog: Array, rng: RandomNumberGenerator) -> Array:
	var reward_pool: Array = [
		{
			"id": "gift_gold_small",
			"label": Localization.textf("ui.event.reward.gold.label", {
				"gold": 3
			}, "+3 or"),
			"description": Localization.textf("ui.event.reward.gold.description", {
				"gold": 3
			}, "Prends {gold} or, sans contrepartie."),
			"effect_kind": "gain_gold",
			"gold_delta": 3,
			"weight": 5
		},
		{
			"id": "gift_gold_big",
			"label": Localization.textf("ui.event.reward.gold.label", {
				"gold": 6
			}, "+6 or"),
			"description": Localization.textf("ui.event.reward.gold.description", {
				"gold": 6
			}, "Prends {gold} or, sans contrepartie."),
			"effect_kind": "gain_gold",
			"gold_delta": 6,
			"weight": 2
		}
	]
	var die_rarity_weights: Dictionary = blueprint.get("reward_event_die_rarity_weights", blueprint.get("shop_die_rarity_weights", {
		"common": 10,
		"uncommon": 6,
		"rare": 2,
		"legendary": 1
	}))
	var die_rewards: Array = _pick_weighted_catalog_records(special_dice_catalog, min(2, special_dice_catalog.size()), die_rarity_weights, rng)
	for die_definition in die_rewards:
		if die_definition is not Dictionary:
			continue
		var die_label: String = str(die_definition.get("label", Localization.text("common.special_die", "Special Die")))
		reward_pool.append({
			"id": "gift_die_%s" % str(die_definition.get("id", "")),
			"label": Localization.textf("ui.event.reward.die.label", {
				"label": die_label
			}, "Prendre {label}"),
			"description": Localization.textf("ui.event.reward.die.description", {
				"label": die_label
			}, "{label} rejoint ton sac gratuitement."),
			"effect_kind": "gain_die",
			"special_die_id": str(die_definition.get("id", "")),
			"preview_title": die_label,
			"preview_body": _build_event_die_preview_body(die_definition),
			"weight": max(1.0, float(die_definition.get("weight", 1.0)))
		})
	var unowned_relics: Array = []
	if not is_relic_rack_full():
		for relic_definition in relic_catalog:
			if relic_definition is not Dictionary:
				continue
			if str(relic_definition.get("shop_exclusive", "")) != "":
				continue
			var relic_id: String = str(relic_definition.get("id", ""))
			if relic_id == "" or _relic_rack.has_relic(relic_id):
				continue
			unowned_relics.append(relic_definition.duplicate(true))
		var relic_rarity_weights: Dictionary = blueprint.get("reward_event_relic_rarity_weights", blueprint.get("shop_relic_rarity_weights", {
			"common": 10,
			"uncommon": 6,
			"rare": 2,
			"legendary": 1
		}))
		var relic_rewards: Array = _pick_weighted_catalog_records(unowned_relics, min(2, unowned_relics.size()), relic_rarity_weights, rng)
		for relic_definition in relic_rewards:
			if relic_definition is not Dictionary:
				continue
			var relic_label: String = str(relic_definition.get("label", Localization.text("common.relic", "Relic")))
			reward_pool.append({
				"id": "gift_relic_%s" % str(relic_definition.get("id", "")),
				"label": Localization.textf("ui.event.reward.relic.label", {
					"label": relic_label
				}, "Prendre {label}"),
				"description": Localization.textf("ui.event.reward.relic.description", {
					"label": relic_label
				}, "{label} rejoint tes charmes gratuitement."),
				"effect_kind": "gain_relic",
				"relic_id": str(relic_definition.get("id", "")),
				"preview_title": relic_label,
				"preview_body": str(relic_definition.get("description", "")),
				"weight": max(1.0, float(relic_definition.get("weight", 1.0)))
			})
	var offer_bonus_max: int = int(blueprint.get("shop_offer_bonus_max", 2))
	if _shop_offer_bonus < offer_bonus_max:
		reward_pool.append({
			"id": "gift_shop_offer_bonus",
			"label": Localization.text("ui.event.reward.shop_offer_bonus.label", "Etendre la vitrine"),
			"description": Localization.text("ui.event.reward.shop_offer_bonus.description", "Les prochains shops et rerolls montrent 1 offre de plus."),
			"effect_kind": "upgrade_shop_offer_bonus",
			"value": 1,
			"weight": 3
		})
	var reroll_discount_max: int = int(blueprint.get("shop_reroll_discount_max", 2))
	if _shop_reroll_discount < reroll_discount_max:
		reward_pool.append({
			"id": "gift_shop_reroll_discount",
			"label": Localization.text("ui.event.reward.shop_reroll_discount.label", "Coupon de croupier"),
			"description": Localization.text("ui.event.reward.shop_reroll_discount.description", "Tous tes futurs rerolls de boutique coutent 1 or de moins."),
			"effect_kind": "upgrade_shop_reroll_discount",
			"value": 1,
			"weight": 3
		})
	if not _shop_sell_relics_unlocked:
		reward_pool.append({
			"id": "gift_shop_sell_unlock",
			"label": Localization.text("ui.event.reward.shop_sell_unlock.label", "Comptoir du broker"),
			"description": Localization.text("ui.event.reward.shop_sell_unlock.description", "Debloque la revente de charmes en boutique a prix reduit."),
			"effect_kind": "unlock_shop_sell_relics",
			"weight": 2
		})
	if reward_pool.is_empty():
		return []
	var desired_count: int = min(max(1, int(blueprint.get("reward_event_choice_count", 3))), reward_pool.size())
	var sheet_surgery_choice: Dictionary = _build_sheet_surgery_choice(rng)
	var regular_choice_count: int = desired_count
	if not sheet_surgery_choice.is_empty():
		regular_choice_count = max(0, desired_count - 1)
	var choices: Array = _pick_weighted_records(reward_pool, regular_choice_count, rng)
	if not sheet_surgery_choice.is_empty():
		choices.append(sheet_surgery_choice)
	choices.append({
		"id": "skip_reward",
		"label": Localization.text("event.break_room.choice.skip.label", "Ne rien prendre"),
		"description": Localization.text("event.break_room.choice.skip.description", "Laisse la table intacte et repars sans rien prendre."),
		"effect_kind": "skip_event"
	})
	return choices

func _build_house_deal_choices(deal_catalog: Array, blessing_catalog: Array, curse_catalog: Array, rng: RandomNumberGenerator) -> Array:
	var available_deals: Array = []
	for deal_definition in deal_catalog:
		if not (deal_definition is Dictionary):
			continue
		var blessing_id: String = str(deal_definition.get("blessing_id", ""))
		var curse_id: String = str(deal_definition.get("curse_id", ""))
		if blessing_id == "" or curse_id == "":
			continue
		if _blessing_rack.has_blessing(blessing_id) or _curse_rack.has_curse(curse_id):
			continue
		var blessing_data: Dictionary = _find_record_by_id(blessing_catalog, blessing_id)
		var curse_data: Dictionary = _find_record_by_id(curse_catalog, curse_id)
		if blessing_data.is_empty() or curse_data.is_empty():
			continue
		var localized_deal: Dictionary = Localization.localize_record(deal_definition.duplicate(true))
		localized_deal["blessing_label"] = str(blessing_data.get("label", Localization.text("common.blessing", "Blessing")))
		localized_deal["curse_label"] = str(curse_data.get("label", Localization.text("common.curse", "Curse")))
		available_deals.append(localized_deal)
	if available_deals.is_empty():
		return []
	var minimum_choices: int = max(1, int(blueprint.get("house_deal_choice_min", 1)))
	var maximum_choices: int = max(minimum_choices, int(blueprint.get("house_deal_choice_max", 3)))
	var desired_count: int = min(available_deals.size(), rng.randi_range(minimum_choices, maximum_choices))
	var selected_deals: Array = _pick_distinct_house_deals(available_deals, desired_count, rng)
	var choices: Array = []
	for selected_deal in selected_deals:
		choices.append({
			"id": str(selected_deal.get("id", "")),
			"label": str(selected_deal.get("label", Localization.text("ui.event.choice_fallback", "Choice"))),
			"description": str(selected_deal.get("description", "")),
			"effect_kind": "take_deal",
			"blessing_id": str(selected_deal.get("blessing_id", "")),
			"curse_id": str(selected_deal.get("curse_id", "")),
			"blessing_label": str(selected_deal.get("blessing_label", "")),
			"curse_label": str(selected_deal.get("curse_label", "")),
			"preview_title": str(selected_deal.get("label", Localization.text("ui.event.choice_fallback", "Choice"))),
			"preview_body": _build_house_deal_preview_body(
				_find_record_by_id(blessing_catalog, str(selected_deal.get("blessing_id", ""))),
				_find_record_by_id(curse_catalog, str(selected_deal.get("curse_id", "")))
			)
		})
	for sheet_surgery_choice in _build_sheet_surgery_choices(rng, 2):
		choices.append(sheet_surgery_choice)
	choices.append({
		"id": "walk_away",
		"label": Localization.text("event.house_deal.choice.walk_away.label", "Walk Away"),
		"description": Localization.text("event.house_deal.choice.walk_away.description", "Refuse the bargain and leave with the run unchanged."),
		"effect_kind": "skip_event"
	})
	return choices

func _build_sheet_surgery_choice(rng: RandomNumberGenerator) -> Dictionary:
	var surgical_choices: Array = _build_sheet_surgery_choices(rng, 1)
	if surgical_choices.is_empty():
		return {}
	return surgical_choices[0].duplicate(true)

func _build_sheet_surgery_choices(rng: RandomNumberGenerator, desired_count: int = 1) -> Array:
	var surgical_choices: Array = [
		{
			"id": "stack_triplets",
			"label": Localization.text("event.house_deal.choice.stack_triplets.label", "Stack the Triplets"),
			"description": Localization.text("event.house_deal.choice.stack_triplets.description", "Choose one score line. It becomes another 3 of a Kind for future rounds."),
			"effect_kind": "replace_sheet_slot",
			"new_category_id": "three_of_a_kind",
			"weight": 2
		},
		{
			"id": "stack_quads",
			"label": Localization.text("event.house_deal.choice.stack_quads.label", "Stack the Quads"),
			"description": Localization.text("event.house_deal.choice.stack_quads.description", "Choose one score line. It becomes another 4 of a Kind for future rounds."),
			"effect_kind": "replace_sheet_slot",
			"new_category_id": "four_of_a_kind",
			"weight": 2
		},
		{
			"id": "bend_the_house",
			"label": Localization.text("event.house_deal.choice.bend_the_house.label", "Bend the House"),
			"description": Localization.text("event.house_deal.choice.bend_the_house.description", "Choose one score line. It becomes another Full House for future rounds."),
			"effect_kind": "replace_sheet_slot",
			"new_category_id": "full_house",
			"weight": 2
		},
		{
			"id": "cut_the_run",
			"label": Localization.text("event.house_deal.choice.cut_the_run.label", "Cut the Run"),
			"description": Localization.text("event.house_deal.choice.cut_the_run.description", "Choose one score line. It becomes another Sequence of 5 for future rounds."),
			"effect_kind": "replace_sheet_slot",
			"new_category_id": "sequence_of_five",
			"weight": 2
		},
		{
			"id": "load_the_chance",
			"label": Localization.text("event.house_deal.choice.load_the_chance.label", "Load the Chance"),
			"description": Localization.text("event.house_deal.choice.load_the_chance.description", "Choose one score line. It becomes another Chance line for future rounds."),
			"effect_kind": "replace_sheet_slot",
			"new_category_id": "chance",
			"weight": 1
		},
		{
			"id": "crown_the_jackpot",
			"label": Localization.text("event.house_deal.choice.crown_the_jackpot.label", "Crown the Jackpot"),
			"description": Localization.text("event.house_deal.choice.crown_the_jackpot.description", "Choose one score line. It becomes another Five of a Kind for future rounds."),
			"effect_kind": "replace_sheet_slot",
			"new_category_id": "five_of_a_kind",
			"weight": 1
		}
	]
	if surgical_choices.is_empty():
		return []
	return _pick_weighted_records(surgical_choices, min(max(1, desired_count), surgical_choices.size()), rng)

func _pick_distinct_house_deals(records: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = records.duplicate(true)
	var picked: Array = []
	while not pool.is_empty() and picked.size() < count:
		var selected_record: Dictionary = _pick_weighted_record(pool, rng)
		if selected_record.is_empty():
			break
		picked.append(selected_record)
		var selected_id: String = str(selected_record.get("id", ""))
		var selected_blessing_id: String = str(selected_record.get("blessing_id", ""))
		var selected_curse_id: String = str(selected_record.get("curse_id", ""))
		var filtered_pool: Array = []
		for record in pool:
			if not (record is Dictionary):
				continue
			if str(record.get("id", "")) == selected_id:
				continue
			if selected_blessing_id != "" and str(record.get("blessing_id", "")) == selected_blessing_id:
				continue
			if selected_curse_id != "" and str(record.get("curse_id", "")) == selected_curse_id:
				continue
			filtered_pool.append(record)
		pool = filtered_pool
	return picked

func _build_event_die_preview_body(die_definition: Dictionary) -> String:
	var lines: Array[String] = []
	var description: String = str(die_definition.get("description", ""))
	if description != "":
		lines.append(description)
	var die_label: String = str(die_definition.get("label", Localization.text("common.special_die", "Special Die")))
	var faces: String = _format_event_faces(die_definition.get("faces", []))
	if faces != "":
		lines.append(Localization.textf("ui.dice.faces_tooltip", {
			"label": die_label,
			"faces": faces
		}, "{label} faces: {faces}"))
	return "\n".join(lines)

func _build_house_deal_preview_body(blessing_data: Dictionary, curse_data: Dictionary) -> String:
	var lines: Array[String] = []
	if not blessing_data.is_empty():
		lines.append("%s: %s" % [
			Localization.text("common.blessing", "Blessing"),
			str(blessing_data.get("label", Localization.text("common.blessing", "Blessing")))
		])
		var blessing_description: String = str(blessing_data.get("description", ""))
		if blessing_description != "":
			lines.append(blessing_description)
	if not curse_data.is_empty():
		if not lines.is_empty():
			lines.append("")
		lines.append("%s: %s" % [
			Localization.text("common.curse", "Curse"),
			str(curse_data.get("label", Localization.text("common.curse", "Curse")))
		])
		var curse_description: String = str(curse_data.get("description", ""))
		if curse_description != "":
			lines.append(curse_description)
	return "\n".join(lines)

func _format_event_faces(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return " ".join(parts)

func _pick_weighted_record(records: Array, rng: RandomNumberGenerator) -> Dictionary:
	var picked_records: Array = _pick_weighted_records(records, 1, rng)
	if picked_records.is_empty():
		return {}
	return picked_records[0]

func _pick_weighted_records(records: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array = records.duplicate(true)
	var picked: Array = []
	while not pool.is_empty() and picked.size() < count:
		var total_weight: float = 0.0
		for record in pool:
			total_weight += max(0.0, float(record.get("weight", 1.0)))
		var pick_index: int = 0
		if total_weight > 0.0:
			var roll: float = rng.randf_range(0.0, total_weight)
			var cursor: float = 0.0
			for index in range(pool.size()):
				cursor += max(0.0, float(pool[index].get("weight", 1.0)))
				if roll <= cursor:
					pick_index = index
					break
		else:
			pick_index = rng.randi_range(0, pool.size() - 1)
		picked.append(pool[pick_index].duplicate(true))
		pool.remove_at(pick_index)
	return picked

func _pick_weighted_catalog_records(records: Array, count: int, rarity_weights: Dictionary, rng: RandomNumberGenerator) -> Array:
	var pool: Array = []
	for record in records:
		if record is Dictionary:
			pool.append(record.duplicate(true))
	var picked: Array = []
	while not pool.is_empty() and picked.size() < count:
		var total_weight: float = 0.0
		for record in pool:
			total_weight += _get_catalog_record_weight(record, rarity_weights)
		var pick_index: int = 0
		if total_weight > 0.0:
			var roll: float = rng.randf_range(0.0, total_weight)
			var cursor: float = 0.0
			for index in range(pool.size()):
				cursor += _get_catalog_record_weight(pool[index], rarity_weights)
				if roll <= cursor:
					pick_index = index
					break
		else:
			pick_index = rng.randi_range(0, pool.size() - 1)
		picked.append(pool[pick_index].duplicate(true))
		pool.remove_at(pick_index)
	return picked

func _get_catalog_record_weight(record: Dictionary, rarity_weights: Dictionary) -> float:
	var explicit_weight: float = float(record.get("weight", -1.0))
	if explicit_weight > 0.0:
		return explicit_weight
	var rarity: String = _resolve_catalog_rarity(record)
	return max(0.0, float(rarity_weights.get(rarity, rarity_weights.get("common", 1.0))))

func _resolve_catalog_rarity(record: Dictionary) -> String:
	var explicit_rarity: String = str(record.get("rarity", ""))
	if explicit_rarity != "":
		return explicit_rarity
	var cost: int = int(record.get("cost", 0))
	if cost >= 11:
		return "legendary"
	if cost >= 10:
		return "rare"
	if cost >= 8:
		return "uncommon"
	return "common"

func _find_record_by_id(catalog: Array, record_id: String) -> Dictionary:
	if record_id == "":
		return {}
	for record in catalog:
		if record is Dictionary and str(record.get("id", "")) == record_id:
			return record.duplicate(true)
	return {}

func _apply_after_score_rules(scored_slot_id: String, matched: bool) -> void:
	if matched:
		return
	var granted_rolls: int = 0
	if not _miss_bonus_triggered_this_round:
		granted_rolls = _blessing_rack.get_effect_total("miss_grants_bonus_roll_once")
		if granted_rolls > 0:
			_pending_bonus_rolls_next_attempt += granted_rolls
			_miss_bonus_triggered_this_round = true
			last_resolution["bonus_rolls_next_attempt"] = granted_rolls
	var extra_burn: Dictionary = {}
	var extra_burn_source_label: String = ""
	if not _miss_extra_burn_triggered_this_round:
		if is_special_rule_effect_active("miss_burns_extra_category_once"):
			extra_burn = _burn_random_available_category(scored_slot_id)
			extra_burn_source_label = str(get_special_round_rule().get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
		elif _curse_rack.has_effect_kind("miss_burns_extra_category_once"):
			extra_burn = _burn_random_available_category(scored_slot_id)
		if not extra_burn.is_empty():
			_miss_extra_burn_triggered_this_round = true
			last_resolution["extra_burned_category_id"] = str(extra_burn.get("category_id", ""))
			last_resolution["extra_burned_category_label"] = str(extra_burn.get("label", ""))
			if extra_burn_source_label != "":
				last_resolution["extra_burn_source_label"] = extra_burn_source_label

func _burn_random_available_category(excluded_slot_id: String = "") -> Dictionary:
	var available_slot_ids: Array[String] = []
	for slot_data in sheet_categories:
		if not (slot_data is Dictionary):
			continue
		var slot_id: String = str(slot_data.get("slot_id", ""))
		if slot_id == "" or slot_id == excluded_slot_id or filled_categories.has(slot_id):
			continue
		available_slot_ids.append(slot_id)
	if available_slot_ids.is_empty():
		return {}
	var picked_slot_id: String = available_slot_ids[_rng.randi_range(0, available_slot_ids.size() - 1)]
	return _burn_category(picked_slot_id)

func _burn_category(category_slot_id: String) -> Dictionary:
	var resolved_slot_id: String = _resolve_sheet_slot_id(category_slot_id)
	var slot_data: Dictionary = get_sheet_slot(resolved_slot_id)
	if resolved_slot_id == "" or slot_data.is_empty() or filled_categories.has(resolved_slot_id):
		return {}
	var normalized_category_id: String = str(slot_data.get("category_id", slot_data.get("id", "")))
	var entry := {
		"slot_id": resolved_slot_id,
		"category_id": normalized_category_id,
		"label": str(slot_data.get("label", normalized_category_id)),
		"base_chips": 0,
		"chip_bonus": 0,
		"chips": 0,
		"base_mult": 1,
		"mult_bonus": 0,
		"mult": 1,
		"xmult": 1.0,
		"base_score": 0,
		"bonus": 0,
		"multiplier": 1.0,
		"score": 0,
		"matched": false,
		"attempt_index": attempt_index
	}
	filled_categories[resolved_slot_id] = entry
	return entry.duplicate(true)

func _can_keep_best_reserve_swap() -> bool:
	return not _reserve_keep_best_used_this_round and _blessing_rack.has_effect_kind("reserve_swap_keep_best_once")

func _finalize_reserve_swap(swap: Dictionary, active_index: int, rng: RandomNumberGenerator, reroll_incoming: bool, previous_value: int = 0) -> Dictionary:
	if swap.is_empty():
		return {}
	if reroll_incoming:
		var incoming_die_id: String = str(swap.get("incoming_die_id", ""))
		var rolled_value: int = _bag.roll_die_value_by_id(incoming_die_id, rng)
		var new_value: int = rolled_value
		if _can_keep_best_reserve_swap():
			new_value = max(previous_value, rolled_value)
			_reserve_keep_best_used_this_round = true
			swap["kept_best"] = true
			swap["previous_roll_value"] = previous_value
			swap["rolled_value"] = rolled_value
		if active_index >= 0 and active_index < dice.size():
			dice[active_index] = new_value
		if active_index >= 0 and active_index < held.size():
			held[active_index] = false
		swap["new_roll_value"] = new_value
	return swap

func _build_round_reward() -> Dictionary:
	var unused: int = get_remaining_category_count()
	var vip_progress: Dictionary = _build_vip_progress_preview()
	var overkill_hooks: Dictionary = _build_overkill_reward_hooks(vip_progress)
	var base_reward: int = int(blueprint.get("round_clear_reward_base", 4))
	var reward_step: int = int(blueprint.get("round_clear_reward_round_step", 0))
	var reward_step_every: int = max(1, int(blueprint.get("round_clear_reward_round_step_every", 1)))
	base_reward += max(0, int((round_number - 1) / reward_step_every)) * reward_step
	var bonus_one: int = int(blueprint.get("round_clear_reward_bonus_one_unused", 3))
	var bonus_two: int = int(blueprint.get("round_clear_reward_bonus_two_unused", 7))
	var bonus_three: int = int(blueprint.get("round_clear_reward_bonus_three_plus_unused", 12))
	var bonus: int = 0
	var tier: String = "spent"

	if unused >= 3:
		bonus = bonus_three
		tier = "surplus"
	elif unused == 2:
		bonus = bonus_two
		tier = "efficient"
	elif unused == 1:
		bonus = bonus_one
		tier = "tight"

	var blessing_gold_delta: int = _blessing_rack.get_effect_total("reward_gold_delta")
	for blessing_data in _blessing_rack.get_effect_records("bank_unused_bonus_gold"):
		var threshold: int = int(blessing_data.get("threshold", 0))
		if unused >= threshold:
			blessing_gold_delta += int(blessing_data.get("value", 0))
	var curse_gold_delta: int = _curse_rack.get_reward_gold_delta()
	var overkill_bonus_gold: int = int(overkill_hooks.get("gold_bonus", 0))
	var overkill_bonus_vip: int = int(overkill_hooks.get("vip_bonus", 0))
	var base_vip_tokens: int = int(vip_progress.get("vip_tokens", 0))
	var total_gold: int = max(0, base_reward + bonus + blessing_gold_delta + curse_gold_delta + overkill_bonus_gold)
	var total_vip_tokens: int = max(0, base_vip_tokens + overkill_bonus_vip)
	return {
		"round_number": round_number,
		"unused_categories": unused,
		"base_gold": base_reward,
		"bonus_gold": bonus,
		"blessing_gold_delta": blessing_gold_delta,
		"curse_gold_delta": curse_gold_delta,
		"overkill_bonus_gold": overkill_bonus_gold,
		"overkill_bonus_vip": overkill_bonus_vip,
		"overkill_sources": overkill_hooks.get("sources", []).duplicate(true),
		"gold": total_gold,
		"tier": tier,
		"surplus_score": int(vip_progress.get("surplus_score", 0)),
		"vip_step_score": int(vip_progress.get("vip_step_score", 0)),
		"vip_cap": int(vip_progress.get("vip_cap", 0)),
		"vip_threshold_scores": vip_progress.get("threshold_scores", []).duplicate(true),
		"next_vip_threshold_score": int(vip_progress.get("next_threshold_score", 0)),
		"base_vip_tokens": base_vip_tokens,
		"vip_tokens": total_vip_tokens
	}

func _build_vip_progress_preview() -> Dictionary:
	var surplus_score: int = enemy_overkill_damage
	var vip_ratio: float = clampf(float(blueprint.get("surplus_vip_target_ratio", 0.25)), 0.05, 2.0)
	var vip_step: int = max(1, int(ceili(float(round_target) * vip_ratio)))
	var vip_cap: int = max(0, int(blueprint.get("surplus_vip_cap", 3)))
	var vip_reward: int = min(vip_cap, int(surplus_score / vip_step))
	var threshold_scores: Array = []
	for threshold_index in range(vip_cap):
		threshold_scores.append((threshold_index + 1) * vip_step)
	var next_threshold_score: int = 0
	if vip_reward < vip_cap:
		next_threshold_score = (vip_reward + 1) * vip_step
	return {
		"surplus_score": surplus_score,
		"vip_step_score": vip_step,
		"vip_cap": vip_cap,
		"vip_tokens": vip_reward,
		"threshold_scores": threshold_scores,
		"next_threshold_score": next_threshold_score
	}

func _build_overkill_reward_hooks(vip_progress: Dictionary) -> Dictionary:
	var overkill_damage: int = int(vip_progress.get("surplus_score", 0))
	var vip_steps: int = int(vip_progress.get("vip_tokens", 0))
	if overkill_damage <= 0:
		return {
			"gold_bonus": 0,
			"vip_bonus": 0,
			"sources": []
		}
	var sources: Array = []
	var gold_bonus: int = 0
	var vip_bonus: int = 0
	var hook_specs: Array = [
		{"effect_kind": "overkill_gold_if_any", "reward_kind": "gold", "mode": "flat"},
		{"effect_kind": "overkill_gold_per_vip_step", "reward_kind": "gold", "mode": "per_vip_step"},
		{"effect_kind": "overkill_vip_if_any", "reward_kind": "vip", "mode": "flat"},
		{"effect_kind": "overkill_vip_per_vip_step", "reward_kind": "vip", "mode": "per_vip_step"}
	]
	for hook_spec in hook_specs:
		var effect_kind: String = str(hook_spec.get("effect_kind", ""))
		var reward_kind: String = str(hook_spec.get("reward_kind", "gold"))
		var mode: String = str(hook_spec.get("mode", "flat"))
		var relic_records: Array = _evaluate_overkill_reward_records("relic", _relic_rack.get_effect_records(effect_kind), effect_kind, reward_kind, mode, overkill_damage, vip_steps)
		var blessing_records: Array = _evaluate_overkill_reward_records("blessing", _blessing_rack.get_effect_records(effect_kind), effect_kind, reward_kind, mode, overkill_damage, vip_steps)
		for reward_source in relic_records:
			sources.append(reward_source)
		for reward_source in blessing_records:
			sources.append(reward_source)
	for reward_source in sources:
		if not (reward_source is Dictionary):
			continue
		gold_bonus += int(reward_source.get("gold_bonus", 0))
		vip_bonus += int(reward_source.get("vip_bonus", 0))
	return {
		"gold_bonus": gold_bonus,
		"vip_bonus": vip_bonus,
		"sources": sources
	}

func _evaluate_overkill_reward_records(source_type: String, records: Array, effect_kind: String, reward_kind: String, mode: String, overkill_damage: int, vip_steps: int) -> Array:
	var resolved: Array = []
	for record_data in records:
		if not (record_data is Dictionary):
			continue
		var record: Dictionary = record_data
		if not _matches_overkill_reward_condition(record, overkill_damage, vip_steps):
			continue
		var value: int = max(0, int(record.get("value", 0)))
		if value <= 0:
			continue
		var amount: int = value
		if mode == "per_vip_step":
			amount *= vip_steps
		if amount <= 0:
			continue
		resolved.append({
			"source_type": source_type,
			"id": str(record.get("id", "")),
			"label": str(record.get("label", Localization.text("common.relic", "Charm") if source_type == "relic" else Localization.text("common.blessing", "Blessing"))),
			"effect_kind": effect_kind,
			"gold_bonus": amount if reward_kind == "gold" else 0,
			"vip_bonus": amount if reward_kind == "vip" else 0
		})
	return resolved

func _matches_overkill_reward_condition(record: Dictionary, overkill_damage: int, vip_steps: int) -> bool:
	if overkill_damage <= 0:
		return false
	if record.has("min_vip_steps") and vip_steps < int(record.get("min_vip_steps", 0)):
		return false
	if record.has("max_vip_steps") and vip_steps > int(record.get("max_vip_steps", vip_steps)):
		return false
	if record.has("min_overkill_damage") and overkill_damage < int(record.get("min_overkill_damage", 0)):
		return false
	if record.has("min_overkill_ratio"):
		var ratio_floor: float = float(record.get("min_overkill_ratio", 0.0))
		if enemy_hp_max <= 0 or (float(overkill_damage) / float(enemy_hp_max)) < ratio_floor:
			return false
	return true

func _reset_active_roll_state() -> void:
	dice.clear()
	held.clear()
	for _index in range(_bag.get_active_count()):
		dice.append(1)
		held.append(false)

func _set_current_enemy_for_round(target_round_number: int) -> void:
	current_enemy = _build_enemy_for_round(target_round_number)
	enemy_hp_max = int(current_enemy.get("max_hp", _get_round_target(target_round_number)))
	enemy_hp_current = enemy_hp_max
	enemy_overkill_damage = 0
	enemy_healing_received = 0
	current_enemy["healing_received"] = enemy_healing_received

func _refresh_current_enemy_from_catalog() -> void:
	if current_enemy.is_empty() or round_number <= 0:
		return
	var refreshed_enemy: Dictionary = _build_enemy_for_round(round_number)
	if refreshed_enemy.is_empty():
		return
	current_enemy = refreshed_enemy
	current_enemy["max_hp"] = enemy_hp_max
	current_enemy["current_hp"] = enemy_hp_current
	current_enemy["healing_received"] = enemy_healing_received

func _build_enemy_for_round(target_round_number: int) -> Dictionary:
	var selected_choice: Dictionary = _get_selected_encounter_choice(target_round_number)
	if not selected_choice.is_empty():
		var selected_enemy: Dictionary = _build_enemy_from_encounter_id(str(selected_choice.get("encounter_id", "")), target_round_number)
		if not selected_enemy.is_empty():
			return selected_enemy
	var encounter_pool: Array = _get_encounter_pool_for_round(target_round_number)
	if not encounter_pool.is_empty():
		var selection_index: int = posmod(target_round_number - 1, encounter_pool.size())
		return _build_enemy_from_encounter(encounter_pool[selection_index], target_round_number)
	return _build_enemy_from_encounter({}, target_round_number)

func _build_enemy_from_encounter_id(encounter_id: String, target_round_number: int) -> Dictionary:
	return _build_enemy_from_encounter(_find_encounter_by_id(encounter_id), target_round_number)

func _build_enemy_from_encounter(encounter_template: Dictionary, target_round_number: int) -> Dictionary:
	var hp_target: int = _get_round_target(target_round_number)
	var selected_enemy: Dictionary = {}
	if not encounter_template.is_empty():
		selected_enemy = _copy_dictionary(encounter_template)
	else:
		selected_enemy = {
			"id": "house_brute_%d" % max(1, target_round_number),
			"label": Localization.text("ui.run.enemy.fallback", "Enemy"),
			"description": Localization.text("ui.run.enemy.fallback_description", "The house sends another bruiser to the felt."),
			"tone": "boss" if is_special_round(target_round_number) else "combat",
			"family": "house",
			"hp_multiplier": 1.0
		}
	var max_hp: int = max(1, int(round(hp_target * max(0.1, float(selected_enemy.get("hp_multiplier", 1.0))))))
	selected_enemy["round_number"] = target_round_number
	selected_enemy["max_hp"] = max_hp
	selected_enemy["current_hp"] = max_hp
	selected_enemy["is_special_round"] = is_special_round(target_round_number)
	selected_enemy["cycle_step"] = _get_cycle_step_for_round(target_round_number)
	selected_enemy["family_label"] = _get_enemy_family_label(str(selected_enemy.get("family", "")))
	selected_enemy["family_variant"] = _get_enemy_family_variant(selected_enemy)
	var primary_passive: Dictionary = _get_primary_enemy_passive(selected_enemy)
	if not primary_passive.is_empty():
		selected_enemy["primary_passive"] = primary_passive.duplicate(true)
		selected_enemy["passive_label"] = str(primary_passive.get("label", ""))
		selected_enemy["passive_description"] = str(primary_passive.get("description", ""))
		selected_enemy["intent_summary"] = _build_enemy_intent_summary(primary_passive)
	return selected_enemy

func _get_encounter_pool_for_round(target_round_number: int) -> Array:
	if encounters.is_empty():
		return []
	var desired_tone: String = "combat"
	if is_special_round(target_round_number):
		desired_tone = "boss"
	elif _get_cycle_step_for_round(target_round_number) == max(1, _get_round_cycle_length() - 1):
		desired_tone = "elite"
	var filtered: Array = []
	for encounter_data in encounters:
		if not (encounter_data is Dictionary):
			continue
		if str(encounter_data.get("tone", "combat")) == desired_tone:
			filtered.append(_copy_dictionary(encounter_data))
	if filtered.is_empty() and desired_tone == "elite":
		for encounter_data in encounters:
			if encounter_data is Dictionary and str(encounter_data.get("tone", "combat")) == "combat":
				filtered.append(_copy_dictionary(encounter_data))
	return filtered

func _find_encounter_by_id(encounter_id: String) -> Dictionary:
	if encounter_id == "":
		return {}
	for encounter_data in encounters:
		if encounter_data is Dictionary and str(encounter_data.get("id", "")) == encounter_id:
			return _copy_dictionary(encounter_data)
	return {}

func _ensure_encounter_choices_for_floor(target_round_number: int) -> void:
	var cycle_length: int = _get_round_cycle_length()
	var floor_index: int = _get_ante_index(target_round_number)
	var floor_start_round: int = ((floor_index - 1) * cycle_length) + 1
	for offset in range(cycle_length):
		var floor_round_number: int = floor_start_round + offset
		var round_key: String = str(floor_round_number)
		if encounter_choice_rows.has(round_key):
			continue
		encounter_choice_rows[round_key] = _build_encounter_choice_row(floor_round_number)

func _build_encounter_choice_row(target_round_number: int) -> Array:
	var encounter_pool: Array = _get_encounter_pool_for_round(target_round_number)
	var row: Array = []
	var choice_count: int = 1 if is_special_round(target_round_number) else max(2, min(3, encounter_pool.size()))
	if encounter_pool.is_empty():
		row.append({
			"choice_id": "round_%d_fallback" % target_round_number,
			"encounter_id": ""
		})
		return row
	var used_ids: Dictionary = {}
	for choice_index in range(choice_count):
		var pool_index: int = posmod((target_round_number - 1) + choice_index, encounter_pool.size())
		var encounter_data: Dictionary = encounter_pool[pool_index]
		var encounter_id: String = str(encounter_data.get("id", ""))
		var guard: int = 0
		while encounter_pool.size() > 1 and encounter_id != "" and used_ids.has(encounter_id) and guard < encounter_pool.size():
			pool_index = posmod(pool_index + 1, encounter_pool.size())
			encounter_data = encounter_pool[pool_index]
			encounter_id = str(encounter_data.get("id", ""))
			guard += 1
		if encounter_id != "":
			used_ids[encounter_id] = true
		row.append({
			"choice_id": "round_%d_choice_%d" % [target_round_number, choice_index + 1],
			"encounter_id": encounter_id
		})
	return row

func _get_selected_encounter_choice(target_round_number: int) -> Dictionary:
	var round_key: String = str(target_round_number)
	var selected_choice_id: String = str(selected_encounter_choices.get(round_key, ""))
	if selected_choice_id == "":
		return {}
	for choice_data in encounter_choice_rows.get(round_key, []):
		if choice_data is Dictionary and str(choice_data.get("choice_id", "")) == selected_choice_id:
			return (choice_data as Dictionary).duplicate(true)
	return {}

func _select_encounter_choice_for_round(target_round_number: int, desired_choice_id: String = "") -> Dictionary:
	_ensure_encounter_choices_for_floor(target_round_number)
	var round_key: String = str(target_round_number)
	var row_choices: Array = encounter_choice_rows.get(round_key, [])
	if row_choices.is_empty():
		selected_encounter_choices.erase(round_key)
		return {}
	var selected_choice: Dictionary = {}
	for choice_data in row_choices:
		if choice_data is Dictionary and str(choice_data.get("choice_id", "")) == desired_choice_id:
			selected_choice = (choice_data as Dictionary).duplicate(true)
			break
	if selected_choice.is_empty() and row_choices[0] is Dictionary:
		selected_choice = (row_choices[0] as Dictionary).duplicate(true)
	if selected_choice.is_empty():
		selected_encounter_choices.erase(round_key)
		return {}
	selected_encounter_choices[round_key] = str(selected_choice.get("choice_id", ""))
	return selected_choice

func _get_primary_enemy_passive(enemy_data: Dictionary) -> Dictionary:
	if enemy_data.is_empty():
		return {}
	for passive_effect in enemy_data.get("passive_effects", []):
		if passive_effect is Dictionary:
			return (passive_effect as Dictionary).duplicate(true)
	return {}

func _get_enemy_family_label(family: String) -> String:
	var normalized_family: String = family.strip_edges()
	if normalized_family == "":
		return Localization.text("ui.enemy.family.house", "House")
	return Localization.text("ui.enemy.family.%s" % normalized_family, normalized_family.capitalize())

func _get_enemy_family_variant(enemy_data: Dictionary) -> String:
	var family: String = str(enemy_data.get("family", ""))
	match family:
		"boss":
			return "danger"
		"enforcer":
			return "danger"
		"dealer":
			return "accent"
		"runner":
			return "table"
		"scavenger":
			return "gold"
		_:
			if str(enemy_data.get("tone", "combat")) == "elite":
				return "accent"
			return "inset"

func _build_enemy_intent_summary(passive_effect: Dictionary) -> String:
	if passive_effect.is_empty():
		return ""
	var effect_kind: String = str(passive_effect.get("effect_kind", ""))
	match effect_kind:
		"armor_per_score":
			return Localization.textf("ui.enemy.intent.armor_per_score", {
				"value": int(passive_effect.get("value", 0))
			}, "Blocks {value} from every hit.")
		"armor_on_repeat_line":
			return Localization.textf("ui.enemy.intent.armor_on_repeat_line", {
				"value": int(passive_effect.get("value", 0))
			}, "Blocks {value} when you repeat a line.")
		"heal_on_miss":
			return Localization.textf("ui.enemy.intent.heal_on_miss", {
				"value": int(passive_effect.get("value", 0))
			}, "Heals {value} when you miss.")
		"heal_on_low_hit":
			return Localization.textf("ui.enemy.intent.heal_on_low_hit", {
				"value": int(passive_effect.get("value", 0)),
				"threshold": int(passive_effect.get("threshold", 0))
			}, "Heals {value} after hits up to {threshold}.")
		"heal_on_repeat_line":
			return Localization.textf("ui.enemy.intent.heal_on_repeat_line", {
				"value": int(passive_effect.get("value", 0))
			}, "Heals {value} when you repeat a line.")
		_:
			return str(passive_effect.get("description", ""))

func _get_round_cycle_length() -> int:
	return max(1, int(blueprint.get("special_round_interval", 4)))

func _get_cycle_step_for_round(target_round_number: int) -> int:
	var cycle_length: int = _get_round_cycle_length()
	var clamped_round_number: int = max(1, target_round_number)
	return ((clamped_round_number - 1) % cycle_length) + 1

func _get_ante_index(target_round_number: int) -> int:
	var cycle_length: int = _get_round_cycle_length()
	var clamped_round_number: int = max(1, target_round_number)
	return int((clamped_round_number - 1) / cycle_length) + 1

func _get_round_target(target_round_number: int) -> int:
	var curve: Array = blueprint.get("round_target_curve", [])
	var base_target: int = 0
	if target_round_number >= 1 and target_round_number <= curve.size():
		base_target = int(curve[target_round_number - 1])
	elif curve.is_empty():
		var fallback_base: int = int(blueprint.get("round_target_base", 40))
		var step_target: int = int(blueprint.get("round_target_step", 20))
		base_target = fallback_base + max(0, target_round_number - 1) * step_target
	else:
		var final_curve_target: int = int(curve[curve.size() - 1])
		var endless_step: int = int(blueprint.get("round_target_endless_step", 40))
		base_target = final_curve_target + max(0, target_round_number - curve.size()) * endless_step
	return base_target + _blessing_rack.get_effect_total("round_target_bonus") + _curse_rack.get_round_target_bonus()

func _get_special_round_rule_index(target_round_number: int, rule_count: int = -1) -> int:
	var effective_rule_count: int = rule_count if rule_count > 0 else special_round_rules.size()
	if effective_rule_count <= 0 or not is_special_round(target_round_number):
		return -1
	var zero_based_cycle_index: int = _get_special_round_cycle_index(target_round_number)
	return posmod(zero_based_cycle_index, effective_rule_count)

func _get_special_round_cycle_index(target_round_number: int) -> int:
	var cycle_length: int = max(1, int(blueprint.get("special_round_interval", 4)))
	var first_round: int = int(blueprint.get("special_round_first_round", cycle_length))
	return int((max(first_round, target_round_number) - first_round) / cycle_length)

func _get_special_round_cycle_number(target_round_number: int) -> int:
	return _get_special_round_cycle_index(target_round_number) + 1

func _get_available_special_round_rules(target_round_number: int) -> Array:
	if special_round_rules.is_empty() or not is_special_round(target_round_number):
		return []
	var cycle_number: int = _get_special_round_cycle_number(target_round_number)
	var available_rules: Array = []
	for rule_data in special_round_rules:
		if rule_data is not Dictionary:
			continue
		if int(rule_data.get("min_cycle", 1)) <= cycle_number:
			available_rules.append(_copy_dictionary(rule_data))
	if available_rules.is_empty():
		for rule_data in special_round_rules:
			if rule_data is Dictionary:
				available_rules.append(_copy_dictionary(rule_data))
	return available_rules

func _try_apply_auto_hold_after_roll(source_data: Dictionary, source_label: String) -> Dictionary:
	var threshold: int = int(source_data.get("threshold", 2))
	if attempt_roll_number < threshold:
		return {}
	var open_indices: Array[int] = []
	for index in range(held.size()):
		if not bool(held[index]):
			open_indices.append(index)
	if open_indices.is_empty():
		return {}
	var picked_index: int = open_indices[_rng.randi_range(0, open_indices.size() - 1)]
	held[picked_index] = true
	_auto_hold_triggered_this_attempt = true
	return {
		"effect_kind": "auto_hold_random_after_roll",
		"curse_label": source_label,
		"held_index": picked_index,
		"held_value": int(dice[picked_index])
	}

func _requires_held_die_before_reroll() -> bool:
	return is_special_rule_effect_active("must_hold_one_to_reroll") or _curse_rack.has_effect_kind("must_hold_one_to_reroll") or _curse_rack.has_curse("pit_boss_grip")

func _has_any_held_dice() -> bool:
	for held_value in held:
		if bool(held_value):
			return true
	return false

func _sanitize_loaded_state() -> void:
	if status == "":
		status = "active"
	if round_state == "":
		round_state = "playing"
	_shop_offer_bonus = clampi(_shop_offer_bonus, 0, int(blueprint.get("shop_offer_bonus_max", 2)))
	_shop_reroll_discount = clampi(_shop_reroll_discount, 0, int(blueprint.get("shop_reroll_discount_max", 2)))
	_shop_family_die_bias = clampi(_shop_family_die_bias, 0, int(blueprint.get("shop_family_weight_bonus_max", 2)))
	_shop_family_relic_bias = clampi(_shop_family_relic_bias, 0, int(blueprint.get("shop_family_weight_bonus_max", 2)))
	_shop_family_upgrade_bias = clampi(_shop_family_upgrade_bias, 0, int(blueprint.get("shop_family_weight_bonus_max", 2)))
	vip_tokens = max(0, vip_tokens)
	category_play_counts = _normalize_category_play_counts(category_play_counts)
	_shop_rerolls_this_visit = max(0, _shop_rerolls_this_visit)
	sheet_categories = _normalize_sheet_categories(sheet_categories)
	_migrate_filled_entries_to_sheet_slots()
	encounter_choice_rows = _normalize_encounter_choice_rows(encounter_choice_rows)
	selected_encounter_choices = _normalize_string_dictionary(selected_encounter_choices)
	if round_number == 0 and not _route.has_available_room_kind("next_round"):
		_route.setup_pre_run()
	if round_number > 0:
		_ensure_encounter_choices_for_floor(round_number)
		_select_encounter_choice_for_round(round_number, str(selected_encounter_choices.get(str(round_number), "")))
	var active_count: int = _bag.get_active_count()
	while dice.size() < active_count:
		dice.append(1)
	while held.size() < active_count:
		held.append(false)
	while dice.size() > active_count:
		dice.remove_at(dice.size() - 1)
	while held.size() > active_count:
		held.remove_at(held.size() - 1)
	if enemy_hp_max <= 0:
		enemy_hp_max = max(0, round_target)
	if current_enemy.is_empty() and round_number > 0:
		current_enemy = _build_enemy_for_round(round_number)
	if enemy_hp_current <= 0 and enemy_hp_max > 0 and round_score < enemy_hp_max:
		enemy_hp_current = max(0, enemy_hp_max - min(round_score, enemy_hp_max))
	if enemy_hp_current > enemy_hp_max:
		enemy_hp_current = enemy_hp_max
	enemy_overkill_damage = max(0, round_score - (enemy_hp_max + enemy_healing_received))
	if not current_enemy.is_empty():
		current_enemy["max_hp"] = enemy_hp_max
		current_enemy["current_hp"] = enemy_hp_current
		current_enemy["healing_received"] = enemy_healing_received
	if round_state == "cash_out":
		round_state = "between_rounds" if is_enemy_defeated() else "playing"
	var current_room_kind: String = _route.get_current_room_kind()
	if current_room_kind != "shop":
		_shop_relic_sale_active = false
	var interstitial_route_missing: bool = round_state in ["shop", "event", "curse"] and current_room_kind == "hub"
	if status == "active" and round_number > 0 and (_route.get_rooms().is_empty() or interstitial_route_missing):
		_rebuild_route_from_loaded_state()

func _find_shop_offer_index_by_id(offer_id: String) -> int:
	if offer_id == "":
		return -1
	var offers: Array = _shop.get_offers()
	for index in range(offers.size()):
		var offer: Dictionary = offers[index]
		if str(offer.get("id", "")) == offer_id:
			return index
	return -1

func _rebuild_route_from_loaded_state() -> void:
	_route.setup_cycle(round_number, should_open_event(), should_add_curse())
	match round_state:
		"playing", "cash_out", "lost":
			_route.enter_room("round_%d" % round_number)
		"curse":
			_route.enter_room("round_%d" % round_number)
			_route.complete_current_room()
			_route.enter_room("curse_%d" % round_number)
		"event":
			_route.enter_room("round_%d" % round_number)
			_route.complete_current_room()
			if should_add_curse():
				_route.enter_room("curse_%d" % round_number)
				_route.complete_current_room()
			_route.enter_room("event_%d" % round_number)
		"shop":
			_route.enter_room("round_%d" % round_number)
			_route.complete_current_room()
			if should_add_curse():
				_route.enter_room("curse_%d" % round_number)
				_route.complete_current_room()
			if should_open_event():
				_route.enter_room("event_%d" % round_number)
				_route.complete_current_room()
			_route.enter_room("shop_%d" % round_number)
		"between_rounds":
			_route.enter_room("round_%d" % round_number)
			_route.complete_current_room()
		_:
			pass

func _find_sheet_slot_index(slot_id: String) -> int:
	if slot_id == "":
		return -1
	for index in range(sheet_categories.size()):
		var slot_data = sheet_categories[index]
		if slot_data is Dictionary and str(slot_data.get("slot_id", "")) == slot_id:
			return index
	return -1

func _resolve_sheet_slot_id(slot_reference: String) -> String:
	if slot_reference == "":
		return ""
	if _find_sheet_slot_index(slot_reference) >= 0:
		return slot_reference
	var normalized_category_id: String = CategoryAliasesClass.normalize_category_id(slot_reference)
	var matched_slot_id: String = ""
	for slot_data in sheet_categories:
		if slot_data is not Dictionary:
			continue
		var slot_category_id: String = str(slot_data.get("category_id", slot_data.get("id", "")))
		if slot_category_id != normalized_category_id:
			continue
		if matched_slot_id != "":
			return ""
		matched_slot_id = str(slot_data.get("slot_id", ""))
	return matched_slot_id

func _build_sheet_slot_id(category_id: String, index: int) -> String:
	return "sheet_%02d_%s" % [index + 1, CategoryAliasesClass.normalize_category_id(category_id)]

func _normalize_sheet_slot_record(record: Dictionary, index: int) -> Dictionary:
	var normalized: Dictionary = CategoryAliasesClass.normalize_score_category_record(record.duplicate(true))
	var category_id: String = CategoryAliasesClass.normalize_category_id(str(normalized.get("category_id", normalized.get("id", ""))))
	if category_id == "":
		return {}
	normalized["id"] = category_id
	normalized["category_id"] = category_id
	var slot_id: String = str(normalized.get("slot_id", ""))
	normalized["slot_id"] = slot_id if slot_id != "" else _build_sheet_slot_id(category_id, index)
	return Localization.localize_record(normalized)

func _migrate_filled_entries_to_sheet_slots() -> void:
	var migrated: Dictionary = {}
	for entry_key in filled_categories.keys():
		var entry: Dictionary = _copy_dictionary(filled_categories[entry_key])
		var resolved_slot_id: String = _resolve_sheet_slot_id(str(entry.get("slot_id", entry_key)))
		if resolved_slot_id == "":
			resolved_slot_id = _resolve_sheet_slot_id(str(entry.get("category_id", entry_key)))
		if resolved_slot_id == "":
			continue
		var slot_data: Dictionary = get_sheet_slot(resolved_slot_id)
		entry["slot_id"] = resolved_slot_id
		entry["category_id"] = str(slot_data.get("category_id", entry.get("category_id", "")))
		entry["label"] = str(slot_data.get("label", entry.get("label", entry["category_id"])))
		migrated[resolved_slot_id] = entry
	filled_categories = migrated

func _copy_dictionary(value) -> Dictionary:
	if value is Dictionary:
		return value.duplicate(true)
	return {}

func _copy_array(value) -> Array:
	if value is Array:
		return value.duplicate(true)
	return []

func _normalize_special_round_rules(values) -> Array:
	var source: Array = _copy_array(values)
	var normalized: Array = []
	for value in source:
		if value is Dictionary:
			var rule_data: Dictionary = CategoryAliasesClass.normalize_scoring_definition(Localization.localize_record((value as Dictionary).duplicate(true)))
			rule_data["min_cycle"] = max(1, int(rule_data.get("min_cycle", 1)))
			normalized.append(rule_data)
	return normalized

func _normalize_encounters(values) -> Array:
	var source: Array = _copy_array(values)
	var normalized: Array = []
	for value in source:
		if value is Dictionary:
			normalized.append(Localization.localize_record((value as Dictionary).duplicate(true)))
	return normalized

func _normalize_sheet_categories(values: Array) -> Array:
	var normalized: Array = []
	for index in range(values.size()):
		var value = values[index]
		if value is Dictionary:
			var normalized_slot: Dictionary = _normalize_sheet_slot_record(value, index)
			if not normalized_slot.is_empty():
				normalized.append(normalized_slot)
	return normalized

func _normalize_filled_categories(value) -> Dictionary:
	var source: Dictionary = _copy_dictionary(value)
	var normalized: Dictionary = {}
	for entry_key in source.keys():
		var entry: Dictionary = _copy_dictionary(source[entry_key])
		if not entry.is_empty():
			entry["category_id"] = CategoryAliasesClass.normalize_category_id(str(entry.get("category_id", entry_key)))
			entry["slot_id"] = str(entry.get("slot_id", entry_key))
			normalized[str(entry.get("slot_id", entry_key))] = entry
	return normalized

func _normalize_category_resolution(value: Dictionary) -> Dictionary:
	var normalized: Dictionary = value.duplicate(true)
	if normalized.has("category_id"):
		normalized["category_id"] = CategoryAliasesClass.normalize_category_id(str(normalized.get("category_id", "")))
	if normalized.has("slot_id"):
		normalized["slot_id"] = str(normalized.get("slot_id", ""))
	return normalized

func _normalize_category_play_counts(value) -> Dictionary:
	var source: Dictionary = _copy_dictionary(value)
	var normalized: Dictionary = {}
	for category_key in source.keys():
		var normalized_key: String = CategoryAliasesClass.normalize_category_id(str(category_key))
		if normalized_key == "":
			continue
		normalized[normalized_key] = max(0, int(source[category_key]))
	return normalized

func _normalize_encounter_choice_rows(value) -> Dictionary:
	var source: Dictionary = _copy_dictionary(value)
	var normalized: Dictionary = {}
	for raw_round_key in source.keys():
		var round_key: String = str(raw_round_key)
		var row_choices: Array = []
		for choice_data in source[raw_round_key]:
			if choice_data is not Dictionary:
				continue
			var choice_record: Dictionary = choice_data
			var choice_id: String = str(choice_record.get("choice_id", ""))
			var encounter_id: String = str(choice_record.get("encounter_id", ""))
			if choice_id == "":
				continue
			row_choices.append({
				"choice_id": choice_id,
				"encounter_id": encounter_id
			})
		if not row_choices.is_empty():
			normalized[round_key] = row_choices
	return normalized

func _normalize_string_dictionary(value) -> Dictionary:
	var source: Dictionary = _copy_dictionary(value)
	var normalized: Dictionary = {}
	for raw_key in source.keys():
		var dictionary_key: String = str(raw_key)
		var dictionary_value: String = str(source[raw_key])
		if dictionary_key == "" or dictionary_value == "":
			continue
		normalized[dictionary_key] = dictionary_value
	return normalized

func _normalize_int_array(values: Array) -> Array[int]:
	var normalized: Array[int] = []
	for value in values:
		normalized.append(int(value))
	return normalized

func _normalize_bool_array(values: Array) -> Array[bool]:
	var normalized: Array[bool] = []
	for value in values:
		normalized.append(bool(value))
	return normalized

func _normalize_string_array(values: Array) -> Array[String]:
	var normalized: Array[String] = []
	for value in values:
		normalized.append(str(value))
	return normalized
