extends Node3D
## Act 1, scene 1: the date stamp, then texting Mom on the phone. Enter skips.

const STAMP: String = "DECEMBER 24  -  11:15 PM"
const PHONE := preload("res://scripts/ui/phone.gd")
const VIBRATE: AudioStream = preload("res://assets/audio/sfx/phone_vibrate.ogg")
const LIGHT_UP: AudioStream = preload("res://assets/audio/sfx/light_up.ogg")
const MESSAGE: AudioStream = preload("res://assets/audio/sfx/phone_message.ogg")
const SEND: AudioStream = preload("res://assets/audio/sfx/phone_send.ogg")

@export var buzz_sound: AudioStream

var _layer: CanvasLayer
var _phone: PHONE = null
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()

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
	_player.frozen = true
	_player.rotation.y = -PI / 2.0  # toward the living room
	await _stamp()
	if Game.stage != Game.Stage.INTRO:
		return
	_play(buzz_sound if buzz_sound != null else VIBRATE)
	await _wait(1.2)
	if Game.stage != Game.Stage.INTRO:
		return
	_play(LIGHT_UP)
	_phone = PHONE.new()
	add_child(_phone)
	await _wait(0.8)

	await _mom("Hey, highway's completely iced over so Dad and I are staying at a motel until morning.")
	await _mom("Lock up, turn off the porch lights, and get some sleep before midnight.")
	var first: int = await _reply(["Okay. Drive safe, love you.",
		"Seriously? On Christmas Eve?", "Can I at least stay up?"])
	await _mom(["Love you too. You're the best.",
		"I know, sweetie. We'll make it up to you tomorrow.",
		"Not past midnight. Santa won't come if you're awake."][first])
	await _mom("Put the dishes away too, please?")
	await _reply(["On it.", "Fine, fine.", "Only if there are cookies."])
	await _mom("Merry Christmas Eve, love you!")
	await _wait(1.5)
	if Game.stage != Game.Stage.INTRO:
		return
	_close_phone()
	await _dialogue.say("You", "Forty-five minutes till Christmas and I'm stuck locking up by myself. Let's just get this over with.", 4.5)
	if Game.stage == Game.Stage.INTRO:
		Game.set_stage(Game.Stage.CHORES)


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
	if stage == Game.Stage.INTRO or _layer == null:
		return
	_layer.queue_free()
	_layer = null
	if stage != Game.Stage.SANTA:
		_player.frozen = false
