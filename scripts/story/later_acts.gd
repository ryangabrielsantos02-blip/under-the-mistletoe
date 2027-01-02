extends Node3D
## Rough first pass of acts 2-5. Placeholder props, no polish.

const BLACKOUT_SCRIPT := preload("res://scripts/world/blackout.gd")
const SANTA: PackedScene = preload("res://assets/characters/SantaClaus_B.fbx")
const ANIMS := preload("res://scripts/story/santa_anims.gd")
const BACK_YARD := preload("res://scripts/story/back_yard.gd")
const UNDER_BED := Vector3(10.4, 4.25, -15.2)
const CRAWL_TO := Vector3(10.4, 4.25, -13.0)
const WARDROBE := Vector3(7.25, 4.25, -12.9)  # floor under its centre
const CLOSET := preload("res://scripts/story/closet.gd")
const HIDE_GAME := preload("res://scripts/ui/hide_game.gd")
const DREAD := preload("res://scripts/ui/dread.gd")
const ROOM_DOOR := Vector3(9.8, 4.25, -11.6)
const SPRIGS: Array = [["living room", Vector3(11.8, 2.85, -2.4)], ["kitchen", Vector3(13.0, 2.85, -14.5)],
	["upstairs hall", Vector3(8.5, 7.1, -8.5)]]
const BED := Vector3(8.8, 4.35, -4.0)
const LOOP_SPOT := Vector3(7.0, 0.5, -7.0)   # where the stretched hall drops you

var mistletoes: int = 0
var chasing: bool = false
const KITCHEN_WINDOW := preload("res://scripts/story/kitchen_window.gd")

var _window: KITCHEN_WINDOW
var _step: int = 0            # act 2 progress
var _trail: Array[Vector3] = []
var _calm_from: Vector3 = Vector3.INF
var _busy: bool = false       # a scene is playing
var _santa: Node3D
var _anims: AnimationPlayer
var _yard: Node3D
var _closets: Array = []
var _wardrobe: Interactable
var _game: HIDE_GAME
var _dread: DREAD
var _visiting: bool = false   # he is standing outside your closet
var _survived: bool = false
var _walked: Array[Vector3] = []   # where he has been this chase
var _left_sprigs: Array = []
var _looped: bool = false     # you have found out the door will not get closer
var _goal_text: String = ""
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
	_game = HIDE_GAME.new()
	add_child(_game)
	_dread = DREAD.new()
	_dread.santa = _santa
	add_child(_dread)
	_game.finished.connect(func(survived: bool) -> void: _survived = survived)
	_build_closets.call_deferred()
	Game.stage_changed.connect(_on_stage_changed)
	# On the east wall past the fridge.
	_window = KITCHEN_WINDOW.new()
	_window.position = Vector3(15.12, 2.0, -9.9)
	_window.rotation.y = -PI / 2.0
	add_child(_window)


# ------------------------------------------------------------ act 2

func start_act2() -> void:
	_step = 1
	Game.set_clock(23 * 60 + 38)
	_sound(Synth.sting())
	_window.set_open(true)  # it bangs open
	_sound(preload("res://assets/audio/sfx/door_close.ogg"))
	_goal("What was that bang? The window by the fridge...")
	var window := _use("Close the window", Vector3(14.9, 2.0, -9.9), Vector3(0.4, 1.5, 1.5))
	await window.interacted
	window.queue_free()
	_window.set_open(false)
	await _say("You", "I literally just locked this. Did someone pry it open?")

	Game.set_clock(23 * 60 + 45)
	_step = 2
	_sound(Synth.drone())
	_goal("Why did the TV just turn on?")
	var tv := _use("Turn off the TV", _mesh_center("TV_03", Vector3(15.0, 1.5, -3.0)) + Vector3(-0.4, 0, 0), Vector3(0.6, 1.1, 1.4))
	await tv.interacted
	tv.queue_free()
	_step = 3
	_sound(Synth.knock())
	_goal("Something just thumped inside the closet.")
	var door := _use("Open the closet", _mesh_center("closet_door_02", Vector3(9.0, 1.5, -6.0)), Vector3(0.4, 2.2, 0.8))
	await door.interacted
	door.queue_free()
	_sound(Synth.sting())
	await _say("You", "...Okay. It's just boxes. Stop freaking yourself out.")

	Game.set_clock(23 * 60 + 54)
	_step = 4
	_goal("Someone's upstairs. I need to call for help. My phone's on the dining table.")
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
	_goal("That came from upstairs. Inside the house. ([F] flashlight)")
	var creaked: bool = false
	while Game.stage == Game.Stage.BLACKOUT and not (_player.global_position.y > 3.5 and _player.global_position.z < -11.0):
		if not creaked and _player.global_position.y > 3.5:
			creaked = true
			_sound(Synth.creak())
			_goal("The whispering is coming from Mom and Dad's room.")
		await get_tree().physics_frame
	if Game.stage != Game.Stage.BLACKOUT:
		return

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
	_goal("Hide! The wardrobe or the closet, now!")
	var left: float = 10.0
	while _hiding_in() == null and left > 0.0:
		left -= get_physics_process_delta_time()
		await get_tree().physics_frame
	var spot: CLOSET = _hiding_in()
	if spot == null:
		await _charge(_player.stand_position())
		return
	# If you got a long way off, he is simply waiting down there.
	if _santa.position.distance_to(spot.front) > 5.0:
		_santa.position = spot.front + (spot.front - spot.inside).normalized() * 2.5
	var away: Array[Vector3] = [ROOM_DOOR]
	if spot.front.y < 3.0:
		away = [spot.front + Vector3(3.0, 0.0, 0.0)]
	var there: Array[Vector3] = [spot.front]
	if not await _visit(spot, there, away, "The clock doesn't strike twelve until I'm done with you... Tick-tock."):
		return
	await _say("Santa", "Fine. Let's play hide-and-seek.")
	Game.set_stage(Game.Stage.SEARCH)


## He comes to your closet and listens. False if he got you.
func _visit(spot: CLOSET, there: Array[Vector3], away: Array[Vector3], line: String) -> bool:
	_visiting = true
	chasing = false
	_santa.show()
	_set_goal("Stay in here. Don't move.")
	await _walk(there, spot, 1.6)
	if spot.occupied:
		_anim("idle")
		_face_player()
		if line != "":
			_dialogue.say("Santa", line, 3.0)
		var left: float = 3.0 if line != "" else 1.0
		while left > 0.0 and spot.occupied:
			left -= get_physics_process_delta_time()
			await get_tree().physics_frame
	_survived = false
	if spot.occupied:
		_game.start()
		while _game.running and spot.occupied:
			await get_tree().physics_frame
		_game.stop()
	if not spot.occupied or not _survived:
		await _charge(spot.front)
		_visiting = false
		return false
	_set_goal("I think he's leaving. Wait...")
	await _walk(away, spot, 1.1)
	_santa.hide()
	_visiting = false
	if not spot.occupied:
		_set_goal("")
	else:
		_set_goal("It's quiet. I can get out now. ([Click])")
	return true


## Moves him point by point. Stops short if you climb out on the way.
func _walk(points: Array[Vector3], spot: CLOSET, speed: float) -> void:
	_anim("run", speed * 0.3)
	var started_inside: bool = spot.occupied
	for point: Vector3 in points:
		while _santa.position.distance_to(point) > 0.05:
			if started_inside and not spot.occupied:
				return
			var to: Vector3 = point - _santa.position
			_santa.rotation.y = atan2(to.x, to.z)
			_santa.position = _santa.position.move_toward(point, speed * get_physics_process_delta_time())
			await get_tree().physics_frame


func _hiding_in() -> CLOSET:
	for spot: CLOSET in _closets:
		if spot.occupied:
			return spot
	return null


## He runs at you.
func _charge(at: Vector3) -> void:
	_game.stop()
	_anim("run", 1.2)
	_face_player()
	_sound(Synth.sting())
	var rush := create_tween()
	rush.tween_property(_santa, "position", at, 0.7)
	await rush.finished
	_caught()


func _anim(clip: String, speed: float = 1.0) -> void:
	if _anims.has_animation("custom/" + clip):
		if _anims.current_animation != "custom/" + clip:
			_anims.play("custom/" + clip, 0.2)
		_anims.speed_scale = speed


# ------------------------------------------------------------ act 4

func _act4() -> void:
	# Coming straight from the closet, he is already gone.
	_calm()
	_left_sprigs = SPRIGS.duplicate()
	for data: Array in SPRIGS:
		var sprig := _use("Tear down the mistletoe", data[1], Vector3(0.7, 0.9, 0.7))
		sprig.hold_time = 1.5
		var leaves := _mistletoe(data[1])
		sprig.interacted.connect(func() -> void:
			sprig.queue_free()
			leaves.queue_free()
			_left_sprigs.erase(data)
			mistletoes += 1
			_looped = true
			_sound(Synth.sting())
			if mistletoes == 3:
				Game.set_stage(Game.Stage.ENDING))


func _physics_process(delta: float) -> void:
	_update_closets()
	if Game.stage != Game.Stage.SEARCH or _busy or _visiting:
		return
	var here: Vector3 = _player.global_position
	_update_hint(here)
	# The hall stretches: near the front door you end up back by the stairs.
	if mistletoes < 3 and here.y < 2.0 and Vector2(here.x - 5.6, here.z + 1.8).length() < 1.5:
		_player.global_position = LOOP_SPOT
		_calm()
		_looped = true
		_say("You", "The door isn't getting any closer. Something is keeping it shut.")
		return
	if _player.is_hidden:
		var spot: CLOSET = _hiding_in()
		if spot != null and chasing:
			_come_looking(spot)
		else:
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
			_walked.assign([_calm_from])
			_sound(Synth.sting())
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
			_walked.append(_santa.position)
		else:
			_santa.position += to.normalized() * step
			step = 0.0
	_anim("run", 0.6)
	_face_player()
	if _santa.position.distance_to(here) < 0.9:
		_caught()


## You shut yourself in while he was after you.
func _come_looking(spot: CLOSET) -> void:
	var there: Array[Vector3] = _trail.duplicate()
	there.append(spot.front)
	var away: Array[Vector3] = _walked.duplicate()
	away.reverse()
	away = away.slice(0, 12)
	if await _visit(spot, there, away, ""):
		_calm()


## Always say what to do next.
func _update_hint(here: Vector3) -> void:
	if chasing and not _player.is_hidden:
		var nearest: CLOSET = null
		for spot: CLOSET in _closets:
			if nearest == null or here.distance_to(spot.front) < here.distance_to(nearest.front):
				nearest = spot
		_set_goal("He's right behind me! Hide! Closest is " + nearest.place + ".")
	elif _player.is_hidden:
		_set_goal("It's quiet. I can get out now. ([Click])")
	elif not _looped:
		_set_goal("I have to get out through the front door.")
	else:
		var names: PackedStringArray = []
		for data: Array in _left_sprigs:
			names.append(data[0])
		_set_goal("That mistletoe is keeping me in. Still hanging: %s." % ", ".join(names))


func _set_goal(text: String) -> void:
	if text != _goal_text:
		_goal_text = text
		_goal(text)


func _calm() -> void:
	chasing = false
	_santa.hide()
	_trail.clear()
	_walked.clear()
	_calm_from = Vector3.INF


## Wake up in bed at 11:59. Torn mistletoes stay torn.
func _caught() -> void:
	_busy = true
	Game.loop += 1
	_sound(Synth.sting())
	var black := _black(1.0)
	_goal_text = ""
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
	_goal("The police car! Run!")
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


func _build_closets() -> void:
	_build_wardrobe()
	var doors: Node = get_node("../../House/Doors")
	for data: Dictionary in [
		{"place": "the wardrobe", "at": WARDROBE + Vector3(0, 1.4, 0), "size": Vector3(0.92, 2.8, 1.6),
			"inside": Vector3(WARDROBE.x, 4.3, WARDROBE.z), "yaw": -PI / 2.0,
			"front": WARDROBE + Vector3(1.25, 0, 0), "slats": false},
		{"place": "the front hall closet", "at": Vector3(5.85, 1.5, -4.73), "size": Vector3(1.86, 3.0, 0.1),
			"inside": Vector3(5.85, 0.02, -5.3), "yaw": PI, "front": Vector3(5.85, 0.0, -3.7),
			"doors": ["closet_door", "closet_door_01"]},
		{"place": "the living room closet", "at": Vector3(9.21, 1.45, -5.4), "size": Vector3(0.1, 2.9, 0.8),
			"inside": Vector3(8.65, 0.02, -5.4), "yaw": -PI / 2.0, "front": Vector3(10.4, 0.0, -5.4),
			"doors": ["closet_door_02"]},
		{"place": "your parents' closet", "at": Vector3(11.58, 5.7, -12.07), "size": Vector3(1.22, 3.0, 0.08),
			"inside": Vector3(11.58, 4.3, -11.55), "yaw": 0.0, "front": Vector3(11.4, 4.25, -13.1),
			"doors": ["closet_door_03"]},
	]:
		var spot: CLOSET = CLOSET.new()
		spot.setup(data)
		for id: String in data.get("doors", []):
			spot.doors.append(doors.get_node(id))
		add_child(spot)
		spot.set_enabled(false)
		_closets.append(spot)


## Closets can be used once the lights are out. Before that the doors just open.
func _update_closets() -> void:
	var usable: bool = Game.stage == Game.Stage.BLACKOUT or Game.stage == Game.Stage.SEARCH
	var slats: bool = false
	for spot: CLOSET in _closets:
		if spot.enabled != usable:
			spot.set_enabled(usable)
		if spot.occupied and not _player.is_hidden:
			spot.leave()
		slats = slats or (spot.occupied and spot.slats)
	_dread.show_slats(slats)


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


## Closets are not HideSpots, so getting out is handled here.
func _unhandled_input(event: InputEvent) -> void:
	if not _player.is_hidden or _player.hide_spot != null or _player.frozen:
		return
	var click := event as InputEventMouseButton
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) \
			or event.is_action_pressed("interact"):
		_player.set_hidden(false)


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


## A hanging bunch: stem up to the ceiling, leaves, white berries and a red ribbon.
func _mistletoe(at: Vector3) -> Node3D:
	var bunch := Node3D.new()
	bunch.position = at
	add_child(bunch)
	var top: float = (3.99 if at.y < 4.0 else 8.27) - at.y  # up to this floor's ceiling
	var parts: Array = [[Vector3(0, top / 2.0, 0), Vector3(0.025, top, 0.025), Color(0.25, 0.18, 0.08), Vector3.ZERO],
		[Vector3(0, 0.1, 0), Vector3(0.14, 0.07, 0.14), Color(0.7, 0.05, 0.05), Vector3.ZERO]]
	for i in 10:
		var turn: float = i * TAU / 10.0
		var low: float = -0.08 if i % 2 == 0 else 0.0
		parts.append([Vector3(cos(turn) * 0.13, low, sin(turn) * 0.13), Vector3(0.22, 0.03, 0.09),
			Color(0.12, 0.45, 0.15), Vector3(0.0, -turn, -0.5)])
	for i in 5:
		var turn: float = i * TAU / 5.0
		parts.append([Vector3(cos(turn) * 0.06, -0.12, sin(turn) * 0.06), Vector3.ONE * 0.05,
			Color(0.95, 0.95, 0.9), Vector3.ZERO])
	for part: Array in parts:
		var piece := _box(Vector3.ZERO, part[1], part[2], true)
		piece.reparent(bunch, false)
		piece.position = part[0]
		piece.rotation = part[3]
	return bunch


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
