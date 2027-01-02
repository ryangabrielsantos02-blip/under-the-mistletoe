extends Node3D
## On the Head node. Turns the body left/right and the head up/down.

@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 85.0

@onready var _body: Node3D = get_parent() as Node3D
@onready var _camera: Camera3D = $Camera3D

var _phase: float = 0.0
var _base_fov: float = 75.0
var _breath: float = 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_fov = _camera.fov


## Head bob while walking, slow breathing while still.
func _process(delta: float) -> void:
	var body := _body as CharacterBody3D
	var speed: float = 0.0
	if not body.get("frozen") and not body.get("is_hidden") and body.is_on_floor():
		speed = Vector2(body.velocity.x, body.velocity.z).length()
	_phase += speed * delta * 4.2  # one dip per footstep
	_breath += delta
	var offset := Vector2(0.0, sin(_breath * 1.8) * 0.002)
	if speed > 0.2:
		offset = Vector2(sin(_phase * 0.5) * 0.006, -absf(sin(_phase * 0.5)) * 0.012)
	var weight: float = minf(delta * 10.0, 1.0)
	_camera.h_offset = lerpf(_camera.h_offset, offset.x, weight)
	_camera.v_offset = lerpf(_camera.v_offset, offset.y, weight)
	# Running widens the view a little.
	var fov: float = _base_fov + (6.0 if speed > 3.5 else 0.0)
	_camera.fov = lerpf(_camera.fov, fov, minf(delta * 6.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	# Click takes the mouse back if the window lost it.
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	var motion := event as InputEventMouseMotion
	if motion == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	_body.rotate_y(-motion.screen_relative.x * mouse_sensitivity)
	var limit: float = deg_to_rad(max_pitch_degrees)
	rotation.x = clampf(rotation.x - motion.screen_relative.y * mouse_sensitivity, -limit, limit)
