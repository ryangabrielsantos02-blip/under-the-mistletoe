extends Node3D
## Runs the rest of act 1: chores, the knock, the stranger at the door.

const STRANGER: String = "Stranger Santa"

@export var santa_model: PackedScene  # leave empty for the red placeholder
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
	_santa.show()
	_front_door.open_away_from(_player.global_position)
	_play(santa_voice_sound if santa_voice_sound != null else Synth.drone())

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
	step.tween_property(_santa, "position:z", _santa.position.z + 3.0, 2.0)
	await step.finished
	_santa.hide()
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
	if santa_model != null:
		_santa = santa_model.instantiate() as Node3D
	else:
		_santa = Node3D.new()
		_santa.add_child(_part(Vector3(0.8, 1.4, 0.6), 0.7, Color(0.55, 0.05, 0.05)))
		_santa.add_child(_part(Vector3(0.45, 0.45, 0.45), 1.65, Color(0.7, 0.55, 0.45)))
		_santa.add_child(_part(Vector3(0.5, 0.3, 0.5), 2.0, Color(0.55, 0.05, 0.05)))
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


func _part(size: Vector3, height: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position.y = height
	return instance


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()
