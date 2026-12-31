extends Node3D
## On the Head node. Turns the body left/right and the head up/down.

@export var mouse_sensitivity: float = 0.0025
@export var max_pitch_degrees: float = 85.0

@onready var _body: Node3D = get_parent() as Node3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	# Temporary until the pause menu exists: Esc frees the mouse, click takes it back.
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	var motion := event as InputEventMouseMotion
	if motion == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or Door.is_grabbing:
		return
	_body.rotate_y(-motion.screen_relative.x * mouse_sensitivity)
	var limit: float = deg_to_rad(max_pitch_degrees)
	rotation.x = clampf(rotation.x - motion.screen_relative.y * mouse_sensitivity, -limit, limit)
