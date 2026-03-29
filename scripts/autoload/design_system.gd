extends Node

const TOKENS_PATH := "res://data/design/theme_tokens.json"

var _tokens: Dictionary = {}

func _ready() -> void:
	reload()

func reload() -> void:
	if not FileAccess.file_exists(TOKENS_PATH):
		push_error("DesignSystem missing theme tokens at %s" % TOKENS_PATH)
		_tokens = {}
		return
	var file := FileAccess.open(TOKENS_PATH, FileAccess.READ)
	if file == null:
		push_error("DesignSystem failed to open theme tokens.")
		_tokens = {}
		return
	var parsed = JSON.parse_string(file.get_as_text())
	_tokens = parsed if parsed is Dictionary else {}

func get_color(token_name: String, fallback: Color = Color.WHITE) -> Color:
	var palette: Dictionary = _tokens.get("palette", {})
	if not palette.has(token_name):
		return fallback
	return Color(str(palette[token_name]))

func get_font_size(token_name: String, fallback: int = 16) -> int:
	var font_sizes: Dictionary = _tokens.get("font_sizes", {})
	return int(font_sizes.get(token_name, fallback))

func get_spacing(token_name: String, fallback: int = 8) -> int:
	var spacing: Dictionary = _tokens.get("spacing", {})
	return int(spacing.get(token_name, fallback))

func get_radius(token_name: String, fallback: int = 12) -> int:
	var radii: Dictionary = _tokens.get("radii", {})
	return int(radii.get(token_name, fallback))

func get_border(token_name: String, fallback: int = 1) -> int:
	var borders: Dictionary = _tokens.get("borders", {})
	return int(borders.get(token_name, fallback))

func build_theme() -> Theme:
	var theme := Theme.new()
	theme.set_stylebox("panel", "PanelContainer", create_panel_style("default"))
	theme.set_stylebox("normal", "Button", create_button_style("default", "normal"))
	theme.set_stylebox("hover", "Button", create_button_style("default", "hover"))
	theme.set_stylebox("pressed", "Button", create_button_style("default", "pressed"))
	theme.set_stylebox("disabled", "Button", create_button_style("default", "disabled"))
	theme.set_color("font_color", "Label", get_color("text", Color.WHITE))
	theme.set_color("font_color", "Button", _get_button_font_color("default", "normal", get_color("text", Color.WHITE)))
	theme.set_color("font_hover_color", "Button", _get_button_font_color("default", "hover", get_color("ink", Color.BLACK)))
	theme.set_color("font_pressed_color", "Button", _get_button_font_color("default", "pressed", get_color("ink", Color.BLACK)))
	theme.set_color("font_disabled_color", "Button", _get_button_font_color("default", "disabled", get_color("muted", Color("#9CA3AF"))))
	theme.set_color("default_color", "RichTextLabel", get_color("text", Color.WHITE))
	return theme

func create_panel_style(variant: String = "default") -> StyleBoxFlat:
	var data: Dictionary = _get_variant("panel_variants", variant)
	var style := StyleBoxFlat.new()
	var border_width: int = get_border(str(data.get("border_width", "panel")), 1)
	var radius: int = get_radius(str(data.get("radius", "panel")), 18)
	var padding: int = get_spacing(str(data.get("content_padding", "card")), 16)
	style.bg_color = get_color(str(data.get("bg", "surface_elevated")), get_color("surface_elevated", Color("#1A1A22")))
	style.border_color = get_color(str(data.get("border", "border")), get_color("border", Color("#2E2A3B")))
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	style.content_margin_left = padding
	style.content_margin_top = padding
	style.content_margin_right = padding
	style.content_margin_bottom = padding
	if variant in ["accent", "gold", "hero", "table", "danger"]:
		style.shadow_size = 14
		style.shadow_offset = Vector2(0, 8)
		style.shadow_color = Color(0.02, 0.02, 0.04, 0.34)
	return style

func create_button_style(variant: String = "default", state: String = "normal") -> StyleBoxFlat:
	var data: Dictionary = _get_variant("button_variants", variant)
	var bg_key: String = str(data.get("%s_bg" % state, data.get("normal_bg", "surface_high")))
	var border_width: int = get_border(str(data.get("border_width", "panel")), 1)
	var radius: int = get_radius(str(data.get("radius", "button")), 14)
	var style := StyleBoxFlat.new()
	style.bg_color = get_color(bg_key, get_color("surface_high", Color("#232334")))
	style.border_color = get_color(str(data.get("border", "border_strong")), get_color("border_strong", Color("#4C1D95")))
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	style.content_margin_left = get_spacing("button_x", 14)
	style.content_margin_top = get_spacing("button_y", 11)
	style.content_margin_right = get_spacing("button_x", 14)
	style.content_margin_bottom = get_spacing("button_y", 11)
	if variant in ["primary", "menu_primary", "menu_secondary", "danger"]:
		style.shadow_size = 8
		style.shadow_offset = Vector2(0, 4)
		style.shadow_color = Color(0.02, 0.02, 0.04, 0.28)
	return style

func apply_panel_variant(panel: PanelContainer, variant: String = "default") -> void:
	panel.add_theme_stylebox_override("panel", create_panel_style(variant))

func apply_button_variant(button: Button, variant: String = "default") -> void:
	button.add_theme_stylebox_override("normal", create_button_style(variant, "normal"))
	button.add_theme_stylebox_override("hover", create_button_style(variant, "hover"))
	button.add_theme_stylebox_override("pressed", create_button_style(variant, "pressed"))
	button.add_theme_stylebox_override("disabled", create_button_style(variant, "disabled"))
	button.add_theme_color_override("font_color", _get_button_font_color(variant, "normal", get_color("text", Color.WHITE)))
	button.add_theme_color_override("font_hover_color", _get_button_font_color(variant, "hover", get_color("ink", Color.BLACK)))
	button.add_theme_color_override("font_pressed_color", _get_button_font_color(variant, "pressed", get_color("ink", Color.BLACK)))
	button.add_theme_color_override("font_disabled_color", _get_button_font_color(variant, "disabled", get_color("muted", Color("#9CA3AF"))))

func apply_label_variant(label: Label, variant: String = "body") -> void:
	var data: Dictionary = _get_variant("label_variants", variant)
	label.add_theme_font_size_override("font_size", get_font_size(str(data.get("size", "body")), 16))
	label.modulate = get_color(str(data.get("color", "text")), get_color("text", Color.WHITE))

func create_divider(color_token: String = "border", height: int = 1, alpha: float = 1.0) -> ColorRect:
	var divider := ColorRect.new()
	divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	divider.custom_minimum_size = Vector2(0, height)
	var color: Color = get_color(color_token, get_color("border", Color("#2E2A3B")))
	color.a *= clampf(alpha, 0.0, 1.0)
	divider.color = color
	return divider

func build_badge(text: String, panel_variant: String = "inset", label_variant: String = "small") -> PanelContainer:
	var badge := PanelContainer.new()
	apply_panel_variant(badge, panel_variant)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 4)
	badge.add_child(margin)
	var label := Label.new()
	label.text = text
	apply_label_variant(label, label_variant)
	match panel_variant:
		"gold", "hero":
			label.modulate = get_color("text", Color.WHITE)
		"accent", "table":
			label.modulate = get_color("text", Color.WHITE)
		"danger":
			label.modulate = get_color("text", Color.WHITE)
	margin.add_child(label)
	return badge

func bind_hover_lift(trigger: Control, target: Control = null, hover_scale: float = 1.02) -> void:
	if trigger == null:
		return
	if target == null:
		target = trigger
	if target == null:
		return
	target.pivot_offset = target.size * 0.5
	trigger.mouse_entered.connect(func() -> void:
		_animate_hover_target(target, hover_scale, 10)
	)
	trigger.mouse_exited.connect(func() -> void:
		_animate_hover_target(target, 1.0, 0)
	)

func _animate_hover_target(target: Control, hover_scale: float, hover_z: int) -> void:
	if target == null or not is_instance_valid(target):
		return
	target.pivot_offset = target.size * 0.5
	target.z_index = hover_z
	if target.get_tree() == null:
		target.scale = Vector2(hover_scale, hover_scale)
		return
	var tween := target.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2(hover_scale, hover_scale), 0.12)
	if is_equal_approx(hover_scale, 1.0):
		tween.finished.connect(func() -> void:
			if is_instance_valid(target):
				target.z_index = 0
		)

func play_reveal(target: Control, from_scale: float = 0.97, duration: float = 0.18) -> void:
	if target == null or not is_instance_valid(target):
		return
	target.pivot_offset = target.size * 0.5
	target.scale = Vector2(from_scale, from_scale)
	target.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if target.get_tree() == null:
		target.scale = Vector2.ONE
		target.modulate = Color.WHITE
		return
	var tween := target.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(target, "scale", Vector2.ONE, duration)
	tween.parallel().tween_property(target, "modulate", Color.WHITE, duration)

func play_pulse(target: Control, peak_scale: float = 1.06, duration: float = 0.22) -> void:
	if target == null or not is_instance_valid(target):
		return
	target.pivot_offset = target.size * 0.5
	if target.get_tree() == null:
		target.scale = Vector2.ONE
		return
	var tween := target.create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2(peak_scale, peak_scale), duration * 0.45)
	tween.tween_property(target, "scale", Vector2.ONE, duration * 0.55)

func play_flash(target: CanvasItem, flash_color: Color, duration: float = 0.24) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.get_tree() == null:
		target.self_modulate = Color.WHITE
		return
	var tween := target.create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "self_modulate", flash_color, duration * 0.35)
	tween.tween_property(target, "self_modulate", Color.WHITE, duration * 0.65)

func play_staggered_reveal(container: Control, start_delay: float = 0.02, step_delay: float = 0.045) -> void:
	if container == null or not is_instance_valid(container):
		return
	if container.get_tree() == null:
		return
	var index: int = 0
	for child in container.get_children():
		if not (child is Control):
			continue
		var control := child as Control
		control.pivot_offset = control.size * 0.5
		control.scale = Vector2(0.98, 0.98)
		control.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var tween := control.create_tween()
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_interval(start_delay + step_delay * float(index))
		tween.parallel().tween_property(control, "scale", Vector2.ONE, 0.18)
		tween.parallel().tween_property(control, "modulate", Color.WHITE, 0.18)
		index += 1

func _get_variant(section: String, variant: String) -> Dictionary:
	var variants: Dictionary = _tokens.get(section, {})
	if variants.has(variant) and variants[variant] is Dictionary:
		return variants[variant]
	if variants.has("default") and variants["default"] is Dictionary:
		return variants["default"]
	return {}

func _get_button_font_color(variant: String, state: String, fallback: Color) -> Color:
	var data: Dictionary = _get_variant("button_variants", variant)
	return get_color(str(data.get("font_%s" % state, data.get("font_normal", "text"))), fallback)
