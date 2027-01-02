extends Node3D
## Sets up the imported house: solid collision, and the model's own doors
## turned into doors you can click.

## Floors and ground in the visible model, so nothing can be walked through.
const GROUND_NAMES: Array[String] = ["Floor", "Floor_01", "grass_soil*", "Sidewalk*", "AsphaltDamaged*"]
const DOOR_NAMES: Array[String] = ["Door", "Door_0*", "closet_door*"]


func _ready() -> void:
	for mesh: MeshInstance3D in $Colliders.find_children("*", "MeshInstance3D", true, false):
		mesh.create_trimesh_collision()
		mesh.visible = false
	for pattern in GROUND_NAMES:
		for mesh: MeshInstance3D in $House.find_children(pattern, "MeshInstance3D", true, false):
			mesh.create_trimesh_collision()
	_make_doors.call_deferred()


func _make_doors() -> void:
	var doors: Node3D = get_node("../Doors")
	for pattern in DOOR_NAMES:
		for mesh: MeshInstance3D in $House.find_children(pattern, "MeshInstance3D", true, false):
			_make_door(mesh, doors)


## The mesh's origin is its hinge, which is what Door expects.
func _make_door(mesh: MeshInstance3D, doors: Node3D) -> void:
	var box: AABB = mesh.global_transform * mesh.get_aabb()
	var hinge: Vector3 = mesh.global_position
	# Local +X must run from the hinge along the panel.
	var along: Vector3 = box.get_center() - hinge
	if box.size.x > box.size.z:
		along = Vector3(signf(along.x), 0.0, 0.0)
	else:
		along = Vector3(0.0, 0.0, signf(along.z))

	var door := Door.new()
	door.name = mesh.name
	door.transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), hinge)
	# Front and back doors stay locked; the story opens them.
	door.is_locked = mesh.name in ["Door", "Door_009"]
	doors.add_child(door)
	mesh.reparent(door)

	var local: AABB = door.global_transform.affine_inverse() * box
	var shape := CollisionShape3D.new()
	var panel := BoxShape3D.new()
	panel.size = local.size
	shape.shape = panel
	shape.position = local.get_center()
	door.add_child(shape)
