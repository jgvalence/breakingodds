class_name AmbientTableEffect
extends Control

const PARTICLE_COUNT := 18

var _rng := RandomNumberGenerator.new()
var _particles: Array[Dictionary] = []
var _palette: Array[Color] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_rebuild_palette()
	_seed_particles()
	set_process(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_seed_particles()

func _process(delta: float) -> void:
	if not visible or _particles.is_empty():
		return
	var bounds := size
	if bounds.x <= 0.0 or bounds.y <= 0.0:
		return
	for index in range(_particles.size()):
		var particle: Dictionary = _particles[index]
		var position: Vector2 = particle.get("position", Vector2.ZERO)
		var velocity: Vector2 = particle.get("velocity", Vector2.ZERO)
		position += velocity * delta
		if position.x < -90.0:
			position.x = bounds.x + 90.0
		elif position.x > bounds.x + 90.0:
			position.x = -90.0
		if position.y < -90.0:
			position.y = bounds.y + 90.0
		elif position.y > bounds.y + 90.0:
			position.y = -90.0
		particle["position"] = position
		particle["phase"] = float(particle.get("phase", 0.0)) + delta * float(particle.get("phase_speed", 1.0))
		_particles[index] = particle
	queue_redraw()

func _draw() -> void:
	if _particles.is_empty():
		return
	var center := size * 0.5
	draw_circle(center, min(size.x, size.y) * 0.28, Color(1.0, 1.0, 1.0, 0.012))
	draw_circle(center, min(size.x, size.y) * 0.18, Color(1.0, 1.0, 1.0, 0.02))
	for particle in _particles:
		var base_color: Color = particle.get("color", Color.WHITE)
		var phase: float = float(particle.get("phase", 0.0))
		var radius: float = float(particle.get("radius", 30.0))
		var pulse: float = 0.8 + 0.2 * sin(phase)
		var color := Color(base_color.r, base_color.g, base_color.b, base_color.a * pulse)
		var position: Vector2 = particle.get("position", Vector2.ZERO)
		match str(particle.get("shape", "circle")):
			"diamond":
				_draw_diamond(position, radius * pulse, color)
			_:
				draw_circle(position, radius * pulse, color)

func _draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0)
	])
	draw_colored_polygon(points, color)

func _seed_particles() -> void:
	_particles.clear()
	if _palette.is_empty():
		_rebuild_palette()
	if size.x <= 0.0 or size.y <= 0.0:
		return
	for index in range(PARTICLE_COUNT):
		_particles.append(_make_particle(index < 5))
	queue_redraw()

func _make_particle(use_diamond: bool) -> Dictionary:
	var position := Vector2(
		_rng.randf_range(0.0, max(1.0, size.x)),
		_rng.randf_range(0.0, max(1.0, size.y))
	)
	var direction := Vector2(
		_rng.randf_range(-18.0, 18.0),
		_rng.randf_range(-12.0, 12.0)
	)
	var color := _palette[_rng.randi_range(0, _palette.size() - 1)]
	color.a = _rng.randf_range(0.03, 0.085)
	return {
		"position": position,
		"velocity": direction,
		"phase": _rng.randf_range(0.0, TAU),
		"phase_speed": _rng.randf_range(0.75, 1.7),
		"radius": _rng.randf_range(16.0, 54.0),
		"color": color,
		"shape": "diamond" if use_diamond else "circle"
	}

func _rebuild_palette() -> void:
	_palette = [
		DesignSystem.get_color("accent", Color("#7C3AED")),
		DesignSystem.get_color("accent_gold", Color("#FBBF24")),
		DesignSystem.get_color("success", Color("#10B981")),
		DesignSystem.get_color("glitch", Color("#EC4899"))
	]
