extends Node

const I18N_ROOT := "res://data/i18n"
const SUPPORTED_LOCALES := ["en", "fr"]

signal locale_changed(locale: String)

var _strings: Dictionary = {}
var _locale: String = "en"

func _ready() -> void:
	reload_strings()
	var settings_manager := get_node_or_null("/root/SettingsManager")
	if settings_manager != null and String(settings_manager.call("get_locale")) != "":
		_locale = _normalize_locale(String(settings_manager.call("get_locale")))
	else:
		_locale = _pick_starting_locale()

func reload_strings() -> void:
	_strings.clear()
	for locale in SUPPORTED_LOCALES:
		_strings[locale] = _load_locale_bundle(locale)

func get_locale() -> String:
	return _locale

func set_locale(locale: String, persist: bool = true) -> void:
	var normalized_locale: String = _normalize_locale(locale)
	if persist:
		var settings_manager := get_node_or_null("/root/SettingsManager")
		if settings_manager != null:
			settings_manager.call("set_locale", normalized_locale)
			return
	_apply_locale(normalized_locale)

func text(key: String, fallback: String = "") -> String:
	if key == "":
		return fallback
	var locale_table: Dictionary = _strings.get(_locale, {})
	if locale_table.has(key):
		return str(locale_table[key])
	var english_table: Dictionary = _strings.get("en", {})
	if english_table.has(key):
		return str(english_table[key])
	if fallback != "":
		return fallback
	return key

func textf(key: String, params: Dictionary, fallback: String = "") -> String:
	var template: String = text(key, fallback)
	for param_key in params.keys():
		template = template.replace("{%s}" % str(param_key), str(params[param_key]))
	return template

func localize_record(record: Dictionary) -> Dictionary:
	var localized: Dictionary = record.duplicate(true)
	for key in localized.keys():
		var value = localized[key]
		if value is Dictionary:
			localized[key] = localize_record(value)
		elif value is Array:
			localized[key] = localize_array(value)
	if localized.has("label_key"):
		localized["label"] = text(str(localized.get("label_key", "")), str(localized.get("label", localized.get("id", ""))))
	if localized.has("description_key"):
		localized["description"] = text(str(localized.get("description_key", "")), str(localized.get("description", "")))
	return localized

func localize_array(records: Array) -> Array:
	var localized_records: Array = []
	for record in records:
		if record is Dictionary:
			localized_records.append(localize_record(record))
		else:
			localized_records.append(record)
	return localized_records

func _pick_starting_locale() -> String:
	return _normalize_locale(OS.get_locale_language())

func _normalize_locale(locale: String) -> String:
	var lowered: String = locale.to_lower()
	if lowered.begins_with("fr"):
		return "fr"
	return "en"

func _apply_locale(locale: String) -> void:
	var normalized_locale: String = _normalize_locale(locale)
	if _locale == normalized_locale:
		return
	_locale = normalized_locale
	locale_changed.emit(_locale)

func _load_locale_bundle(locale: String) -> Dictionary:
	var bundle: Dictionary = {}
	var locale_path: String = "%s/%s" % [I18N_ROOT, locale]
	if not DirAccess.dir_exists_absolute(locale_path):
		push_error("Localization missing locale directory: %s" % locale_path)
		return bundle
	var file_names: PackedStringArray = DirAccess.get_files_at(locale_path)
	file_names.sort()
	for file_name in file_names:
		if not file_name.ends_with(".json"):
			continue
		var loaded: Dictionary = _load_json("%s/%s" % [locale_path, file_name], {})
		for key in loaded.keys():
			bundle[key] = loaded[key]
	return bundle

func _load_json(path: String, fallback):
	if not FileAccess.file_exists(path):
		push_error("Localization missing data file: %s" % path)
		return fallback
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Localization failed to open data file: %s" % path)
		return fallback
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed == null:
		push_error("Localization failed to parse JSON: %s" % path)
		return fallback
	return parsed
