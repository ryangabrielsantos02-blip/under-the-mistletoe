extends Node3D
## Runs the rest of act 1: chores, the knock, the stranger at the door.

const STRANGER: String = "Stranger Santa"
const SANTA_MODEL: PackedScene = preload("res://assets/characters/SantaClaus_B.fbx")  # the stained one
const SANTA_SCALE: float = 1.2  # about 2.4 m, so he looms

@export var santa_model: PackedScene  # empty = SANTA_MODEL
@export var seconds_per_game_minute: float = 6.0
@export var latest_chore_time: int = 23 * 60 + 27  # the clock waits here until chores are done

@export_group("Sounds")
@export var knock_sound: AudioStream
@export var santa_voice_sound: AudioStream
@export var door_close_sound: AudioStream

var _santa: Node3D
var _answer: Interactable
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()
var _minute_timer: float = 0.0
var _visiting: bool = false
var _skeleton: Skeleton3D
var _anims: AnimationPlayer
var _grin: Node3D

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")
var _front_door: Door:
	get:
		return get_node_or_null("../../House/Doors/Door") as Door


func _ready() -> void:
	add_child(_audio)
	add_to_group("story_goal")
	Game.globe_found.connect(update_goal)
	_build_santa()
	_build_answer_door()
	Game.stage_changed.connect(_on_stage_changed)
	Game.task_completed.connect(func(_id: String) -> void: update_goal())


func _process(delta: float) -> void:
	if Game.stage != Game.Stage.CHORES or Game.clock_minutes >= latest_chore_time:
		return
	_minute_timer += delta
	if _minute_timer >= seconds_per_game_minute:
		_minute_timer = 0.0
		Game.advance_clock(1)


func _on_stage_changed(stage: int) -> void:
	_answer.set_enabled(stage == Game.Stage.DOORBELL)
	update_goal()
	if stage == Game.Stage.DOORBELL:
		_ring()
	elif stage == Game.Stage.SANTA:
		_visit()


func update_goal() -> void:
	var goal: String = ""
	if Game.stage == Game.Stage.CHORES:
		var chores: Dictionary = {"back_door": "Lock the back door (ground floor, far side)",
			"porch": "Turn off the porch light (by the front door)", "dishes": "Put away the dishes (kitchen counter)"}
		var lines: PackedStringArray = []
		for id: String in chores:
			if not id in Game.done_tasks:
				lines.append(chores[id])
		goal = "\n".join(lines)
	elif Game.stage == Game.Stage.DOORBELL:
		goal = "Answer the front door"
	elif Game.stage == Game.Stage.BLACKOUT:
		goal = "Try the phone\n[F] Flashlight"
	elif Game.stage == Game.Stage.SEARCH:
		goal = "Find the snow globe\nRed: the globe or a trap\nOthers: a clue"
		if Game.has_mistletoe:
			goal = "Go to the front door\n[Q] Hold up the globe"
		elif Game.globe_hint != "":
			goal = "Find the snow globe\n" + Game.globe_hint
	get_tree().call_group("hud_info", "set_goal", goal)


func _ring() -> void:
	Game.set_clock(23 * 60 + 28)
	await get_tree().create_timer(2.0, false).timeout
	var said: bool = false
	while Game.stage == Game.Stage.DOORBELL:
		_play(knock_sound if knock_sound != null else preload("res://assets/audio/sfx/doorbell.ogg"))
		await _dialogue.say("", "DING DONG.", 2.5)
		if not said and Game.stage == Game.Stage.DOORBELL:
			said = true
			await _dialogue.say("You", "Who's ringing at almost midnight? Probably some guy coming back from a party.", 4.0)
		await get_tree().create_timer(4.0, false).timeout


func _visit() -> void:
	if _visiting:
		return
	_visiting = true
	Game.set_clock(23 * 60 + 30)
	_player.frozen = true
	_player.global_position = Vector3(5.6, 0.05, -3.6)
	_player.rotation.y = PI  # face the front door
	(_player.get_node("Head") as Node3D).rotation.x = 0.0
	await _peek()

	if not Game.past_answers.is_empty():
		await _dialogue.say(STRANGER, "That makes %d nights." % (Game.loop + 1), 2.5)
	await _dialogue.say(STRANGER, "Ho... ho... ho. Almost midnight, isn't it? Cutting it close to see if you made the nice list...", 4.5)
	await _dialogue.say("You", "What the hell... Is this guy drunk?", 2.5)
	var first: int = await _dialogue.choose(STRANGER, "...",
		["Bro, it's almost 12. You got the wrong house. Leave.",
		"My parents aren't home. I'm not opening the door.", "(Stay silent)"])
	Game.santa_answer = ["no", "yes", "silent"][first]
	var replies: Array[String] = [
		"Wrong house? No, no... my list never gets the address wrong.",
		"Oh, I know they're not home. I watched their taillights fade down the road.",
		"Quiet type, huh? You don't need to talk. I already know everything about you.",
	]
	await _dialogue.say(STRANGER, replies[first], 4.0)
	await _dialogue.choose(STRANGER, "Tell me... have you been good this year? Good enough to stay out from under the mistletoe?",
		["I'm calling the cops right now.", "Get off my porch, man."])
	await _dialogue.say(STRANGER, "(His head tilts too far to one side.) Don't worry about the door. See you soon.", 4.0)

	# He steps back into the dark, then the door slams and locks itself.
	var step := create_tween()
	if _anims != null and _anims.has_animation("custom/run"):
		# He turns and sprints off.
		_santa.rotation.y = 0.0
		_grin.hide()
		_pose("run")
		step.tween_property(_santa, "position:z", _santa.position.z + 6.0, 1.3)
	else:
		step.tween_property(_santa, "position:z", _santa.position.z + 3.0, 2.0)
	await step.finished
	_santa.hide()
	_santa.rotation.y = PI
	_front_door.close_and_lock(0.15)
	_play(door_close_sound if door_close_sound != null else preload("res://assets/audio/sfx/door_close.ogg"))
	await get_tree().create_timer(1.5, false).timeout
	_player.frozen = false
	await _dialogue.say("You", "Okay, yeah, that guy was definitely tweaking... Let me check the windows just in case.", 4.0)
	# Act 2 starts from here.
	get_tree().call_group("hud_info", "set_goal", "Check the windows\n(End of Act 1)")


func _build_answer_door() -> void:
	_answer = Interactable.new()
	_answer.name = "AnswerDoor"
	_answer.prompt_text = "Answer the door"
	_answer.position = Vector3(5.63, 1.2, -2.3)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.15, 2.4, 0.1)
	shape.shape = box
	_answer.add_child(shape)
	add_child(_answer)
	_answer.set_enabled(false)
	_answer.interacted.connect(func() -> void: Game.set_stage(Game.Stage.SANTA))


func _build_santa() -> void:
	_santa = Node3D.new()
	var model := (santa_model if santa_model != null else SANTA_MODEL).instantiate() as Node3D
	model.scale = Vector3.ONE * SANTA_SCALE
	_santa.add_child(model)
	var skeletons: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons[0] as Skeleton3D
	_load_anims(model)
	_grin = _build_grin()
	_santa.add_child(_grin)
	add_child(_santa)
	_santa.position = Vector3(5.6, 0.0, -0.7)
	_santa.rotation.y = PI  # face into the house
	var porch_light := OmniLight3D.new()
	porch_light.position = Vector3(0.0, 2.2, 0.8)
	porch_light.light_energy = 0.4
	porch_light.light_color = Color(1.0, 0.75, 0.5)
	porch_light.omni_range = 3.0
	_santa.add_child(porch_light)
	_santa.hide()


## The cutscene: a peek through the crack, he yanks the door, then backs off grinning.
func _peek() -> void:
	var hinge: Vector3 = _front_door.global_position
	var along: Vector3 = _front_door.global_basis.x.normalized()
	var out := Vector3(0.0, 0.0, 1.0)  # from the house to the porch
	var at := func(side: float, depth: float, height: float) -> Vector3:
		return Vector3(hinge.x, height, hinge.z) + along * side + out * depth

	var player_camera: Camera3D = get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.fov = 60.0
	add_child(camera)
	camera.global_position = at.call(0.95, -0.5, 1.7)
	var look := func(target: Vector3) -> void: camera.look_at(target)
	look.call(at.call(1.15, 0.9, 0.4))
	camera.make_current()

	_santa.global_position = at.call(1.15, 0.9, 0.0)
	_grin.hide()
	_santa.show()
	_pose("idle")
	_front_door.open_to(35.0 * _front_door._side_of(_player.global_position), 1.5)
	_play(santa_voice_sound if santa_voice_sound != null else Synth.drone())

	# Pan slowly from his boots up to his face.
	var pan := create_tween()
	pan.tween_interval(1.2)
	pan.tween_method(look, at.call(1.15, 0.9, 0.4), at.call(1.15, 0.9, 2.15), 3.5).set_trans(Tween.TRANS_SINE)
	await pan.finished
	await get_tree().create_timer(1.0, false).timeout

	# He grabs the door.
	var grab := create_tween()
	grab.tween_property(_santa, "global_position", at.call(0.75, 0.75, 0.0), 0.25)
	_pose("grab")
	await grab.finished
	_front_door.open_away_from(_player.global_position)
	_play(preload("res://assets/audio/sfx/door_close.ogg"))
	var jolt := create_tween().set_parallel()
	jolt.tween_property(camera, "global_position", at.call(0.6, -1.5, 1.75), 0.2)
	jolt.tween_method(look, at.call(1.15, 0.9, 2.15), at.call(0.6, 0.75, 1.9), 0.2)
	await jolt.finished
	await get_tree().create_timer(0.8, false).timeout

	# He backs off, head tilting, grinning, while the camera creeps toward him.
	_pose("back")
	_grin.show()
	var retreat := create_tween().set_parallel()
	retreat.tween_property(_santa, "global_position", at.call(0.6, 1.7, 0.0), 2.5)
	retreat.tween_property(camera, "global_position", at.call(0.75, -0.6, 1.85), 3.5)
	retreat.tween_method(look, at.call(0.6, 0.75, 1.9), at.call(0.6, 1.7, 2.1), 3.5)
	await retreat.finished
	_pose("idle")
	await get_tree().create_timer(0.8, false).timeout

	player_camera.make_current()
	camera.queue_free()


## Animations you add as assets/characters/anims/idle.fbx, run.fbx, grab.fbx and back.fbx.
func _load_anims(model: Node3D) -> void:
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	_anims = players[0] as AnimationPlayer
	var library := AnimationLibrary.new()
	for anim_name: String in ["idle", "run", "grab", "back"]:
		var path: String = "res://assets/characters/anims/%s.fbx" % anim_name
		if not ResourceLoader.exists(path):
			continue
		var source: Node = (load(path) as PackedScene).instantiate()
		for other: AnimationPlayer in source.find_children("*", "AnimationPlayer", true, false):
			var names: PackedStringArray = other.get_animation_list()
			if not names.is_empty():
				var animation: Animation = other.get_animation(names[0]).duplicate()
				if anim_name != "grab":
					animation.loop_mode = Animation.LOOP_LINEAR
				_keep_in_place(animation)
				library.add_animation(anim_name, animation)
		source.free()
	_anims.add_animation_library("custom", library)


## Stops a clip from walking away from him: the hips keep their starting x and z.
func _keep_in_place(animation: Animation) -> void:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D \
				or not str(animation.track_get_path(track)).contains("Hips"):
			continue
		var first: Vector3 = animation.track_get_key_value(track, 0)
		for key in animation.track_get_key_count(track):
			var value: Vector3 = animation.track_get_key_value(track, key)
			animation.track_set_key_value(track, key, Vector3(first.x, value.y, first.z))


## Plays your animation if there is one, otherwise poses the arms and head in code.
func _pose(anim_name: String) -> void:
	if _anims != null and _anims.has_animation("custom/" + anim_name):
		_anims.play("custom/" + anim_name, 0.2)
		return
	if _skeleton == null:
		return
	if _anims != null:
		_anims.pause()  # or it would undo the pose
	for side: String in ["Left", "Right"]:
		var x: float = 1.0 if side == "Left" else -1.0  # he faces -Z, so flip
		var direction := Vector3(-0.15 * x, -1.0, 0.0)
		if anim_name == "grab" and side == "Right":
			direction = Vector3(0.1, -0.1, -1.0)  # reaching into the house
		_aim("mixamorig_%sArm" % side, "mixamorig_%sForeArm" % side, direction)
		_aim("mixamorig_%sForeArm" % side, "mixamorig_%sHand" % side, direction)
	var neck: float = 0.25 if anim_name == "back" else 0.0
	_aim("mixamorig_Neck", "mixamorig_Head", Vector3(neck, 1.0, 0.0))


## Turns a bone so that it points at its child along a direction in the world.
func _aim(bone_name: String, child_name: String, direction: Vector3) -> void:
	var bone: int = _skeleton.find_bone(bone_name)
	var child: int = _skeleton.find_bone(child_name)
	if bone < 0 or child < 0:
		return
	var pose: Transform3D = _skeleton.get_bone_global_pose(bone)
	var now: Vector3 = (_skeleton.get_bone_global_pose(child).origin - pose.origin).normalized()
	var wanted: Vector3 = (_skeleton.global_basis.inverse() * direction).normalized()
	var turned: Basis = Basis(Quaternion(now, wanted)) * pose.basis.orthonormalized()
	var parent: int = _skeleton.get_bone_parent(bone)
	if parent >= 0:
		turned = _skeleton.get_bone_global_pose(parent).basis.orthonormalized().inverse() * turned
	_skeleton.set_bone_pose_rotation(bone, turned.get_rotation_quaternion())


## Glowing eyes and a row of teeth, placed over the model's face.
func _build_grin() -> Node3D:
	var grin := Node3D.new()
	var spots: Array = []
	for x: float in [-0.04, 0.04]:
		spots.append([Vector3(x, 1.82, 0.14), Vector3(0.022, 0.012, 0.01), Color(1.0, 0.85, 0.2)])
	for i in range(-4, 5):
		var x: float = i * 0.014
		spots.append([Vector3(x, 1.70 + x * x * 6.0, 0.17), Vector3(0.011, 0.02, 0.01), Color(0.9, 0.9, 0.8)])
	for spot: Array in spots:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = spot[2]
		var mesh := BoxMesh.new()
		mesh.size = spot[1] * SANTA_SCALE
		mesh.material = material
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = spot[0] * SANTA_SCALE
		grin.add_child(instance)
	return grin


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()
