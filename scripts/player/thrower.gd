extends Node3D
## Under the camera. Holds one bauble; right click throws it. Where it smashes, he goes.

@export var throw_speed: float = 11.0
@export var smash_sound: AudioStream

var holding: bool = false

var _in_hand: MeshInstance3D
var _flying: MeshInstance3D = null
var _velocity: Vector3


func _ready() -> void:
	_in_hand = _ball()
	_in_hand.position = Vector3(0.22, -0.18, -0.45)
	_in_hand.visible = false
	add_child(_in_hand)


func take() -> void:
	holding = true
	_in_hand.visible = true
	get_tree().call_group("dialogue", "say", "", "[Right click] Throw it to draw him away.", 3.0)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if not holding or _flying != null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	holding = false
	Game.threw_bauble = true
	_in_hand.visible = false
	_flying = _ball()
	_flying.top_level = true
	add_child(_flying)
	_flying.global_position = global_position
	_velocity = -global_basis.z * throw_speed + Vector3.UP * 2.0


func _physics_process(delta: float) -> void:
	if _flying == null:
		return
	_velocity.y -= 9.8 * delta
	var from: Vector3 = _flying.global_position
	var to: Vector3 = from + _velocity * delta
	var player := owner as CollisionObject3D
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and to.y > -1.0:
		_flying.global_position = to
		return
	# Step back off the surface, so the point is on the near side of a wall.
	var point: Vector3 = from if hit.is_empty() else hit["position"] + hit["normal"] * 0.4
	point.y = floorf((point.y + 0.5) / 4.0) * 4.0
	_flying.queue_free()
	_flying = null
	if smash_sound != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = smash_sound
		audio.top_level = true
		add_child(audio)
		audio.global_position = point
		audio.play()
		audio.finished.connect(audio.queue_free)
	Game.lure_made.emit(point)


func _ball() -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.75, 0.2)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	instance.mesh = mesh
	return instance
