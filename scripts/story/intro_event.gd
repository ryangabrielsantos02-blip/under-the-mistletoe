extends Node3D
## Act 1, scene 1: the date stamp, waking in bed, then texting Mom. Enter skips.

const STAMP: String = "DECEMBER 24  -  11:15 PM"
const PHONE := preload("res://scripts/ui/phone.gd")
const VIBRATE: AudioStream = preload("res://assets/audio/sfx/phone_vibrate.ogg")
const LIGHT_UP: AudioStream = preload("res://assets/audio/sfx/light_up.ogg")
const MESSAGE: AudioStream = preload("res://assets/audio/sfx/phone_message.ogg")
const SEND: AudioStream = preload("res://assets/audio/sfx/phone_send.ogg")

# The child's bedroom.
const BED_POSITION := Vector3(8.3, 4.25, -1.9)  # under the head, at floor height
const BED_EYE: float = 1.2
const BEDSIDE := Vector3(8.8, 4.3, -4.0)        # where the child stands up
const NIGHTSTAND := Vector3(7.65, 5.44, -3.35)  # the phone, on top of the drawers

@export var buzz_sound: AudioStream
@export var rustle_sound: AudioStream  # empty = a built-in one

var _layer: CanvasLayer
var _phone: PHONE = null
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()
var _handset: Interactable = null  # the phone on the nightstand
var _in_bed: bool = false

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")


func _ready() -> void:
	add_child(_audio)
	var wind := AudioStreamPlayer.new()
	wind.stream = Synth.wind()
	wind.volume_db = -20.0
	wind.autoplay = true
	add_child(wind)
	Game.stage_changed.connect(_on_stage_changed)
	_start.call_deferred()


func _start() -> void:
	Game.set_stage(Game.Stage.INTRO)
	_lie_down()
	await _stamp()
	if Game.stage != Game.Stage.INTRO:
		return
	_build_handset()
	get_tree().call_group("hud_info", "set_goal", "My phone's going off. I should pick it up. ([Enter] skips)")
	_buzz()
	await _handset.interacted
	if Game.stage != Game.Stage.INTRO:
		return
	_remove_handset()
	get_tree().call_group("hud_info", "set_goal", "")
	_play(LIGHT_UP)
	_phone = PHONE.new()
	add_child(_phone)
	_phone.add_message("Hey, highway's completely iced over so Dad and I are staying at a motel until morning.")
	_phone.add_message("Lock up, turn off the porch lights, and get some sleep before midnight.")
	await _phone.chat_opened
	if Game.stage != Game.Stage.INTRO:
		return

	var first: int = await _reply(["Okay. Drive safe, love you.",
		"Seriously? On Christmas Eve?", "Can I at least stay up?"])
	await _mom(["Love you too. You're the best.",
		"I know, sweetie. We'll make it up to you tomorrow.",
		"Not past midnight. Santa won't come if you're awake."][first])
	await _mom("Do a few chores before bed? Dishes, laundry, the table and the trash.")
	await _reply(["On it.", "Fine, fine.", "Only if there are cookies."])
	await _mom("Merry Christmas Eve, love you!")
	await _wait(1.5)
	if Game.stage != Game.Stage.INTRO:
		return
	_close_phone()
	await _dialogue.say("You", "Home alone on Christmas Eve. Okay, let's get these chores done.", 3.5)
	if Game.stage != Game.Stage.INTRO:
		return
	await _get_up()
	if Game.stage == Game.Stage.INTRO:
		Game.set_stage(Game.Stage.CHORES)


func _lie_down() -> void:
	_in_bed = true
	_player.frozen = true
	_player.global_position = BED_POSITION
	_player.rotation.y = -PI / 2.0  # feet toward the far end of the bed
	var head := _player.get_node("Head") as Node3D
	head.position.y = BED_EYE
	head.rotation.x = 1.0  # looking up at the ceiling


func _get_up() -> void:
	_play(rustle_sound if rustle_sound != null else Synth.rustle())
	var head := _player.get_node("Head") as Node3D
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(head, "rotation:x", 0.0, 1.2)
	tween.tween_property(_player, "global_position", BEDSIDE, 1.6)
	await tween.finished


func _build_handset() -> void:
	_handset = Interactable.new()
	_handset.name = "Handset"
	_handset.prompt_text = "Pick up your phone"
	_handset.position = NIGHTSTAND
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 0.25, 0.6)
	shape.shape = box
	_handset.add_child(shape)
	for part: Array in [[Vector3(0.18, 0.03, 0.34), 0.0, Color(0.05, 0.05, 0.07)],
			[Vector3(0.15, 0.005, 0.3), 0.018, Color(0.55, 0.75, 1.0)]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var material := StandardMaterial3D.new()
		material.albedo_color = part[2]
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = material
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.position.y = part[1]
		_handset.add_child(instance)
	add_child(_handset)


## Buzzes until it is picked up.
func _buzz() -> void:
	var handset: Interactable = _handset
	while Game.stage == Game.Stage.INTRO and handset == _handset and _handset != null:
		_play(buzz_sound if buzz_sound != null else VIBRATE)
		await _wait(3.0)


func _remove_handset() -> void:
	if _handset != null:
		_handset.queue_free()
		_handset = null


## A message from Mom, after a moment of typing. Does nothing once skipped.
func _mom(text: String) -> void:
	if Game.stage != Game.Stage.INTRO:
		return
	await _wait(1.0)
	if Game.stage != Game.Stage.INTRO:
		return
	_phone.add_message(text)
	_play(MESSAGE)
	await _wait(1.2)


func _reply(options: Array) -> int:
	if Game.stage != Game.Stage.INTRO:
		return 0
	_phone.offer(options)
	var index: int = await _phone.picked
	_phone.add_message(options[index], true)
	_play(SEND)
	return index


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _play(stream: AudioStream) -> void:
	_audio.stream = stream
	_audio.play()


func _close_phone() -> void:
	if _phone != null:
		_phone.queue_free()
		_phone = null


## Black screen, the date typed out, then a fade into the house.
func _stamp() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(black)
	var label := Label.new()
	label.text = STAMP
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.visible_characters = 0
	black.add_child(label)
	for i in STAMP.length():
		await get_tree().create_timer(0.09, false).timeout
		if Game.stage != Game.Stage.INTRO:
			return
		label.visible_characters = i + 1
		_audio.stream = Synth.tap()
		_audio.play()
	await get_tree().create_timer(1.5, false).timeout
	if Game.stage != Game.Stage.INTRO:
		return
	var tween := create_tween()
	tween.tween_property(black, "modulate:a", 0.0, 1.5)
	await tween.finished


func _unhandled_input(event: InputEvent) -> void:
	if Game.stage == Game.Stage.INTRO and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		Game.set_stage(Game.Stage.CHORES)


## Leaving the intro for any reason (finished, skipped or a debug jump) tidies up.
func _on_stage_changed(stage: int) -> void:
	if stage != Game.Stage.INTRO:
		_close_phone()
		_remove_handset()
	if stage == Game.Stage.INTRO:
		return
	if _layer != null:
		_layer.queue_free()
		_layer = null
	if not _in_bed:
		return
	_in_bed = false
	# Skipped or jumped past: stand the child up. The front door visit places them itself.
	var head := _player.get_node("Head") as Node3D
	head.position.y = _player.STAND_EYE
	head.rotation.x = 0.0
	if stage != Game.Stage.SANTA:
		if _player.global_position.distance_to(BEDSIDE) > 0.2:
			_player.global_position = BEDSIDE
		_player.frozen = false
