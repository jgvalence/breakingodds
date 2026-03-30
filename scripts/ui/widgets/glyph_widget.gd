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

var relic_art_key: String = "":
	set(value):
		relic_art_key = value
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
	match relic_art_key:
		"triplet_emblem":
			_draw_triplet_relic(center, radius)
		"quad_rail":
			_draw_quad_relic(center, radius)
		"velvet_house":
			_draw_full_house_relic(center, radius)
		"sequence_lens":
			_draw_sequence_relic(center, radius)
		"jackpot_crown", "high_roller_badge":
			_draw_crown_relic(center, radius)
		"house_ledger", "backroom_invoice":
			_draw_ledger_relic(center, radius)
		"parlor_book":
			_draw_book_relic(center, radius)
		"even_counter":
			_draw_counter_relic(center, radius, [Vector2(-0.18, 0.0), Vector2(0.18, 0.0)], true)
		"odd_counter":
			_draw_counter_relic(center, radius, [Vector2(-0.22, 0.0), Vector2.ZERO, Vector2(0.22, 0.0)], false)
		"snake_eye_pin":
			_draw_counter_relic(center, radius, [Vector2(-0.2, -0.1), Vector2(0.2, 0.1)], true)
		"deuce_stamp":
			_draw_counter_relic(center, radius, [Vector2(-0.18, 0.0), Vector2(0.18, 0.0)], false)
			draw_arc(center, radius * 0.34, 0.0, TAU, 16, accent_color, 1.5)
		"three_company":
			_draw_counter_relic(center, radius, [Vector2(-0.2, 0.12), Vector2.ZERO, Vector2(0.2, 0.12)], true)
		"six_alarm":
			_draw_counter_relic(center, radius, [
				Vector2(-0.22, -0.2), Vector2(0.22, -0.2),
				Vector2(-0.22, 0.0), Vector2(0.22, 0.0),
				Vector2(-0.22, 0.2), Vector2(0.22, 0.2)
			], false)
			draw_line(center + Vector2(0, -radius * 0.42), center + Vector2(0, -radius * 0.12), accent_color, 2.0)
		"broker_chip":
			_draw_chip_stack_relic(center, radius)
		"black_badge", "pit_sign", "side_bet":
			_draw_badge_relic(center, radius)
		"reserve_mirror":
			_draw_mirror_relic(center, radius)
		"trapdoor_handle", "smuggler_hook":
			_draw_hook_relic(center, radius)
		"backroom_map":
			_draw_map_relic(center, radius)
		"last_call":
			_draw_clock_relic(center, radius)
		"second_wind":
			_draw_wind_relic(center, radius)
		"final_writ":
			_draw_writ_relic(center, radius)
		"crooked_blueprint":
			_draw_blueprint_relic(center, radius)
		"scar_index", "scar_table":
			_draw_scar_relic(center, radius)
		"loaded_orbit":
			_draw_orbit_relic(center, radius)
		"anchor_chain":
			_draw_chain_relic(center, radius)
		"thin_wire":
			_draw_wire_relic(center, radius)
		"dead_drop":
			_draw_drop_relic(center, radius)
		"choir_stamp":
			_draw_note_relic(center, radius)
		"low_roller_badge":
			_draw_low_roller_relic(center, radius)
		_:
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

func _draw_triplet_relic(center: Vector2, radius: float) -> void:
	_draw_counter_relic(center, radius, [Vector2(-0.2, 0.14), Vector2(0.2, 0.14), Vector2.ZERO], true)

func _draw_quad_relic(center: Vector2, radius: float) -> void:
	_draw_counter_relic(center, radius, [
		Vector2(-0.18, -0.18), Vector2(0.18, -0.18),
		Vector2(-0.18, 0.18), Vector2(0.18, 0.18)
	], true)

func _draw_full_house_relic(center: Vector2, radius: float) -> void:
	var left := Rect2(center + Vector2(-radius * 0.38, -radius * 0.1), Vector2(radius * 0.32, radius * 0.32))
	var right := Rect2(center + Vector2(radius * 0.02, -radius * 0.22), Vector2(radius * 0.36, radius * 0.44))
	draw_rect(left, Color(accent_color.r, accent_color.g, accent_color.b, 0.18), true)
	draw_rect(right, Color(accent_color.r, accent_color.g, accent_color.b, 0.3), true)
	draw_rect(left, line_color, false, 1.6)
	draw_rect(right, line_color, false, 1.8)

func _draw_sequence_relic(center: Vector2, radius: float) -> void:
	for index in range(4):
		var step_height := radius * (0.18 + (0.1 * index))
		var step_rect := Rect2(
			center + Vector2((-radius * 0.34) + (index * radius * 0.18), radius * 0.28 - step_height),
			Vector2(radius * 0.14, step_height)
		)
		draw_rect(step_rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.18 + (0.08 * index)), true)
		draw_rect(step_rect, line_color, false, 1.2)
	draw_line(center + Vector2(-radius * 0.42, radius * 0.3), center + Vector2(radius * 0.36, -radius * 0.28), accent_color, 1.8)

func _draw_crown_relic(center: Vector2, radius: float) -> void:
	var crown := PackedVector2Array([
		center + Vector2(-radius * 0.44, radius * 0.22),
		center + Vector2(-radius * 0.26, -radius * 0.18),
		center + Vector2(0, radius * 0.04),
		center + Vector2(radius * 0.26, -radius * 0.2),
		center + Vector2(radius * 0.44, radius * 0.22),
		center + Vector2(-radius * 0.44, radius * 0.22)
	])
	draw_colored_polygon(crown, Color(accent_color.r, accent_color.g, accent_color.b, 0.28))
	draw_polyline(crown, line_color, 1.8, true)
	draw_circle(center + Vector2(-radius * 0.26, -radius * 0.18), radius * 0.05, accent_color)
	draw_circle(center + Vector2(radius * 0.26, -radius * 0.2), radius * 0.05, accent_color)

func _draw_ledger_relic(center: Vector2, radius: float) -> void:
	var book := Rect2(center - Vector2(radius * 0.34, radius * 0.34), Vector2(radius * 0.68, radius * 0.68))
	draw_rect(book, Color(accent_color.r, accent_color.g, accent_color.b, 0.18), true)
	draw_rect(book, line_color, false, 1.6)
	draw_line(center + Vector2(-radius * 0.22, -radius * 0.12), center + Vector2(radius * 0.22, -radius * 0.12), line_color, 1.4)
	draw_line(center + Vector2(-radius * 0.22, 0), center + Vector2(radius * 0.22, 0), line_color, 1.4)
	draw_line(center + Vector2(-radius * 0.22, radius * 0.12), center + Vector2(radius * 0.12, radius * 0.12), line_color, 1.4)

func _draw_book_relic(center: Vector2, radius: float) -> void:
	var left := PackedVector2Array([
		center + Vector2(-radius * 0.36, -radius * 0.26),
		center + Vector2(-radius * 0.02, -radius * 0.18),
		center + Vector2(-radius * 0.02, radius * 0.3),
		center + Vector2(-radius * 0.36, radius * 0.22)
	])
	var right := PackedVector2Array([
		center + Vector2(radius * 0.02, -radius * 0.18),
		center + Vector2(radius * 0.36, -radius * 0.26),
		center + Vector2(radius * 0.36, radius * 0.22),
		center + Vector2(radius * 0.02, radius * 0.3)
	])
	draw_colored_polygon(left, Color(accent_color.r, accent_color.g, accent_color.b, 0.16))
	draw_colored_polygon(right, Color(accent_color.r, accent_color.g, accent_color.b, 0.28))
	draw_polyline(left + PackedVector2Array([left[0]]), line_color, 1.6, true)
	draw_polyline(right + PackedVector2Array([right[0]]), line_color, 1.6, true)
	draw_line(center + Vector2(0, -radius * 0.2), center + Vector2(0, radius * 0.28), accent_color, 1.5)

func _draw_counter_relic(center: Vector2, radius: float, offsets: Array, add_bar: bool) -> void:
	for offset in offsets:
		if offset is Vector2:
			draw_circle(center + (offset * radius), radius * 0.08, line_color)
	if add_bar:
		draw_line(center + Vector2(-radius * 0.28, radius * 0.26), center + Vector2(radius * 0.28, radius * 0.26), accent_color, 1.8)

func _draw_chip_stack_relic(center: Vector2, radius: float) -> void:
	for index in range(3):
		var chip_center := center + Vector2((index - 1) * radius * 0.1, radius * 0.18 - (index * radius * 0.16))
		draw_circle(chip_center, radius * 0.18, Color(accent_color.r, accent_color.g, accent_color.b, 0.22 + (0.08 * index)))
		draw_arc(chip_center, radius * 0.18, 0.0, TAU, 16, line_color, 1.5)
		draw_arc(chip_center, radius * 0.11, 0.0, TAU, 14, accent_color, 1.3)

func _draw_badge_relic(center: Vector2, radius: float) -> void:
	var badge := PackedVector2Array([
		center + Vector2(0, -radius * 0.42),
		center + Vector2(radius * 0.3, -radius * 0.16),
		center + Vector2(radius * 0.22, radius * 0.34),
		center + Vector2(0, radius * 0.46),
		center + Vector2(-radius * 0.22, radius * 0.34),
		center + Vector2(-radius * 0.3, -radius * 0.16)
	])
	draw_colored_polygon(badge, Color(accent_color.r, accent_color.g, accent_color.b, 0.24))
	draw_polyline(badge + PackedVector2Array([badge[0]]), line_color, 1.7, true)
	draw_line(center + Vector2(-radius * 0.14, 0), center + Vector2(radius * 0.14, 0), accent_color, 1.6)
	draw_line(center + Vector2(0, -radius * 0.14), center + Vector2(0, radius * 0.14), accent_color, 1.6)

func _draw_mirror_relic(center: Vector2, radius: float) -> void:
	draw_arc(center + Vector2(-radius * 0.16, 0), radius * 0.22, 0.0, TAU, 16, line_color, 1.6)
	draw_arc(center + Vector2(radius * 0.16, 0), radius * 0.22, 0.0, TAU, 16, line_color, 1.6)
	draw_line(center + Vector2(-radius * 0.04, -radius * 0.2), center + Vector2(radius * 0.04, -radius * 0.2), accent_color, 1.6)
	draw_line(center + Vector2(-radius * 0.04, radius * 0.2), center + Vector2(radius * 0.04, radius * 0.2), accent_color, 1.6)

func _draw_hook_relic(center: Vector2, radius: float) -> void:
	draw_arc(center + Vector2(0, -radius * 0.06), radius * 0.28, PI * 0.15, PI * 1.15, 18, line_color, 1.8)
	draw_line(center + Vector2(radius * 0.1, -radius * 0.32), center + Vector2(radius * 0.1, radius * 0.12), accent_color, 1.8)
	draw_circle(center + Vector2(radius * 0.1, -radius * 0.34), radius * 0.05, accent_color)

func _draw_map_relic(center: Vector2, radius: float) -> void:
	var map_points := PackedVector2Array([
		center + Vector2(-radius * 0.36, -radius * 0.26),
		center + Vector2(-radius * 0.08, -radius * 0.16),
		center + Vector2(radius * 0.08, -radius * 0.26),
		center + Vector2(radius * 0.36, -radius * 0.16),
		center + Vector2(radius * 0.36, radius * 0.24),
		center + Vector2(radius * 0.08, radius * 0.14),
		center + Vector2(-radius * 0.08, radius * 0.24),
		center + Vector2(-radius * 0.36, radius * 0.14)
	])
	draw_colored_polygon(map_points, Color(accent_color.r, accent_color.g, accent_color.b, 0.2))
	draw_polyline(map_points + PackedVector2Array([map_points[0]]), line_color, 1.6, true)
	draw_line(center + Vector2(-radius * 0.08, -radius * 0.16), center + Vector2(-radius * 0.08, radius * 0.22), accent_color, 1.4)
	draw_line(center + Vector2(radius * 0.08, -radius * 0.24), center + Vector2(radius * 0.08, radius * 0.14), accent_color, 1.4)

func _draw_clock_relic(center: Vector2, radius: float) -> void:
	draw_arc(center, radius * 0.32, 0.0, TAU, 18, line_color, 1.8)
	draw_line(center, center + Vector2(0, -radius * 0.18), accent_color, 1.8)
	draw_line(center, center + Vector2(radius * 0.16, radius * 0.08), accent_color, 1.8)
	draw_circle(center, radius * 0.05, line_color)

func _draw_wind_relic(center: Vector2, radius: float) -> void:
	draw_arc(center + Vector2(-radius * 0.08, 0), radius * 0.26, PI * 0.15, PI * 1.55, 18, line_color, 1.7)
	draw_arc(center + Vector2(radius * 0.12, 0), radius * 0.18, -PI * 0.35, PI * 0.95, 16, accent_color, 1.7)
	draw_line(center + Vector2(radius * 0.26, -radius * 0.08), center + Vector2(radius * 0.38, -radius * 0.16), accent_color, 1.6)
	draw_line(center + Vector2(radius * 0.26, radius * 0.08), center + Vector2(radius * 0.38, radius * 0.16), accent_color, 1.6)

func _draw_writ_relic(center: Vector2, radius: float) -> void:
	var page := Rect2(center - Vector2(radius * 0.28, radius * 0.34), Vector2(radius * 0.56, radius * 0.68))
	draw_rect(page, Color(accent_color.r, accent_color.g, accent_color.b, 0.18), true)
	draw_rect(page, line_color, false, 1.6)
	draw_line(center + Vector2(-radius * 0.16, -radius * 0.08), center + Vector2(radius * 0.16, -radius * 0.08), line_color, 1.3)
	draw_line(center + Vector2(-radius * 0.16, radius * 0.04), center + Vector2(radius * 0.1, radius * 0.04), line_color, 1.3)
	draw_line(center + Vector2(radius * 0.06, radius * 0.16), center + Vector2(radius * 0.22, radius * 0.32), accent_color, 1.8)

func _draw_blueprint_relic(center: Vector2, radius: float) -> void:
	var diamond := PackedVector2Array([
		center + Vector2(0, -radius * 0.38),
		center + Vector2(radius * 0.3, 0),
		center + Vector2(0, radius * 0.38),
		center + Vector2(-radius * 0.3, 0),
		center + Vector2(0, -radius * 0.38)
	])
	draw_polyline(diamond, line_color, 1.8, true)
	draw_line(center + Vector2(-radius * 0.2, 0), center + Vector2(radius * 0.2, 0), accent_color, 1.4)
	draw_line(center + Vector2(0, -radius * 0.2), center + Vector2(0, radius * 0.2), accent_color, 1.4)
	draw_circle(center, radius * 0.05, accent_color)

func _draw_scar_relic(center: Vector2, radius: float) -> void:
	draw_line(center + Vector2(-radius * 0.34, -radius * 0.24), center + Vector2(-radius * 0.06, radius * 0.28), accent_color, 2.0)
	draw_line(center + Vector2(radius * 0.02, -radius * 0.28), center + Vector2(radius * 0.3, radius * 0.24), line_color, 2.0)
	draw_line(center + Vector2(-radius * 0.14, -radius * 0.34), center + Vector2(radius * 0.14, radius * 0.34), Color(line_color.r, line_color.g, line_color.b, 0.4), 1.4)

func _draw_orbit_relic(center: Vector2, radius: float) -> void:
	draw_arc(center, radius * 0.3, 0.0, TAU, 18, line_color, 1.6)
	draw_arc(center + Vector2(radius * 0.04, 0), radius * 0.42, PI * 0.35, PI * 1.85, 20, accent_color, 1.5)
	draw_circle(center + Vector2(radius * 0.3, -radius * 0.18), radius * 0.05, accent_color)
	draw_circle(center + Vector2(-radius * 0.18, radius * 0.28), radius * 0.05, line_color)

func _draw_chain_relic(center: Vector2, radius: float) -> void:
	draw_arc(center + Vector2(-radius * 0.14, 0), radius * 0.18, 0.0, TAU, 16, line_color, 1.6)
	draw_arc(center + Vector2(radius * 0.14, 0), radius * 0.18, 0.0, TAU, 16, line_color, 1.6)
	draw_line(center + Vector2(-radius * 0.02, -radius * 0.08), center + Vector2(radius * 0.02, 0.08 * radius), accent_color, 1.8)

func _draw_wire_relic(center: Vector2, radius: float) -> void:
	draw_arc(center, radius * 0.24, 0.0, TAU, 16, line_color, 1.6)
	draw_arc(center, radius * 0.12, 0.0, TAU, 12, accent_color, 1.4)
	draw_line(center + Vector2(radius * 0.24, 0), center + Vector2(radius * 0.38, -radius * 0.18), accent_color, 1.5)
	draw_line(center + Vector2(radius * 0.38, -radius * 0.18), center + Vector2(radius * 0.3, -radius * 0.28), accent_color, 1.5)

func _draw_drop_relic(center: Vector2, radius: float) -> void:
	var box := Rect2(center + Vector2(-radius * 0.24, 0), Vector2(radius * 0.48, radius * 0.3))
	draw_rect(box, Color(accent_color.r, accent_color.g, accent_color.b, 0.2), true)
	draw_rect(box, line_color, false, 1.5)
	draw_line(center + Vector2(0, -radius * 0.34), center + Vector2(0, -radius * 0.02), accent_color, 1.8)
	draw_line(center + Vector2(-radius * 0.12, -radius * 0.12), center + Vector2(0, -radius * 0.02), accent_color, 1.8)
	draw_line(center + Vector2(radius * 0.12, -radius * 0.12), center + Vector2(0, -radius * 0.02), accent_color, 1.8)

func _draw_note_relic(center: Vector2, radius: float) -> void:
	draw_line(center + Vector2(radius * 0.12, -radius * 0.28), center + Vector2(radius * 0.12, radius * 0.04), line_color, 2.0)
	draw_line(center + Vector2(radius * 0.12, -radius * 0.28), center + Vector2(radius * 0.32, -radius * 0.36), line_color, 2.0)
	draw_circle(center + Vector2(-radius * 0.08, radius * 0.18), radius * 0.1, accent_color)
	draw_circle(center + Vector2(radius * 0.16, radius * 0.12), radius * 0.1, Color(accent_color.r, accent_color.g, accent_color.b, 0.8))

func _draw_low_roller_relic(center: Vector2, radius: float) -> void:
	_draw_counter_relic(center, radius, [Vector2(-0.22, 0.12), Vector2(0.0, 0.0), Vector2(0.22, -0.12)], false)
	draw_line(center + Vector2(-radius * 0.26, radius * 0.3), center + Vector2(radius * 0.26, radius * 0.3), accent_color, 1.6)
