extends Node3D
## The power-cut trip: the back door taps in the wind, the glass breaks, and you
## see him out in the yard. His prints lead to the wall below an upstairs window.

@export_group("Sounds")
@export var wind_sound: AudioStream  # set it to loop in the Import tab
@export var door_tap_sound: AudioStream
@export var glass_break_sound: AudioStream

# The sliding back door. Its right-hand panel is the one that breaks.
const DOOR_LEFT: float = 10.15
const DOOR_MIDDLE: float = 11.62
const DOOR_RIGHT: float = 13.1
const DOOR_Z: float = -17.55
const HIS_SPOT := Vector3(9.4, 0.0, -20.6)
const TRAIL_END := Vector3(6.0, 0.0, -18.4)
const SANTA: PackedScene = preload("res://assets/characters/SantaClaus_B.fbx")
const ANIMS := preload("res://scripts/story/santa_anims.gd")
const PANEL: String = "garden_gate_01"

var done: bool = false
var _stage: int = -1  # the story stage it was started in
var running: bool = false

var _blocker_right: CollisionShape3D
var _wind: AudioStreamPlayer = AudioStreamPlayer.new()
var _snow := CPUParticles3D.new()
var _shut_at: Vector3 = Vector3.INF  # where the sliding panel sits when closed

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")


func _ready() -> void:
	add_child(_wind)
	_wind.volume_db = -6.0
	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * 0.03
	flake.material = _material(Color(0.95, 0.97, 1.0))
	_snow.mesh = flake
	_snow.amount = 120
	_snow.lifetime = 2.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(0.65, 1.2, 0.05)
	_snow.position = Vector3(12.35, 1.5, DOOR_Z + 0.15)
	_snow.direction = Vector3(0, 0, 1)
	_snow.spread = 25.0
	_snow.initial_velocity_min = 0.5
	_snow.initial_velocity_max = 1.5
	_snow.gravity = Vector3(0, -0.6, 0)
	_snow.emitting = false
	add_child(_snow)
	# The model's doorway has no collision of its own.
	_blocker(DOOR_LEFT, DOOR_MIDDLE)
	_blocker_right = _blocker(DOOR_MIDDLE, DOOR_RIGHT)


## The right-hand panel slides behind the left one, letting the wind and snow in.
func slide_door(open: bool) -> void:
	_snow.emitting = open
	if open:
		_wind.stream = wind_sound if wind_sound != null else Synth.wind()
		_wind.play()
	else:
		_wind.stop()
	var panel := get_node("../../../House/Model/House").find_child(PANEL, true, false) as Node3D
	if panel == null:
		return
	if _shut_at == Vector3.INF:
		_shut_at = panel.global_position
	var target: Vector3 = _shut_at + (Vector3(-1.35, 0.0, 0.07) if open else Vector3.ZERO)
	create_tween().tween_property(panel, "global_position", target, 0.25 if open else 0.8)


func play() -> void:
	running = true
	_stage = Game.stage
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
	# His prints are already out there before you ever look.
	_prints([HIS_SPOT + Vector3(0, 0, 0.3), Vector3(8.2, 0, -20.2), Vector3(6.9, 0, -19.4), TRAIL_END])
	var him := _figure()
	var peek := _use("Peek outside", Vector3(12.35, 1.5, -17.4), Vector3(1.4, 2.6, 0.08))
	await peek.interacted
	peek.queue_free()
	await _peek(him)
	if not _on():
		return
	_blocker_right.set_deferred("disabled", true)
	_goal("He was right there. I have to see if he's gone.")

	# Outside the wind stops dead.
	while _on() and _player.global_position.z > DOOR_Z - 0.5:
		await get_tree().physics_frame
	create_tween().tween_property(_wind, "volume_db", -60.0, 1.5)
	_goal("Boot prints in the snow. Where did he go?")

	var present := _use("Open the present", TRAIL_END + Vector3.UP * 0.3, Vector3(0.7, 0.7, 0.7))
	_box(TRAIL_END + Vector3.UP * 0.2, Vector3(0.45, 0.4, 0.45), _material(Color(0.6, 0.05, 0.05)))
	_box(TRAIL_END + Vector3.UP * 0.41, Vector3(0.47, 0.03, 0.09), _material(Color(0.9, 0.75, 0.2)))
	await present.interacted
	present.queue_free()
	await _dialogue.say("You", "A photo of me. Asleep. Taken tonight.", 3.5)
	await _dialogue.say("You", "The prints stop at the wall... right under an upstairs window.", 3.5)
	_sound_at(null, Synth.slam(), TRAIL_END + Vector3.UP * 5.0)
	await _dialogue.say("You", "That was the window. He's inside.", 3.0)
	done = _on()


## The story can be jumped with the debug keys, so every wait checks this.
func _on() -> bool:
	return Game.stage == _stage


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


## A look through the glass: he is standing there, and then he is not.
func _peek(him: Node3D) -> void:
	_player.frozen = true
	_goal("")
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(12.3, 1.7, -17.45)
	camera.look_at(HIS_SPOT + Vector3.UP * 1.4)
	camera.fov = 60.0
	camera.make_current()
	him.show()
	await _wait(1.0)
	create_tween().tween_property(camera, "fov", 32.0, 3.0).set_trans(Tween.TRANS_SINE)  # lean closer
	_sound_at(null, Synth.drone(), HIS_SPOT)
	await _wait(3.4)
	him.hide()
	await _wait(1.0)
	_player.get_node("Head/Camera3D").make_current()
	camera.queue_free()
	_player.frozen = false
	await _dialogue.say("You", "Someone was standing in the yard. Looking right at me.", 3.0)
	him.queue_free()


## The stained Santa, out in the dark with a faint cold light on him.
func _figure() -> Node3D:
	var him := Node3D.new()
	add_child(him)
	him.position = HIS_SPOT
	var model := SANTA.instantiate() as Node3D
	model.scale = Vector3.ONE * 1.2
	him.add_child(model)
	var anims: AnimationPlayer = ANIMS.load_onto(model, ["idle"])
	if anims.has_animation("custom/idle"):
		anims.play("custom/idle")
	var light := OmniLight3D.new()
	light.position = Vector3(0.6, 2.4, 1.2)
	light.light_color = Color(0.5, 0.65, 1.0)
	light.omni_range = 4.0
	him.add_child(light)
	him.hide()
	return him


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
