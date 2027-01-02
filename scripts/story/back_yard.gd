extends Node3D
## Act 3, first half: the back door taps in the wind, the glass breaks, and you
## go outside to find a cat. He comes in behind you.

@export_group("Sounds")
@export var wind_sound: AudioStream  # set it to loop in the Import tab
@export var door_tap_sound: AudioStream
@export var glass_break_sound: AudioStream
@export var cat_sound: AudioStream

# The sliding back door. Its right-hand panel is the one that breaks.
const DOOR_LEFT: float = 10.15
const DOOR_MIDDLE: float = 11.62
const DOOR_RIGHT: float = 13.1
const DOOR_Z: float = -17.55
const CAT_SPOT := Vector3(9.2, 0.0, -20.3)
const PANEL: String = "garden_gate_01"

var done: bool = false
var running: bool = false

var _blocker_right: CollisionShape3D
var _wind: AudioStreamPlayer = AudioStreamPlayer.new()
var _rock_at := Vector3(11.9, 0.08, -16.6)

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")


func _ready() -> void:
	add_child(_wind)
	_wind.volume_db = -6.0
	# The model's doorway has no collision of its own.
	_blocker(DOOR_LEFT, DOOR_MIDDLE)
	_blocker_right = _blocker(DOOR_MIDDLE, DOOR_RIGHT)


func play() -> void:
	running = true
	await _run()
	_wind.stop()
	running = false


func _run() -> void:
	# The wind, and the door tapping in it.
	_wind.stream = wind_sound if wind_sound != null else Synth.wind()
	_wind.play()
	_goal("It's pitch black. ([F] flashlight)")
	await _wait(2.5)
	_goal("Something is tapping downstairs, at the back of the house.")
	var taps: int = 0
	while _on() and not (taps >= 3 and _in_kitchen()):
		_sound_at(door_tap_sound, Synth.tap(), Vector3(12.3, 1.4, DOOR_Z))
		taps += 1
		await _wait(randf_range(0.9, 2.1))
	if not _on():
		return

	# The glass goes.
	_sound_at(glass_break_sound, _glass(), Vector3(12.3, 1.4, DOOR_Z))
	_break_door()
	await _dialogue.say("You", "What was that? The back door?", 2.5)
	_goal("The glass is broken. I should look outside.")
	var peek := _use("Peek outside", Vector3(12.35, 1.5, -17.4), Vector3(1.4, 2.6, 0.08))
	var cat := _cat()
	await peek.interacted
	peek.queue_free()
	await _peek(cat)
	if not _on():
		return
	_blocker_right.set_deferred("disabled", true)
	_goal("Something moved out there. I have to check the yard.")

	# Outside the wind stops dead.
	while _on() and _player.global_position.z > DOOR_Z - 0.5:
		await get_tree().physics_frame
	create_tween().tween_property(_wind, "volume_db", -60.0, 1.5)
	while _on() and _player.global_position.distance_to(CAT_SPOT) > 3.2:
		await get_tree().physics_frame
	if not _on():
		return
	_sound_at(cat_sound, _meow(), CAT_SPOT + Vector3.UP * 0.4)
	cat.rotation.y = PI / 2.0
	var bolt := create_tween()
	bolt.tween_property(cat, "position", CAT_SPOT + Vector3(-7.0, 0.0, -2.0), 0.8)
	bolt.tween_callback(cat.queue_free)
	# While you watch it go, the prints appear behind you.
	_prints([Vector3(14.0, 0, -22.0), Vector3(13.4, 0, -20.8), Vector3(12.9, 0, -19.7),
		Vector3(12.5, 0, -18.7), Vector3(12.35, 0, -17.9)])
	await _dialogue.say("You", "Just a stupid cat.", 2.5)
	_goal("I should get back inside.")

	while _on() and _player.global_position.distance_to(Vector3(12.4, 0.0, -19.3)) > 2.0:
		await get_tree().physics_frame
	if not _on():
		return
	_prints([Vector3(12.3, 0, -16.9), Vector3(11.2, 0, -16.1), Vector3(10.55, 0, -15.0),
		Vector3(10.55, 0, -13.5), Vector3(10.55, 0, -12.0), Vector3(10.6, 0, -10.6),
		Vector3(10.5, 0, -9.4), Vector3(9.8, 0, -8.6)])
	await _dialogue.say("You", "Those weren't there. Going in... and none coming out.", 3.5)

	# The rock, on the wrong side of the glass.
	_goal("There's something lying just inside the door.")
	var rock := _use("Pick up the rock", _rock_at + Vector3.UP * 0.2, Vector3(0.7, 0.5, 0.7))
	await rock.interacted
	rock.queue_free()
	await _dialogue.say("You", "A rock. On the inside. A cat didn't throw that.", 3.5)
	done = _on()


## The story can be jumped with the debug keys, so every wait checks this.
func _on() -> bool:
	return Game.stage == Game.Stage.BLACKOUT


func _in_kitchen() -> bool:
	var here: Vector3 = _player.global_position
	return here.y < 2.0 and here.z < -11.5


func _break_door() -> void:
	var panel := get_node("../../../House/Model/House").find_child(PANEL, true, false) as Node3D
	if panel != null:
		panel.hide()
	var glass := _material(Color(0.7, 0.85, 0.95), 0.25)
	for i in 28:
		var shard := _box(Vector3(randf_range(11.5, 13.1), 0.012, randf_range(-17.4, -16.5)),
			Vector3(randf_range(0.05, 0.2), 0.008, randf_range(0.03, 0.12)), glass)
		shard.rotation.y = randf() * TAU
	var rock := _box(_rock_at, Vector3(0.22, 0.15, 0.18), _material(Color(0.25, 0.24, 0.23)))
	rock.rotation = Vector3(0.3, 0.7, 0.2)


func _peek(cat: Node3D) -> void:
	_player.frozen = true
	_goal("")
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(12.3, 1.7, -17.45)
	camera.look_at(Vector3(10.0, 0.5, -20.3))
	camera.fov = 60.0
	camera.make_current()
	# Something low moves, and stops.
	cat.position = CAT_SPOT + Vector3(1.4, 0.0, 0.3)
	await _wait(1.2)
	create_tween().tween_property(cat, "position", CAT_SPOT, 0.7)
	await _wait(1.8)
	_player.get_node("Head/Camera3D").make_current()
	camera.queue_free()
	_player.frozen = false
	_dialogue.say("You", "Something's out there.", 2.0)


func _cat() -> Node3D:
	var cat := Node3D.new()
	add_child(cat)
	var fur := _material(Color(0.03, 0.03, 0.035))
	_box(Vector3(0, 0.22, 0), Vector3(0.22, 0.22, 0.48), fur, cat)
	_box(Vector3(0, 0.38, 0.28), Vector3(0.2, 0.18, 0.16), fur, cat)
	var tail := _box(Vector3(0, 0.4, -0.3), Vector3(0.05, 0.36, 0.05), fur, cat)
	tail.rotation.x = -0.6
	var eye := _material(Color(0.8, 1.0, 0.3))
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.05, 0.4, 0.365), Vector3(0.028, 0.022, 0.01), eye, cat)
		_box(Vector3(side * 0.06, 0.5, 0.28), Vector3(0.05, 0.07, 0.03), fur, cat)
	cat.position = CAT_SPOT
	return cat


## Big boot prints along a path, pointing the way he walked.
func _prints(path: Array) -> void:
	var wet := _material(Color(0.07, 0.05, 0.04))
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var left: bool = false
	for i in path.size() - 1:
		var from: Vector3 = path[i]
		var along: Vector3 = (path[i + 1] - from).normalized()
		var steps: int = maxi(int(from.distance_to(path[i + 1]) / 0.55), 1)
		for step in steps:
			left = not left
			var at: Vector3 = from.lerp(path[i + 1], step / float(steps))
			at += along.cross(Vector3.UP) * (0.14 if left else -0.14)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(at.x, 1.0, at.z), Vector3(at.x, -2.0, at.z), 1, [_player.get_rid()]))
			at.y = (hit["position"].y if not hit.is_empty() and hit["position"].y < 0.3 else 0.0) + 0.012
			var print_mesh := _box(at, Vector3(0.17, 0.006, 0.38), wet)
			print_mesh.rotation.y = atan2(along.x, along.z)


func _blocker(from_x: float, to_x: float) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(to_x - from_x, 3.4, 0.1)
	shape.shape = box
	body.position = Vector3((from_x + to_x) / 2.0, 1.7, DOOR_Z)
	body.add_child(shape)
	add_child(body)
	return shape


func _use(prompt: String, at: Vector3, size: Vector3) -> Interactable:
	var thing := Interactable.new()
	thing.prompt_text = prompt
	thing.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	thing.add_child(shape)
	add_child(thing)
	return thing


func _box(at: Vector3, size: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	return instance


func _material(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 1.0 if alpha >= 1.0 else 0.5)
	if alpha < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.05
	return material


## Stand-in: a crash followed by bright, scattered tinkles.
func _glass() -> AudioStreamWAV:
	return Synth._make(0.9, func(t: float) -> float:
		var crash: float = randf_range(-1.0, 1.0) * exp(-t * 14.0)
		var bit: float = fmod(t, 0.07)
		return crash + sin(TAU * (2600.0 + 900.0 * sin(t * 37.0)) * bit) * 0.3 * exp(-bit * 70.0) * exp(-t * 4.0))


## Stand-in meow: one rising and falling note.
func _meow() -> AudioStreamWAV:
	return Synth._make(0.6, func(t: float) -> float:
		var wave: float = sin(TAU * (520.0 * t + 260.0 * sin(PI * t / 0.6) * 0.19))
		return (wave + 0.35 * signf(wave)) * 0.25 * sin(PI * t / 0.6))


func _sound_at(stream: AudioStream, stand_in: AudioStream, at: Vector3) -> void:
	var audio := AudioStreamPlayer3D.new()
	audio.stream = stream if stream != null else stand_in
	audio.unit_size = 8.0
	audio.position = at
	audio.finished.connect(audio.queue_free)
	add_child(audio)
	audio.play()


func _goal(text: String) -> void:
	get_tree().call_group("hud_info", "set_goal", text)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
