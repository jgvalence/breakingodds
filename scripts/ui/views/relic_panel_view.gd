class_name RelicPanelView
extends RefCounted

const UIPanelFactoryClass = preload("res://scripts/ui/views/ui_panel_factory.gd")
const GlyphWidgetClass = preload("res://scripts/ui/widgets/glyph_widget.gd")

var _root_panel: Control
var _relic_list: HFlowContainer
var _was_visible: bool = false
var _relic_cards: Dictionary = {}
var _last_signature: String = ""
var _last_resolution_signature: String = ""

func build(parent: Container) -> void:
	var section := UIPanelFactoryClass.append_section(parent, Localization.text("ui.section.relics", "Relics"), "gold")
	_root_panel = section.get_parent().get_parent()

	_relic_list = HFlowContainer.new()
	_relic_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_list.add_theme_constant_override("h_separation", DesignSystem.get_spacing("tight", 8))
	_relic_list.add_theme_constant_override("v_separation", DesignSystem.get_spacing("tight", 8))
	section.add_child(_relic_list)

func update(snapshot: Dictionary) -> void:
	var relics: Array = snapshot.get("relics", [])
	var current_room_kind: String = str(snapshot.get("current_room_kind", "hub"))
	var compact: bool = current_room_kind == "round"
	if _root_panel != null:
		_root_panel.visible = not relics.is_empty()
	if _root_panel != null and not _root_panel.visible:
		_was_visible = false
		_last_signature = ""
		_last_resolution_signature = ""
		return

	var signature: String = JSON.stringify(relics) + "|" + str(compact)
	if signature != _last_signature:
		_rebuild_cards(relics, compact)
		_last_signature = signature
	if not _was_visible and _root_panel != null:
		DesignSystem.play_reveal(_root_panel, 0.985, 0.18)
		_was_visible = true
	_play_source_feedback(snapshot)

func _rebuild_cards(relics: Array, compact: bool) -> void:
	_relic_cards.clear()
	_clear_children(_relic_list)
	for relic in relics:
		if not (relic is Dictionary):
			continue
		var relic_id: String = str(relic.get("id", ""))
		var card: Control = _build_card(
			str(relic.get("label", Localization.text("common.relic", "Relic"))),
			str(relic.get("description", "")),
			compact
		)
		_relic_list.add_child(card)
		if relic_id != "":
			_relic_cards[relic_id] = card

func _build_card(title_text: String, body_text: String, compact: bool) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.custom_minimum_size = Vector2(52, 52) if compact else Vector2(58, 58)
	panel.tooltip_text = title_text if body_text == "" else "%s\n%s" % [title_text, body_text]
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_relic_icon_style(panel)
	DesignSystem.bind_hover_lift(panel, panel, 1.04)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)

	var icon_layer := Control.new()
	icon_layer.custom_minimum_size = Vector2(40, 40) if compact else Vector2(46, 46)
	icon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(icon_layer)

	var glyph := GlyphWidgetClass.new()
	glyph.glyph_kind = "relic"
	glyph.custom_minimum_size = icon_layer.custom_minimum_size
	glyph.size = icon_layer.custom_minimum_size
	glyph.accent_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	glyph.line_color = DesignSystem.get_color("accent_gold", Color("#FBBF24"))
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_layer.add_child(glyph)

	return panel

func _apply_relic_icon_style(panel: PanelContainer) -> void:
	var normal := DesignSystem.create_panel_style("gold")
	var hover := DesignSystem.create_panel_style("gold")
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)
	normal.content_margin_left = 6
	normal.content_margin_top = 6
	normal.content_margin_right = 6
	normal.content_margin_bottom = 6
	hover.border_color = hover.border_color.lerp(Color.WHITE, 0.18)
	hover.shadow_size = 12
	hover.shadow_offset = Vector2(0, 6)
	hover.content_margin_left = 6
	hover.content_margin_top = 6
	hover.content_margin_right = 6
	hover.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", normal)

func _clear_children(container: Node) -> void:
	for child in container.get_children():
		child.queue_free()

func _play_source_feedback(snapshot: Dictionary) -> void:
	var resolution: Dictionary = snapshot.get("last_resolution", {})
	var resolution_signature: String = JSON.stringify(resolution)
	if resolution_signature == "" or resolution_signature == "{}" or resolution_signature == _last_resolution_signature:
		_last_resolution_signature = resolution_signature
		return
	var highlighted_ids: Array[String] = []
	for source in resolution.get("chip_sources", resolution.get("bonus_sources", [])):
		if source is Dictionary and str(source.get("source_type", "")) == "relic":
			highlighted_ids.append(str(source.get("id", "")))
	for source in resolution.get("mult_sources", []):
		if source is Dictionary and str(source.get("source_type", "")) == "relic":
			var mult_source_id: String = str(source.get("id", ""))
			if not highlighted_ids.has(mult_source_id):
				highlighted_ids.append(mult_source_id)
	for source in resolution.get("xmult_sources", resolution.get("multiplier_sources", [])):
		if source is Dictionary and str(source.get("source_type", "")) == "relic":
			var source_id: String = str(source.get("id", ""))
			if not highlighted_ids.has(source_id):
				highlighted_ids.append(source_id)
	for relic_id in highlighted_ids:
		if not _relic_cards.has(relic_id):
			continue
		var panel: Control = _relic_cards[relic_id]
		DesignSystem.play_flash(panel, Color(1.0, 0.93, 0.62, 1.0), 0.26)
		DesignSystem.play_pulse(panel, 1.05, 0.24)
	_last_resolution_signature = resolution_signature
