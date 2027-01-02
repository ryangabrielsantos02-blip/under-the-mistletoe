extends Node3D
## Rough first pass of acts 2-5. Placeholder props, no polish.

const BLACKOUT_SCRIPT := preload("res://scripts/world/blackout.gd")
const SANTA: PackedScene = preload("res://assets/characters/SantaClaus_B.fbx")
const ANIMS := preload("res://scripts/story/santa_anims.gd")
const BACK_YARD := preload("res://scripts/story/back_yard.gd")
const UNDER_BED := Vector3(10.4, 4.25, -15.2)
const CRAWL_TO := Vector3(10.4, 4.25, -13.0)
const WARDROBE := Vector3(7.25, 4.25, -12.9)  # floor under its centre
const BED := Vector3(8.8, 4.35, -4.0)
const LOOP_SPOT := Vector3(7.0, 0.5, -7.0)   # where the stretched hall drops you

var mistletoes: int = 0
var chasing: bool = false
var _step: int = 0            # act 2 progress
var _trail: Array[Vector3] = []
var _calm_from: Vector3 = Vector3.INF
var _busy: bool = false       # a scene is playing
var _santa: Node3D
var _anims: AnimationPlayer
var _yard: Node3D
var _closet: Interactable     # the wardrobe to hide in
var _escaped: bool = false

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")
@onready var _dialogue: Control = get_tree().get_first_node_in_group("dialogue")


func _ready() -> void:
	var blackout := BLACKOUT_SCRIPT.new()
	blackout.name = "Blackout"
	get_parent().add_child.call_deferred(blackout)
	_santa = SANTA.instantiate() as Node3D
	_santa.scale = Vector3.ONE * 1.2
	_santa.visible = false
	add_child(_santa)
	_anims = ANIMS.load_onto(_santa, ["crawling", "run", "idle"])
	_yard = BACK_YARD.new()
	_yard.name = "BackYard"
	add_child(_yard)
	Game.stage_changed.connect(_on_stage_changed)


# ------------------------------------------------------------ act 2

func start_act2() -> void:
	_step = 1
	Game.set_clock(23 * 60 + 38)
	_sound(Synth.sting())
	_goal("Something banged in the kitchen")
	var window := _use("Close the window", Vector3(13.8, 1.9, -17.0), Vector3(1.4, 1.0, 0.3))
	await window.interacted
	window.queue_free()
	await _say("You", "I literally just locked this. Did someone pry it open?")

	Game.set_clock(23 * 60 + 45)
	_step = 2
	_sound(Synth.drone())
	_goal("The TV turned itself on")
	var tv := _use("Turn off the TV", _mesh_center("TV_03", Vector3(15.0, 1.5, -3.0)) + Vector3(-0.4, 0, 0), Vector3(0.6, 1.1, 1.4))
	await tv.interacted
	tv.queue_free()
	for i in 6:   # boot prints from the door to the closet
		_box(Vector3(5.6 + 0.25 * (i % 2), 0.012, -2.6 - 0.5 * i), Vector3(0.14, 0.02, 0.28), Color(0.1, 0.07, 0.04))

	_step = 3
	_goal("Wet boot prints... follow them")
	var door := _use("Open the closet", _mesh_center("closet_door_02", Vector3(9.0, 1.5, -6.0)), Vector3(0.4, 2.2, 0.8))
	await door.interacted
	door.queue_free()
	_sound(Synth.sting())
	await _say("You", "...Okay. It's just boxes. Stop freaking yourself out.")

	Game.set_clock(23 * 60 + 54)
	_step = 4
	_goal("Footsteps upstairs. Call for help (dining table)")
	var phone := _use("Call emergency services", Vector3(12.6, 1.3, -8.7), Vector3(0.6, 0.4, 0.6))
	await phone.interacted
	phone.queue_free()
	_player.frozen = true
	await _say("Dispatcher", "Emergency services, what's your emergency?")
	await _say("You", "Someone broke in. I hear footsteps upstairs. Please send someone.")
	await _say("Dispatcher", "Stay calm. A patrol unit is two blocks away. Lock yourself in a room and...")
	await _say("", "(Her voice warps into sleigh bells. The clock jumps to 11:59.)")
	_player.frozen = false
	Game.set_clock(23 * 60 + 59)
	Game.set_stage(Game.Stage.BLACKOUT)


# ------------------------------------------------------------ act 3

func _act3() -> void:
	# The yard plays once. After a loop you go straight upstairs.
	if not _yard.done:
		if _yard.running:
			return
		await _yard.play()
		if not _yard.done:
			return
	_goal("[F] Flashlight\nThe wet prints lead upstairs")
	var creaked: bool = false
	while Game.stage == Game.Stage.BLACKOUT and not (_player.global_position.y > 3.5 and _player.global_position.z < -11.0):
		if not creaked and _player.global_position.y > 3.5:
			creaked = true
			_sound(Synth.creak())
			_goal("Your parents' room")
		await get_tree().physics_frame
	if Game.stage != Game.Stage.BLACKOUT:
		return
	_ensure_closet()

	# He drags himself out from under the bed.
	_santa.position = UNDER_BED
	_santa.rotation.y = 0.0   # head first, out into the room
	_anim("crawling", 0.7)
	_santa.show()
	_sound(Synth.creak())
	var crawl := create_tween()
	crawl.tween_property(_santa, "position", CRAWL_TO, 3.0)
	await crawl.finished
	_sound(Synth.sting())
	_anim("idle")
	_face_player()
	_goal("HIDE! The wardrobe!")
	var left: float = 10.0
	while not _player.is_hidden and left > 0.0:
		left -= get_physics_process_delta_time()
		await get_tree().physics_frame
	if not _player.is_hidden:
		await _charge()
		return

	# He comes up to the slats.
	_anim("idle")
	create_tween().tween_property(_santa, "position", WARDROBE + Vector3(1.25, 0, 0), 1.6)
	_santa.rotation.y = -PI / 2.0

	# Come out while he is still here and he runs.
	_dialogue.say("Santa", "The clock doesn't strike twelve until I'm done with you... Tick-tock.", 3.5)
	left = 3.5
	while left > 0.0 and _player.is_hidden:
		left -= get_physics_process_delta_time()
		await get_tree().physics_frame
	if not _player.is_hidden:
		await _charge()
		return
	_goal("HOLD SPACE to hold your breath")
	var held: float = 0.0
	left = 8.0
	while held < 3.0 and left > 0.0 and _player.is_hidden:
		var delta: float = get_physics_process_delta_time()
		held = held + delta if Input.is_action_pressed("ui_accept") else 0.0
		left -= delta
		await get_tree().physics_frame
	if held < 3.0:
		await _charge()
		return
	await _say("Santa", "Fine. Let's play hide-and-seek.")
	_santa.hide()
	_leave_closet()
	Game.set_stage(Game.Stage.SEARCH)


## The first time he runs.
func _charge() -> void:
	_anim("run", 1.2)
	_face_player()
	_sound(Synth.sting())
	var rush := create_tween()
	rush.tween_property(_santa, "position", _player.stand_position(), 0.7)
	await rush.finished
	_caught()


func _anim(clip: String, speed: float = 1.0) -> void:
	if _anims.has_animation("custom/" + clip):
		if _anims.current_animation != "custom/" + clip:
			_anims.play("custom/" + clip, 0.2)
		_anims.speed_scale = speed


# ------------------------------------------------------------ act 4

func _act4() -> void:
	_ensure_closet()
	_calm()
	_goal("Get out the front door")
	for data: Array in [["Living room", Vector3(11.8, 2.0, -1.2)], ["Kitchen", Vector3(13.0, 2.1, -14.5)],
			["Upstairs hall", Vector3(8.5, 6.0, -8.5)]]:
		var sprig := _use("Tear down the mistletoe", data[1], Vector3(0.5, 0.5, 0.5))
		sprig.hold_time = 1.5
		var leaves := _box(data[1], Vector3(0.3, 0.2, 0.3), Color(0.1, 0.6, 0.2), true)
		sprig.interacted.connect(func() -> void:
			sprig.queue_free()
			leaves.queue_free()
			mistletoes += 1
			_sound(Synth.sting())
			_goal("Mistletoe torn down: %d / 3" % mistletoes)
			if mistletoes == 3:
				Game.set_stage(Game.Stage.ENDING))


func _physics_process(delta: float) -> void:
	if Game.stage != Game.Stage.SEARCH or _busy:
		return
	var here: Vector3 = _player.global_position
	# The hall stretches: near the front door you end up back by the stairs.
	if mistletoes < 3 and here.y < 2.0 and Vector2(here.x - 5.6, here.z + 1.8).length() < 1.5:
		_player.global_position = LOOP_SPOT
		_calm()
		_say("You", "The door isn't getting any closer. Something is keeping it shut.")
		return
	if _player.is_hidden:
		_calm()
		return
	if not chasing:
		# He comes back once you have moved well away, starting where you were.
		if _calm_from == Vector3.INF:
			_calm_from = here
		elif here.distance_to(_calm_from) > 7.0 - mistletoes:
			chasing = true
			_santa.position = _calm_from
			_santa.show()
			_trail.clear()
		return
	# He walks your own footsteps, so he never needs to path through walls.
	if _trail.is_empty() or _trail[-1].distance_to(here) > 0.4:
		_trail.append(here)
	var step: float = (1.5 + 0.35 * mistletoes) * delta
	while step > 0.0 and not _trail.is_empty():
		var to: Vector3 = _trail[0] - _santa.position
		if to.length() <= step:
			step -= to.length()
			_santa.position = _trail.pop_front()
		else:
			_santa.position += to.normalized() * step
			step = 0.0
	_anim("run", 0.6)
	_face_player()
	if _santa.position.distance_to(here) < 0.9:
		_caught()


func _calm() -> void:
	chasing = false
	_santa.hide()
	_trail.clear()
	_calm_from = Vector3.INF


## Wake up in bed at 11:59. Torn mistletoes stay torn.
func _caught() -> void:
	_busy = true
	Game.loop += 1
	_sound(Synth.sting())
	var black := _black(1.0)
	_player.set_hidden(false)
	_player.frozen = true
	_player.global_position = BED
	_calm()
	await get_tree().create_timer(2.0, false).timeout
	black.queue_free()
	_player.frozen = false
	_busy = false
	var line: String = ["No way. I just died. Why am I back in my bed?", "Scratch marks on the wall... it's looping.",
		"Every time he catches me it resets. I have to get out."][mini(Game.loop - 1, 2)]
	_say("You", line)
	if Game.stage == Game.Stage.BLACKOUT:
		_act3()


# ------------------------------------------------------------ act 5

func _act5() -> void:
	_calm()
	var door := get_node("../../House/Doors/Door") as Door
	door.is_locked = false
	door.open_to(95.0 * door._side_of(_player.global_position), 0.6)
	_goal("RUN to the police car outside")
	# The yard has no collision of its own, and the car has to be solid.
	for data: Array in [[Vector3(7.0, -0.21, 18.5), Vector3(50.0, 0.4, 40.0)],
			[Vector3(5.6, 0.9, 7.0), Vector3(3.6, 1.4, 1.6)]]:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = data[1]
		shape.shape = slab
		body.position = data[0]
		body.add_child(shape)
		add_child(body)
	_box(Vector3(5.6, 0.7, 7.0), Vector3(3.6, 0.8, 1.7), Color(0.08, 0.08, 0.1))
	_box(Vector3(5.6, 1.35, 7.0), Vector3(1.8, 0.6, 1.6), Color(0.85, 0.85, 0.9))
	for side: Array in [[-0.4, Color(1, 0.05, 0.05)], [0.4, Color(0.1, 0.2, 1)]]:
		var light := OmniLight3D.new()
		light.position = Vector3(5.6 + side[0], 1.9, 7.0)
		light.light_color = side[1]
		light.omni_range = 7.0
		light.light_energy = 2.0
		add_child(light)
	var car := _use("Get in the police car", Vector3(5.6, 1.0, 6.05), Vector3(3.6, 1.4, 0.2))
	await car.interacted
	if _escaped:
		return
	_escaped = true
	_player.frozen = true
	Game.strike_nine()
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(9.0, 2.0, 9.0)
	camera.look_at(Vector3(9.5, 5.0, -1.0))
	camera.make_current()
	_santa.position = Vector3(9.8, 4.3, -1.0)   # at your window, waving
	_santa.rotation.y = 0.0
	_anim("idle")
	_santa.show()
	var wave := create_tween().set_loops(6)
	wave.tween_property(_santa, "rotation:z", 0.15, 0.4)
	wave.tween_property(_santa, "rotation:z", -0.15, 0.4)
	await _say("Officer", "Are you the kid who called? Get in, quick. We'll keep you safe.")
	await _say("You", "No... look at the window...")
	await _say("", "(Sleigh bells on the police radio.)")
	await _say("Officer", "Ho... ho... ho. Told you I'd see you soon.")
	_black(1.0, "UNDER THE MISTLETOE")
	await get_tree().create_timer(5.0, false).timeout
	Game.new_run()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


# ------------------------------------------------------------ helpers

## Also covers the debug jumps: F5 act 3, F6 act 4, F7 act 5.
func _on_stage_changed(stage: int) -> void:
	if stage == Game.Stage.BLACKOUT:
		_act3.call_deferred()
	elif stage == Game.Stage.SEARCH:
		_act4.call_deferred()
	elif stage == Game.Stage.ENDING:
		_act5.call_deferred()


func _ensure_closet() -> void:
	if _closet != null:
		return
	_build_wardrobe()
	_closet = _use("Hide in the wardrobe", WARDROBE + Vector3(0, 1.4, 0), Vector3(0.92, 2.8, 1.6))
	_closet.interacted.connect(func() -> void:
		_player.set_hidden(true, Vector3(WARDROBE.x, 4.3, WARDROBE.z))
		_player.rotation.y = -PI / 2.0   # looking out through the slats
		_player.get_node("Head").rotation.x = 0.0)


## Against the west wall of the parents' room. The slats leave gaps to see through.
func _build_wardrobe() -> void:
	var wood := Color(0.2, 0.11, 0.06)
	for side: float in [-1.0, 1.0]:
		_box(WARDROBE + Vector3(0, 1.35, side * 0.73), Vector3(0.8, 2.7, 0.06), wood)
		_box(WARDROBE + Vector3(0.38, 1.35, side * 0.4), Vector3(0.05, 2.7, 0.1), wood)
	_box(WARDROBE + Vector3(-0.37, 1.35, 0), Vector3(0.04, 2.7, 1.46), wood)
	_box(WARDROBE + Vector3(0, 2.72, 0), Vector3(0.84, 0.06, 1.56), wood)
	_box(WARDROBE + Vector3(0.38, 0.6, 0), Vector3(0.05, 1.2, 1.46), wood)
	_box(WARDROBE + Vector3(0.38, 2.35, 0), Vector3(0.05, 0.75, 1.46), wood)
	for i in 5:
		_box(WARDROBE + Vector3(0.38, 1.3 + i * 0.16, 0), Vector3(0.05, 0.08, 1.46), wood)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = Vector3(0.8, 2.7, 1.5)
	shape.shape = solid
	body.position = WARDROBE + Vector3(0, 1.35, 0)
	body.add_child(shape)
	add_child(body)


func _leave_closet() -> void:
	_player.set_hidden(false)


## The wardrobe is not a HideSpot, so getting out of it is handled here.
func _unhandled_input(event: InputEvent) -> void:
	if not _player.is_hidden or _player.hide_spot != null or _player.frozen:
		return
	var click := event as InputEventMouseButton
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) \
			or event.is_action_pressed("interact"):
		_leave_closet()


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


func _box(at: Vector3, size: Vector3, color: Color, glow: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = glow
	material.emission = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	add_child(instance)
	return instance


func _mesh_center(mesh_name: String, fallback: Vector3) -> Vector3:
	var mesh := get_node("../../House/Model").find_child(mesh_name, true, false) as MeshInstance3D
	return mesh.global_transform * mesh.get_aabb().get_center() if mesh != null else fallback


func _black(alpha: float, text: String = "") -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 10
	var rect := ColorRect.new()
	rect.color = Color(0, 0, 0, alpha)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.add_child(label)
	add_child(layer)
	return layer


func _face_player() -> void:
	var to: Vector3 = _player.global_position - _santa.position
	_santa.rotation.y = atan2(to.x, to.z)   # the model faces +Z


func _say(speaker: String, text: String) -> void:
	await _dialogue.say(speaker, text, 3.0)


func _goal(text: String) -> void:
	get_tree().call_group("hud_info", "set_goal", text)


func _sound(stream: AudioStream) -> void:
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.finished.connect(audio.queue_free)
	add_child(audio)
	audio.play()
