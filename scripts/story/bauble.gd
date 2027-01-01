class_name Bauble
extends Interactable
## A glass ornament on the floor. Carry one at a time, right click to throw.


func _ready() -> void:
	super()
	prompt_text = "Take the bauble"
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.75, 0.2)
	material.emission_enabled = true
	material.emission = Color(0.25, 0.2, 0.05)
	mesh.material = material
	instance.mesh = mesh
	add_child(instance)
	Game.stage_changed.connect(func(stage: int) -> void: set_enabled(visible and stage == Game.Stage.SEARCH))
	set_enabled(Game.stage == Game.Stage.SEARCH)


func interact(player: Node3D) -> void:
	if not enabled:
		return
	var thrower: Node = player.get_node("Head/Camera3D/Thrower")
	if thrower.holding:
		get_tree().call_group("dialogue", "say", "", "Your hand is full.", 1.5)
		return
	super(player)
	thrower.take()
	hide()
	set_enabled(false)
