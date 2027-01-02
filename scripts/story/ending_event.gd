extends Node3D
## Holding up the snow globe at the front door ends the night: he is arrested, and then...

const DOOR_POSITION := Vector3(-18.0, 0.0, 3.0)

@export var use_range: float = 9.0
@export var door_range: float = 5.0

@export_group("Sounds")
@export var flash_sound: AudioStream
@export var siren_sound: AudioStream
@export var radio_sound: AudioStream
@export var ending_music: AudioStream

var _globe: Node3D
var _flash: ColorRect
var _panel: ColorRect
var _result: Label
var _button: Button
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()
var _done: bool = false

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")
@onready var _yule: Node3D = get_node("../../Santa")
var _front_door: Door:
	get:
		return get_node_or_null("../../House/Doors/Door") as Door


func _ready() -> void:
	add_child(_audio)
	_build_screen()
	Game.globe_found.connect(_on_globe_found)
	Game.stage_changed.connect(func(stage: int) -> void:
		if stage == Game.Stage.ENDING:
			_run())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("use_item") or _done or _player.frozen or _player.is_hidden:
		return
	if Game.stage != Game.Stage.SEARCH or not Game.has_mistletoe:
		return
	if _player.global_position.distance_to(DOOR_POSITION) > door_range:
		_dialogue.say("", "Not here. The front door.", 2.0)
	elif not _yule.visible or not _yule._is_seen() \
			or _yule.global_position.distance_to(_player.global_position) > use_range:
		_dialogue.say("", "Wait until he is close enough to see it.", 2.0)
	else:
		Game.set_stage(Game.Stage.ENDING)


## Debug builds: G gives the globe during the search.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key != null and key.pressed and not key.echo \
			and key.keycode == KEY_G and Game.stage == Game.Stage.SEARCH:
		Game.take_globe()


func _on_globe_found() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	_globe = Node3D.new()
	_globe.position = Vector3(-0.22, -0.18, -0.45)
	camera.add_child(_globe)
	var glass := SphereMesh.new()
	glass.radius = 0.07
	glass.height = 0.14
	_add_mesh(glass, Vector3.ZERO, Color(0.7, 0.85, 1.0, 0.45))
	var leaf := BoxMesh.new()
	leaf.size = Vector3(0.05, 0.04, 0.05)
	_add_mesh(leaf, Vector3.ZERO, Color(0.15, 0.6, 0.2))
	var base := BoxMesh.new()
	base.size = Vector3(0.11, 0.04, 0.11)
	_add_mesh(base, Vector3(0, -0.08, 0), Color(0.35, 0.18, 0.1))


func _run() -> void:
	if _done:
		return
	_done = true
	_player.frozen = true
	if Game.secret_ending:
		await _run_secret()
	else:
		await _run_arrest()
	var title: String = "He left quietly." if Game.secret_ending else "You made it."
	_result.text = "9:00\n%s\nNights: %d" % [title, Game.loop + 1]
	_panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_button.grab_focus()


## He cannot touch the globe, the clock strikes nine, the police take him. Or do they?
func _run_arrest() -> void:
	await _dialogue.say("Santa", "No... not that. Take it away.", 3.0)
	await _dialogue.say("Santa", "One more minute. Please. He is waiting.", 3.0)
	Game.strike_nine()
	_play(flash_sound)
	await _dialogue.say("Santa", "...Nine.", 2.5)
	_play(siren_sound)
	_police_lights()
	await _wait(2.0)
	_front_door.is_locked = false
	_front_door.open_to(-95.0, 0.5)
	_flash.color.a = 1.0
	create_tween().tween_property(_flash, "color:a", 0.0, 1.0)
	_yule.visible = false  # dragged away in the light
	await _dialogue.say("Officer", "Down! Get on the floor! Hands where I can see them!", 3.0)
	_play(ending_music)
	await _dialogue.say("Mom", "The neighbors saw a stranger and called. We're here now.", 3.5)
	await _dialogue.say("Officer", "He's in the car. You're safe.", 3.0)
	await _wait(2.5)
	_play(radio_sound)
	await _dialogue.say("Radio", "...Unit two, where is he? The back seat is empty.", 4.0)
	_leave_hat(_player.global_position - _player.global_basis.z * 1.2)
	await _dialogue.say("", "On the floor, there is a Santa hat.", 3.5)


func _run_secret() -> void:
	_dialogue.say("", "He nods, and walks away into the snow. The clock strikes nine.", 3.0)
	Game.strike_nine()
	await _wait(5.0)
	_front_door.is_locked = false
	_front_door.open_to(-95.0, 1.5)
	await _wait(1.5)
	_play(ending_music)
	await _dialogue.say("Mom", "We're home! Why is it so dark in here?", 3.0)
	await _dialogue.say("Dad", "Nine o'clock on the dot. Did anyone come by?", 3.0)
	await _dialogue.say("", "Out on the step, there is a sprig of mistletoe.", 3.5)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _leave_hat(spot: Vector3) -> void:
	var hat := Node3D.new()
	hat.position = spot
	add_child(hat)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.18
	cone.height = 0.35
	hat.add_child(_mesh(cone, Vector3(0, 0.2, 0), Color(0.75, 0.05, 0.05)))
	var trim := CylinderMesh.new()
	trim.top_radius = 0.2
	trim.bottom_radius = 0.2
	trim.height = 0.06
	hat.add_child(_mesh(trim, Vector3(0, 0.03, 0), Color.WHITE))


## Red and blue, taking turns, outside and down the hall.
func _police_lights() -> void:
	var lamps: Array[OmniLight3D] = []
	for data: Array in [[Color(1.0, 0.05, 0.05), -19.5], [Color(0.1, 0.2, 1.0), -16.0]]:
		var lamp := OmniLight3D.new()
		lamp.light_color = data[0]
		lamp.light_energy = 4.0
		lamp.omni_range = 9.0
		lamp.position = Vector3(data[1], 2.0, 3.0)
		add_child(lamp)
		lamps.append(lamp)
	var blink := create_tween().set_loops()
	blink.tween_callback(func() -> void: lamps[0].show(); lamps[1].hide()).set_delay(0.25)
	blink.tween_callback(func() -> void: lamps[0].hide(); lamps[1].show()).set_delay(0.25)


func _add_mesh(mesh: PrimitiveMesh, pos: Vector3, color: Color) -> void:
	var instance := _mesh(mesh, pos, color)
	var material := mesh.material as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_globe.add_child(instance)


func _mesh(mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	return instance


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_flash)
	_panel = ColorRect.new()
	_panel.add_to_group("end_screen")
	_panel.color = Color(0, 0, 0, 0.9)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.hide()
	layer.add_child(_panel)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(column)
	_result = Label.new()
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result)
	_button = Button.new()
	_button.text = "Play again"
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(func() -> void:
		Game.new_run()
		get_tree().reload_current_scene())
	column.add_child(_button)


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()
