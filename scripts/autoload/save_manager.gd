extends Node

const PROFILE_PATH := "user://profile.save.json"
const RUN_PATH := "user://run.save.json"

func get_user_data_path() -> String:
	return ProjectSettings.globalize_path("user://")

func get_profile_path() -> String:
	return ProjectSettings.globalize_path(PROFILE_PATH)

func get_run_path() -> String:
	return ProjectSettings.globalize_path(RUN_PATH)

func has_profile_save() -> bool:
	return FileAccess.file_exists(PROFILE_PATH)

func has_run_save() -> bool:
	return FileAccess.file_exists(RUN_PATH)

func load_profile() -> Dictionary:
	return _load_json(PROFILE_PATH)

func save_profile(data: Dictionary) -> bool:
	return _write_json(PROFILE_PATH, data)

func clear_profile() -> void:
	_remove_file(PROFILE_PATH)

func load_run() -> Dictionary:
	return _load_json(RUN_PATH)

func save_run(data: Dictionary) -> bool:
	return _write_json(RUN_PATH, data)

func clear_run() -> void:
	_remove_file(RUN_PATH)

func get_debug_snapshot() -> Dictionary:
	return {
		"user_data_path": get_user_data_path(),
		"profile_path": get_profile_path(),
		"run_path": get_run_path(),
		"has_profile_save": has_profile_save(),
		"has_run_save": has_run_save()
	}

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("SaveManager failed to open save file: %s" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("SaveManager failed to parse save file: %s" % path)
		return {}
	return parsed.duplicate(true)

func _write_json(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager failed to write save file: %s" % path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true

func _remove_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if error != OK:
		push_error("SaveManager failed to remove save file: %s" % path)
