extends Node3D
## Builds the chore objects in code. All positions are in the table below.
## Block shapes for now; the Christmas models replace them later.

const CHORES: Array[Dictionary] = [
	{"id": "table", "prompt": "Set the table", "pos": Vector3(2.0, 0.8, -4.0),
		"hit": Vector3(1.6, 0.2, 1.0)},
	{"id": "cookies", "prompt": "Put out cookies", "pos": Vector3(0.0, 0.7, 0.5),
		"hit": Vector3(0.6, 0.2, 0.6)},
	{"id": "mistletoe_1", "prompt": "Hang mistletoe", "pos": Vector3(-6.0, 2.1, 1.0),
		"hit": Vector3(0.5, 0.5, 0.5)},
	{"id": "mistletoe_2", "prompt": "Hang mistletoe", "pos": Vector3(-2.0, 2.1, -4.0),
		"hit": Vector3(0.5, 0.5, 0.5)},
	{"id": "mistletoe_3", "prompt": "Hang mistletoe", "pos": Vector3(6.0, 6.1, 2.0),
		"hit": Vector3(0.5, 0.5, 0.5)},
]

## offset = where the child's feet go while hidden, facing = which way they look.
const HIDES: Array[Dictionary] = [
	{"name": "Couch", "prompt": "Hide behind the couch", "pos": Vector3(1.8, 0.45, -1.3),
		"size": Vector3(1.8, 0.9, 0.7), "offset": Vector3(0, -0.95, -0.35), "facing": PI,
		"risk": 0.4, "color": Color(0.25, 0.3, 0.2)},
	{"name": "Closet", "prompt": "Hide in the closet", "pos": Vector3(-7.4, 5.1, -5.4),
		"size": Vector3(1.0, 2.2, 0.9), "offset": Vector3(0, -1.1, 0), "facing": -PI * 0.75,
		"risk": 0.2, "color": Color(0.3, 0.18, 0.1)},
	{"name": "Tub", "prompt": "Hide in the tub", "pos": Vector3(7.1, 0.3, 5.3),
		"size": Vector3(1.5, 0.6, 0.9), "offset": Vector3(0, -0.6, 0), "facing": PI / 4.0,
		"risk": 0.3, "color": Color(0.8, 0.82, 0.85)},
	{"name": "UpstairsTub", "prompt": "Hide in the tub", "pos": Vector3(1.0, 4.3, -5.4),
		"size": Vector3(1.5, 0.6, 0.9), "offset": Vector3(0, -0.6, 0), "facing": PI,
		"risk": 0.3, "color": Color(0.8, 0.82, 0.85)},
]


func _ready() -> void:
	for data in HIDES:
		_build_hide(data)
	for data in CHORES:
		var id: String = data["id"]
		# Each loop there is one sprig fewer.
		if id.begins_with("mistletoe") and id.trim_prefix("mistletoe_").to_int() > Game.required_mistletoe():
			continue
		_build(data)


func _build(data: Dictionary) -> void:
	var id: String = data["id"]
	var pos: Vector3 = data["pos"]
	var hit: Vector3 = data["hit"]

	var chore := Chore.new()
	chore.name = id
	chore.task_id = id
	chore.prompt_text = data["prompt"]
	chore.position = pos

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = hit
	shape.shape = box
	chore.add_child(shape)

	var result := Node3D.new()
	result.visible = id in Game.done_tasks
	chore.add_child(result)
	chore.result = result

	if id == "table":
		chore.add_child(_mesh(Vector3(1.6, 0.1, 1.0), Vector3.ZERO, Color(0.4, 0.25, 0.12)))
		chore.add_child(_mesh(Vector3(0.15, 0.75, 0.15), Vector3(0, -0.42, 0), Color(0.3, 0.18, 0.1)))
		for x: float in [-0.45, 0.45]:
			result.add_child(_mesh(Vector3(0.35, 0.03, 0.35), Vector3(x, 0.07, 0), Color.WHITE))
	elif id == "cookies":
		chore.add_child(_mesh(Vector3(0.6, 0.7, 0.6), Vector3(0, -0.35, 0), Color(0.3, 0.18, 0.1)))
		chore.add_child(_mesh(Vector3(0.4, 0.03, 0.4), Vector3(0, 0.02, 0), Color.WHITE))
		for x: float in [-0.1, 0.1]:
			result.add_child(_mesh(Vector3(0.14, 0.04, 0.14), Vector3(x, 0.06, 0), Color(0.7, 0.45, 0.2)))
	else:
		# A hook and string, so the empty spot can be found.
		var top: float = 3.8 - fmod(pos.y, 4.0)
		chore.add_child(_mesh(Vector3(0.02, top, 0.02), Vector3(0, top / 2.0, 0), Color(0.7, 0.1, 0.1)))
		result.add_child(_mesh(Vector3(0.3, 0.2, 0.3), Vector3.ZERO, Color(0.15, 0.55, 0.2)))
		result.add_child(_mesh(Vector3(0.08, 0.08, 0.08), Vector3(0, -0.14, 0), Color.WHITE))
	add_child(chore)


func _build_hide(data: Dictionary) -> void:
	var size: Vector3 = data["size"]
	var spot := HideSpot.new()
	spot.name = data["name"]
	spot.prompt_text = data["prompt"]
	spot.position = data["pos"]
	spot.hide_offset = data["offset"]
	spot.facing = data["facing"]
	spot.risk = data["risk"]
	spot.add_child(_shape(size))
	spot.add_child(_mesh(size, Vector3.ZERO, data["color"]))
	# A slightly smaller solid body so the child cannot walk through it.
	var solid := StaticBody3D.new()
	solid.add_child(_shape(size - Vector3.ONE * 0.1))
	spot.add_child(solid)
	add_child(spot)


func _shape(size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	return shape


func _mesh(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	return instance
