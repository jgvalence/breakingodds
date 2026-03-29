class_name BlessingPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _blessing_list: VBoxContainer

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.blessings", "Blessings"), "accent")
	_root_panel = section.get_parent().get_parent()

	_blessing_list = VBoxContainer.new()
	_blessing_list.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(_blessing_list)

func update(snapshot: Dictionary) -> void:
	var blessings: Array = snapshot.get("blessings", [])
	if _root_panel != null:
		_root_panel.visible = not blessings.is_empty()

	_clear_children(_blessing_list)
	for blessing in blessings:
		if not (blessing is Dictionary):
			continue
		_blessing_list.add_child(_build_card(
			str(blessing.get("label", Localization.text("common.blessing", "Blessing"))),
			str(blessing.get("description", ""))
		))

func _build_card(title_text: String, body_text: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.tooltip_text = title_text if body_text == "" else "%s\n%s" % [title_text, body_text]
	DesignSystem.apply_panel_variant(panel, "accent")
	DesignSystem.bind_hover_lift(panel, panel, 1.01)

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
	glyph.glyph_kind = "blessing"
	glyph.accent_color = DesignSystem.get_color("accent_soft", Color("#A78BFA"))
	glyph.line_color = DesignSystem.get_color("cream", Color("#F4EFE2"))
	row.add_child(glyph)

	row.add_child(DesignSystem.build_badge(Localization.text("ui.section.blessings", "Blessings"), "accent", "small"))

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	row.add_child(box)

	var title := Label.new()
	title.text = title_text
	DesignSystem.apply_label_variant(title, "body")
	title.modulate = DesignSystem.get_color("cream", Color("#F4EFE2"))
	box.add_child(title)

	var body := Label.new()
	body.text = body_text
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(body, "small")
	body.modulate = DesignSystem.get_color("text", Color("#E5E7EB"))
	box.add_child(body)

	return panel

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()
