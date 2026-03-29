class_name CurseRoomView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _glyph
var _title_label: Label
var _description_label: Label
var _warning_label: Label
var _accept_button: Button
var _was_visible: bool = false
var _last_curse_key: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.curse_room", "Curse"), "danger")
	_root_panel = section.get_parent().get_parent()
	_root_panel.visible = false

	_glyph = GlyphWidgetClass.new()
	_glyph.glyph_kind = "curse"
	_glyph.accent_color = DesignSystem.get_color("danger", Color("#EF4444"))
	_glyph.line_color = DesignSystem.get_color("danger", Color("#EF4444"))
	section.add_child(_glyph)

	_title_label = Label.new()
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_title_label, "heading")
	section.add_child(_title_label)

	_description_label = Label.new()
	_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_description_label, "body")
	section.add_child(_description_label)

	_warning_label = Label.new()
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_warning_label, "small")
	_warning_label.modulate = DesignSystem.get_color("danger", Color("#EF4444"))
	section.add_child(_warning_label)

	_accept_button = Button.new()
	_accept_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_accept_button.custom_minimum_size = Vector2(0, 64)
	_accept_button.text = Localization.text("ui.curse_room.accept", "Take the Curse")
	DesignSystem.apply_button_variant(_accept_button, "danger")
	_accept_button.pressed.connect(_on_accept_pressed)
	DesignSystem.bind_hover_lift(_accept_button, _root_panel, 1.01)
	section.add_child(_accept_button)

func update(snapshot: Dictionary) -> void:
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var curse_room: Dictionary = snapshot.get("curse_room", {})
	var active: bool = bool(curse_room.get("active", false))
	var visible: bool = active and current_room_kind == "curse"
	if _root_panel != null:
		_root_panel.visible = visible
	if not visible:
		_was_visible = false
		_last_curse_key = ""
		return

	var curse_data: Dictionary = curse_room.get("curse", {})
	var curse_key: String = "%s|%s" % [str(curse_data.get("id", "")), str(curse_data.get("label", ""))]
	_title_label.text = str(curse_data.get("label", Localization.text("ui.hub.room.curse", "Curse")))
	_description_label.text = str(curse_data.get("description", Localization.text("ui.hub.room.curse_subtitle", "Take the house penalty before moving on.")))
	_warning_label.text = Localization.text("ui.curse_room.warning", "The house takes its cut before the next stop.")
	_accept_button.text = Localization.text("ui.curse_room.accept", "Take the Curse")
	_accept_button.disabled = str(snapshot.get("run_status", "idle")) != "active"
	if not _was_visible or curse_key != _last_curse_key:
		DesignSystem.play_reveal(_root_panel, 0.96, 0.22)
		DesignSystem.play_flash(_root_panel, Color(1.0, 0.54, 0.6, 1.0), 0.28)
		DesignSystem.play_pulse(_glyph, 1.12, 0.28)
		DesignSystem.play_pulse(_accept_button, 1.04, 0.24)
	_was_visible = true
	_last_curse_key = curse_key

func _on_accept_pressed() -> void:
	AppState.resolve_curse_room()
