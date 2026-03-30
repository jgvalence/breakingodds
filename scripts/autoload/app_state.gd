extends Node

const RunStateClass = preload("res://scripts/core/run_state.gd")
const ScoreBreakdownFormatterClass = preload("res://scripts/core/score_breakdown_formatter.gd")
const ScoreEngineClass = preload("res://scripts/core/score_engine.gd")
const ScoringModifierRulesClass = preload("res://scripts/core/scoring_modifier_rules.gd")

signal run_updated(snapshot: Dictionary)

var _rng := RandomNumberGenerator.new()
var _run: RunStateClass
var _app_mode: String = "menu"

func _ready() -> void:
	_rng.randomize()
	Localization.locale_changed.connect(_on_locale_changed)
	SettingsManager.settings_changed.connect(_on_settings_changed)
	_enter_front_menu()

func start_new_run() -> void:
	_app_mode = "run"
	AudioDirector.play_sfx("ui_click")
	Progression.record_run_started()
	_run = RunStateClass.new()
	_run.setup(
		ContentRegistry.get_run_blueprint(),
		ContentRegistry.get_score_categories(),
		ContentRegistry.get_special_round_rules(),
		ContentRegistry.get_encounters()
	)
	_run.append_log(Localization.text("log.run.new", "A new run begins."))
	_run.append_log(Localization.textf("log.run.pool_seeded", {
		"pool_size": _run.get_pool_size(),
		"active_count": _run.get_active_dice_target_count()
	}, "Pool seeded with {pool_size} dice. Each round draws {active_count} active dice."))
	_append_enemy_room_log(_run.round_number)
	_sync_music_from_state()
	emit_snapshot()

func resume_saved_run() -> void:
	if _run != null:
		_app_mode = "run"
		AudioDirector.play_sfx("ui_click")
		_broadcast_snapshot()
		return
	if SaveManager.has_run_save() and _restore_run(SaveManager.load_run()):
		return
	if SaveManager.has_run_save():
		SaveManager.clear_run()
	_enter_front_menu()

func start_next_round() -> void:
	if _run == null or not _run.can_start_next_round():
		return
	AudioDirector.play_sfx("ui_click")
	_run.begin_next_round()
	if _run.status == "lost":
		_sync_music_from_state()
		emit_snapshot()
		return
	_append_enemy_room_log(_run.round_number)
	_sync_music_from_state()
	emit_snapshot()

func enter_route_room(room_id: String) -> void:
	if _run == null or room_id == "":
		return
	var entered: Dictionary = _run.enter_route_room(room_id)
	if entered.is_empty():
		return
	var room_kind: String = str(entered.get("kind", ""))
	if room_kind == "next_round":
		_append_enemy_room_log(_run.round_number)
		_sync_music_from_state()
		emit_snapshot()
		return
	if room_kind == "round":
		var special_rule: Dictionary = _run.get_special_round_rule()
		if not special_rule.is_empty():
			_run.append_log(Localization.textf("log.special_round.active", {
				"label": str(special_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule"))),
				"description": str(special_rule.get("description", ""))
			}, "Boss rule active: {label}. {description}"))
		_sync_music_from_state()
		_resume_round_flow()
		return
	_sync_music_from_state()
	emit_snapshot()

func enter_hub_encounter_choice(choice_id: String) -> void:
	if _run == null or choice_id == "":
		return
	var entered: Dictionary = _run.enter_hub_encounter_choice(choice_id)
	if entered.is_empty():
		return
	AudioDirector.play_sfx("room_enter")
	_append_enemy_room_log(_run.round_number)
	_sync_music_from_state()
	_resume_round_flow()

func _append_enemy_room_log(target_round_number: int) -> void:
	if _run == null:
		return
	var enemy_data: Dictionary = _run.get_enemy_for_round(target_round_number)
	_run.append_log(Localization.textf("log.run.round_target", {
		"round": target_round_number,
		"enemy": str(enemy_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
		"target": int(enemy_data.get("max_hp", _run.get_target_for_round(target_round_number)))
	}, "Room {round}: {enemy} enters with {target} HP."))
	var passive_label: String = str(enemy_data.get("passive_label", ""))
	if passive_label != "":
		_run.append_log(Localization.textf("log.run.enemy_passive", {
			"enemy": str(enemy_data.get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
			"label": passive_label,
			"description": str(enemy_data.get("passive_description", ""))
		}, "{enemy} passive: {label}. {description}"))

func resolve_curse_room() -> void:
	if _run == null:
		return
	var curse_data: Dictionary = _run.resolve_curse_room()
	if curse_data.is_empty():
		return
	AudioDirector.play_sfx("curse_gain")
	_run.append_log(Localization.textf("log.curse.gained", {
		"label": str(curse_data.get("label", Localization.text("common.curse", "Curse"))),
		"description": str(curse_data.get("description", ""))
	}, "Curse gained: {label}. {description}"))
	_run.complete_current_room()
	_prepare_next_interstitial_room()

func leave_shop_to_hub() -> void:
	if _run == null or _run.get_current_room_kind() != "shop":
		return
	AudioDirector.play_sfx("ui_click")
	_run.cancel_pending_shop_selection()
	_run.complete_current_room()
	_run.append_log(Localization.text("log.shop.leave", "You leave the market and return to the corridor."))
	_sync_music_from_state()
	emit_snapshot()

func roll_dice() -> void:
	if _run == null or not _run.can_roll():
		return
	AudioDirector.play_sfx("roll", 1.0, 0.0)
	var next_dice: Array = _run.roll_active_values(_rng)
	_run.set_dice(next_dice)
	_run.consume_roll()
	var post_roll_effect: Dictionary = _run.process_post_roll_effects()
	_run.append_log(Localization.textf("log.roll", {
		"attempt": _run.attempt_index,
		"roll": _roll_number_for_display(),
		"dice": _format_dice(_run.dice)
	}, "Attempt {attempt}, roll {roll}: {dice}"))
	if not post_roll_effect.is_empty():
		_run.append_log(Localization.textf("log.curse.auto_hold", {
			"label": str(post_roll_effect.get("curse_label", Localization.text("common.curse", "Curse"))),
			"slot": int(post_roll_effect.get("held_index", 0)) + 1,
			"value": int(post_roll_effect.get("held_value", 0))
		}, "{label}: die {slot} is frozen on {value}."))
	emit_snapshot()

func toggle_hold(index: int) -> void:
	if _run == null or _run.round_state != "playing":
		return
	_run.toggle_hold(index)
	emit_snapshot()

func score_category(category_slot_id: String) -> void:
	if _run == null or not _run.is_category_available(category_slot_id):
		return
	var category: Dictionary = _run.get_sheet_slot(category_slot_id)
	if category.is_empty():
		return
	var category_id: String = str(category.get("category_id", category.get("id", "")))
	var result: Dictionary = ScoreEngineClass.score_category(category_id, _run.dice, category)
	var modifier_data: Dictionary = _build_score_modifiers(
		category_id,
		bool(result.get("matched", false)),
		int(result.get("chips", 0)),
		int(result.get("base_mult", 1))
	)
	result["base_chips"] = int(result.get("base_chips", 0))
	result["chip_bonus"] = int(modifier_data.get("chip_bonus_total", 0))
	result["chips"] = int(modifier_data.get("chips_total", result.get("chips", 0)))
	result["base_mult"] = int(result.get("base_mult", 1))
	result["mult_bonus"] = int(modifier_data.get("mult_bonus_total", 0))
	result["mult"] = int(modifier_data.get("mult_total", result.get("mult", 1)))
	result["xmult"] = 1.0
	result["base_score"] = int(result.get("base_chips", 0))
	result["bonus"] = int(modifier_data.get("chip_bonus_total", 0))
	result["multiplier"] = int(modifier_data.get("mult_total", result.get("mult", 1)))
	result["pre_enemy_score"] = int(modifier_data.get("pre_enemy_score", result.get("score", 0)))
	result["score"] = int(modifier_data.get("final_score", result.get("score", 0)))
	result["chip_sources"] = modifier_data.get("chip_sources", [])
	result["mult_sources"] = modifier_data.get("mult_sources", [])
	result["enemy_sources"] = modifier_data.get("enemy_sources", [])
	result["enemy_blocked_damage"] = int(modifier_data.get("enemy_blocked_damage", 0))
	result["enemy_heal_amount"] = int(modifier_data.get("enemy_heal_amount", 0))
	result["xmult_sources"] = []
	result["bonus_sources"] = modifier_data.get("chip_sources", [])
	result["multiplier_sources"] = modifier_data.get("mult_sources", [])
	result["slot_id"] = category_slot_id
	_run.consume_retrigger_charges_from_resolution(result)
	_run.apply_category_result(category_slot_id, result)
	var label: String = str(result.get("label", category_id))
	var score: int = int(result.get("score", 0))
	var matched: bool = bool(result.get("matched", false))
	var chip_bonus_total: int = int(result.get("chip_bonus", 0))
	var mult_bonus_total: int = int(result.get("mult_bonus", 0))
	var breakdown: String = ScoreBreakdownFormatterClass.format_compact(
		int(result.get("base_chips", 0)),
		chip_bonus_total,
		int(result.get("mult", 1))
	)
	if matched:
		AudioDirector.play_sfx("score_lock")
		if chip_bonus_total > 0:
			AudioDirector.play_sfx("score_bonus", 1.0, -2.5)
		if mult_bonus_total > 0:
			AudioDirector.play_sfx("score_multiplier", 1.0, -3.0)
		if score >= 60 or int(result.get("mult", 1)) >= 4:
			AudioDirector.play_sfx("score_jackpot", 1.0, -1.5)
	else:
		AudioDirector.play_sfx("score_burn")
	Progression.record_category_result(category_id, matched, score)
	if matched:
		if chip_bonus_total > 0 or mult_bonus_total > 0:
			_run.append_log(Localization.textf("log.score.locked_with_bonus", {
				"label": label,
				"score": score,
				"breakdown": breakdown,
				"round_score": _run.round_score,
				"round_target": _run.round_target,
				"enemy": str(_run.get_current_enemy().get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
				"enemy_hp": _run.get_enemy_hp_current(),
				"enemy_hp_max": _run.get_enemy_hp_max()
			}, "{label} hits for {score} from {breakdown}. Damage {round_score}. {enemy} {enemy_hp}/{enemy_hp_max} HP."))
		else:
			_run.append_log(Localization.textf("log.score.locked", {
				"label": label,
				"score": score,
				"round_score": _run.round_score,
				"round_target": _run.round_target,
				"enemy": str(_run.get_current_enemy().get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
				"enemy_hp": _run.get_enemy_hp_current(),
				"enemy_hp_max": _run.get_enemy_hp_max()
			}, "{label} hits for {score}. Damage {round_score}. {enemy} {enemy_hp}/{enemy_hp_max} HP."))
	else:
		_run.append_log(Localization.textf("log.score.burned", {
			"label": label,
			"round_score": _run.round_score,
			"round_target": _run.round_target,
			"enemy": str(_run.get_current_enemy().get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
			"enemy_hp": _run.get_enemy_hp_current(),
			"enemy_hp_max": _run.get_enemy_hp_max()
		}, "{label} misses. Damage {round_score}. {enemy} {enemy_hp}/{enemy_hp_max} HP."))
	var enemy_effect_logs: Array = _build_enemy_effect_logs(_run.last_resolution)
	for log_line in enemy_effect_logs:
		_run.append_log(str(log_line))
	if int(_run.last_resolution.get("bonus_rolls_next_attempt", 0)) > 0:
		_run.append_log(Localization.textf("log.blessing.bonus_roll", {
			"rolls": int(_run.last_resolution.get("bonus_rolls_next_attempt", 0))
		}, "Blessing: next attempt gains +{rolls} roll."))
	if str(_run.last_resolution.get("extra_burned_category_label", "")) != "":
		var extra_burn_source_label: String = str(_run.last_resolution.get("extra_burn_source_label", ""))
		if extra_burn_source_label != "":
			_run.append_log(Localization.textf("log.special_round.extra_burn", {
				"source": extra_burn_source_label,
				"label": str(_run.last_resolution.get("extra_burned_category_label", ""))
			}, "{source}: {label} also burns."))
		else:
			_run.append_log(Localization.textf("log.curse.extra_burn", {
				"label": str(_run.last_resolution.get("extra_burned_category_label", ""))
			}, "Curse: {label} also burns."))
	if bool(_run.last_resolution.get("emergency_save", false)):
		_run.append_log(Localization.textf("log.round.emergency_save", {
			"label": str(_run.last_resolution.get("emergency_save_label", Localization.text("common.relic", "Charm")))
		}, "{label} catches the bust and drags the run over the target."))

	if _run.status == "lost":
		AudioDirector.play_sfx("run_lost")
		Progression.record_round_failed(_run.round_number, _run.round_score)
		_run.append_log(Localization.textf("log.round.failed", {
			"round": _run.round_number,
			"score": _run.round_score,
			"target": _run.round_target,
			"enemy": str(_run.get_current_enemy().get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
			"enemy_hp": _run.get_enemy_hp_current(),
			"enemy_hp_max": _run.get_enemy_hp_max()
		}, "Room {round} failed. {enemy} survives at {enemy_hp}/{enemy_hp_max} HP after {score} damage."))
		_sync_music_from_state()
		emit_snapshot()
		return

	if _run.round_state == "between_rounds":
		AudioDirector.play_sfx("target_break")
		AudioDirector.play_sfx("round_clear", 1.0, -2.5)
		var reward: Dictionary = _run.last_reward.duplicate(true)
		Progression.record_round_cleared(_run.round_number, _run.round_score, false)
		_run.append_log(Localization.textf("log.round.cleared", {
			"round": _run.round_number,
			"gold": int(reward.get("gold", 0)),
			"unused": int(reward.get("unused_categories", 0))
		}, "Round {round} cleared for {gold} gold with {unused} unused categories."))
		if int(reward.get("vip_tokens", 0)) > 0:
			_run.append_log(Localization.textf("log.round.vip_tokens", {
				"vip": int(reward.get("vip_tokens", 0)),
				"surplus": int(reward.get("surplus_score", 0))
			}, "Overkill converts into {vip} VIP tokens from {surplus} surplus score."))
		for reward_source in reward.get("overkill_sources", []):
			if reward_source is not Dictionary:
				continue
			_run.append_log(Localization.textf("log.round.overkill_hook", {
				"label": str(reward_source.get("label", Localization.text("common.relic", "Charm"))),
				"gold": int(reward_source.get("gold_bonus", 0)),
				"vip": int(reward_source.get("vip_bonus", 0)),
				"vip_line": _build_overkill_hook_vip_line(int(reward_source.get("vip_bonus", 0)))
			}, "{label} rides the kill shot for +{gold} gold{vip_line}."))			
		var next_enemy_after_clear: Dictionary = _run.get_enemy_for_round(_run.round_number + 1)
		_run.append_log(Localization.textf("log.round.next_target", {
			"target": _run.get_next_round_target(),
			"enemy": str(next_enemy_after_clear.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
		}, "Next enemy: {enemy} ({target} HP)."))
		_sync_music_from_state()
		emit_snapshot()
		call_deferred("_open_event_or_shop")
		return

	_run.start_attempt()
	_resume_round_flow()

func continue_round() -> void:
	return

func bank_round() -> void:
	return

func buy_shop_offer(index: int) -> void:
	if _run == null:
		return
	var purchase: Dictionary = _run.buy_shop_offer(index)
	if purchase.is_empty():
		return
	if str(purchase.get("kind", "")) == "shop_selection_pending":
		AudioDirector.play_sfx("ui_click")
		emit_snapshot()
		return
	AudioDirector.play_sfx("purge" if str(purchase.get("kind", "")) == "remove_standard" else "shop_buy")
	Progression.record_shop_purchase(str(purchase.get("kind", "")))
	var currency: String = str(purchase.get("currency", "gold"))
	match str(purchase.get("kind", "")):
		"buy_die":
			var die_log_key: String = "log.shop.buy_die_vip" if currency == "vip" else "log.shop.buy_die"
			var die_log_fallback: String = "Bought {label} for {cost} VIP. The die enters the bag before the next draw." if currency == "vip" else "Bought {label} for {cost} gold. The die enters the bag before the next draw."
			_run.append_log(Localization.textf(die_log_key, {
				"label": purchase.get("die_label", Localization.text("common.special_die", "Special Die")),
				"cost": int(purchase.get("cost", 0))
			}, die_log_fallback))
		"buy_relic":
			if bool(purchase.get("replacement", false)):
				_run.append_log(Localization.textf("log.shop.replace_relic", {
					"old_label": purchase.get("replaced_relic_label", Localization.text("common.relic", "Relic")),
					"new_label": purchase.get("relic_label", Localization.text("common.relic", "Relic")),
					"cost": int(purchase.get("cost", 0))
				}, "Replaced {old_label} with {new_label} for {cost}."))
			else:
				var relic_log_key: String = "log.shop.buy_relic_vip" if currency == "vip" else "log.shop.buy_relic"
				var relic_log_fallback: String = "Bought charm {label} for {cost} VIP. It now boosts the run every round." if currency == "vip" else "Bought charm {label} for {cost} gold. It now boosts the run every round."
				_run.append_log(Localization.textf(relic_log_key, {
					"label": purchase.get("relic_label", Localization.text("common.relic", "Relic")),
					"cost": int(purchase.get("cost", 0))
				}, relic_log_fallback))
		"buy_temp_relic":
			_run.append_log(Localization.textf("log.shop.buy_temp_relic_vip", {
				"label": purchase.get("relic_label", Localization.text("common.relic", "Relic")),
				"cost": int(purchase.get("cost", 0))
			}, "Bought temporary charm {label} for {cost} VIP. It does not use a charm slot."))
		"upgrade_shop_offer_bonus":
			_run.append_log(Localization.textf("log.shop.upgrade_offer_bonus", {
				"cost": int(purchase.get("cost", 0))
			}, "Paid {cost} gold to widen future shop stock."))
		"upgrade_shop_reroll_discount":
			_run.append_log(Localization.textf("log.shop.upgrade_reroll_discount", {
				"cost": int(purchase.get("cost", 0))
			}, "Paid {cost} gold to make future rerolls cheaper."))
		"unlock_shop_sell_relics":
			_run.append_log(Localization.textf("log.shop.unlock_sell_relics", {
				"cost": int(purchase.get("cost", 0))
			}, "Paid {cost} gold to unlock charm liquidation in shops."))
		"upgrade_shop_family_die_bias", "upgrade_shop_family_relic_bias", "upgrade_shop_family_upgrade_bias":
			_run.append_log(Localization.textf("log.shop.upgrade_family_bias", {
				"cost": int(purchase.get("cost", 0)),
				"label": str(purchase.get("label", Localization.text("ui.shop.offer_prefix.upgrade", "Upgrade")))
			}, "Paid {cost} gold to tilt the market toward {label}."))
		"remove_standard":
			_run.append_log(Localization.textf("log.shop.purge_standard", {
				"cost": int(purchase.get("cost", 0)),
				"label": str(purchase.get("die_label", Localization.text("common.die", "Die")))
			}, "Paid {cost} gold to purge {label} from the bag."))
	emit_snapshot()

func select_shop_die(die_id: String) -> void:
	if _run == null:
		return
	var purchase: Dictionary = _run.select_shop_die(die_id)
	if purchase.is_empty():
		emit_snapshot()
		return
	if not bool(purchase.get("resolved", true)):
		AudioDirector.play_sfx("ui_click")
		emit_snapshot()
		return
	var purchase_kind: String = str(purchase.get("kind", ""))
	AudioDirector.play_sfx("purge" if purchase_kind == "remove_standard" else "shop_buy")
	if purchase_kind == "remove_standard":
		Progression.record_shop_purchase(purchase_kind)
		_run.append_log(Localization.textf("log.shop.purge_standard", {
			"cost": int(purchase.get("cost", 0)),
			"label": str(purchase.get("die_label", Localization.text("common.die", "Die")))
		}, "Paid {cost} gold to purge {label} from the bag."))
	elif purchase_kind in ["upgrade_die_foil", "upgrade_die_holo", "upgrade_die_prismatic"]:
		Progression.record_shop_purchase(purchase_kind)
		_run.append_log(Localization.textf("log.shop.apply_die_edition", {
			"label": str(purchase.get("die_label", Localization.text("common.die", "Die"))),
			"edition": str(purchase.get("edition_label", Localization.text("ui.edition.foil", "Foil"))),
			"cost": int(purchase.get("cost", 0))
		}, "Applied {edition} to {label} for {cost}."))
	emit_snapshot()

func select_shop_face(face_index: int) -> void:
	if _run == null:
		return
	var purchase: Dictionary = _run.select_shop_face(face_index)
	if purchase.is_empty():
		emit_snapshot()
		return
	if not bool(purchase.get("resolved", true)):
		AudioDirector.play_sfx("ui_click")
		emit_snapshot()
		return
	_resolve_shop_face_purchase(purchase)

func select_shop_value(option_index: int) -> void:
	if _run == null:
		return
	var purchase: Dictionary = _run.select_shop_value(option_index)
	if purchase.is_empty():
		emit_snapshot()
		return
	if not bool(purchase.get("resolved", true)):
		AudioDirector.play_sfx("ui_click")
		emit_snapshot()
		return
	_resolve_shop_face_purchase(purchase)

func _resolve_shop_face_purchase(purchase: Dictionary) -> void:
	AudioDirector.play_sfx("shop_buy")
	Progression.record_shop_purchase(str(purchase.get("kind", "")))
	match str(purchase.get("kind", "")):
		"upgrade_face_plus_one":
			_run.append_log(Localization.textf("log.shop.face_plus_one", {
				"cost": int(purchase.get("cost", 0)),
				"label": str(purchase.get("die_label", Localization.text("common.die", "Die"))),
				"face": int(purchase.get("face_number", 0)),
				"previous": int(purchase.get("previous_value", 0)),
				"value": int(purchase.get("new_value", 0))
			}, "Paid {cost} gold to polish {label} face {face} from {previous} to {value}."))
		"upgrade_face_shift":
			_run.append_log(Localization.textf("log.shop.face_shift", {
				"cost": int(purchase.get("cost", 0)),
				"label": str(purchase.get("die_label", Localization.text("common.die", "Die"))),
				"face": int(purchase.get("face_number", 0)),
				"previous": int(purchase.get("previous_value", 0)),
				"value": int(purchase.get("new_value", 0))
			}, "Paid {cost} gold to polish {label} face {face} from {previous} to {value}."))
		"upgrade_face_to_six":
			_run.append_log(Localization.textf("log.shop.face_to_six", {
				"cost": int(purchase.get("cost", 0)),
				"label": str(purchase.get("die_label", Localization.text("common.die", "Die"))),
				"face": int(purchase.get("face_number", 0)),
				"previous": int(purchase.get("previous_value", 0)),
				"value": int(purchase.get("new_value", 0))
			}, "Paid {cost} gold to load {label} face {face} from {previous} to {value}."))
		"upgrade_face_set":
			_run.append_log(Localization.textf("log.shop.face_set", {
				"cost": int(purchase.get("cost", 0)),
				"label": str(purchase.get("die_label", Localization.text("common.die", "Die"))),
				"face": int(purchase.get("face_number", 0)),
				"previous": int(purchase.get("previous_value", 0)),
				"value": int(purchase.get("new_value", 0))
			}, "Paid {cost} gold to rewrite {label} face {face} from {previous} to {value}."))
	emit_snapshot()

func reroll_shop() -> void:
	if _run == null:
		return
	var reroll: Dictionary = _run.reroll_shop(Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics())
	if reroll.is_empty():
		return
	AudioDirector.play_sfx("ui_click")
	_run.append_log(Localization.textf("log.shop.reroll", {
		"cost": int(reroll.get("cost", 0))
	}, "Paid {cost} gold to reroll the market."))
	emit_snapshot()

func reroll_shop_with_vip() -> void:
	if _run == null:
		return
	var reroll: Dictionary = _run.reroll_shop_with_vip(Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics())
	if reroll.is_empty():
		return
	AudioDirector.play_sfx("ui_click")
	_run.append_log(Localization.textf("log.shop.reroll_vip", {
		"cost": int(reroll.get("cost", 0))
	}, "Spent {cost} VIP token to reroll the market."))
	emit_snapshot()

func refresh_shop_meta_with_vip() -> void:
	if _run == null:
		return
	var refresh: Dictionary = _run.refresh_shop_meta_with_vip()
	if refresh.is_empty():
		return
	AudioDirector.play_sfx("ui_click")
	_run.append_log(Localization.textf("log.shop.refresh_meta_vip", {
		"cost": int(refresh.get("cost", 0))
	}, "Spent {cost} VIP token to refresh the shop upgrades."))
	emit_snapshot()

func begin_shop_relic_sale() -> void:
	if _run == null:
		return
	var pending: Dictionary = _run.begin_shop_relic_sale()
	if pending.is_empty():
		return
	AudioDirector.play_sfx("ui_click")
	emit_snapshot()

func select_shop_relic(relic_id: String) -> void:
	if _run == null:
		return
	var result: Dictionary = _run.select_shop_relic(relic_id)
	if result.is_empty():
		emit_snapshot()
		return
	AudioDirector.play_sfx("shop_buy")
	var result_kind: String = str(result.get("kind", ""))
	if result_kind == "sell_relic":
		_run.append_log(Localization.textf("log.shop.sell_relic", {
			"label": str(result.get("relic_label", Localization.text("common.relic", "Relic"))),
			"gold": int(result.get("gold", 0))
		}, "Sold {label} for {gold} gold."))
	elif result_kind == "buy_relic":
		Progression.record_shop_purchase(result_kind)
		_run.append_log(Localization.textf("log.shop.replace_relic", {
			"old_label": str(result.get("replaced_relic_label", Localization.text("common.relic", "Relic"))),
			"new_label": str(result.get("relic_label", Localization.text("common.relic", "Relic"))),
			"cost": int(result.get("cost", 0))
		}, "Replaced {old_label} with {new_label} for {cost}."))
	elif result_kind in ["upgrade_relic_gilded", "upgrade_relic_holo", "upgrade_relic_prismatic"]:
		Progression.record_shop_purchase(result_kind)
		_run.append_log(Localization.textf("log.shop.apply_relic_edition", {
			"label": str(result.get("relic_label", Localization.text("common.relic", "Relic"))),
			"edition": str(result.get("edition_label", Localization.text("ui.edition.gilded", "Gilded"))),
			"cost": int(result.get("cost", 0))
		}, "Applied {edition} to {label} for {cost}."))
	emit_snapshot()

func select_shop_slot(slot_id: String) -> void:
	if _run == null:
		return
	var result: Dictionary = _run.select_shop_slot(slot_id)
	if result.is_empty():
		emit_snapshot()
		return
	if not bool(result.get("resolved", true)):
		AudioDirector.play_sfx("ui_click")
		emit_snapshot()
		return
	AudioDirector.play_sfx("shop_buy")
	Progression.record_shop_purchase(str(result.get("kind", "")))
	_run.append_log(Localization.textf("log.shop.replace_sheet_slot", {
		"previous": str(result.get("previous_label", Localization.text("ui.section.categories", "Score Sheet"))),
		"new": str(result.get("new_label", Localization.text("ui.section.categories", "Score Sheet"))),
		"cost": int(result.get("cost", 0))
	}, "Paid {cost} to replace {previous} with {new}."))
	emit_snapshot()

func cancel_shop_selection() -> void:
	if _run == null:
		return
	if not _run.is_waiting_for_shop_selection():
		return
	AudioDirector.play_sfx("ui_click")
	_run.cancel_pending_shop_selection()
	emit_snapshot()

func confirm_shop_purge_target(die_id: String) -> void:
	select_shop_die(die_id)

func select_event_choice(index: int) -> void:
	if _run == null:
		return
	var choice: Dictionary = _run.select_event_choice(index, ContentRegistry.get_blessings(), ContentRegistry.get_curses(), Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics())
	if choice.is_empty():
		return
	AudioDirector.play_sfx("event_pick")
	if bool(choice.get("resolved", false)):
		_resolve_event_result(choice)
		return
	var event_snapshot: Dictionary = _run.get_event_snapshot()
	_run.append_log(Localization.textf("log.event.choice_selected", {
		"event": str(event_snapshot.get("label", Localization.text("ui.section.event", "Event"))),
		"choice": str(choice.get("label", Localization.text("ui.event.choice_fallback", "Choice")))
	}, "{event}: {choice} selected."))
	_sync_music_from_state()
	emit_snapshot()

func select_event_die(die_id: String) -> void:
	if _run == null:
		return
	var event_result: Dictionary = _run.select_event_die(die_id, _rng)
	if event_result.is_empty():
		return
	AudioDirector.play_sfx("event_pick")
	if bool(event_result.get("resolved", false)):
		_resolve_event_result(event_result)
		return
	var event_snapshot: Dictionary = _run.get_event_snapshot()
	_run.append_log(Localization.textf("log.event.die_selected", {
		"event": str(event_snapshot.get("label", Localization.text("ui.section.event", "Event"))),
		"label": str(event_result.get("label", Localization.text("common.die", "Die")))
	}, "{event}: targeting {label}."))
	emit_snapshot()

func select_event_slot(slot_id: String) -> void:
	if _run == null:
		return
	var event_result: Dictionary = _run.select_event_slot(slot_id, ContentRegistry.get_score_categories())
	if event_result.is_empty():
		return
	AudioDirector.play_sfx("event_pick")
	if bool(event_result.get("resolved", false)):
		_resolve_event_result(event_result)
		return
	var event_snapshot: Dictionary = _run.get_event_snapshot()
	_run.append_log(Localization.textf("log.event.slot_selected", {
		"event": str(event_snapshot.get("label", Localization.text("ui.section.event", "Event"))),
		"label": str(event_result.get("label", Localization.text("ui.section.categories", "Score Sheet")))
	}, "{event}: targeting {label}."))
	emit_snapshot()

func select_event_face(face_index: int) -> void:
	if _run == null:
		return
	var resolution: Dictionary = _run.resolve_event_face_choice(face_index)
	if resolution.is_empty():
		return
	AudioDirector.play_sfx("event_pick")
	_resolve_event_result(resolution)

func step_back_event() -> void:
	if _run == null:
		return
	var event_snapshot: Dictionary = _run.step_back_event()
	if event_snapshot.is_empty():
		return
	AudioDirector.play_sfx("ui_click")
	emit_snapshot()

func swap_active_die_with_reserve(active_index: int, reserve_die_id: String) -> void:
	if _run == null:
		return
	var swap: Dictionary = _run.swap_active_with_reserve(active_index, reserve_die_id, _rng, true)
	if swap.is_empty():
		return
	AudioDirector.play_sfx("event_pick")
	_run.append_log(Localization.textf("log.bag.swap_reserve", {
		"outgoing": str(swap.get("outgoing_die", {}).get("label", Localization.text("common.die", "Die"))),
		"incoming": str(swap.get("incoming_die", {}).get("label", Localization.text("common.die", "Die"))),
		"slot": active_index + 1,
		"value": int(swap.get("new_roll_value", 0))
	}, "Reserve swap on slot {slot}: {outgoing} out, {incoming} in at roll value {value}."))
	emit_snapshot()

func redraw_active_die_from_reserve(active_index: int) -> void:
	if _run == null:
		return
	var swap: Dictionary = _run.redraw_active_from_reserve(active_index, _rng, true)
	if swap.is_empty():
		return
	AudioDirector.play_sfx("event_pick")
	_run.append_log(Localization.textf("log.bag.redraw_reserve", {
		"outgoing": str(swap.get("outgoing_die", {}).get("label", Localization.text("common.die", "Die"))),
		"incoming": str(swap.get("incoming_die", {}).get("label", Localization.text("common.die", "Die"))),
		"slot": active_index + 1,
		"value": int(swap.get("new_roll_value", 0))
	}, "Reserve redraw on slot {slot}: {incoming} enters, {outgoing} returns to reserve, new roll {value}."))
	emit_snapshot()

func modify_die_face_value(die_id: String, face_index: int, delta: int) -> void:
	if _run == null:
		return
	var mutation: Dictionary = _run.modify_die_face_value(die_id, face_index, delta)
	if mutation.is_empty():
		return
	Progression.record_face_mutation("shift_face")
	_run.append_log(Localization.textf("log.die.face_shifted", {
		"label": mutation.get("die_label", Localization.text("common.die", "Die")),
		"face": int(mutation.get("face_number", 0)),
		"previous": int(mutation.get("previous_value", 0)),
		"value": int(mutation.get("new_value", 0))
	}, "{label} face {face} shifted from {previous} to {value}."))
	emit_snapshot()

func set_die_face_value(die_id: String, face_index: int, value: int) -> void:
	if _run == null:
		return
	var mutation: Dictionary = _run.set_die_face_value(die_id, face_index, value)
	if mutation.is_empty():
		return
	Progression.record_face_mutation("set_face")
	_run.append_log(Localization.textf("log.die.face_set", {
		"label": mutation.get("die_label", Localization.text("common.die", "Die")),
		"face": int(mutation.get("face_number", 0)),
		"previous": int(mutation.get("previous_value", 0)),
		"value": int(mutation.get("new_value", 0))
	}, "{label} face {face} rewritten from {previous} to {value}."))
	emit_snapshot()

func replace_die_faces(die_id: String, faces: Array) -> void:
	if _run == null:
		return
	var mutation: Dictionary = _run.replace_die_faces(die_id, faces)
	if mutation.is_empty():
		return
	Progression.record_face_mutation("rewrite_faces")
	_run.append_log(Localization.textf("log.die.faces_rewritten", {
		"label": mutation.get("die_label", Localization.text("common.die", "Die")),
		"faces": _format_faces(mutation.get("faces", []))
	}, "{label} faces rewritten to {faces}."))
	emit_snapshot()

func _resolve_event_result(resolution: Dictionary) -> void:
	Progression.record_event_resolved(str(resolution.get("event_id", "")))
	AudioDirector.play_sfx("event_resolve")
	var effect_kind: String = str(resolution.get("effect_kind", ""))
	if effect_kind in ["shift_face", "set_face", "replace_faces"]:
		Progression.record_face_mutation(effect_kind)
	_run.append_log(_build_event_resolution_log(resolution))
	_run.complete_current_room()
	_open_shop()

func _build_event_resolution_log(resolution: Dictionary) -> String:
	var effect_kind: String = str(resolution.get("effect_kind", ""))
	var gold_delta: int = int(resolution.get("gold_delta", 0))
	match effect_kind:
		"take_deal":
			return Localization.textf("log.event.resolved_deal", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"blessing": str(resolution.get("blessing_label", Localization.text("common.blessing", "Blessing"))),
				"curse": str(resolution.get("curse_label", Localization.text("common.curse", "Curse")))
			}, "{event}: {choice}. Gain {blessing}, accept {curse}.")
		"gain_gold":
			return Localization.textf("log.event.resolved_gold", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"gold": int(resolution.get("gold_delta", 0))
			}, "{event}: {choice}. Gain {gold} gold.")
		"gain_die":
			return Localization.textf("log.event.resolved_die", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(resolution.get("die_label", Localization.text("common.special_die", "Special Die")))
			}, "{event}: {choice}. Gain {label}.")
		"gain_relic":
			return Localization.textf("log.event.resolved_relic", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(resolution.get("relic_label", Localization.text("common.relic", "Relic")))
			}, "{event}: {choice}. Gain {label}.")
		"gain_relic_full":
			return Localization.textf("log.event.resolved_relic_full", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(resolution.get("relic_label", Localization.text("common.relic", "Relic"))),
				"max": int(resolution.get("max_relics", 7))
			}, "{event}: {choice}. {label} is left behind because the charm rack is already full ({max}).")
		"upgrade_shop_offer_bonus", "upgrade_shop_reroll_discount", "unlock_shop_sell_relics":
			return Localization.textf("log.event.resolved_shop_upgrade", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice")))
			}, "{event}: {choice}.")
		"skip_event":
			return Localization.textf("log.event.resolved_skip", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event")))
			}, "{event}: you walk away.")
		"shift_face", "set_face":
			return Localization.textf("log.event.resolved_face", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(resolution.get("die_label", Localization.text("common.die", "Die"))),
				"face": int(resolution.get("face_number", 0)),
				"previous": int(resolution.get("previous_value", 0)),
				"value": int(resolution.get("new_value", 0)),
				"gold_note": _event_gold_note(gold_delta)
			}, "{event}: {choice} changed {label} face {face} from {previous} to {value}.{gold_note}")
		"replace_faces":
			return Localization.textf("log.event.resolved_faces_rewritten", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(resolution.get("die_label", Localization.text("common.die", "Die"))),
				"faces": _format_faces(resolution.get("faces", [])),
				"gold_note": _event_gold_note(gold_delta)
			}, "{event}: {choice} rewrote {label} to {faces}.{gold_note}")
		"redraw_from_reserve":
			return Localization.textf("log.event.resolved_redraw_reserve", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"outgoing": str(resolution.get("outgoing_die", {}).get("label", Localization.text("common.die", "Die"))),
				"incoming": str(resolution.get("incoming_die", {}).get("label", Localization.text("common.die", "Die"))),
				"value": int(resolution.get("new_roll_value", 0)),
				"gold_note": _event_gold_note(gold_delta)
			}, "{event}: {choice} sends out {outgoing}, pulls in {incoming}, and lands on {value}.{gold_note}")
		"purge_standard":
			return Localization.textf("log.event.resolved_purge", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"label": str(resolution.get("die_label", Localization.text("common.die", "Die"))),
				"gold_note": _event_gold_note(gold_delta)
			}, "{event}: {choice} purged {label}.{gold_note}")
		"replace_sheet_slot":
			return Localization.textf("log.event.resolved_sheet_slot", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice"))),
				"previous": str(resolution.get("previous_label", Localization.text("ui.section.categories", "Score Sheet"))),
				"new": str(resolution.get("new_label", Localization.text("ui.section.categories", "Score Sheet"))),
				"gold_note": _event_gold_note(gold_delta)
			}, "{event}: {choice} replaced {previous} with {new}.{gold_note}")
		_:
			return Localization.textf("log.event.choice_selected", {
				"event": str(resolution.get("event_label", Localization.text("ui.section.event", "Event"))),
				"choice": str(resolution.get("choice_label", Localization.text("ui.event.choice_fallback", "Choice")))
			}, "{event}: {choice} selected.")

func _event_gold_note(gold_delta: int) -> String:
	if gold_delta > 0:
		return Localization.textf("log.event.gold_note.plus", {
			"gold": gold_delta
		}, " +{gold} gold.")
	if gold_delta < 0:
		return Localization.textf("log.event.gold_note.minus", {
			"gold": abs(gold_delta)
		}, " -{gold} gold.")
	return ""

func debug_reset_profile_and_restart() -> void:
	Progression.reset_profile()
	SaveManager.clear_run()
	start_new_run()

func debug_unlock_all_content() -> void:
	Progression.unlock_all_content()
	_refresh_shop_if_open()
	_broadcast_snapshot()

func debug_add_stat(stat_key: String, amount: int = 1) -> void:
	Progression.add_stat(stat_key, amount)
	_refresh_shop_if_open()
	_broadcast_snapshot()

func debug_save_now() -> void:
	emit_snapshot()

func debug_clear_run_save() -> void:
	SaveManager.clear_run()
	_broadcast_snapshot()

func get_snapshot() -> Dictionary:
	if _run == null:
		return {
			"app_mode": _app_mode,
			"has_active_run": false,
			"can_resume_run": SaveManager.has_run_save(),
			"profile": Progression.get_profile_snapshot(),
			"save": SaveManager.get_debug_snapshot(),
			"settings": SettingsManager.get_snapshot()
		}
	return {
		"app_mode": _app_mode,
		"has_active_run": true,
		"can_resume_run": false,
		"current_room_kind": _run.get_current_room_kind(),
		"room_route": _build_room_route_snapshot(),
		"hub_cycle_rooms": _build_hub_cycle_snapshot(),
		"gold": _run.gold,
		"rolls_left": _run.rolls_left,
		"rolls_per_turn": _run.get_rolls_per_turn(),
		"attempt_index": _run.attempt_index,
		"round_number": _run.round_number,
		"current_enemy": _run.get_current_enemy(),
		"enemy_hp_max": _run.get_enemy_hp_max(),
		"enemy_hp_current": _run.get_enemy_hp_current(),
		"enemy_overkill_damage": _run.get_enemy_overkill_damage(),
		"round_target": _run.round_target,
		"round_score": _run.round_score,
		"needed_score": _run.get_enemy_hp_current(),
		"categories_remaining": _run.get_remaining_category_count(),
		"categories_total": _run.get_total_category_count(),
		"pool_size": _run.get_pool_size(),
		"reserve_dice_count": _run.get_reserve_dice_count(),
		"reserve_dice": _run.get_reserve_dice(),
		"active_dice": _run.get_active_dice(),
		"pool_dice": _run.get_pool_dice(),
		"relics": _run.get_relics(),
		"relic_count": _run.get_relic_count(),
		"max_relics": _run.get_max_relics(),
		"relic_slots_left": _run.get_relic_slots_left(),
		"blessings": _run.get_blessings(),
		"curses": _run.get_curses(),
		"shop_offers": _build_shop_snapshot(),
		"shop_main_offers": _build_shop_section_snapshot("main"),
		"shop_meta_offers": _build_shop_section_snapshot("meta"),
		"shop_vip_offers": _build_shop_section_snapshot("vip"),
		"can_reroll_shop": _run.can_reroll_shop(),
		"can_reroll_shop_with_vip": _run.can_reroll_shop_with_vip(),
		"can_refresh_shop_meta_with_vip": _run.can_refresh_shop_meta_with_vip(),
		"shop_reroll_cost": _run.get_shop_reroll_cost(),
		"shop_vip_reroll_cost": _run.get_shop_vip_reroll_cost(),
		"shop_vip_meta_refresh_cost": _run.get_shop_vip_meta_refresh_cost(),
		"can_sell_shop_relics": _run.can_sell_shop_relics(),
		"shop_selection_pending": _run.is_waiting_for_shop_selection(),
		"shop_pending_stage": _run.get_pending_shop_stage(),
		"shop_pending_offer": _run.get_pending_shop_offer(),
		"shop_pending_selected_die": _run.get_pending_shop_selected_die(),
		"shop_pending_selected_face": _run.get_pending_shop_selected_face(),
		"shop_value_options": _run.get_pending_shop_value_options(),
		"shop_target_dice": _run.get_pending_shop_target_dice(),
		"shop_target_relics": _run.get_pending_shop_target_relics(),
		"shop_target_slots": _run.get_pending_shop_target_slots(),
		"shop_purge_pending": _run.is_waiting_for_purge_target(),
		"shop_pending_purge_offer": _run.get_pending_purge_offer(),
		"shop_purge_candidates": _run.get_purgeable_standard_dice(),
		"event": _run.get_event_snapshot(),
		"curse_room": _run.get_curse_room_snapshot(),
		"dice": _run.dice.duplicate(),
		"held": _run.held.duplicate(),
		"run_status": _run.status,
		"round_state": _run.round_state,
		"can_roll": _run.can_roll(),
		"can_use_reserve_interactions": _run.can_use_reserve_interactions(),
		"can_use_reserve_swap": _run.can_use_reserve_swap(),
		"can_use_reserve_redraw": _run.can_use_reserve_redraw(),
		"reserve_tools_unlocked": _run.has_reserve_tools(),
		"reserve_swap_uses_left": _run.get_remaining_reserve_swap_uses(),
		"reserve_redraw_uses_left": _run.get_remaining_reserve_redraw_uses(),
		"can_continue_round": _run.can_continue_round(),
		"can_bank_round": _run.can_bank_round(),
		"can_start_next_round": _run.can_start_next_round(),
		"reward_preview": _run.get_reward_preview(),
		"vip_progress": _run.get_vip_progress_preview(),
		"round_chain_preview": _run.get_round_chain_preview(),
		"last_reward": _run.last_reward.duplicate(true),
		"last_resolution": _run.last_resolution.duplicate(true),
		"log": _run.get_log_tail(),
		"categories": _build_category_snapshot(),
		"music_state": AudioDirector.get_current_state(),
		"next_round_target": _run.get_next_round_target(),
		"vip_tokens": _run.vip_tokens,
		"round_cycle_length": _get_round_cycle_length(),
		"round_ante": _get_ante_index(_run.round_number),
		"round_cycle_step": _get_round_cycle_step(_run.round_number),
		"is_special_round": _run.is_special_round(),
		"next_round_ante": _get_ante_index(_run.round_number + 1),
		"next_round_cycle_step": _get_round_cycle_step(_run.round_number + 1),
		"is_next_round_special": _run.is_special_round(_run.round_number + 1),
		"special_round_rule": _run.get_special_round_rule(),
		"next_special_round_rule": _run.get_special_round_rule(_run.round_number + 1),
		"next_interstitial": _build_next_interstitial_kind(),
		"profile": Progression.get_profile_snapshot(),
		"save": SaveManager.get_debug_snapshot(),
		"settings": SettingsManager.get_snapshot()
	}

func emit_snapshot() -> void:
	_persist_run_state()
	_broadcast_snapshot()

func _broadcast_snapshot() -> void:
	run_updated.emit(get_snapshot())

func _build_category_snapshot() -> Array:
	var category_results: Array = []
	var category_play_counts: Dictionary = _run.get_category_play_counts()
	for category in _run.get_sheet_categories():
		var slot_id: String = str(category.get("slot_id", ""))
		var category_id: String = str(category.get("category_id", category.get("id", "")))
		var result: Dictionary = ScoreEngineClass.score_category(category_id, _run.dice, category)
		result["raw_chips"] = int(result.get("chips", 0))
		result["raw_mult"] = int(result.get("base_mult", 1))
		result["raw_score"] = int(result.get("score", 0))
		var modifier_data: Dictionary = _build_score_modifiers(
			category_id,
			bool(result.get("matched", false)),
			int(result.get("chips", 0)),
			int(result.get("base_mult", 1)),
			false
		)
		result["chip_bonus"] = int(modifier_data.get("chip_bonus_total", 0))
		result["chips"] = int(modifier_data.get("chips_total", result.get("chips", 0)))
		result["mult_bonus"] = int(modifier_data.get("mult_bonus_total", 0))
		result["mult"] = int(modifier_data.get("mult_total", result.get("mult", 1)))
		result["xmult"] = 1.0
		result["base_score"] = int(result.get("base_chips", 0))
		result["bonus"] = int(modifier_data.get("chip_bonus_total", 0))
		result["multiplier"] = int(modifier_data.get("mult_total", result.get("mult", 1)))
		result["score"] = int(modifier_data.get("final_score", result.get("score", 0)))
		result["line_base_chips"] = int(category.get("base_chips", category.get("base_score", 0)))
		result["line_total_chips_multiplier"] = float(category.get("total_chips_multiplier", category.get("total_multiplier", 1.0)))
		result["line_base_mult"] = int(category.get("base_mult", 1))
		var line_base_chips: int = int(result.get("line_base_chips", 0))
		var line_base_mult: int = max(1, int(result.get("line_base_mult", 1)))
		result["line_base_score"] = line_base_chips * line_base_mult
		result["chip_sources"] = modifier_data.get("chip_sources", []).duplicate(true)
		result["mult_sources"] = modifier_data.get("mult_sources", []).duplicate(true)
		result["xmult_sources"] = []
		result["slot_id"] = slot_id
		result["category_id"] = category_id
		result["play_count"] = int(category_play_counts.get(category_id, 0))
		var filled_entry: Dictionary = _run.get_filled_category(slot_id)
		result["available"] = _run.is_category_available(slot_id)
		result["used"] = not filled_entry.is_empty()
		result["used_score"] = int(filled_entry.get("score", 0))
		result["used_base_chips"] = int(filled_entry.get("base_chips", filled_entry.get("base_score", 0)))
		result["used_chip_bonus"] = int(filled_entry.get("chip_bonus", filled_entry.get("bonus", 0)))
		result["used_chips"] = int(filled_entry.get("chips", 0))
		result["used_base_mult"] = int(filled_entry.get("base_mult", 1))
		result["used_mult_bonus"] = int(filled_entry.get("mult_bonus", 0))
		result["used_mult"] = int(filled_entry.get("mult", 1))
		result["used_attempt_index"] = int(filled_entry.get("attempt_index", 0))
		category_results.append(result)
	return category_results

func _build_shop_snapshot() -> Array:
	var shop_snapshot: Array = []
	var offers: Array = _run.get_shop_offers()
	for index in range(offers.size()):
		var offer: Dictionary = offers[index]
		offer["offer_index"] = index
		offer["can_buy"] = _run.can_buy_shop_offer(index)
		shop_snapshot.append(offer)
	return shop_snapshot

func _build_shop_section_snapshot(section: String) -> Array:
	var section_snapshot: Array = []
	for offer_data in _build_shop_snapshot():
		if not (offer_data is Dictionary):
			continue
		if str(offer_data.get("shop_section", "main")) == section:
			section_snapshot.append(offer_data)
	return section_snapshot

func _build_room_route_snapshot() -> Array:
	var route_snapshot: Array = []
	var event_snapshot: Dictionary = _run.get_event_snapshot()
	var curse_snapshot: Dictionary = _run.get_curse_room_snapshot()
	var route: Array = _run.get_room_route()
	for index in range(route.size()):
		var room = route[index]
		if not (room is Dictionary):
			continue
		var room_view: Dictionary = room.duplicate(true)
		var kind: String = str(room_view.get("kind", ""))
		room_view["sequence_index"] = index + 1
		room_view["cycle_length"] = _get_round_cycle_length()
		match kind:
			"round":
				var current_enemy: Dictionary = _run.get_current_enemy()
				room_view["round_number"] = _run.round_number
				room_view["ante_index"] = _get_ante_index(_run.round_number)
				room_view["cycle_step"] = _get_round_cycle_step(_run.round_number)
				room_view["is_special_round"] = _run.is_special_round(_run.round_number)
				room_view["special_rule"] = _run.get_special_round_rule(_run.round_number)
				room_view["enemy"] = current_enemy
				room_view["title"] = _build_enemy_room_title(current_enemy, _run.round_number)
				room_view["subtitle"] = _build_enemy_room_subtitle(current_enemy, int(current_enemy.get("max_hp", _run.round_target)), bool(room_view.get("is_special_round", false)))
			"curse":
				var curse_data: Dictionary = curse_snapshot.get("curse", {})
				room_view["title"] = str(curse_data.get("label", Localization.text("ui.hub.room.curse", "Curse")))
				room_view["subtitle"] = str(curse_data.get("description", Localization.text("ui.hub.room.curse_subtitle", "Take the house penalty before moving on.")))
			"event":
				room_view["title"] = str(event_snapshot.get("label", Localization.text("ui.hub.room.event", "Event")))
				room_view["subtitle"] = str(event_snapshot.get("description", Localization.text("ui.hub.room.event_subtitle", "Resolve the crooked event before moving on.")))
			"shop":
				room_view["title"] = Localization.text("ui.hub.room.shop", "Market")
				room_view["subtitle"] = Localization.textf("ui.hub.room.shop_subtitle", {
					"gold": _run.gold
				}, "Spend your gold, then move to the next round.")
			"next_round":
				var next_enemy: Dictionary = _run.get_enemy_for_round(_run.round_number + 1)
				room_view["round_number"] = _run.round_number + 1
				room_view["ante_index"] = _get_ante_index(_run.round_number + 1)
				room_view["cycle_step"] = _get_round_cycle_step(_run.round_number + 1)
				room_view["is_special_round"] = _run.is_special_round(_run.round_number + 1)
				room_view["special_rule"] = _run.get_special_round_rule(_run.round_number + 1)
				room_view["enemy"] = next_enemy
				room_view["title"] = _build_enemy_room_title(next_enemy, _run.round_number + 1)
				room_view["subtitle"] = _build_enemy_room_subtitle(next_enemy, int(next_enemy.get("max_hp", _run.get_next_round_target())), bool(room_view.get("is_special_round", false)))
		room_view["clickable"] = str(room_view.get("state", "")) == "available"
		route_snapshot.append(room_view)
	return route_snapshot

func _build_hub_cycle_snapshot() -> Array:
	var cycle_snapshot: Array = []
	var cycle_length: int = _get_round_cycle_length()
	var current_room_kind: String = _run.get_current_room_kind()
	var display_round_number: int = _run.round_number
	var route_lookup: Dictionary = {}
	for room_data in _build_room_route_snapshot():
		if not (room_data is Dictionary):
			continue
		var kind: String = str(room_data.get("kind", ""))
		if kind == "round" or kind == "next_round":
			var route_round_number: int = int(room_data.get("round_number", 0))
			route_lookup[route_round_number] = room_data
			if current_room_kind == "hub" and kind == "next_round" and str(room_data.get("state", "")) == "available":
				display_round_number = route_round_number
	var ante_index: int = _get_ante_index(display_round_number)
	var cycle_start_round: int = ((ante_index - 1) * cycle_length) + 1

	for offset in range(cycle_length):
		var target_round_number: int = cycle_start_round + offset
		var choice_enemies: Array = _run.get_hub_encounter_choices(target_round_number)
		var room_view: Dictionary = {
			"round_number": target_round_number,
			"ante_index": ante_index,
			"cycle_step": offset + 1,
			"cycle_length": cycle_length,
			"is_special_round": _run.is_special_round(target_round_number),
			"special_rule": _run.get_special_round_rule(target_round_number),
			"enemy": _run.get_enemy_for_round(target_round_number),
			"title": "",
			"subtitle": "",
			"state": "locked",
			"clickable": false,
			"room_id": "",
			"choice_enemies": choice_enemies
		}
		room_view["title"] = _build_enemy_room_title(room_view["enemy"], target_round_number)
		room_view["subtitle"] = _build_enemy_room_subtitle(room_view["enemy"], int(room_view["enemy"].get("max_hp", _run.get_target_for_round(target_round_number))), bool(room_view["is_special_round"]))

		if target_round_number < _run.round_number:
			room_view["state"] = "completed"

		if route_lookup.has(target_round_number):
			var route_room: Dictionary = route_lookup[target_round_number]
			room_view["state"] = str(route_room.get("state", room_view.get("state", "locked")))
			room_view["clickable"] = bool(route_room.get("clickable", false))
			room_view["room_id"] = str(route_room.get("id", ""))
		elif target_round_number == _run.round_number and current_room_kind == "round":
			room_view["state"] = "current"

		if current_room_kind == "hub" and target_round_number == _run.round_number + 1 and not _run.has_selected_encounter_choice(target_round_number):
			room_view["title"] = Localization.text("ui.hub.room.choose_enemy", "Choose Opponent")
			room_view["subtitle"] = Localization.text("ui.hub.room.choose_enemy_subtitle", "Pick which foe you want to face next.")
			room_view["clickable"] = false
			room_view["room_id"] = ""

		cycle_snapshot.append(room_view)
	return cycle_snapshot

func _build_enemy_room_title(enemy_data: Dictionary, target_round_number: int) -> String:
	if not enemy_data.is_empty():
		return str(enemy_data.get("label", Localization.textf("ui.hub.room.round", {
			"round": target_round_number
		}, "Room {round}")))
	return Localization.textf("ui.hub.room.round", {
		"round": target_round_number
	}, "Room {round}")

func _build_enemy_room_subtitle(enemy_data: Dictionary, hp_value: int, is_special_round: bool) -> String:
	var enemy_note: String = str(enemy_data.get("description", ""))
	if is_special_round:
		return Localization.textf("ui.hub.room.special_subtitle", {
			"target": hp_value,
			"description": enemy_note
		}, "{target} HP. Boss rule active.")
	return Localization.textf("ui.hub.room.target", {
		"target": hp_value,
		"description": enemy_note
	}, "{target} HP")

func _get_round_cycle_length() -> int:
	if _run == null:
		return 4
	return max(1, int(_run.blueprint.get("special_round_interval", 4)))

func _get_round_cycle_step(target_round_number: int) -> int:
	var cycle_length: int = _get_round_cycle_length()
	var clamped_round_number: int = max(1, target_round_number)
	return ((clamped_round_number - 1) % cycle_length) + 1

func _get_ante_index(target_round_number: int) -> int:
	var cycle_length: int = _get_round_cycle_length()
	var clamped_round_number: int = max(1, target_round_number)
	return int((clamped_round_number - 1) / cycle_length) + 1

func _build_score_modifiers(category_id: String, matched: bool, starting_chips: int, base_mult: int, resolve_random_triggers: bool = true) -> Dictionary:
	var modifier_context: Dictionary = _run.get_modifier_context()
	modifier_context["category_id"] = category_id
	modifier_context["category_play_count"] = _run.get_category_play_count(category_id)
	var dice_chip_bonus: Dictionary = _run.get_active_score_bonus(category_id, matched, modifier_context)
	var relic_chip_bonus: Dictionary = _run.get_relic_score_bonus(category_id, matched, modifier_context)
	var blessing_chip_bonus: Dictionary = _run.get_blessing_score_bonus(category_id, matched, modifier_context)
	var curse_chip_bonus: Dictionary = _run.get_curse_score_bonus(category_id, matched, modifier_context)
	var special_rule_chip_bonus: Dictionary = _run.get_special_rule_score_bonus(category_id, matched, modifier_context)
	var dice_mult_bonus: Dictionary = _run.get_active_score_mult_bonus(category_id, matched, modifier_context)
	var relic_mult_bonus: Dictionary = _run.get_relic_score_mult_bonus(category_id, matched, modifier_context)
	var blessing_mult_bonus: Dictionary = _run.get_blessing_score_mult_bonus(category_id, matched, modifier_context)
	var curse_mult_bonus: Dictionary = _run.get_curse_score_mult_bonus(category_id, matched, modifier_context)
	var special_rule_mult_bonus: Dictionary = _run.get_special_rule_score_mult_bonus(category_id, matched, modifier_context)
	var chip_sources: Array = []
	for source in dice_chip_bonus.get("sources", []):
		chip_sources.append(source)
	for source in relic_chip_bonus.get("sources", []):
		chip_sources.append(source)
	for source in blessing_chip_bonus.get("sources", []):
		chip_sources.append(source)
	for source in curse_chip_bonus.get("sources", []):
		chip_sources.append(source)
	for source in special_rule_chip_bonus.get("sources", []):
		chip_sources.append(source)
	var mult_sources: Array = []
	for source in dice_mult_bonus.get("sources", []):
		mult_sources.append(source)
	for source in relic_mult_bonus.get("sources", []):
		mult_sources.append(source)
	for source in blessing_mult_bonus.get("sources", []):
		mult_sources.append(source)
	for source in curse_mult_bonus.get("sources", []):
		mult_sources.append(source)
	for source in special_rule_mult_bonus.get("sources", []):
		mult_sources.append(source)
	chip_sources = _decorate_score_sources_for_retrigger(chip_sources, "chips", category_id, modifier_context)
	mult_sources = _decorate_score_sources_for_retrigger(mult_sources, "mult", category_id, modifier_context)
	var chip_bonus_total: int = int(dice_chip_bonus.get("total", 0)) + int(relic_chip_bonus.get("total", 0)) + int(blessing_chip_bonus.get("total", 0)) + int(curse_chip_bonus.get("total", 0)) + int(special_rule_chip_bonus.get("total", 0))
	var mult_bonus_total: int = int(dice_mult_bonus.get("total", 0)) + int(relic_mult_bonus.get("total", 0)) + int(blessing_mult_bonus.get("total", 0)) + int(curse_mult_bonus.get("total", 0)) + int(special_rule_mult_bonus.get("total", 0))
	var chain_sources: Dictionary = _build_round_chain_sources(modifier_context)
	chip_bonus_total += int(chain_sources.get("chip_bonus_total", 0))
	mult_bonus_total += int(chain_sources.get("mult_bonus_total", 0))
	for source in chain_sources.get("chip_sources", []):
		chip_sources.append(source)
	for source in chain_sources.get("mult_sources", []):
		mult_sources.append(source)
	var retrigger_rules: Array = _collect_retrigger_rules(category_id, matched, modifier_context, resolve_random_triggers)
	var chip_retriggers: Dictionary = _apply_retrigger_rules(chip_sources, retrigger_rules, "chips")
	var mult_retriggers: Dictionary = _apply_retrigger_rules(mult_sources, retrigger_rules, "mult")
	chip_bonus_total += int(chip_retriggers.get("total", 0))
	mult_bonus_total += int(mult_retriggers.get("total", 0))
	for source in chip_retriggers.get("sources", []):
		chip_sources.append(source)
	for source in mult_retriggers.get("sources", []):
		mult_sources.append(source)
	var chips_total: int = max(0, starting_chips + chip_bonus_total)
	var mult_total: int = max(1, base_mult + mult_bonus_total)
	var pre_enemy_score: int = chips_total * mult_total
	var enemy_adjustment: Dictionary = _run.build_enemy_damage_preview(category_id, matched, pre_enemy_score, modifier_context)
	var final_score: int = int(enemy_adjustment.get("damage", pre_enemy_score))
	return {
		"chip_bonus_total": chip_bonus_total,
		"chip_sources": chip_sources,
		"mult_bonus_total": mult_bonus_total,
		"mult_sources": mult_sources,
		"enemy_sources": enemy_adjustment.get("sources", []),
		"enemy_blocked_damage": int(enemy_adjustment.get("blocked_damage", 0)),
		"enemy_heal_amount": int(enemy_adjustment.get("heal_amount", 0)),
		"pre_enemy_score": pre_enemy_score,
		"xmult_total": 1.0,
		"xmult_sources": [],
		"chips_total": chips_total,
		"mult_total": mult_total,
		"pre_xmult_score": pre_enemy_score,
		"final_score": final_score
	}

func _build_overkill_hook_vip_line(vip_bonus: int) -> String:
	if vip_bonus <= 0:
		return ""
	return Localization.textf("log.round.overkill_hook.vip_line", {
		"vip": vip_bonus
	}, " and +{vip} VIP")

func _build_enemy_effect_logs(resolution: Dictionary) -> Array:
	var log_lines: Array = []
	for enemy_source in resolution.get("enemy_sources", []):
		if not (enemy_source is Dictionary):
			continue
		var effect_kind: String = str(enemy_source.get("effect_kind", ""))
		var effect_label: String = str(enemy_source.get("label", Localization.text("ui.run.enemy.fallback", "Enemy")))
		match effect_kind:
			"armor_per_score", "armor_on_repeat_line":
				var blocked_damage: int = int(enemy_source.get("blocked_damage", 0))
				if blocked_damage > 0:
					log_lines.append(Localization.textf("log.enemy.blocked", {
						"enemy": str(_run.get_current_enemy().get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
						"label": effect_label,
						"value": blocked_damage
					}, "{enemy}: {label} blocks {value} damage."))
			"heal_on_miss", "heal_on_low_hit", "heal_on_repeat_line":
				var healed_amount: int = int(enemy_source.get("applied_heal_amount", enemy_source.get("heal_amount", 0)))
				if healed_amount > 0:
					log_lines.append(Localization.textf("log.enemy.healed", {
						"enemy": str(_run.get_current_enemy().get("label", Localization.text("ui.run.enemy.fallback", "Enemy"))),
						"label": effect_label,
						"value": healed_amount
					}, "{enemy}: {label} heals {value} HP."))
	return log_lines

func _build_round_chain_sources(context: Dictionary) -> Dictionary:
	var chip_sources: Array = []
	var mult_sources: Array = []
	var chip_bonus_total: int = 0
	var mult_bonus_total: int = 0
	if _run == null:
		return {
			"chip_bonus_total": 0,
			"mult_bonus_total": 0,
			"chip_sources": chip_sources,
			"mult_sources": mult_sources
		}
	var chain_preview: Dictionary = _run.get_round_chain_preview()
	var chain_chip_bonus: int = int(chain_preview.get("chip_bonus", 0))
	if bool(context.get("previous_score_exists", false)) and chain_chip_bonus > 0:
		chip_bonus_total += chain_chip_bonus
		chip_sources.append({
			"source_type": "system",
			"id": "round_chain_carry",
			"label": Localization.text("ui.score.source.round_chain", "Table Heat"),
			"bonus": chain_chip_bonus
		})
	var chain_mult_bonus: int = int(chain_preview.get("mult_bonus", 0))
	if bool(context.get("round_target_met", false)) and chain_mult_bonus > 0:
		mult_bonus_total += chain_mult_bonus
		mult_sources.append({
			"source_type": "system",
			"id": "round_chain_mult",
			"label": Localization.text("ui.score.source.after_target_chain", "Victory Lap"),
			"mult_bonus": chain_mult_bonus
		})
	return {
		"chip_bonus_total": chip_bonus_total,
		"mult_bonus_total": mult_bonus_total,
		"chip_sources": chip_sources,
		"mult_sources": mult_sources
	}

func _decorate_score_sources_for_retrigger(sources: Array, source_group: String, category_id: String, context: Dictionary) -> Array:
	var decorated: Array = []
	for source in sources:
		if not (source is Dictionary):
			continue
		decorated.append(_decorate_score_source(source, source_group, category_id, context))
	return decorated

func _decorate_score_source(source: Dictionary, source_group: String, category_id: String, context: Dictionary) -> Dictionary:
	var decorated: Dictionary = source.duplicate(true)
	decorated["retrigger_tags"] = _build_score_source_retrigger_tags(
		str(source.get("source_type", "")),
		str(source.get("id", "")),
		source_group,
		category_id,
		context
	)
	return decorated

func _collect_retrigger_rules(category_id: String, matched: bool, context: Dictionary, resolve_random_triggers: bool = true) -> Array:
	var rules: Array = []
	if _run == null or not matched:
		return rules
	for die_data in _run.get_active_dice():
		_append_retrigger_rules_from_owner(die_data, "die", category_id, context, rules, resolve_random_triggers)
	for relic_data in _run.get_relics():
		_append_retrigger_rules_from_owner(relic_data, "relic", category_id, context, rules, resolve_random_triggers)
	for blessing_data in _run.get_blessings():
		_append_retrigger_rules_from_owner(blessing_data, "blessing", category_id, context, rules, resolve_random_triggers)
	for curse_data in _run.get_curses():
		_append_retrigger_rules_from_owner(curse_data, "curse", category_id, context, rules, resolve_random_triggers)
	_append_retrigger_rules_from_owner(_run.get_special_round_rule(), "special_rule", category_id, context, rules, resolve_random_triggers)
	return rules

func _append_retrigger_rules_from_owner(owner_record: Dictionary, owner_type: String, category_id: String, context: Dictionary, rules: Array, resolve_random_triggers: bool = true) -> void:
	if owner_record.is_empty():
		return
	if not _owner_can_fire_retrigger(owner_record):
		return
	var owner_id: String = str(owner_record.get("id", ""))
	var owner_label: String = _score_source_owner_label(owner_record, owner_type)
	_append_retrigger_rules_from_record(owner_record, owner_type, owner_id, owner_label, category_id, context, rules, resolve_random_triggers)
	for conditional_rule in owner_record.get("conditional_rules", []):
		if not (conditional_rule is Dictionary):
			continue
		if not ScoringModifierRulesClass._matches_condition(conditional_rule.get("when", {}), context):
			continue
		_append_retrigger_rules_from_record(conditional_rule, owner_type, owner_id, owner_label, category_id, context, rules, resolve_random_triggers)

func _append_retrigger_rules_from_record(record: Dictionary, owner_type: String, owner_id: String, owner_label: String, category_id: String, context: Dictionary, rules: Array, resolve_random_triggers: bool = true) -> void:
	for raw_rule in record.get("retrigger_rules", []):
		var prepared_rule: Dictionary = _prepare_retrigger_rule(raw_rule, category_id, context)
		if prepared_rule.is_empty():
			continue
		prepared_rule["owner_type"] = owner_type
		prepared_rule["owner_id"] = owner_id
		prepared_rule["owner_label"] = owner_label
		rules.append(prepared_rule)
	if not resolve_random_triggers:
		return
	for raw_rule in record.get("random_trigger_rules", []):
		var prepared_rule: Dictionary = _prepare_retrigger_rule(raw_rule, category_id, context)
		if prepared_rule.is_empty():
			continue
		var chance: float = clampf(float(raw_rule.get("chance", 0.0)), 0.0, 1.0)
		if chance <= 0.0 or _rng.randf() > chance:
			continue
		prepared_rule["owner_type"] = owner_type
		prepared_rule["owner_id"] = owner_id
		prepared_rule["owner_label"] = owner_label
		prepared_rule["random_triggered"] = true
		prepared_rule["random_chance"] = chance
		rules.append(prepared_rule)

func _prepare_retrigger_rule(raw_rule, category_id: String, context: Dictionary) -> Dictionary:
	if not (raw_rule is Dictionary):
		return {}
	if not ScoringModifierRulesClass._matches_condition(raw_rule.get("when", {}), context):
		return {}
	var match_kind: String = str(raw_rule.get("match", ""))
	if match_kind == "":
		return {}
	var required_category_id: String = str(raw_rule.get("category_id", ""))
	if required_category_id != "" and required_category_id != category_id:
		return {}
	var faces: Array[String] = []
	for face_value in raw_rule.get("faces", []):
		var face_key: String = str(int(face_value))
		if face_key != "" and not faces.has(face_key):
			faces.append(face_key)
	if raw_rule.has("face"):
		var single_face_key: String = str(int(raw_rule.get("face", 0)))
		if single_face_key != "" and not faces.has(single_face_key):
			faces.append(single_face_key)
	return {
		"source_group": str(raw_rule.get("source_group", raw_rule.get("group", "both"))),
		"match": match_kind,
		"faces": faces,
		"parity": str(raw_rule.get("parity", "")),
		"source_type_filter": str(raw_rule.get("source_type_filter", raw_rule.get("source_type", ""))),
		"times": max(1, int(raw_rule.get("times", 1))),
		"factor": max(0.0, float(raw_rule.get("factor", 1.0)))
	}

func _score_source_owner_label(owner_record: Dictionary, owner_type: String) -> String:
	match owner_type:
		"die":
			return str(owner_record.get("label", Localization.text("common.die", "Die")))
		"relic":
			return str(owner_record.get("label", Localization.text("common.relic", "Relic")))
		"blessing":
			return str(owner_record.get("label", Localization.text("common.blessing", "Blessing")))
		"curse":
			return str(owner_record.get("label", Localization.text("common.curse", "Curse")))
		"special_rule":
			return str(owner_record.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule")))
		_:
			return str(owner_record.get("label", Localization.text("ui.shop.offer_prefix.offer", "Effect")))

func _owner_can_fire_retrigger(owner_record: Dictionary) -> bool:
	if bool(owner_record.get("burned_out", false)):
		return false
	var charges_per_round: int = int(owner_record.get("retrigger_charges_per_round", 0))
	if charges_per_round <= 0:
		return true
	return int(owner_record.get("retrigger_charges_remaining", charges_per_round)) > 0

func _build_score_source_retrigger_tags(source_type: String, source_id: String, source_group: String, category_id: String, context: Dictionary) -> Array:
	var tags: Array = []
	var source_record: Dictionary = _resolve_score_source_record(source_type, source_id)
	if source_record.is_empty():
		return tags
	_append_source_retrigger_tags(source_record, source_group, category_id, context, tags)
	for conditional_rule in source_record.get("conditional_rules", []):
		if not (conditional_rule is Dictionary):
			continue
		if not ScoringModifierRulesClass._matches_condition(conditional_rule.get("when", {}), context):
			continue
		_append_source_retrigger_tags(conditional_rule, source_group, category_id, context, tags)
	return tags

func _resolve_score_source_record(source_type: String, source_id: String) -> Dictionary:
	if _run == null or source_id == "":
		return {}
	match source_type:
		"die":
			for die_data in _run.get_active_dice():
				if die_data is Dictionary and str(die_data.get("id", "")) == source_id:
					return die_data
		"relic":
			for relic_data in _run.get_relics():
				if relic_data is Dictionary and str(relic_data.get("id", "")) == source_id:
					return relic_data
		"blessing":
			for blessing_data in _run.get_blessings():
				if blessing_data is Dictionary and str(blessing_data.get("id", "")) == source_id:
					return blessing_data
		"curse":
			for curse_data in _run.get_curses():
				if curse_data is Dictionary and str(curse_data.get("id", "")) == source_id:
					return curse_data
		"special_rule":
			var special_rule: Dictionary = _run.get_special_round_rule()
			if str(special_rule.get("id", "")) == source_id:
				return special_rule
	return {}

func _append_source_retrigger_tags(record: Dictionary, source_group: String, category_id: String, context: Dictionary, tags: Array) -> void:
	var face_counts: Dictionary = context.get("active_face_counts", {})
	var current_category_id: String = str(context.get("category_id", category_id))
	var category_play_count: int = int(context.get("category_play_count", 0))
	match source_group:
		"chips":
			if int(record.get("active_even_bonus_per_die", 0)) != 0 and int(context.get("active_even_count", 0)) > 0:
				_add_retrigger_tag(tags, "parity:even")
			if int(record.get("active_odd_bonus_per_die", 0)) != 0 and int(context.get("active_odd_count", 0)) > 0:
				_add_retrigger_tag(tags, "parity:odd")
			for face_key in record.get("active_face_bonus_per_occurrence", {}).keys():
				if int(record.get("active_face_bonus_per_occurrence", {}).get(face_key, 0)) != 0 and int(face_counts.get(str(face_key), 0)) > 0:
					_add_retrigger_tag(tags, "face:%s" % str(face_key))
			if bool(context.get("previous_score_exists", false)):
				if int(record.get("previous_score_chip_bonus", 0)) != 0 or absf(float(record.get("previous_score_chip_percent", 0.0))) > 0.001:
					_add_retrigger_tag(tags, "previous")
			if bool(context.get("round_target_met", false)) and int(record.get("after_target_chip_bonus", 0)) != 0:
				_add_retrigger_tag(tags, "after_target")
			if int(record.get("matched_chip_bonus_per_play", 0)) != 0 and category_play_count > 0:
				_add_retrigger_tag(tags, "category_play")
			if int(record.get("category_play_bonus_per_play", {}).get(current_category_id, 0)) != 0 and category_play_count > 0:
				_add_retrigger_tag(tags, "category_play")
		"mult":
			if int(record.get("active_even_mult_per_die", 0)) != 0 and int(context.get("active_even_count", 0)) > 0:
				_add_retrigger_tag(tags, "parity:even")
			if int(record.get("active_odd_mult_per_die", 0)) != 0 and int(context.get("active_odd_count", 0)) > 0:
				_add_retrigger_tag(tags, "parity:odd")
			for face_key in record.get("active_face_mult_per_occurrence", {}).keys():
				if int(record.get("active_face_mult_per_occurrence", {}).get(face_key, 0)) != 0 and int(face_counts.get(str(face_key), 0)) > 0:
					_add_retrigger_tag(tags, "face:%s" % str(face_key))
			if bool(context.get("previous_score_exists", false)) and int(record.get("previous_score_mult_bonus", 0)) != 0:
				_add_retrigger_tag(tags, "previous")
			if bool(context.get("round_target_met", false)) and int(record.get("after_target_mult_bonus", 0)) != 0:
				_add_retrigger_tag(tags, "after_target")
			if int(record.get("matched_mult_bonus_per_play", 0)) != 0 and category_play_count > 0:
				_add_retrigger_tag(tags, "category_play")
			if int(record.get("category_play_mult_bonus_per_play", {}).get(current_category_id, 0)) != 0 and category_play_count > 0:
				_add_retrigger_tag(tags, "category_play")

func _add_retrigger_tag(tags: Array, tag: String) -> void:
	if tag != "" and not tags.has(tag):
		tags.append(tag)

func _apply_retrigger_rules(base_sources: Array, retrigger_rules: Array, source_group: String) -> Dictionary:
	var extra_sources: Array = []
	var extra_total: int = 0
	if base_sources.is_empty() or retrigger_rules.is_empty():
		return {
			"total": extra_total,
			"sources": extra_sources
		}
	for rule in retrigger_rules:
		if not (rule is Dictionary):
			continue
		if not _retrigger_rule_matches_group(rule, source_group):
			continue
		for source_index in range(base_sources.size()):
			var source: Dictionary = base_sources[source_index]
			if not _source_matches_retrigger_rule(source, rule, source_index):
				continue
			for repeat_index in range(int(rule.get("times", 1))):
				var repeated_source: Dictionary = _build_retriggered_source(source, rule, source_group, repeat_index)
				if repeated_source.is_empty():
					continue
				extra_sources.append(repeated_source)
				extra_total += int(repeated_source.get("bonus", repeated_source.get("mult_bonus", 0)))
	return {
		"total": extra_total,
		"sources": extra_sources
	}

func _retrigger_rule_matches_group(rule: Dictionary, source_group: String) -> bool:
	var target_group: String = str(rule.get("source_group", "both"))
	return target_group == "both" or target_group == source_group

func _source_matches_retrigger_rule(source: Dictionary, rule: Dictionary, source_index: int) -> bool:
	var match_kind: String = str(rule.get("match", ""))
	match match_kind:
		"first_source":
			return source_index == 0
		"face_tag":
			for face_key in rule.get("faces", []):
				if _source_has_retrigger_tag(source, "face:%s" % str(face_key)):
					return true
			return false
		"parity_tag":
			return _source_has_retrigger_tag(source, "parity:%s" % str(rule.get("parity", "")))
		"previous_tag":
			return _source_has_retrigger_tag(source, "previous")
		"after_target_tag":
			return _source_has_retrigger_tag(source, "after_target")
		"category_play_tag":
			return _source_has_retrigger_tag(source, "category_play")
		"source_type":
			return str(source.get("source_type", "")) == str(rule.get("source_type_filter", ""))
		_:
			return false

func _source_has_retrigger_tag(source: Dictionary, tag: String) -> bool:
	for source_tag in source.get("retrigger_tags", []):
		if str(source_tag) == tag:
			return true
	return false

func _build_retriggered_source(source: Dictionary, rule: Dictionary, source_group: String, repeat_index: int) -> Dictionary:
	var repeated: Dictionary = source.duplicate(true)
	var factor: float = max(0.0, float(rule.get("factor", 1.0)))
	match source_group:
		"chips":
			var repeated_bonus: int = int(round(float(int(source.get("bonus", 0))) * factor))
			if repeated_bonus == 0:
				return {}
			repeated["bonus"] = repeated_bonus
		"mult":
			var repeated_mult_bonus: int = int(round(float(int(source.get("mult_bonus", 0))) * factor))
			if repeated_mult_bonus == 0:
				return {}
			repeated["mult_bonus"] = repeated_mult_bonus
		_:
			return {}
	repeated["retriggered"] = true
	repeated["retrigger_repeat_index"] = repeat_index + 1
	repeated["retrigger_owner_type"] = str(rule.get("owner_type", ""))
	repeated["retrigger_owner_id"] = str(rule.get("owner_id", ""))
	repeated["retrigger_owner_label"] = str(rule.get("owner_label", ""))
	repeated["retrigger_random"] = bool(rule.get("random_triggered", false))
	repeated["retrigger_random_chance"] = float(rule.get("random_chance", 0.0))
	return repeated

func _open_event_or_shop() -> void:
	if _run == null:
		return
	_run.complete_current_room()
	_prepare_next_interstitial_room()

func _prepare_next_interstitial_room() -> void:
	if _run == null:
		return
	if _run.should_add_curse() and not bool(_run.get_curse_room_snapshot().get("active", false)) and _run.has_available_room_kind("curse"):
		var curse_data: Dictionary = _run.prepare_curse_room(ContentRegistry.get_curses(), _rng)
		if not curse_data.is_empty():
			_sync_music_from_state()
			emit_snapshot()
			return
		_run.skip_available_room_kind("curse")
	if _run.should_open_reward_event():
		var reward_event: Dictionary = _run.enter_reward_event(Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics(), _rng)
		if not reward_event.is_empty():
			_run.append_log(Localization.textf("log.event.open", {
				"label": str(reward_event.get("label", Localization.text("ui.section.event", "Event"))),
				"description": str(reward_event.get("description", ""))
			}, "Event: {label}. {description}"))
			_sync_music_from_state()
			emit_snapshot()
			return
	if _run.should_open_house_deal():
		var opened: Dictionary = _run.enter_house_deal(ContentRegistry.get_house_deals(), ContentRegistry.get_blessings(), ContentRegistry.get_curses(), _rng)
		if not opened.is_empty():
			_run.append_log(Localization.textf("log.event.open", {
				"label": str(opened.get("label", Localization.text("ui.section.event", "Event"))),
				"description": str(opened.get("description", ""))
			}, "Event: {label}. {description}"))
			_sync_music_from_state()
			emit_snapshot()
			return
	_open_shop()

func _open_shop() -> void:
	_run.enter_shop(Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics())
	_run.append_log(Localization.text("log.shop.open", "Market opens. Spend gold to shape the bag and lock in a category plan before the next round."))
	_sync_music_from_state()
	emit_snapshot()

func _resume_round_flow() -> void:
	if _run == null or _run.status != "active":
		emit_snapshot()
		return
	if _run.get_current_room_kind() != "round":
		emit_snapshot()
		return
	if _run.round_state != "playing":
		emit_snapshot()
		return
	if _run.attempt_index <= 1:
		_run.append_log(Localization.textf("log.draw.active", {
			"active_count": _run.get_active_dice_target_count(),
			"pool_size": _run.get_pool_size(),
			"reserve": _run.get_reserve_dice_count()
		}, "Draw {active_count} active dice from a {pool_size}-die pool. {reserve} stay in reserve."))
	var auto_roll: bool = bool(_run.blueprint.get("auto_roll_first_throw", true))
	if auto_roll:
		roll_dice()
	else:
		emit_snapshot()

func _roll_number_for_display() -> int:
	if _run == null:
		return 0
	return _run.get_roll_number_for_display()

func _format_dice(values: Array[int]) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(value))
	return "[" + ", ".join(parts) + "]"

func _format_faces(values: Array) -> String:
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return "[" + ", ".join(parts) + "]"

func _format_multiplier(multiplier: float) -> String:
	return "x%.2f" % multiplier

func _build_next_interstitial_kind() -> String:
	if _run == null:
		return "shop_only"
	var has_curse: bool = _run.should_add_curse()
	var has_event: bool = _run.should_open_event()
	if has_curse and has_event:
		return "curse_event_shop"
	if has_curse:
		return "curse_shop_only"
	if has_event:
		return "event_shop"
	return "shop_only"

func _sync_music_from_state() -> void:
	if _run == null:
		AudioDirector.set_music_state("exploration")
		return
	if _run.get_current_room_kind() == "hub":
		AudioDirector.set_music_state("exploration")
		return
	if _run.status == "lost":
		AudioDirector.set_music_state("defeat")
		return
	match _run.round_state:
		"cash_out", "between_rounds":
			AudioDirector.set_music_state("victory")
		"shop", "event":
			AudioDirector.set_music_state("exploration")
		"playing":
			if _run.get_current_room_kind() == "round" and _run.is_special_round():
				AudioDirector.set_music_state("boss")
			else:
				AudioDirector.set_music_state("combat")
		_:
			AudioDirector.set_music_state("exploration")

func _enter_front_menu() -> void:
	_app_mode = "menu"
	_run = null
	AudioDirector.refresh_config()
	_sync_music_from_state()
	AudioDirector.play_sfx("room_enter", 1.0, -2.0)
	_broadcast_snapshot()

func _restore_run(save_data: Dictionary) -> bool:
	if save_data.is_empty():
		return false
	var restored_run := RunStateClass.new()
	if not restored_run.load_from_save(save_data):
		return false
	_app_mode = "run"
	_run = restored_run
	var merged_blueprint: Dictionary = ContentRegistry.get_run_blueprint()
	for key in _run.blueprint.keys():
		merged_blueprint[key] = _run.blueprint[key]
	_run.blueprint = merged_blueprint
	_run.apply_live_balance_blueprint(ContentRegistry.get_run_blueprint())
	_run.set_special_round_rules(ContentRegistry.get_special_round_rules())
	_run.set_encounters(ContentRegistry.get_encounters())
	_run.refresh_localized_strings(ContentRegistry.get_score_categories(), ContentRegistry.get_encounters())
	_repair_stuck_post_event_state()
	Progression.record_run_resumed()
	_run.append_log(Localization.text("log.run.restored", "Run restored from local save."))
	_sync_music_from_state()
	emit_snapshot()
	return true

func _on_locale_changed(_locale: String) -> void:
	if _run == null:
		_broadcast_snapshot()
		return
	_run.refresh_localized_strings(ContentRegistry.get_score_categories(), ContentRegistry.get_encounters())
	emit_snapshot()

func _on_settings_changed(_snapshot: Dictionary) -> void:
	_broadcast_snapshot()

func _persist_run_state() -> void:
	if _run == null:
		return
	if _run.status == "active":
		SaveManager.save_run(_run.get_save_data())
	else:
		SaveManager.clear_run()

func _refresh_shop_if_open() -> void:
	if _run == null or _run.round_state != "shop":
		return
	_run.enter_shop(Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics())

func _repair_stuck_post_event_state() -> void:
	if _run == null:
		return
	if _run.status != "active" or _run.round_state != "between_rounds":
		return
	if _run.get_current_room_kind() != "event":
		return
	var event_snapshot: Dictionary = _run.get_event_snapshot()
	if bool(event_snapshot.get("active", false)):
		return
	_run.complete_current_room()
	_run.enter_shop(Progression.get_unlocked_special_dice(), Progression.get_unlocked_relics())
	if _run.get_current_room_kind() == "shop" and _run.round_state == "shop":
		_run.append_log(Localization.text("log.shop.open", "Market opens. Spend gold to shape the bag and lock in a category plan before the next round."))

