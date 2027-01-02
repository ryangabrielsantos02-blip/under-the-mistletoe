extends Control
## The loading ring in the middle of the screen while a long job is held.

const RADIUS: float = 9.0

var _progress: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_progress(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	if value != _progress:
		_progress = value
		queue_redraw()


func _draw() -> void:
	if _progress <= 0.0:
		return
	var centre: Vector2 = size / 2.0
	draw_arc(centre, RADIUS, 0.0, TAU, 32, Color(0, 0, 0, 0.6), 4.0)
	draw_arc(centre, RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _progress, 32, Color(1.0, 0.85, 0.4), 2.0)
