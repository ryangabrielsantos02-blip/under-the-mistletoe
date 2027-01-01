extends Node3D
## Runs the first act: parents leave, chores, doorbell, the stranger at the door.

const STRANGER: String = "Stranger"

@export var santa_model: PackedScene  # leave empty for the red placeholder
@export var seconds_per_game_minute: float = 6.0
@export var latest_chore_time: int = 20 * 60 + 15  # the clock waits here until chores are done

@export_group("Sounds")
@export var doorbell_sound: AudioStream
@export var car_leaving_sound: AudioStream
@export var santa_voice_sound: AudioStream
@export var door_close_sound: AudioStream

var _santa: Node3D
var _answer: Interactable
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()
var _minute_timer: float = 0.0
var _visiting: bool = false

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")
@onready var _front_door: Door = get_node("../../House/Doors/Door_1")


func _ready() -> void:
	add_child(_audio)
	add_to_group("story_goal")
	Game.globe_found.connect(update_goal)
	_build_santa()
	_build_answer_door()
	Game.stage_changed.connect(_on_stage_changed)
	Game.task_completed.connect(func(_id: String) -> void: update_goal())
	_start.call_deferred()


func _process(delta: float) -> void:
	if Game.stage != Game.Stage.CHORES or Game.clock_minutes >= latest_chore_time:
		return
	_minute_timer += delta
	if _minute_timer >= seconds_per_game_minute:
		_minute_timer = 0.0
		Game.advance_clock(1)


func _start() -> void:
	Game.set_stage(Game.Stage.INTRO)
	_play(car_leaving_sound)
	await _dialogue.say("Mom", "One last shopping run. We'll be back by nine.", 3.0)
	await _dialogue.say("Dad", "Do your chores. And don't open the door to strangers.", 3.0)
	if Game.stage == Game.Stage.INTRO:
		Game.set_stage(Game.Stage.CHORES)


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
		var hung: int = 0
		for id in Game.done_tasks:
			if id.begins_with("mistletoe"):
				hung += 1
		var lines: PackedStringArray = []
		lines.append("Mistletoe %d/%d" % [hung, Game.required_mistletoe()])
		if not "table" in Game.done_tasks:
			lines.append("Set the table")
		if not "cookies" in Game.done_tasks:
			lines.append("Put out cookies")
		goal = "\n".join(lines)
	elif Game.stage == Game.Stage.DOORBELL:
		goal = "Answer the door"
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
	await get_tree().create_timer(2.0, false).timeout
	while Game.stage == Game.Stage.DOORBELL:
		_play(doorbell_sound)
		await _dialogue.say("", "*DING DONG*", 2.0)
		await get_tree().create_timer(3.0, false).timeout


func _visit() -> void:
	if _visiting:
		return
	_visiting = true
	_player.frozen = true
	_player.global_position = Vector3(-18.6, 0.0, 4.0)
	_player.rotation.y = PI / 2.0  # face the front door
	_santa.show()
	_front_door.open_to(-95.0, 1.2)
	_play(santa_voice_sound)

	if not Game.past_answers.is_empty():
		var quotes: Dictionary = {
			"yes": "Last time you told me you were all alone.",
			"no": "Last time you told me you weren't alone. You were.",
			"silent": "Last time you wouldn't say a word.",
		}
		await _dialogue.say(STRANGER, quotes[Game.past_answers.back()], 3.0)
		await _dialogue.say(STRANGER, "That makes %d nights." % (Game.loop + 1), 2.5)

	var alone: int = await _dialogue.choose(STRANGER, "Ho... ho. Are you home alone?",
		["Yes.", "No.", "(Say nothing)"])
	Game.santa_answer = ["yes", "no", "silent"][alone]
	await _dialogue.choose(STRANGER, "What time do your parents come home?",
		["Nine o'clock.", "Any minute now.", "(Say nothing)"])
	await _dialogue.choose(STRANGER, "Have you been good?",
		["Yes.", "I think so.", "(Say nothing)"])
	var secret: bool = Game.earned_secret()
	if secret:
		await _dialogue.say(STRANGER, "You told me the truth. Every night.", 3.5)
		await _dialogue.say(STRANGER, "And you kept every sprig. Merry Christmas.", 3.5)
	else:
		await _dialogue.say(STRANGER, "...Mistletoe. Keep it close.", 3.5)

	_play(door_close_sound)
	_front_door.close_and_lock(1.0)
	await get_tree().create_timer(1.2, false).timeout
	_santa.hide()
	if secret:
		Game.secret_ending = true
		Game.set_stage(Game.Stage.ENDING)
		return
	_player.frozen = false
	await get_tree().create_timer(3.0, false).timeout
	_visiting = false
	if Game.stage == Game.Stage.SANTA:
		Game.set_stage(Game.Stage.BLACKOUT)


func _build_answer_door() -> void:
	_answer = Interactable.new()
	_answer.name = "AnswerDoor"
	_answer.prompt_text = "Answer the door"
	_answer.position = Vector3(-19.85, 1.2, 4.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.1, 2.4, 1.3)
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
	_santa.position = Vector3(-21.0, 0.0, 4.0)
	_santa.rotation.y = PI / 2.0
	var porch_light := OmniLight3D.new()
	porch_light.position = Vector3(0.0, 2.2, 0.8)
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
