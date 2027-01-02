extends CanvasLayer
## Hold your breath: hold Space to raise the marker, let go to lower it, and keep
## it in the green until he leaves.

signal finished(survived: bool)

const BAR := Rect2(282, 46, 16, 140)
const NOISE := Rect2(304, 46, 6, 140)

@export var duration: float = 7.0
@export var grace: float = 1.5          # seconds before mistakes count
@export var slip_limit: float = 2.2     # seconds outside the green before he hears
@export var zone_half: float = 0.17

var running: bool = false

var _canvas: Control = Control.new()
var _hint: Label = Label.new()
var _time: float = 0.0
var _marker: float = 0.5
var _speed: float = 0.0
var _noise: float = 0.0
var _half: float = 0.17
var _plays: int = 0


func _ready() -> void:
	layer = 3
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_bar)
	add_child(_canvas)
	_hint.position = Vector2(20, 24)
	_hint.size = Vector2(250, 40)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 9)
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 4)
	add_child(_hint)
	hide()


func start() -> void:
	running = true
	_time = 0.0
	_marker = 0.5
	_speed = 0.0
	_noise = 0.0
	# The first time is more forgiving.
	_half = zone_half + (0.06 if _plays == 0 else 0.0)
	_plays += 1
	show()


func stop() -> void:
	running = false
	hide()


func zone_centre() -> float:
	return 0.5 + 0.27 * sin(_time * 0.9) * minf(_time / 2.0, 1.0)


func _physics_process(delta: float) -> void:
	if not running:
		return
	_time += delta
	_speed += (2.6 if Input.is_action_pressed("ui_accept") else -2.6) * delta
	_speed *= exp(-3.0 * delta)
	_marker += _speed * delta
	if _marker <= 0.0 or _marker >= 1.0:
		_marker = clampf(_marker, 0.0, 1.0)
		_speed = 0.0
	var inside: bool = absf(_marker - zone_centre()) <= _half
	if inside:
		_noise = maxf(_noise - delta / 3.0, 0.0)
	elif _time > grace:
		_noise += delta / slip_limit
	if _time < 3.0:
		_hint.text = "HOLD SPACE to go up, let go to go down.\nKeep the line in the green."
	else:
		_hint.text = "Steady... he's listening." if inside else "HE CAN HEAR YOU!"
	_canvas.queue_redraw()
	if _noise >= 1.0 or _time >= duration:
		var survived: bool = _noise < 1.0
		stop()
		finished.emit(survived)


func _draw_bar() -> void:
	_canvas.draw_rect(BAR, Color(0, 0, 0, 0.75))
	var centre: float = zone_centre()
	var top: float = BAR.end.y - minf(centre + _half, 1.0) * BAR.size.y
	var bottom: float = BAR.end.y - maxf(centre - _half, 0.0) * BAR.size.y
	_canvas.draw_rect(Rect2(BAR.position.x, top, BAR.size.x, bottom - top), Color(0.15, 0.6, 0.25))
	_canvas.draw_rect(Rect2(BAR.position.x - 3, BAR.end.y - _marker * BAR.size.y - 1.5, BAR.size.x + 6, 3), Color.WHITE)
	_canvas.draw_rect(BAR, Color(0.7, 0.7, 0.7), false, 1.0)
	# Red: how much he has heard. Along the bottom: how long until he gives up.
	_canvas.draw_rect(NOISE, Color(0, 0, 0, 0.75))
	var heard: float = clampf(_noise, 0.0, 1.0) * NOISE.size.y
	_canvas.draw_rect(Rect2(NOISE.position.x, NOISE.end.y - heard, NOISE.size.x, heard), Color(0.85, 0.1, 0.05))
	_canvas.draw_rect(Rect2(BAR.position.x, BAR.end.y + 5, 28, 3), Color(0, 0, 0, 0.75))
	_canvas.draw_rect(Rect2(BAR.position.x, BAR.end.y + 5, 28.0 * _time / duration, 3), Color(0.85, 0.85, 0.85))
