class_name Door
extends AnimatableBody3D
## The node's origin is the hinge. The door panel extends along local +X.
## Click to open (it swings away from you), click again to close.

@export var is_locked: bool = false
@export var open_angle: float = 95.0
@export var swing_time: float = 0.5

@export_group("Sounds")
@export var open_sound: AudioStream
@export var locked_sound: AudioStream
@export var shut_sound: AudioStream
@export var shove_sound: AudioStream

var _angle: float = 0.0
var _target: float = 0.0
var _closed_basis: Basis
var _closed_yaw: float = 0.0
var _was_closed: bool = true
var _tween: Tween = null
var _audio: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func _ready() -> void:
	sync_to_physics = false
	_closed_basis = global_basis.orthonormalized()
	_closed_yaw = rotation.y
	add_child(_audio)
	# Stand-ins until real recordings are set.
	if open_sound == null:
		open_sound = Synth.file_or("door_open", Synth.creak)
	if shut_sound == null:
		shut_sound = Synth.file_or("door_shut", Synth.slam)
	if locked_sound == null:
		locked_sound = Synth.file_or("door_locked", Synth.rattle)


func _physics_process(_delta: float) -> void:
	rotation.y = _closed_yaw + deg_to_rad(_angle)
	var closed: bool = is_closed()
	if closed != _was_closed:
		_play(shut_sound if closed else open_sound)
		_was_closed = closed


func get_prompt() -> String:
	if is_locked:
		return "Locked"
	return "[Click] Open door" if is_zero_approx(_target) else "[Click] Close door"


func interact(player: Node3D) -> void:
	if is_locked:
		_play(locked_sound)
		return
	if is_zero_approx(_target):
		open_to(open_angle * _side_of(player.global_position), swing_time)
	else:
		open_to(0.0, swing_time)


## Swings the door so it moves away from this point.
func open_away_from(point: Vector3) -> void:
	open_to(open_angle * _side_of(point), swing_time)


func is_closed() -> bool:
	return absf(_angle) < 3.0


func open_to(degrees: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_target = degrees
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "_angle", degrees, seconds)


func close_and_lock(seconds: float) -> void:
	is_locked = true
	open_to(0.0, seconds)


## Santa forces the door. It swings away from from_position.
func shove_open(from_position: Vector3) -> void:
	if is_locked:
		return
	_play(shove_sound)
	open_to(open_angle * _side_of(from_position), 0.25)


## +1 or -1: the swing direction that moves the door away from this point.
func _side_of(point: Vector3) -> float:
	var local: Vector3 = _closed_basis.inverse() * (point - global_position)
	return 1.0 if local.z >= 0.0 else -1.0


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()
