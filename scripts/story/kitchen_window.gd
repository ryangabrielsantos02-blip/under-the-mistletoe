extends Node3D
## A sash window the house model lacks. Local +Z faces into the room.

var _sash := Node3D.new()
var _snow := CPUParticles3D.new()
var _wind := AudioStreamPlayer3D.new()
var _curtains: Array[MeshInstance3D] = []
var _open: bool = false
var _time: float = 0.0


func _ready() -> void:
	var wood := _material(Color(0.8, 0.77, 0.7))
	var night := _material(Color(0.01, 0.015, 0.035), true)
	var glass := _material(Color(0.2, 0.3, 0.45, 0.55), true)
	_box(Vector3(0, 0, 0.01), Vector3(1.3, 1.3, 0.02), night, self)
	for x: float in [-0.7, 0.7]:
		_box(Vector3(x, 0, 0.06), Vector3(0.12, 1.5, 0.1), wood, self)
	for y: float in [-0.7, 0.7]:
		_box(Vector3(0, y, 0.06), Vector3(1.5, 0.12, 0.14), wood, self)
	# The moving half: glass in the lower part with its bars.
	add_child(_sash)
	_box(Vector3(0, -0.32, 0.05), Vector3(1.28, 0.64, 0.02), glass, _sash)
	for y: float in [-0.62, 0.0]:
		_box(Vector3(0, y, 0.07), Vector3(1.28, 0.08, 0.05), wood, _sash)
	_box(Vector3(0, -0.31, 0.07), Vector3(0.05, 0.62, 0.04), wood, _sash)
	_box(Vector3(0, 0.33, 0.04), Vector3(1.28, 0.62, 0.02), glass, self)  # upper pane
	var cloth := _material(Color(0.55, 0.08, 0.08))
	for x: float in [-0.68, 0.68]:
		_curtains.append(_box(Vector3(x, 0.02, 0.16), Vector3(0.24, 1.45, 0.04), cloth, self))

	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * 0.025
	flake.material = _material(Color(0.95, 0.97, 1.0), true)
	_snow.mesh = flake
	_snow.amount = 90
	_snow.lifetime = 2.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(0.6, 0.3, 0.02)
	_snow.position = Vector3(0, -0.3, 0.1)
	_snow.direction = Vector3(0, 0, 1)
	_snow.spread = 25.0
	_snow.initial_velocity_min = 0.6
	_snow.initial_velocity_max = 1.6
	_snow.gravity = Vector3(0, -0.5, 0)
	_snow.emitting = false
	add_child(_snow)
	_wind.stream = Synth.wind()
	_wind.unit_size = 5.0
	add_child(_wind)


func set_open(open: bool) -> void:
	_open = open
	_snow.emitting = open
	create_tween().tween_property(_sash, "position:y", 0.62 if open else 0.0, 0.15 if open else 0.6)
	if open:
		_wind.play()
	else:
		_wind.stop()


func _process(delta: float) -> void:
	_time += delta
	for i in _curtains.size():
		var swing: float = 0.25 + 0.15 * sin(_time * 5.0 + i * 2.0) if _open else 0.0
		_curtains[i].rotation.x = -swing


func _box(at: Vector3, size: Vector3, material: Material, parent: Node3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _material(color: Color, unlit: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unlit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
