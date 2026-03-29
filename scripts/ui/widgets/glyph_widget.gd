class_name GlyphWidget
extends Control

var glyph_kind: String = "round":
	set(value):
		glyph_kind = value
		queue_redraw()

var accent_color: Color = Color("#FBBF24"):
	set(value):
		accent_color = value
		queue_redraw()

var fill_color: Color = Color(0.0, 0.0, 0.0, 0.0):
	set(value):
		fill_color = value
		queue_redraw()

var line_color: Color = Color("#E5E7EB"):
	set(value):
		line_color = value
		queue_redraw()

func _init() -> void:
	custom_minimum_size = Vector2(42, 42)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var center: Vector2 = rect.get_center()
	var radius: float = minf(size.x, size.y) * 0.42
	draw_circle(center + Vector2(0, radius * 0.12), radius, Color(0.02, 0.02, 0.05, 0.16))
	draw_circle(center, radius, fill_color if fill_color.a > 0.0 else Color(accent_color.r, accent_color.g, accent_color.b, 0.14))
	draw_arc(center, radius, 0.0, TAU, 24, accent_color, 2.0)
	draw_arc(center, radius * 0.78, PI * 0.1, PI * 1.2, 16, Color(1.0, 1.0, 1.0, 0.18), 1.5)
	match glyph_kind:
		"bag":
			_draw_bag(center, radius)
		"special_round":
			_draw_special_round(center, radius)
		"shop":
			_draw_shop(center, radius)
		"event":
			_draw_event(center, radius)
		"curse":
			_draw_curse(center, radius)
		"blessing":
			_draw_blessing(center, radius)
		"relic":
			_draw_relic(center, radius)
		"die":
			_draw_die(center, radius)
		"upgrade_plus":
			_draw_upgrade_plus(center, radius)
		"upgrade_six":
			_draw_upgrade_six(center, radius)
		"purge":
			_draw_purge(center, radius)
		_:
			_draw_round(center, radius)

func _draw_round(center: Vector2, radius: float) -> void:
	draw_arc(center, radius * 0.68, 0.0, TAU, 24, line_color, 2.0)
	draw_line(center + Vector2(-radius * 0.62, 0), center + Vector2(radius * 0.62, 0), Color(line_color.r, line_color.g, line_color.b, 0.35), 1.5)
	draw_line(center + Vector2(0, -radius * 0.62), center + Vector2(0, radius * 0.62), Color(line_color.r, line_color.g, line_color.b, 0.35), 1.5)
	draw_circle(center, radius * 0.14, accent_color)

func _draw_special_round(center: Vector2, radius: float) -> void:
	var diamond := PackedVector2Array([
		center + Vector2(0, -radius * 0.74),
		center + Vector2(radius * 0.66, 0),
		center + Vector2(0, radius * 0.74),
		center + Vector2(-radius * 0.66, 0)
	])
	draw_colored_polygon(diamond, Color(accent_color.r, accent_color.g, accent_color.b, 0.24))
	draw_polyline(diamond + PackedVector2Array([diamond[0]]), line_color, 2.0, true)
	draw_arc(center, radius * 0.42, 0.0, TAU, 18, line_color, 1.7)
	draw_line(center + Vector2(-radius * 0.38, -radius * 0.38), center + Vector2(radius * 0.38, radius * 0.38), accent_color, 2.2)
	draw_line(center + Vector2(radius * 0.38, -radius * 0.38), center + Vector2(-radius * 0.38, radius * 0.38), accent_color, 2.2)
	draw_circle(center, radius * 0.1, line_color)

func _draw_shop(center: Vector2, radius: float) -> void:
	var left := center + Vector2(-radius * 0.22, radius * 0.04)
	var right := center + Vector2(radius * 0.2, -radius * 0.12)
	draw_circle(left, radius * 0.3, Color(accent_color.r, accent_color.g, accent_color.b, 0.18))
	draw_circle(right, radius * 0.28, Color(accent_color.r, accent_color.g, accent_color.b, 0.32))
	draw_arc(left, radius * 0.3, 0.0, TAU, 18, line_color, 1.8)
	draw_arc(right, radius * 0.28, 0.0, TAU, 18, line_color, 2.0)
	draw_line(left + Vector2(-radius * 0.12, 0), left + Vector2(radius * 0.12, 0), line_color, 1.4)
	draw_line(right + Vector2(-radius * 0.1, 0), right + Vector2(radius * 0.1, 0), line_color, 1.4)

func _draw_event(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array([
		center + Vector2(0, -radius * 0.75),
		center + Vector2(radius * 0.22, -radius * 0.22),
		center + Vector2(radius * 0.75, 0),
		center + Vector2(radius * 0.22, radius * 0.22),
		center + Vector2(0, radius * 0.75),
		center + Vector2(-radius * 0.22, radius * 0.22),
		center + Vector2(-radius * 0.75, 0),
		center + Vector2(-radius * 0.22, -radius * 0.22)
	])
	draw_colored_polygon(points, Color(accent_color.r, accent_color.g, accent_color.b, 0.3))
	draw_polyline(points + PackedVector2Array([points[0]]), line_color, 2.0, true)
	draw_circle(center, radius * 0.16, Color(line_color.r, line_color.g, line_color.b, 0.92))
	draw_circle(center, radius * 0.08, accent_color)

func _draw_curse(center: Vector2, radius: float) -> void:
	var triangle := PackedVector2Array([
		center + Vector2(0, -radius * 0.7),
		center + Vector2(radius * 0.68, radius * 0.56),
		center + Vector2(-radius * 0.68, radius * 0.56)
	])
	draw_colored_polygon(triangle, Color(accent_color.r, accent_color.g, accent_color.b, 0.26))
	draw_polyline(triangle + PackedVector2Array([triangle[0]]), line_color, 2.0, true)
	draw_arc(center + Vector2(0, radius * 0.05), radius * 0.22, PI * 0.05, PI * 0.95, 12, line_color, 1.6)
	draw_circle(center + Vector2(0, radius * 0.08), radius * 0.06, line_color)
	draw_line(center + Vector2(-radius * 0.22, -radius * 0.2), center + Vector2(radius * 0.18, radius * 0.32), accent_color, 2.0)
	draw_line(center + Vector2(radius * 0.1, -radius * 0.2), center + Vector2(-radius * 0.02, radius * 0.05), accent_color, 2.0)

func _draw_blessing(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array([
		center + Vector2(0, -radius * 0.72),
		center + Vector2(radius * 0.2, -radius * 0.22),
		center + Vector2(radius * 0.72, 0),
		center + Vector2(radius * 0.22, radius * 0.2),
		center + Vector2(0, radius * 0.72),
		center + Vector2(-radius * 0.22, radius * 0.2),
		center + Vector2(-radius * 0.72, 0),
		center + Vector2(-radius * 0.2, -radius * 0.22)
	])
	draw_colored_polygon(points, Color(accent_color.r, accent_color.g, accent_color.b, 0.24))
	draw_polyline(points + PackedVector2Array([points[0]]), line_color, 2.0, true)
	draw_arc(center, radius * 0.38, PI * 0.1, PI * 0.9, 14, line_color, 1.8)
	draw_line(center + Vector2(0, -radius * 0.12), center + Vector2(0, radius * 0.3), accent_color, 2.0)
	draw_line(center + Vector2(-radius * 0.22, radius * 0.08), center + Vector2(radius * 0.22, radius * 0.08), accent_color, 2.0)

func _draw_relic(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for index in range(6):
		var angle := (-PI / 2.0) + (TAU / 6.0) * float(index)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius * 0.68)
	draw_colored_polygon(points, Color(accent_color.r, accent_color.g, accent_color.b, 0.2))
	draw_polyline(points + PackedVector2Array([points[0]]), line_color, 2.0, true)
	draw_polyline(PackedVector2Array([
		center + Vector2(0, -radius * 0.28),
		center + Vector2(radius * 0.22, 0),
		center + Vector2(0, radius * 0.28),
		center + Vector2(-radius * 0.22, 0),
		center + Vector2(0, -radius * 0.28)
	]), line_color, 1.8, true)
	draw_circle(center, radius * 0.16, accent_color)

func _draw_die(center: Vector2, radius: float) -> void:
	var die_rect := Rect2(center - Vector2(radius * 0.5, radius * 0.5), Vector2(radius, radius))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.96, 0.94, 0.89, 1.0)
	style.border_color = accent_color
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	draw_style_box(style, die_rect)
	draw_rect(Rect2(die_rect.position + Vector2(radius * 0.08, radius * 0.08), Vector2(radius * 0.42, radius * 0.12)), Color(1.0, 1.0, 1.0, 0.16), true)
	for point in [
		center + Vector2(-radius * 0.18, -radius * 0.18),
		center + Vector2(radius * 0.18, 0),
		center + Vector2(-radius * 0.18, radius * 0.18),
		center + Vector2(radius * 0.18, radius * 0.18)
	]:
		draw_circle(point, radius * 0.08, Color("#101014"))

func _draw_upgrade_plus(center: Vector2, radius: float) -> void:
	_draw_die(center, radius * 0.92)
	var plus_center := center + Vector2(radius * 0.28, -radius * 0.28)
	draw_circle(plus_center, radius * 0.22, accent_color)
	draw_line(plus_center + Vector2(-radius * 0.1, 0), plus_center + Vector2(radius * 0.1, 0), Color("#09090B"), 2.2)
	draw_line(plus_center + Vector2(0, -radius * 0.1), plus_center + Vector2(0, radius * 0.1), Color("#09090B"), 2.2)

func _draw_upgrade_six(center: Vector2, radius: float) -> void:
	_draw_die(center, radius * 0.92)
	var halo_center := center + Vector2(radius * 0.26, -radius * 0.26)
	draw_circle(halo_center, radius * 0.22, accent_color)
	draw_arc(halo_center + Vector2(radius * 0.01, radius * 0.01), radius * 0.08, PI * 0.15, TAU, 16, Color("#09090B"), 2.0)
	draw_circle(halo_center + Vector2(-radius * 0.02, radius * 0.04), radius * 0.03, Color("#09090B"))

func _draw_purge(center: Vector2, radius: float) -> void:
	draw_line(center + Vector2(-radius * 0.42, -radius * 0.42), center + Vector2(radius * 0.42, radius * 0.42), accent_color, 3.0)
	draw_line(center + Vector2(radius * 0.42, -radius * 0.42), center + Vector2(-radius * 0.42, radius * 0.42), accent_color, 3.0)
	draw_arc(center, radius * 0.5, 0.0, TAU, 18, Color(line_color.r, line_color.g, line_color.b, 0.55), 1.4)

func _draw_bag(center: Vector2, radius: float) -> void:
	var bag_points := PackedVector2Array([
		center + Vector2(-radius * 0.42, -radius * 0.12),
		center + Vector2(-radius * 0.32, radius * 0.48),
		center + Vector2(radius * 0.32, radius * 0.48),
		center + Vector2(radius * 0.42, -radius * 0.12),
		center + Vector2(radius * 0.16, -radius * 0.46),
		center + Vector2(-radius * 0.16, -radius * 0.46)
	])
	draw_colored_polygon(bag_points, Color(accent_color.r, accent_color.g, accent_color.b, 0.24))
	draw_polyline(bag_points + PackedVector2Array([bag_points[0]]), line_color, 2.0, true)
	draw_line(center + Vector2(-radius * 0.2, -radius * 0.16), center + Vector2(radius * 0.2, -radius * 0.16), line_color, 1.8)
	draw_arc(center + Vector2(0, -radius * 0.32), radius * 0.16, PI * 0.05, PI * 0.95, 12, accent_color, 1.8)
	draw_circle(center + Vector2(0, 0.12 * radius), radius * 0.08, line_color)
