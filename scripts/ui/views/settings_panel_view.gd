class_name SettingsPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")

var _status_label: Label
var _display_label: Label
var _system_button: Button
var _english_button: Button
var _french_button: Button
var _windowed_button: Button
var _maximized_button: Button
var _fullscreen_button: Button

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.settings", "Settings"), "default")

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_status_label, "small")
	section.add_child(_status_label)

	_display_label = Label.new()
	_display_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_display_label, "small")
	section.add_child(_display_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(row)

	_system_button = Button.new()
	_system_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_system_button.pressed.connect(_on_system_pressed)
	row.add_child(_system_button)

	_english_button = Button.new()
	_english_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_english_button.pressed.connect(_on_english_pressed)
	row.add_child(_english_button)

	_french_button = Button.new()
	_french_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_french_button.pressed.connect(_on_french_pressed)
	row.add_child(_french_button)

	var display_row := HBoxContainer.new()
	display_row.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(display_row)

	_windowed_button = Button.new()
	_windowed_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_windowed_button.pressed.connect(_on_windowed_pressed)
	display_row.add_child(_windowed_button)

	_maximized_button = Button.new()
	_maximized_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_maximized_button.pressed.connect(_on_maximized_pressed)
	display_row.add_child(_maximized_button)

	_fullscreen_button = Button.new()
	_fullscreen_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	display_row.add_child(_fullscreen_button)

func update(snapshot: Dictionary) -> void:
	var settings: Dictionary = snapshot.get("settings", {})
	var saved_locale: String = str(settings.get("locale", ""))
	var display_mode: String = str(settings.get("display_mode", "fullscreen"))
	var active_locale: String = Localization.get_locale()
	var locale_label: String = _pretty_locale(active_locale)
	_status_label.text = Localization.textf("ui.settings.status", {
		"locale": locale_label,
		"saved": _saved_locale_label(saved_locale)
	}, "Language: {locale} | Saved override: {saved}")
	_display_label.text = Localization.textf("ui.settings.display_status", {
		"display": _pretty_display_mode(display_mode)
	}, "Display: {display}")

	_system_button.text = Localization.text("ui.settings.locale_button.system", "System")
	_english_button.text = Localization.text("ui.settings.locale_button.english", "English")
	_french_button.text = Localization.text("ui.settings.locale_button.french", "Francais")
	_windowed_button.text = Localization.text("ui.settings.display_button.windowed", "Windowed")
	_maximized_button.text = Localization.text("ui.settings.display_button.maximized", "Maximized")
	_fullscreen_button.text = Localization.text("ui.settings.display_button.fullscreen", "Fullscreen")
	DesignSystem.apply_button_variant(_system_button, "menu_primary" if saved_locale == "" else "quiet")
	DesignSystem.apply_button_variant(_english_button, "menu_primary" if active_locale == "en" and saved_locale != "" else "quiet")
	DesignSystem.apply_button_variant(_french_button, "menu_primary" if active_locale == "fr" and saved_locale != "" else "quiet")
	DesignSystem.apply_button_variant(_windowed_button, "menu_primary" if display_mode == "windowed" else "quiet")
	DesignSystem.apply_button_variant(_maximized_button, "menu_primary" if display_mode == "maximized" else "quiet")
	DesignSystem.apply_button_variant(_fullscreen_button, "menu_primary" if display_mode == "fullscreen" else "quiet")

func _on_system_pressed() -> void:
	SettingsManager.clear_locale_override()

func _on_english_pressed() -> void:
	SettingsManager.set_locale("en")

func _on_french_pressed() -> void:
	SettingsManager.set_locale("fr")

func _on_windowed_pressed() -> void:
	SettingsManager.set_display_mode("windowed")

func _on_maximized_pressed() -> void:
	SettingsManager.set_display_mode("maximized")

func _on_fullscreen_pressed() -> void:
	SettingsManager.set_display_mode("fullscreen")

func _pretty_locale(locale: String) -> String:
	match locale:
		"fr":
			return Localization.text("ui.settings.locale.french", "French")
		_:
			return Localization.text("ui.settings.locale.english", "English")

func _saved_locale_label(saved_locale: String) -> String:
	if saved_locale == "":
		return Localization.text("ui.settings.saved.system", "System")
	return _pretty_locale(saved_locale)

func _pretty_display_mode(display_mode: String) -> String:
	match display_mode:
		"windowed":
			return Localization.text("ui.settings.display.windowed", "Windowed")
		"maximized":
			return Localization.text("ui.settings.display.maximized", "Maximized")
		_:
			return Localization.text("ui.settings.display.fullscreen", "Fullscreen")
