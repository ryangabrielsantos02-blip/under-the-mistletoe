extends ColorRect
## "He found you." Covers the screen until the child tries again.

@export var sting_sound: AudioStream  # empty = a built-in one

var _button: Button = Button.new()


func _ready() -> void:
	add_to_group("end_screen")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0, 0, 0, 0.92)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var label := Label.new()
	label.text = "He found you."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	_button.text = "Try again"
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(Game.try_again)
	column.add_child(_button)
	hide()
	Game.caught.connect(_on_caught)


## The ticking stops, his face is right there, "Again", and the clock runs back.
func _on_caught() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var face: Node3D = _face()
	camera.add_child(face)
	face.position = Vector3(0, -0.02, -0.7)
	create_tween().tween_property(face, "position:z", -0.36, 0.12)
	var audio := AudioStreamPlayer.new()
	audio.stream = sting_sound if sting_sound != null else Synth.sting()
	add_child(audio)
	audio.play()
	get_tree().call_group("dialogue", "say", "Santa", "Again.", 2.4)
	await get_tree().create_timer(1.4, false).timeout
	face.queue_free()
	var from: float = Game.clock_minutes
	var rewind := create_tween()
	rewind.tween_method(func(minutes: float) -> void:
		get_tree().call_group("hud_info", "show_time", int(minutes)),
		from, float(Game.START_MINUTES), 1.2)
	await rewind.finished
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_button.grab_focus()


## Placeholder face, drawn over everything. Later parts draw on top of earlier ones.
func _face() -> Node3D:
	var face := Node3D.new()
	var parts: Array = [
		[Vector3(0.34, 0.4, 0.01), Vector3(0, 0, 0), Color(0.55, 0.42, 0.36)],
		[Vector3(0.38, 0.14, 0.01), Vector3(0, 0.22, 0), Color(0.5, 0.03, 0.03)],
		[Vector3(0.36, 0.17, 0.01), Vector3(0, -0.17, 0), Color(0.75, 0.75, 0.72)],
		[Vector3(0.09, 0.055, 0.01), Vector3(-0.08, 0.06, 0), Color(0.02, 0.02, 0.02)],
		[Vector3(0.09, 0.055, 0.01), Vector3(0.08, 0.06, 0), Color(0.02, 0.02, 0.02)],
		[Vector3(0.018, 0.018, 0.01), Vector3(-0.08, 0.06, 0), Color.WHITE],
		[Vector3(0.018, 0.018, 0.01), Vector3(0.08, 0.06, 0), Color.WHITE],
		[Vector3(0.16, 0.03, 0.01), Vector3(0, -0.11, 0), Color(0.05, 0.0, 0.0)],
	]
	for i in parts.size():
		var mesh := BoxMesh.new()
		mesh.size = parts[i][0]
		var material := StandardMaterial3D.new()
		material.albedo_color = parts[i][2]
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		material.render_priority = 10 + i
		mesh.material = material
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = parts[i][1]
		face.add_child(instance)
	return face
