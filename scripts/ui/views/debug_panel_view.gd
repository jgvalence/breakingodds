class_name DebugPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")

var _hint_label: Label
var _path_label: Label
var _profile_label: Label
var _stats_label: Label
var _reset_profile_button: Button
var _unlock_all_button: Button
var _grant_round_button: Button
var _grant_mutation_button: Button
var _grant_sequence_button: Button
var _grant_five_of_a_kind_button: Button
var _save_now_button: Button
var _clear_run_save_button: Button

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.debug", "Debug"), "inset")

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_hint_label, "small")
	section.add_child(_hint_label)

	_path_label = Label.new()
	_path_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	DesignSystem.apply_label_variant(_path_label, "small")
	section.add_child(_path_label)

	_profile_label = Label.new()
	_profile_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_profile_label, "small")
	section.add_child(_profile_label)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_stats_label, "small")
	section.add_child(_stats_label)

	var row_one := _build_button_row(section)
	_reset_profile_button = _build_button(row_one, "danger", _on_reset_profile_pressed)
	_unlock_all_button = _build_button(row_one, "ghost", _on_unlock_all_pressed)

	var row_two := _build_button_row(section)
	_grant_round_button = _build_button(row_two, "default", _on_grant_round_pressed)
	_grant_mutation_button = _build_button(row_two, "default", _on_grant_mutation_pressed)

	var row_three := _build_button_row(section)
	_grant_sequence_button = _build_button(row_three, "default", _on_grant_sequence_pressed)
	_grant_five_of_a_kind_button = _build_button(row_three, "default", _on_grant_five_of_a_kind_pressed)

	var row_four := _build_button_row(section)
	_save_now_button = _build_button(row_four, "primary", _on_save_now_pressed)
	_clear_run_save_button = _build_button(row_four, "ghost", _on_clear_run_save_pressed)

func update(snapshot: Dictionary) -> void:
	var save_data: Dictionary = snapshot.get("save", {})
	var profile: Dictionary = snapshot.get("profile", {})
	var stats: Dictionary = profile.get("stats", {})
	var unlocked_relic_ids: Array = profile.get("unlocked_relic_ids", [])
	var unlocked_die_ids: Array = profile.get("unlocked_die_ids", [])
	var profile_state: String = Localization.text("ui.debug.file.present", "present") if bool(save_data.get("has_profile_save", false)) else Localization.text("ui.debug.file.missing", "missing")
	var run_state: String = Localization.text("ui.debug.file.present", "present") if bool(save_data.get("has_run_save", false)) else Localization.text("ui.debug.file.missing", "missing")

	_hint_label.text = Localization.text("ui.debug.hint", "Debug tools for local save, resume, and unlock testing before Steam Cloud is wired in.")
	_path_label.text = Localization.textf("ui.debug.paths", {
		"user_path": str(save_data.get("user_data_path", "user://")),
		"profile_path": str(save_data.get("profile_path", "user://profile.save.json")),
		"profile_state": profile_state,
		"run_path": str(save_data.get("run_path", "user://run.save.json")),
		"run_state": run_state
	}, "Data: {user_path}\nProfile: {profile_path} ({profile_state})\nRun: {run_path} ({run_state})")
	_profile_label.text = Localization.textf("ui.debug.profile_line", {
		"relics": unlocked_relic_ids.size(),
		"dice": unlocked_die_ids.size(),
		"started": int(stats.get("runs_started", 0)),
		"resumed": int(stats.get("runs_resumed", 0))
	}, "Unlocked relics {relics} | Unlocked dice {dice}\nRuns started {started} | Resumed {resumed}")
	_stats_label.text = Localization.textf("ui.debug.stats_line", {
		"rounds": int(stats.get("rounds_cleared_total", 0)),
		"mutations": int(stats.get("face_mutations_total", 0)),
		"sequence": int(stats.get("sequence_of_five_scored_total", 0)),
		"five_of_a_kind": int(stats.get("five_of_a_kind_scored_total", 0))
	}, "Rounds cleared {rounds} | Mutations {mutations}\nSequence scores {sequence} | Five of a Kind scores {five_of_a_kind}")

	_reset_profile_button.text = Localization.text("ui.debug.action.reset_profile", "Reset Profile")
	_unlock_all_button.text = Localization.text("ui.debug.action.unlock_all", "Unlock All")
	_grant_round_button.text = Localization.text("ui.debug.action.grant_round_clear", "+1 Cleared Round")
	_grant_mutation_button.text = Localization.text("ui.debug.action.grant_mutation", "+1 Mutation")
	_grant_sequence_button.text = Localization.text("ui.debug.action.grant_sequence", "+1 Sequence Score")
	_grant_five_of_a_kind_button.text = Localization.text("ui.debug.action.grant_five_of_a_kind", "+1 Five of a Kind Score")
	_save_now_button.text = Localization.text("ui.debug.action.save_now", "Save Now")
	_clear_run_save_button.text = Localization.text("ui.debug.action.clear_run_save", "Delete Run Save")

func _build_button_row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	parent.add_child(row)
	return row

func _build_button(parent: Container, variant: String, callback: Callable) -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_button_variant(button, variant)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _on_reset_profile_pressed() -> void:
	AppState.debug_reset_profile_and_restart()

func _on_unlock_all_pressed() -> void:
	AppState.debug_unlock_all_content()

func _on_grant_round_pressed() -> void:
	AppState.debug_add_stat("rounds_cleared_total", 1)

func _on_grant_mutation_pressed() -> void:
	AppState.debug_add_stat("face_mutations_total", 1)

func _on_grant_sequence_pressed() -> void:
	AppState.debug_add_stat("sequence_of_five_scored_total", 1)

func _on_grant_five_of_a_kind_pressed() -> void:
	AppState.debug_add_stat("five_of_a_kind_scored_total", 1)

func _on_save_now_pressed() -> void:
	AppState.debug_save_now()

func _on_clear_run_save_pressed() -> void:
	AppState.debug_clear_run_save()
