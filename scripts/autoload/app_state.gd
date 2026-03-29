extends Node

const RunStateClass = preload("res://scripts/core/run_state.gd")
const ScoreBreakdownFormatterClass = preload("res://scripts/core/score_breakdown_formatter.gd")
const ScoreEngineClass = preload("res://scripts/core/score_engine.gd")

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
	_run.setup(ContentRegistry.get_run_blueprint(), ContentRegistry.get_score_categories(), ContentRegistry.get_special_round_rules())
	_run.append_log(Localization.text("log.run.new", "A new run begins."))
	_run.append_log(Localization.textf("log.run.pool_seeded", {
		"pool_size": _run.get_pool_size(),
		"active_count": _run.get_active_dice_target_count()
	}, "Pool seeded with {pool_size} dice. Each round draws {active_count} active dice."))
	_run.append_log(Localization.textf("log.run.round_target", {
		"round": _run.round_number,
		"target": _run.round_target
	}, "Round {round} target: {target}."))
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
	_run.append_log(Localization.textf("log.run.round_target", {
		"round": _run.round_number,
		"target": _run.round_target
	}, "Round {round} target: {target}."))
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
		_run.append_log(Localization.textf("log.run.round_target", {
			"round": _run.round_number,
			"target": _run.round_target
		}, "Round {round} target: {target}."))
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
		int(result.get("base_mult", 1)),
		float(result.get("xmult", 1.0))
	)
	result["base_chips"] = int(result.get("base_chips", 0))
	result["chip_bonus"] = int(modifier_data.get("chip_bonus_total", 0))
	result["chips"] = int(modifier_data.get("chips_total", result.get("chips", 0)))
	result["base_mult"] = int(result.get("base_mult", 1))
	result["mult_bonus"] = int(modifier_data.get("mult_bonus_total", 0))
	result["mult"] = int(modifier_data.get("mult_total", result.get("mult", 1)))
	result["xmult"] = float(modifier_data.get("xmult_total", 1.0))
	result["base_score"] = int(result.get("base_chips", 0))
	result["bonus"] = int(modifier_data.get("chip_bonus_total", 0))
	result["multiplier"] = float(modifier_data.get("xmult_total", 1.0))
	result["score"] = int(modifier_data.get("final_score", result.get("score", 0)))
	result["chip_sources"] = modifier_data.get("chip_sources", [])
	result["mult_sources"] = modifier_data.get("mult_sources", [])
	result["xmult_sources"] = modifier_data.get("xmult_sources", [])
	result["bonus_sources"] = modifier_data.get("chip_sources", [])
	result["multiplier_sources"] = modifier_data.get("xmult_sources", [])
	result["slot_id"] = category_slot_id
	_run.apply_category_result(category_slot_id, result)
	var label: String = str(result.get("label", category_id))
	var score: int = int(result.get("score", 0))
	var matched: bool = bool(result.get("matched", false))
	var chip_bonus_total: int = int(result.get("chip_bonus", 0))
	var mult_bonus_total: int = int(result.get("mult_bonus", 0))
	var xmult_total: float = float(result.get("xmult", 1.0))
	var breakdown: String = ScoreBreakdownFormatterClass.format_compact(
		int(result.get("base_chips", 0)),
		chip_bonus_total,
		int(result.get("mult", 1)),
		xmult_total
	)
	if matched:
		AudioDirector.play_sfx("score_lock")
		if chip_bonus_total > 0:
			AudioDirector.play_sfx("score_bonus", 1.0, -2.5)
		if mult_bonus_total > 0 or xmult_total > 1.001:
			AudioDirector.play_sfx("score_multiplier", 1.0, -3.0)
		if score >= 60 or int(result.get("mult", 1)) >= 4 or xmult_total >= 1.75:
			AudioDirector.play_sfx("score_jackpot", 1.0, -1.5)
	else:
		AudioDirector.play_sfx("score_burn")
	Progression.record_category_result(category_id, matched, score)
	if matched:
		if chip_bonus_total > 0 or mult_bonus_total > 0 or absf(xmult_total - 1.0) > 0.001:
			_run.append_log(Localization.textf("log.score.locked_with_bonus", {
				"label": label,
				"score": score,
				"breakdown": breakdown,
				"round_score": _run.round_score,
				"round_target": _run.round_target
			}, "{label} locked for {score} from {breakdown}. Total {round_score} / {round_target}."))
		else:
			_run.append_log(Localization.textf("log.score.locked", {
				"label": label,
				"score": score,
				"round_score": _run.round_score,
				"round_target": _run.round_target
			}, "{label} locked for {score}. Total {round_score} / {round_target}."))
	else:
		_run.append_log(Localization.textf("log.score.burned", {
			"label": label,
			"round_score": _run.round_score,
			"round_target": _run.round_target
		}, "{label} burned for 0. Total {round_score} / {round_target}."))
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

	if _run.status == "lost":
		AudioDirector.play_sfx("run_lost")
		Progression.record_round_failed(_run.round_number, _run.round_score)
		_run.append_log(Localization.textf("log.round.failed", {
			"round": _run.round_number,
			"score": _run.round_score,
			"target": _run.round_target
		}, "Round {round} failed at {score} / {target}."))
		_sync_music_from_state()
		emit_snapshot()
		return

	if _run.round_state == "cash_out":
		AudioDirector.play_sfx("target_break")
		var reward_preview: Dictionary = _run.get_reward_preview()
		_run.append_log(Localization.textf("log.round.target_reached", {
			"gold": int(reward_preview.get("gold", 0)),
			"remaining": _run.get_remaining_category_count()
		}, "Target reached. Bank {gold} gold now, or continue with {remaining} categories left."))
		_sync_music_from_state()
		emit_snapshot()
		return

	if _run.round_state == "between_rounds":
		AudioDirector.play_sfx("round_clear")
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
		_run.append_log(Localization.textf("log.round.next_target", {
			"target": _run.get_next_round_target()
		}, "Next round target: {target}."))
		_open_event_or_shop()
		return

	if _run.round_state == "playing" and _run.round_score >= _run.round_target and _run.is_special_rule_effect_active("no_cash_out"):
		AudioDirector.play_sfx("target_break")
		var locked_rule: Dictionary = _run.get_special_round_rule()
		_run.append_log(Localization.textf("log.special_round.cashout_locked", {
			"label": str(locked_rule.get("label", Localization.text("ui.run.special_rule.fallback", "Boss Rule"))),
			"remaining": _run.get_remaining_category_count()
		}, "{label}: target broken, but cash-out stays locked. Keep playing with {remaining} categories left."))
		_run.start_attempt()
		_resume_round_flow()
		return

	_run.start_attempt()
	_resume_round_flow()

func continue_round() -> void:
	if _run == null or not _run.can_continue_round():
		return
	AudioDirector.play_sfx("ui_click")
	_run.append_log(Localization.text("log.round.continue", "Continuing trades efficiency for another scoring slot."))
	_run.continue_round()
	_sync_music_from_state()
	_resume_round_flow()

func bank_round() -> void:
	if _run == null or not _run.can_bank_round():
		return
	var reward: Dictionary = _run.bank_round_reward()
	if reward.is_empty():
		return
	AudioDirector.play_sfx("bank")
	Progression.record_round_cleared(_run.round_number, _run.round_score, true)
	_run.append_log(Localization.textf("log.round.banked", {
		"round": _run.round_number,
		"gold": int(reward.get("gold", 0)),
		"unused": int(reward.get("unused_categories", 0))
	}, "Round {round} banked for {gold} gold with {unused} unused categories."))
	if int(reward.get("vip_tokens", 0)) > 0:
		_run.append_log(Localization.textf("log.round.vip_tokens", {
			"vip": int(reward.get("vip_tokens", 0)),
			"surplus": int(reward.get("surplus_score", 0))
		}, "Overkill converts into {vip} VIP tokens from {surplus} surplus score."))
	_run.append_log(Localization.textf("log.round.next_target", {
		"target": _run.get_next_round_target()
	}, "Next round target: {target}."))
	_open_event_or_shop()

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
	if str(purchase.get("kind", "")) == "buy_relic_full":
		_run.append_log(Localization.textf("log.shop.relic_rack_full", {
			"max": int(purchase.get("max_relics", 7))
		}, "Charm rack full at {max}. Sell one before buying another."))
		emit_snapshot()
		return
	AudioDirector.play_sfx("purge" if str(purchase.get("kind", "")) == "remove_standard" else "shop_buy")
	Progression.record_shop_purchase(str(purchase.get("kind", "")))
	match str(purchase.get("kind", "")):
		"buy_die":
			_run.append_log(Localization.textf("log.shop.buy_die", {
				"label": purchase.get("die_label", Localization.text("common.special_die", "Special Die")),
				"cost": int(purchase.get("cost", 0))
			}, "Bought {label} for {cost} gold. The die enters the bag before the next draw."))
		"buy_relic":
			_run.append_log(Localization.textf("log.shop.buy_relic", {
				"label": purchase.get("relic_label", Localization.text("common.relic", "Relic")),
				"cost": int(purchase.get("cost", 0))
			}, "Bought relic {label} for {cost} gold. It now boosts the run every round."))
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
	AudioDirector.play_sfx("purge" if str(purchase.get("kind", "")) == "remove_standard" else "ui_click")
	if str(purchase.get("kind", "")) == "remove_standard":
		Progression.record_shop_purchase(str(purchase.get("kind", "")))
		_run.append_log(Localization.textf("log.shop.purge_standard", {
			"cost": int(purchase.get("cost", 0)),
			"label": str(purchase.get("die_label", Localization.text("common.die", "Die")))
		}, "Paid {cost} gold to purge {label} from the bag."))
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
	var sale: Dictionary = _run.select_shop_relic(relic_id)
	if sale.is_empty():
		emit_snapshot()
		return
	AudioDirector.play_sfx("shop_buy")
	_run.append_log(Localization.textf("log.shop.sell_relic", {
		"label": str(sale.get("relic_label", Localization.text("common.relic", "Relic"))),
		"gold": int(sale.get("gold", 0))
	}, "Sold {label} for {gold} gold."))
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
		"round_target": _run.round_target,
		"round_score": _run.round_score,
		"needed_score": max(0, _run.round_target - _run.round_score),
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
	for category in _run.get_sheet_categories():
		var slot_id: String = str(category.get("slot_id", ""))
		var category_id: String = str(category.get("category_id", category.get("id", "")))
		var result: Dictionary = ScoreEngineClass.score_category(category_id, _run.dice, category)
		var modifier_data: Dictionary = _build_score_modifiers(
			category_id,
			bool(result.get("matched", false)),
			int(result.get("chips", 0)),
			int(result.get("base_mult", 1)),
			float(result.get("xmult", 1.0))
		)
		result["chip_bonus"] = int(modifier_data.get("chip_bonus_total", 0))
		result["chips"] = int(modifier_data.get("chips_total", result.get("chips", 0)))
		result["mult_bonus"] = int(modifier_data.get("mult_bonus_total", 0))
		result["mult"] = int(modifier_data.get("mult_total", result.get("mult", 1)))
		result["xmult"] = float(modifier_data.get("xmult_total", 1.0))
		result["base_score"] = int(result.get("base_chips", 0))
		result["bonus"] = int(modifier_data.get("chip_bonus_total", 0))
		result["multiplier"] = float(modifier_data.get("xmult_total", 1.0))
		result["score"] = int(modifier_data.get("final_score", result.get("score", 0)))
		result["slot_id"] = slot_id
		result["category_id"] = category_id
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
		result["used_xmult"] = float(filled_entry.get("xmult", filled_entry.get("multiplier", 1.0)))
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
				room_view["round_number"] = _run.round_number
				room_view["ante_index"] = _get_ante_index(_run.round_number)
				room_view["cycle_step"] = _get_round_cycle_step(_run.round_number)
				room_view["is_special_round"] = _run.is_special_round(_run.round_number)
				room_view["special_rule"] = _run.get_special_round_rule(_run.round_number)
				room_view["title"] = Localization.textf("ui.hub.room.round", {
					"round": _run.round_number
				}, "Round {round}")
				if bool(room_view.get("is_special_round", false)):
					room_view["subtitle"] = Localization.textf("ui.hub.room.special_subtitle", {
						"target": _run.round_target
					}, "Target {target}. Boss rule active.")
				else:
					room_view["subtitle"] = Localization.textf("ui.hub.room.target", {
						"target": _run.round_target
					}, "Target {target}")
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
				room_view["round_number"] = _run.round_number + 1
				room_view["ante_index"] = _get_ante_index(_run.round_number + 1)
				room_view["cycle_step"] = _get_round_cycle_step(_run.round_number + 1)
				room_view["is_special_round"] = _run.is_special_round(_run.round_number + 1)
				room_view["special_rule"] = _run.get_special_round_rule(_run.round_number + 1)
				room_view["title"] = Localization.textf("ui.hub.room.round", {
					"round": _run.round_number + 1
				}, "Round {round}")
				if bool(room_view.get("is_special_round", false)):
					room_view["subtitle"] = Localization.textf("ui.hub.room.special_subtitle", {
						"target": _run.get_next_round_target()
					}, "Target {target}. Boss rule active.")
				else:
					room_view["subtitle"] = Localization.textf("ui.hub.room.target", {
						"target": _run.get_next_round_target()
					}, "Target {target}")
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
		var room_view: Dictionary = {
			"round_number": target_round_number,
			"ante_index": ante_index,
			"cycle_step": offset + 1,
			"cycle_length": cycle_length,
			"is_special_round": _run.is_special_round(target_round_number),
			"special_rule": _run.get_special_round_rule(target_round_number),
			"title": Localization.textf("ui.hub.room.round", {
				"round": target_round_number
			}, "Round {round}"),
			"subtitle": Localization.textf("ui.hub.room.target", {
				"target": _run.get_target_for_round(target_round_number)
			}, "Target {target}"),
			"state": "locked",
			"clickable": false,
			"room_id": ""
		}
		if room_view["is_special_round"]:
			room_view["subtitle"] = Localization.textf("ui.hub.room.special_subtitle", {
				"target": _run.get_target_for_round(target_round_number)
			}, "Target {target}. Boss rule active.")

		if target_round_number < _run.round_number:
			room_view["state"] = "completed"

		if route_lookup.has(target_round_number):
			var route_room: Dictionary = route_lookup[target_round_number]
			room_view["state"] = str(route_room.get("state", room_view.get("state", "locked")))
			room_view["clickable"] = bool(route_room.get("clickable", false))
			room_view["room_id"] = str(route_room.get("id", ""))
		elif target_round_number == _run.round_number and current_room_kind == "round":
			room_view["state"] = "current"

		cycle_snapshot.append(room_view)
	return cycle_snapshot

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

func _build_score_modifiers(category_id: String, matched: bool, starting_chips: int, base_mult: int, base_xmult: float = 1.0) -> Dictionary:
	var modifier_context: Dictionary = _run.get_modifier_context()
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
	var dice_xmult: Dictionary = _run.get_active_score_multiplier(category_id, matched, modifier_context)
	var relic_xmult: Dictionary = _run.get_relic_score_multiplier(category_id, matched, modifier_context)
	var blessing_xmult: Dictionary = _run.get_blessing_score_multiplier(category_id, matched, modifier_context)
	var curse_xmult: Dictionary = _run.get_curse_score_multiplier(category_id, matched, modifier_context)
	var special_rule_xmult: Dictionary = _run.get_special_rule_score_multiplier(category_id, matched, modifier_context)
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
	var xmult_sources: Array = []
	for source in dice_xmult.get("sources", []):
		xmult_sources.append(source)
	for source in relic_xmult.get("sources", []):
		xmult_sources.append(source)
	for source in blessing_xmult.get("sources", []):
		xmult_sources.append(source)
	for source in curse_xmult.get("sources", []):
		xmult_sources.append(source)
	for source in special_rule_xmult.get("sources", []):
		xmult_sources.append(source)
	var chip_bonus_total: int = int(dice_chip_bonus.get("total", 0)) + int(relic_chip_bonus.get("total", 0)) + int(blessing_chip_bonus.get("total", 0)) + int(curse_chip_bonus.get("total", 0)) + int(special_rule_chip_bonus.get("total", 0))
	var mult_bonus_total: int = int(dice_mult_bonus.get("total", 0)) + int(relic_mult_bonus.get("total", 0)) + int(blessing_mult_bonus.get("total", 0)) + int(curse_mult_bonus.get("total", 0)) + int(special_rule_mult_bonus.get("total", 0))
	var xmult_total: float = max(0.01, base_xmult) * float(dice_xmult.get("total", 1.0)) * float(relic_xmult.get("total", 1.0)) * float(blessing_xmult.get("total", 1.0)) * float(curse_xmult.get("total", 1.0)) * float(special_rule_xmult.get("total", 1.0))
	var chips_total: int = max(0, starting_chips + chip_bonus_total)
	var mult_total: int = max(1, base_mult + mult_bonus_total)
	var pre_xmult_score: int = chips_total * mult_total
	var final_score: int = int(round(float(pre_xmult_score) * xmult_total))
	return {
		"chip_bonus_total": chip_bonus_total,
		"chip_sources": chip_sources,
		"mult_bonus_total": mult_bonus_total,
		"mult_sources": mult_sources,
		"xmult_total": xmult_total,
		"xmult_sources": xmult_sources,
		"chips_total": chips_total,
		"mult_total": mult_total,
		"pre_xmult_score": pre_xmult_score,
		"final_score": final_score
	}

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
		"cash_out":
			AudioDirector.set_music_state("victory")
		"between_rounds", "shop", "event":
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
	_run.set_special_round_rules(ContentRegistry.get_special_round_rules())
	_run.refresh_localized_strings(ContentRegistry.get_score_categories())
	Progression.record_run_resumed()
	_run.append_log(Localization.text("log.run.restored", "Run restored from local save."))
	_sync_music_from_state()
	emit_snapshot()
	return true

func _on_locale_changed(_locale: String) -> void:
	if _run == null:
		_broadcast_snapshot()
		return
	_run.refresh_localized_strings(ContentRegistry.get_score_categories())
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

