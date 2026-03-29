class_name UIPanelFactory
extends RefCounted

static func append_section(parent: Container, title_text: String, variant: String = "default", expand: bool = false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand:
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	DesignSystem.apply_panel_variant(panel, variant)
	parent.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", DesignSystem.get_spacing("card", 16))
	margin.add_theme_constant_override("margin_top", DesignSystem.get_spacing("card", 16))
	margin.add_theme_constant_override("margin_right", DesignSystem.get_spacing("card", 16))
	margin.add_theme_constant_override("margin_bottom", DesignSystem.get_spacing("card", 16))
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 8))
	margin.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", DesignSystem.get_spacing("tight", 10))
	box.add_child(header)

	var heading := Label.new()
	heading.text = title_text
	DesignSystem.apply_label_variant(heading, "section")
	header.add_child(heading)

	header.add_child(DesignSystem.create_divider(_variant_line_token(variant), 2, 0.55))
	return box

static func _variant_line_token(variant: String) -> String:
	match variant:
		"danger":
			return "danger"
		"gold", "table", "hero":
			return "accent_gold"
		"accent":
			return "accent"
		_:
			return "border_strong"

