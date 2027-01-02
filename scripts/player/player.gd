extends CharacterBody3D
## The player. The origin is at the feet.

signal stamina_changed(value: float, exhausted: bool)

const RADIUS: float = 0.3
const STAND_HEIGHT: float = 1.9
const CROUCH_HEIGHT: float = 1.1
const STAND_EYE: float = 1.7
const CROUCH_EYE: float = 0.95

@export_group("Movement")
@export var walk_speed: float = 3.0
@export var sprint_speed: float = 4.8
@export var crouch_speed: float = 1.6
@export var acceleration: float = 20.0

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var drain_rate: float = 16.0
@export var regen_rate: float = 15.0
@export var regen_delay: float = 1.0
@export var recover_needed: float = 25.0
@export var sprint_noise_radius: float = 8.0

var stamina: float = 100.0
var exhausted: bool = false
var is_crouching: bool = false
var is_sprinting: bool = false
var is_hidden: bool = false
var hide_spot: HideSpot = null
var frozen: bool = false  # true during the talk at the door
const STEPS: Array[AudioStream] = [preload("res://assets/audio/sfx/footstep_1.ogg"),
	preload("res://assets/audio/sfx/footstep_2.ogg"), preload("res://assets/audio/sfx/footstep_3.ogg")]

var _walked: float = 0.0
var _safe_position: Vector3 = Vector3.INF  # last solid footing
var _step_audio: AudioStreamPlayer = null

var _regen_wait: float = 0.0
var _noise_wait: float = 0.0
var _unhide_position: Vector3 = Vector3.ZERO
var _capsule: CapsuleShape3D = CapsuleShape3D.new()

@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _head: Node3D = $Head


func _ready() -> void:
	add_to_group("player")
	stamina = max_stamina
	_capsule.radius = RADIUS
	_collision.shape = _capsule
	_set_height(STAND_HEIGHT)
	_head.position.y = STAND_EYE


func _physics_process(delta: float) -> void:
	if is_hidden or frozen:
		is_sprinting = false
		_update_stamina(delta)
		return

	_update_crouch()

	var input: Vector2 = Input.get_vector("left", "right", "forward", "backward")
	var direction: Vector3 = global_basis * Vector3(input.x, 0.0, input.y)

	is_sprinting = Input.is_action_pressed("sprint") and input != Vector2.ZERO \
		and not is_crouching and not exhausted

	var speed: float = walk_speed
	if is_crouching:
		speed = crouch_speed
	elif is_sprinting:
		speed = sprint_speed

	var target: Vector3 = direction * speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()
	# Safety net: if you ever slip through the world, come back.
	if is_on_floor():
		_safe_position = global_position
	elif global_position.y < -4.0 and _safe_position != Vector3.INF:
		global_position = _safe_position
		velocity = Vector3.ZERO
	_footsteps(delta)

	var eye: float = CROUCH_EYE if is_crouching else STAND_EYE
	_head.position.y = move_toward(_head.position.y, eye, 3.0 * delta)

	_update_stamina(delta)
	_update_noise(delta)


func _footsteps(delta: float) -> void:
	if not is_on_floor():
		return
	_walked += Vector2(velocity.x, velocity.z).length() * delta
	if _walked < 1.5:
		return
	_walked = 0.0
	if _step_audio == null:
		_step_audio = AudioStreamPlayer.new()
		_step_audio.volume_db = -10.0
		add_child(_step_audio)
	_step_audio.stream = STEPS.pick_random()
	_step_audio.pitch_scale = randf_range(0.85, 1.15)
	_step_audio.play()


func _update_crouch() -> void:
	if Input.is_action_pressed("crouch"):
		if not is_crouching:
			is_crouching = true
			_set_height(CROUCH_HEIGHT)
	elif is_crouching and _can_stand():
		is_crouching = false
		_set_height(STAND_HEIGHT)


func _set_height(height: float) -> void:
	_capsule.height = height
	_collision.position.y = height / 2.0


## Sweeps the crouched body upward to look for a ceiling.
func _can_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT))


func _update_stamina(delta: float) -> void:
	if is_sprinting:
		stamina = maxf(stamina - drain_rate * delta, 0.0)
		_regen_wait = regen_delay
		if stamina <= 0.0:
			exhausted = true
	elif _regen_wait > 0.0:
		_regen_wait -= delta
	else:
		stamina = minf(stamina + regen_rate * delta, max_stamina)
		if exhausted and stamina >= recover_needed:
			exhausted = false
	stamina_changed.emit(stamina, exhausted)


func _update_noise(delta: float) -> void:
	_noise_wait -= delta
	if is_sprinting and _noise_wait <= 0.0:
		_noise_wait = 0.5
		Game.make_noise(global_position, sprint_noise_radius)


## Where the child was standing before hiding (or is standing now).
func stand_position() -> Vector3:
	return _unhide_position if is_hidden else global_position


## Hide spots call this. pos is where the child sits while hidden.
func set_hidden(value: bool, pos: Vector3 = Vector3.ZERO) -> void:
	if value == is_hidden:
		return
	is_hidden = value
	velocity = Vector3.ZERO
	_collision.disabled = value
	if value:
		_unhide_position = global_position
		global_position = pos
	else:
		global_position = _unhide_position
