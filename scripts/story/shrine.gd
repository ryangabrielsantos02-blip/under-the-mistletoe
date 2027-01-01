class_name Shrine
extends Interactable
## Appears once the lights are out: what Santa worships. Drop the Yule Man model in "idol_model".

@export var idol_model: PackedScene


func _ready() -> void:
	super()
	prompt_text = "Look at the shrine"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.2, 0.6)
	shape.shape = box
	shape.position.y = 0.9
	add_child(shape)
	_box(Vector3(1.4, 0.5, 0.5), Vector3(0, 0.25, 0), Color(0.12, 0.08, 0.06))
	if idol_model != null:
		add_child(idol_model.instantiate())
		(get_child(get_child_count() - 1) as Node3D).position.y = 0.5
	else:
		_box(Vector3(0.25, 0.9, 0.2), Vector3(0, 0.95, 0), Color(0.03, 0.04, 0.04))
		_box(Vector3(0.18, 0.2, 0.18), Vector3(0, 1.5, 0), Color(0.5, 0.52, 0.5))
		for x: float in [-0.14, 0.14]:
			_box(Vector3(0.05, 0.4, 0.05), Vector3(x, 1.7, 0), Color(0.15, 0.12, 0.1))
	for x: float in [-0.5, 0.5]:
		_box(Vector3(0.08, 0.25, 0.08), Vector3(x, 0.62, 0.1), Color(0.8, 0.75, 0.6))
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 1.0, 0.5)
	glow.light_color = Color(1.0, 0.25, 0.1)
	glow.omni_range = 3.5
	add_child(glow)
	# One more photograph of the child for every night.
	for night in mini(Game.loop + 1, 8):
		var pos := Vector3(-0.56 + night * 0.16, 0.56 + (night % 2) * 0.03, 0.27)
		_box(Vector3(0.11, 0.14, 0.01), pos, Color(0.85, 0.83, 0.75))
		_box(Vector3(0.05, 0.07, 0.012), pos + Vector3(0, -0.01, 0.002), Color(0.15, 0.1, 0.08))
	interacted.connect(func() -> void:
		get_tree().call_group("dialogue", "say", "",
			"Candles. Your photograph. Scratched into the wood: BY NINE.", 4.0))
	Game.stage_changed.connect(_on_stage_changed)
	_on_stage_changed(Game.stage)


func _on_stage_changed(stage: int) -> void:
	visible = stage == Game.Stage.SEARCH or stage == Game.Stage.ENDING
	set_enabled(stage == Game.Stage.SEARCH)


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
