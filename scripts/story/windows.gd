extends Node3D
## Dark windows, and now and then Santa outside one of them, holding up a finger for each night.

## Position on the inner face of the wall, and the turn that faces the room.
const WINDOWS: Array = [
	[Vector3(-6.0, 1.6, -7.88), 0.0],        # dining
	[Vector3(0.5, 1.7, -5.88), 0.0],         # kitchen
	[Vector3(11.0, 1.6, -7.88), 0.0],        # study
	[Vector3(-2.0, 1.6, 9.88), PI],          # living
	[Vector3(-5.5, 1.6, 9.88), PI],          # laundry
	[Vector3(13.88, 1.6, 1.0), -PI / 2.0],   # present room
	[Vector3(11.88, 1.6, 6.0), -PI / 2.0],   # bathroom
	[Vector3(9.0, 5.6, -7.88), 0.0],         # your room
]

@export var face_scene: PackedScene  # empty = placeholder
@export var tap_sound: AudioStream   # empty = a built-in tap
@export var search_peeks: int = 2

var _peeker: Node3D = null
var _peek_time: float = 0.0
var _seen_time: float = 0.0
var _wait: float = 0.0
var _left: int = 0
var _audio: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func _ready() -> void:
	add_child(_audio)
	_audio.stream = tap_sound if tap_sound != null else Synth.tap()
	for data: Array in WINDOWS:
		var window := Node3D.new()
		window.position = data[0]
		window.rotation.y = data[1]
		add_child(window)
		_box(window, Vector3(1.3, 1.1, 0.02), Vector3.ZERO, Color(0.04, 0.07, 0.16))
		for y: float in [-0.58, 0.58]:
			_box(window, Vector3(1.42, 0.08, 0.14), Vector3(0, y, 0.04), Color(0.25, 0.14, 0.08))
		for x: float in [-0.68, 0.0, 0.68]:
			_box(window, Vector3(0.07, 1.16, 0.1), Vector3(x, 0, 0.05), Color(0.25, 0.14, 0.08))
	Game.stage_changed.connect(_on_stage_changed)


func _on_stage_changed(stage: int) -> void:
	_end_peek()
	_left = 0
	if stage == Game.Stage.CHORES:
		_left = 1
		_wait = randf_range(8.0, 16.0)
	elif stage == Game.Stage.SEARCH:
		_left = search_peeks
		_wait = randf_range(30.0, 60.0)


func _physics_process(delta: float) -> void:
	if _peeker != null:
		_peek_time += delta
		var seen: bool = _in_view(_peeker.get_parent() as Node3D)
		if seen:
			_seen_time += delta
		# Gone once you look away, or after a good long stare.
		if _seen_time > 1.8 or (_seen_time > 0.3 and not seen) or _peek_time > 7.0:
			_end_peek()
		return
	if _left <= 0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	for window in get_children():
		if window is AudioStreamPlayer3D or not _in_view(window as Node3D):
			continue
		_peek(window as Node3D)
		return


func _in_view(window: Node3D) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var point: Vector3 = window.global_position + window.global_basis.z * 0.25
	var distance: float = camera.global_position.distance_to(point)
	if distance > 10.0 or distance < 2.0 or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	query.exclude = [(get_tree().get_first_node_in_group("player") as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _peek(window: Node3D) -> void:
	_left -= 1
	_wait = randf_range(45.0, 80.0)
	_peek_time = 0.0
	_seen_time = 0.0
	if face_scene != null:
		_peeker = face_scene.instantiate() as Node3D
	else:
		_peeker = _placeholder()
	window.add_child(_peeker)
	_audio.global_position = window.global_position
	_audio.play()


func _end_peek() -> void:
	if _peeker != null:
		_peeker.queue_free()
		_peeker = null


func _placeholder() -> Node3D:
	var figure := Node3D.new()
	var skin := Color(0.5, 0.4, 0.35)
	_box(figure, Vector3(0.75, 0.3, 0.02), Vector3(0.12, -0.4, 0.07), Color(0.35, 0.02, 0.02), true)
	_box(figure, Vector3(0.3, 0.34, 0.02), Vector3(0.12, -0.08, 0.08), skin, true)
	_box(figure, Vector3(0.34, 0.14, 0.02), Vector3(0.12, 0.14, 0.09), Color(0.45, 0.02, 0.02), true)
	_box(figure, Vector3(0.3, 0.13, 0.02), Vector3(0.12, -0.22, 0.1), Color(0.65, 0.65, 0.62), true)
	for x: float in [0.05, 0.19]:
		_box(figure, Vector3(0.035, 0.025, 0.02), Vector3(x, -0.04, 0.11), Color.WHITE, true)
	# One finger for each night.
	var fingers: int = mini(Game.loop + 1, 5)
	_box(figure, Vector3(0.3, 0.13, 0.02), Vector3(-0.36, -0.19, 0.1), skin, true)
	for i in fingers:
		_box(figure, Vector3(0.032, 0.2, 0.02), Vector3(-0.49 + i * 0.062, -0.03, 0.1), skin, true)
	return figure


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow: bool = false) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)


## Debug builds: P makes the next window you look at get a visitor.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key != null and key.pressed and not key.echo and key.keycode == KEY_P:
		_left = maxi(_left, 1)
		_wait = 0.0
