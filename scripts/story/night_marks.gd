extends Node3D
## From the second night the house keeps count: tallies on your wall, and things not where you left them.


func _ready() -> void:
	if Game.loop <= 0:
		return
	var nights: int = Game.loop + 1
	var tally := Label3D.new()
	var marks: String = "||||  ".repeat(floori(nights / 5.0)) + "|".repeat(nights % 5)
	tally.text = marks
	tally.font_size = 96
	tally.modulate = Color(0.08, 0.02, 0.02)
	tally.outline_size = 0
	tally.position = Vector3(6.12, 5.5, -5.0)
	tally.rotation.y = PI / 2.0
	add_child(tally)
	# A bauble you never put there, on your bed.
	var bauble := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.6, 0.05, 0.05)
	mesh.material = material
	bauble.mesh = mesh
	bauble.position = Vector3(10.7, 4.62, -3.8)
	add_child(bauble)
	# And your door, which was shut.
	var door := get_node_or_null("../../House/Doors/Door_006") as Door
	if door != null:
		door.open_to.call_deferred(40.0, 4.0)
