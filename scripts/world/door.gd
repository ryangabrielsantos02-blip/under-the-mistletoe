class_name Door
extends AnimatableBody3D
## The node's origin is the hinge. The door panel extends along local +X.
## Hold E and move the mouse: up pushes the door away, down pulls it closer.

static var is_grabbing: bool = false

@export var is_locked: bool = false
@export var min_angle: float = -100.0
@export var max_angle: float = 100.0
@export var drag_sensitivity: float = 0.35  # degrees per mouse pixel
@export var reach: float = 3.5

@export_group("Sounds")
@export var open_sound: AudioStream
@export var locked_sound: AudioStream
@export var shut_sound: AudioStream
@export var shove_sound: AudioStream

var _angle: float = 0.0
var _closed_basis: Basis
var _closed_yaw: float = 0.0
var _grabber: Node3D = null
var _side: float = 1.0
var _was_closed: bool = true
var _tween: Tween = null
var _audio: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func _ready() -> void:
	sync_to_physics = false
	_closed_basis = global_basis.orthonormalized()
	_closed_yaw = rotation.y
	add_child(_audio)


func _exit_tree() -> void:
	if _grabber != null:
		_release()


func get_prompt() -> String:
	return "Locked" if is_locked else "[Hold E] Door"


func interact(player: Node3D) -> void:
	if is_locked:
		_play(locked_sound)
		return
	_stop_tween()
	var local: Vector3 = _closed_basis.inverse() * (player.global_position - global_position)
	_side = 1.0 if local.z >= 0.0 else -1.0
	_grabber = player
	is_grabbing = true


func _input(event: InputEvent) -> void:
	if _grabber == null:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_angle = clampf(_angle - motion.screen_relative.y * drag_sensitivity * _side,
			min_angle, max_angle)


func _physics_process(_delta: float) -> void:
	if _grabber != null:
		if not Input.is_action_pressed("interact") \
				or _grabber.global_position.distance_to(global_position) > reach:
			_release()
	rotation.y = _closed_yaw + deg_to_rad(_angle)

	var closed: bool = is_closed()
	if closed != _was_closed:
		_play(shut_sound if closed else open_sound)
		_was_closed = closed


func is_closed() -> bool:
	return absf(_angle) < 3.0


func open_to(degrees: float, seconds: float) -> void:
	_release()
	_stop_tween()
	_tween = create_tween()
	_tween.tween_property(self, "_angle", clampf(degrees, min_angle, max_angle), seconds)


func close_and_lock(seconds: float) -> void:
	is_locked = true
	open_to(0.0, seconds)


## The Yule Man forces the door. It swings away from from_position.
func shove_open(from_position: Vector3) -> void:
	if is_locked:
		return
	var local: Vector3 = _closed_basis.inverse() * (from_position - global_position)
	_play(shove_sound)
	open_to(95.0 if local.z >= 0.0 else -95.0, 0.25)


func _release() -> void:
	_grabber = null
	is_grabbing = false


func _stop_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()
