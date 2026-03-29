class_name ScaleToFitView
extends CenterContainer

var design_size: Vector2 = Vector2(1600, 900)
var _content_root: Control

func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_PASS

func setup(target_design_size: Vector2) -> Control:
	design_size = target_design_size
	if _content_root == null:
		_content_root = Control.new()
		_content_root.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(_content_root)
	_update_layout()
	return _content_root

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_layout()

func _update_layout() -> void:
	if _content_root == null:
		return
	var safe_design := Vector2(maxf(1.0, design_size.x), maxf(1.0, design_size.y))
	_content_root.custom_minimum_size = safe_design
	_content_root.size = safe_design
	_content_root.pivot_offset = safe_design * 0.5
	var available := size
	if available.x <= 0.0 or available.y <= 0.0:
		return
	var scale_factor: float = min(available.x / safe_design.x, available.y / safe_design.y)
	scale_factor = maxf(scale_factor, 0.4)
	_content_root.scale = Vector2(scale_factor, scale_factor)
