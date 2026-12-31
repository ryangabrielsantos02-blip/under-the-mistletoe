extends Interactable
## The phone. Dead once the power is cut; trying it starts the search.

@export var dead_line_sound: AudioStream


func _ready() -> void:
	super()
	prompt_text = "Call Mom and Dad"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 0.35, 0.4)
	shape.shape = box
	add_child(shape)
	_box(Vector3(0.6, 0.9, 0.4), Vector3(0, -0.55, 0), Color(0.3, 0.18, 0.1))
	_box(Vector3(0.3, 0.12, 0.2), Vector3(0, -0.04, 0), Color(0.6, 0.08, 0.06))
	Game.stage_changed.connect(func(stage: int) -> void: set_enabled(stage == Game.Stage.BLACKOUT))
	set_enabled(false)


func interact(player: Node3D) -> void:
	if not enabled:
		return
	super(player)
	set_enabled(false)
	if dead_line_sound != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = dead_line_sound
		add_child(audio)
		audio.play()
	var dialogue: Control = get_tree().get_first_node_in_group("dialogue")
	await dialogue.say("", "...Nothing. The line is dead.", 3.0)
	if Game.stage == Game.Stage.BLACKOUT:
		Game.set_stage(Game.Stage.SEARCH)
		dialogue.say("", "The clock has stopped.", 3.0)


func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	add_child(instance)
