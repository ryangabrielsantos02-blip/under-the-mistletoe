extends Node3D
## The child wakes up, goes downstairs, and watches Mom and Dad leave. Enter skips.

const BED_EYE: float = 0.55
const MOM_SPOT := Vector3(-6.6, 0.0, 2.2)
const DAD_SPOT := Vector3(-6.6, 0.0, 3.9)
const OUTSIDE := Vector3(-19.4, 0.0, 3.0)

@export var mom_model: PackedScene  # feet at the origin, facing +Z. Empty = placeholder
@export var dad_model: PackedScene

@export_group("Sounds")
@export var wake_sound: AudioStream
@export var car_leaving_sound: AudioStream
@export var door_close_sound: AudioStream

var _mom: Node3D
var _dad: Node3D
var _fade: ColorRect
var _waiting: bool = false  # the parents are downstairs, waiting for the child
var _holding: bool = false  # the intro has the child frozen
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")
@onready var _front_door: Door = get_node("../../House/Doors/Door_1")
@onready var _hall_door: Door = get_node("../../House/Doors/Door_2")


func _ready() -> void:
	add_child(_audio)
	_mom = _figure(mom_model, Color(0.25, 0.4, 0.55), 1.65, MOM_SPOT)
	_dad = _figure(dad_model, Color(0.2, 0.3, 0.2), 1.8, DAD_SPOT)
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	Game.stage_changed.connect(_on_stage_changed)
	_start.call_deferred()


func _start() -> void:
	Game.set_stage(Game.Stage.INTRO)
	_wake_up()


func _wake_up() -> void:
	var head := _player.get_node("Head") as Node3D
	_hold()
	_player.global_position = Vector3(9.8, 4.0, -4.3)
	_player.rotation.y = PI / 2.0
	head.position.y = BED_EYE
	head.rotation.x = 1.2  # looking at the ceiling
	_fade.color.a = 1.0
	_play(wake_sound)
	create_tween().tween_property(_fade, "color:a", 0.0, 3.0)
	if Game.loop > 0:
		await _dialogue.say("", "You wake up. It is half past seven. Again.", 3.0)
		await _get_up(head)
		if Game.stage == Game.Stage.INTRO:
			Game.set_stage(Game.Stage.CHORES)
		return
	await _dialogue.say("Mom", "(downstairs) Sweetheart? Wake up, we're about to go!", 3.5)
	await _get_up(head)
	if Game.stage != Game.Stage.INTRO:
		return
	_waiting = true
	get_tree().call_group("hud_info", "set_goal", "Go downstairs to the coat room\n[Enter] Skip")


func _get_up(head: Node3D) -> void:
	if Game.stage != Game.Stage.INTRO:
		return
	var tween := create_tween().set_parallel()
	tween.tween_property(head, "position:y", _player.STAND_EYE, 1.2)
	tween.tween_property(head, "rotation:x", 0.0, 1.2)
	await tween.finished
	_release()


func _physics_process(_delta: float) -> void:
	if not _waiting:
		return
	var to: Vector3 = _mom.global_position - _player.global_position
	if absf(to.y) < 1.0 and Vector2(to.x, to.z).length() < 3.2:
		_waiting = false
		_goodbye()


func _goodbye() -> void:
	get_tree().call_group("hud_info", "set_goal", "")
	_hold()
	var to: Vector3 = (MOM_SPOT + DAD_SPOT) / 2.0 - _player.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	var lines: Array = [
		["Mom", "There you are. One last shopping run."],
		["Dad", "We'll be back by nine."],
		["Mom", "Set the table, put out the cookies, and hang the mistletoe."],
		["Dad", "And don't open the door to strangers."],
	]
	for line: Array in lines:
		await _dialogue.say(line[0], line[1], 2.6)
		if Game.stage != Game.Stage.INTRO:
			return
	_hall_door.open_away_from(_player.global_position)
	_front_door.is_locked = false
	_front_door.open_to(-95.0, 1.0)
	_walk_out(_mom, 0.0)
	await _walk_out(_dad, 0.9)
	if Game.stage != Game.Stage.INTRO:
		return
	_play(door_close_sound)
	_front_door.close_and_lock(1.0)
	await get_tree().create_timer(1.2, false).timeout
	_play(car_leaving_sound)
	await _dialogue.say("", "The car pulls away. You are home alone.", 3.0)
	_release()
	if Game.stage == Game.Stage.INTRO:
		Game.set_stage(Game.Stage.CHORES)


## Through the hall door, down the hall and out.
func _walk_out(figure: Node3D, delay: float) -> void:
	var tween := create_tween()
	tween.tween_interval(delay + 0.5)
	var from: Vector3 = figure.position
	for point: Vector3 in [Vector3(-7.2, 0.0, 3.0), OUTSIDE]:
		var step: Vector3 = point - from
		tween.tween_callback(func() -> void: figure.rotation.y = atan2(step.x, step.z))
		tween.tween_property(figure, "position", point, step.length() / 2.6)
		from = point
	tween.tween_callback(figure.hide)
	await tween.finished


func _unhandled_input(event: InputEvent) -> void:
	if Game.stage == Game.Stage.INTRO and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		Game.set_stage(Game.Stage.CHORES)


## Leaving the intro for any reason (finished, skipped or a debug jump) tidies up.
func _on_stage_changed(stage: int) -> void:
	if stage == Game.Stage.INTRO:
		return
	_waiting = false
	_mom.hide()
	_dad.hide()
	_fade.color.a = 0.0
	# Skipped or jumped past: let go (the stranger's visit does its own freezing).
	if _holding and stage != Game.Stage.SANTA:
		_release()
		var head := _player.get_node("Head") as Node3D
		head.rotation.x = 0.0
		head.position.y = _player.STAND_EYE
	if stage == Game.Stage.CHORES:
		if not _front_door.is_locked:
			_front_door.close_and_lock(0.5)


func _hold() -> void:
	_holding = true
	_player.frozen = true


func _release() -> void:
	if _holding:
		_holding = false
		_player.frozen = false


func _figure(model: PackedScene, color: Color, height: float, spot: Vector3) -> Node3D:
	var figure: Node3D
	if model != null:
		figure = model.instantiate() as Node3D
	else:
		figure = Node3D.new()
		_part(figure, Vector3(0.5, height - 0.4, 0.3), (height - 0.4) / 2.0, color)
		_part(figure, Vector3(0.34, 0.36, 0.32), height - 0.2, Color(0.7, 0.55, 0.45))
	add_child(figure)
	figure.position = spot
	figure.rotation.y = PI / 2.0
	return figure


func _part(parent: Node3D, size: Vector3, height: float, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position.y = height
	parent.add_child(instance)


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()
