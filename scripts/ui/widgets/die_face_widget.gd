class_name DieFaceWidget
extends Control

var face_value: int = 1:
	set(value):
		face_value = clamp(value, 1, 6)
		queue_redraw()

var face_color: Color = Color("#F5F1E6"):
	set(value):
		face_color = value
		queue_redraw()

var pip_color: Color = Color("#121217"):
	set(value):
		pip_color = value
		queue_redraw()

var border_color: Color = Color("#D6C37A"):
	set(value):
		border_color = value
		queue_redraw()

func _init() -> void:
	custom_minimum_size = Vector2(108, 108)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0.02, 0.02, 0.03, 0.28)
	shadow_style.corner_radius_top_left = 20
	shadow_style.corner_radius_top_right = 20
	shadow_style.corner_radius_bottom_right = 20
	shadow_style.corner_radius_bottom_left = 20
	var shadow_rect := Rect2(rect.position + Vector2(0, 6), rect.size).grow(-2)
	draw_style_box(shadow_style, shadow_rect)

	var style := StyleBoxFlat.new()
	style.bg_color = face_color
	style.border_color = border_color
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_right = 20
	style.corner_radius_bottom_left = 20
	draw_style_box(style, rect.grow(-2))

	var highlight_rect := Rect2(Vector2(14, 12), Vector2(max(0.0, size.x - 28.0), 12))
	draw_rect(highlight_rect, Color(1.0, 1.0, 1.0, 0.12), true)

	var pip_radius: float = max(4.0, min(size.x, size.y) * 0.07)
	for pip_position in _get_pip_positions(face_value):
		draw_circle(_to_local_pip_position(pip_position), pip_radius, pip_color)

func _to_local_pip_position(position: Vector2) -> Vector2:
	var inset: Vector2 = size * 0.18
	var inner_size: Vector2 = size - inset * 2.0
	return inset + inner_size * position

func _get_pip_positions(value: int) -> Array:
	match value:
		1:
			return [Vector2(0.5, 0.5)]
		2:
			return [Vector2(0.28, 0.28), Vector2(0.72, 0.72)]
		3:
			return [Vector2(0.28, 0.28), Vector2(0.5, 0.5), Vector2(0.72, 0.72)]
		4:
			return [Vector2(0.28, 0.28), Vector2(0.72, 0.28), Vector2(0.28, 0.72), Vector2(0.72, 0.72)]
		5:
			return [Vector2(0.28, 0.28), Vector2(0.72, 0.28), Vector2(0.5, 0.5), Vector2(0.28, 0.72), Vector2(0.72, 0.72)]
		6:
			return [
				Vector2(0.28, 0.24),
				Vector2(0.28, 0.5),
				Vector2(0.28, 0.76),
				Vector2(0.72, 0.24),
				Vector2(0.72, 0.5),
				Vector2(0.72, 0.76)
			]
		_:
			return [Vector2(0.5, 0.5)]
