class_name CursePanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _curse_list: VBoxContainer

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.curses", "Curses"), "danger")
	_root_panel = section.get_parent().get_parent()

	_curse_list = VBoxContainer.new()
	_curse_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(_curse_list)

func update(snapshot: Dictionary) -> void:
	var curses: Array = snapshot.get("curses", [])
	if _root_panel != null:
		_root_panel.visible = not curses.is_empty()

	_clear_children(_curse_list)
	for curse in curses:
		if not (curse is Dictionary):
			continue
		_curse_list.add_child(_build_card(
			str(curse.get("label", Localization.text("common.curse", "Curse"))),
			str(curse.get("description", ""))
		))

func _build_card(title_text: String, body_text: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(panel, "danger")

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "curse"
	glyph.accent_color = DesignSystem.get_color("danger", Color("#EF4444"))
	glyph.line_color = DesignSystem.get_color("danger", Color("#EF4444"))
	row.add_child(glyph)

	row.add_child(DesignSystem.build_badge(Localization.text("ui.section.curses", "Curses"), "danger", "small"))

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)

	var title := Label.new()
	title.text = title_text
	DesignSystem.apply_label_variant(title, "body")
	title.modulate = DesignSystem.get_color("danger", Color("#EF4444"))
	box.add_child(title)

	var body := Label.new()
	body.text = body_text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(body, "small")
	body.modulate = DesignSystem.get_color("muted", Color("#9CA3AF"))
	box.add_child(body)

	return panel

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()
