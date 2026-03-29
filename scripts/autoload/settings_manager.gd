extends Node

signal settings_changed(snapshot: Dictionary)

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_APP := "app"
const KEY_LOCALE := "locale"
const KEY_DISPLAY_MODE := "display_mode"

const DISPLAY_MODE_WINDOWED := "windowed"
const DISPLAY_MODE_MAXIMIZED := "maximized"
const DISPLAY_MODE_FULLSCREEN := "fullscreen"

var _settings := {
	"locale": "",
	"display_mode": DISPLAY_MODE_FULLSCREEN
}

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	_settings = _build_default_settings()
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error == OK:
		_settings["locale"] = str(config.get_value(SECTION_APP, KEY_LOCALE, ""))
		_settings["display_mode"] = _normalize_display_mode(str(config.get_value(SECTION_APP, KEY_DISPLAY_MODE, DISPLAY_MODE_FULLSCREEN)))
	else:
		save_settings()
	apply_display_mode()
	settings_changed.emit(get_snapshot())

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION_APP, KEY_LOCALE, str(_settings.get("locale", "")))
	config.set_value(SECTION_APP, KEY_DISPLAY_MODE, str(_settings.get("display_mode", DISPLAY_MODE_FULLSCREEN)))
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_error("SettingsManager failed to save settings.cfg")

func get_locale() -> String:
	return str(_settings.get("locale", ""))

func get_display_mode() -> String:
	return str(_settings.get("display_mode", DISPLAY_MODE_FULLSCREEN))

func set_locale(locale: String) -> void:
	var normalized_locale: String = _normalize_locale(locale)
	if get_locale() == normalized_locale:
		return
	_settings["locale"] = normalized_locale
	save_settings()
	var localization := get_node_or_null("/root/Localization")
	if localization != null:
		localization.call("set_locale", normalized_locale, false)
	settings_changed.emit(get_snapshot())

func clear_locale_override() -> void:
	if get_locale() == "":
		return
	_settings["locale"] = ""
	save_settings()
	var localization := get_node_or_null("/root/Localization")
	if localization != null:
		localization.call("set_locale", OS.get_locale_language(), false)
	settings_changed.emit(get_snapshot())

func set_display_mode(display_mode: String) -> void:
	var normalized_display_mode: String = _normalize_display_mode(display_mode)
	if get_display_mode() == normalized_display_mode:
		return
	_settings["display_mode"] = normalized_display_mode
	apply_display_mode()
	save_settings()
	settings_changed.emit(get_snapshot())

func apply_display_mode(window: Window = null) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var target_window: Window = window
	if target_window == null:
		target_window = get_window()
	if target_window == null:
		return
	match get_display_mode():
		DISPLAY_MODE_WINDOWED:
			target_window.mode = Window.MODE_WINDOWED
			target_window.size = _get_windowed_size()
		DISPLAY_MODE_MAXIMIZED:
			target_window.mode = Window.MODE_MAXIMIZED
		_:
			target_window.mode = Window.MODE_FULLSCREEN

func get_snapshot() -> Dictionary:
	return {
		"path": ProjectSettings.globalize_path(SETTINGS_PATH),
		"locale": get_locale(),
		"display_mode": get_display_mode()
	}

func _build_default_settings() -> Dictionary:
	return {
		"locale": "",
		"display_mode": DISPLAY_MODE_FULLSCREEN
	}

func _normalize_locale(locale: String) -> String:
	var lowered: String = locale.to_lower()
	if lowered.begins_with("fr"):
		return "fr"
	return "en"

func _normalize_display_mode(display_mode: String) -> String:
	match display_mode.to_lower():
		DISPLAY_MODE_WINDOWED:
			return DISPLAY_MODE_WINDOWED
		DISPLAY_MODE_MAXIMIZED:
			return DISPLAY_MODE_MAXIMIZED
		_:
			return DISPLAY_MODE_FULLSCREEN

func _get_windowed_size() -> Vector2i:
	var viewport_width: int = int(ProjectSettings.get_setting("display/window/size/viewport_width", 1440))
	var viewport_height: int = int(ProjectSettings.get_setting("display/window/size/viewport_height", 900))
	return Vector2i(viewport_width, viewport_height)
