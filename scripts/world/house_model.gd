extends Node3D
## Gives the collider model solid trimesh collision and hides it.

func _ready() -> void:
	for mesh: MeshInstance3D in $Colliders.find_children("*", "MeshInstance3D", true, false):
		mesh.create_trimesh_collision()
		mesh.visible = false
