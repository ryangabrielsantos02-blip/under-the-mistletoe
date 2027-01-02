extends Node3D
## Santa, the cultist. He walks the house whether or not you watch him, chases what he sees,
## goes to what he hears, and will not take a child from under mistletoe.
## Put your model in as a child named exactly "Model".

enum State { STALK, CHASE, SEARCH, DRAG, LURE, LEAVE }

@export var walk_speed: float = 1.5
@export var chase_speed: float = 2.2  # the child walks 3.0 and sprints 4.8
@export var start_grace: float = 6.0
@export var seconds_per_minute: float = 5.0  # one game minute for every this long he is walking
@export var door_delay: float = 2.5
@export var catch_range: float = 0.9
@export var burst_interval: float = 0.09  # stop-motion: how often he visibly moves

@export_group("Senses")
@export var sight_range: float = 8.0
@export var crouch_sight_range: float = 5.0
@export var torch_sight_range: float = 12.0
@export var reaction_time: float = 0.9  # how long he must see the child before running
@export var lose_time: float = 5.0  # seconds out of sight before he gives up a chase
@export var hearing_range: float = 40.0  # for baubles and music boxes

@export_group("Hiding and distractions")
@export var search_time: float = 3.0  # how long he stands at a hiding spot
@export var lure_time: float = 6.0  # how long a noise holds him

@export var answer_time: float = 6.0
@export var question_chance: float = 0.75
@export var max_questions: int = 3  # a night

@export_group("Mistletoe")
@export var circle_time: float = 6.0  # how long he paces before tearing it down
@export var circle_radius: float = 2.0

@export_group("Sounds")
@export var step_sound: AudioStream
@export var first_seen_sound: AudioStream
@export var spotted_sound: AudioStream
@export var chase_music: AudioStream  # set it to loop in the Import tab

var state: State = State.STALK
var _true_position: Vector3  # where he really is between bursts
var _waypoint: String = "par"
var _target: Vector3  # where he is walking to
var _last_seen: Vector3
var _state_time: float = 0.0
var _wait: float = 0.0  # standing still
var _spot_time: float = 0.0
var _lost_time: float = 0.0
var _chase_time_left: float = 0.0  # 0 = no time limit
var _door_wait: float = 0.0
var _burst_wait: float = 0.0
var _clock_time: float = 0.0
var _step_time: float = 0.0
var _circle_angle: float = 0.0
var _was_hidden: bool = false
var _spot_checked: bool = false
var _seen_once: bool = false
var _done: bool = false
var _asking: bool = false
var _questions: int = 0
var _remember_wait: float = -1.0  # until he goes to last night's hiding spot
var _final: bool = false  # 8:59, he keeps coming back
var _milestones: Array[int] = []
var _pose: Vector3 = Vector3.ZERO
var _base_rotation: Vector3
var _base_position: Vector3
var _music: AudioStreamPlayer = AudioStreamPlayer.new()
var _audio: AudioStreamPlayer3D = AudioStreamPlayer3D.new()

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	add_child(_audio)
	add_child(_music)
	if not has_node("Model"):
		_build_placeholder()
	var model := $Model as Node3D
	_base_rotation = model.rotation
	_base_position = model.position
	Game.clock_changed.connect(_on_clock_changed)
	Game.chase_requested.connect(start_chase)
	Game.globe_found.connect(func() -> void: start_chase(0.0))
	Game.stage_changed.connect(_on_stage_changed)
	Game.noise_made.connect(_on_noise)
	Game.lure_made.connect(_on_lure)
	visible = false
	set_physics_process(false)


func _on_stage_changed(stage: int) -> void:
	if stage == Game.Stage.SEARCH:
		_appear()
		return
	_stop_music()
	set_physics_process(false)
	# He stays on screen for the ending, unless he already walked away.
	if stage != Game.Stage.ENDING or Game.secret_ending:
		visible = false


func _appear() -> void:
	# Start at the spot farthest from the child.
	var best: float = -1.0
	for id: String in HouseGraph.NODES:
		var distance: float = _player.global_position.distance_to(HouseGraph.NODES[id])
		if distance > best:
			best = distance
			_waypoint = id
	global_position = HouseGraph.NODES[_waypoint]
	_true_position = global_position
	_target = global_position
	_set_state(State.STALK)
	_wait = start_grace
	_done = false
	_asking = false
	_questions = 0
	_remember_wait = 12.0 if Game.last_hide != "" else -1.0
	visible = true
	set_physics_process(true)


func _set_state(new_state: State) -> void:
	if state == State.CHASE and new_state != State.CHASE:
		_stop_music()
		Game.chase_changed.emit(false)
	state = new_state
	_state_time = 0.0
	_wait = 0.0
	_spot_time = 0.0


func _physics_process(delta: float) -> void:
	if _done:
		return
	_state_time += delta
	if not _seen_once and _is_seen():
		_first_sight()

	var sprig: MistletoeSpot = _protecting_sprig()
	if sprig != null:
		_circle(delta, sprig)
		return

	if _asking:
		# Climbing out in the middle of a question gives the game away.
		if not _player.is_hidden:
			get_tree().call_group("dialogue", "cancel")
		return

	_check_memory(delta)
	_watch_hiding()
	if _asking or _done:
		return
	var sees: bool = _can_see_child()
	if not _player.is_hidden and _wait <= 0.0 and _true_position.distance_to(_player.global_position) <= catch_range \
			and _clear_line(_true_position, _player.global_position):
		_catch()
		return

	if state != State.CHASE:
		_spot_time = _spot_time + delta if sees else 0.0
		if _spot_time >= reaction_time:
			start_chase(0.0)

	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_after_wait()
		return

	match state:
		State.STALK:
			if _travel(delta, _target, walk_speed):
				_pick_destination()
		State.CHASE:
			_chase(delta, sees)
		State.SEARCH, State.LURE:
			if _travel(delta, _target, walk_speed * 1.2):
				_wait = lure_time if state == State.LURE else search_time
				if state == State.LURE and _final:
					_wait = lure_time / 2.0
		State.DRAG:
			if _travel(delta, _target, chase_speed):
				if _player.is_hidden:
					_catch()
				else:
					start_chase(0.0)
		State.LEAVE:
			if _travel(delta, _target, walk_speed * 1.2):
				_set_state(State.STALK)
				_pick_destination(true)
	# Never get stuck on an errand.
	if state != State.CHASE and state != State.STALK and _state_time > 30.0:
		_leave()


func _chase(delta: float, sees: bool) -> void:
	if sees or _final:
		_last_seen = _player.global_position
	_lost_time = 0.0 if sees or _final else _lost_time + delta
	var timed_out: bool = false
	if _chase_time_left > 0.0 and not _final:
		_chase_time_left -= delta
		timed_out = _chase_time_left <= 0.0
	if timed_out or _lost_time >= lose_time:
		_leave()
		return
	if _travel(delta, _last_seen, chase_speed) and not sees:
		# Reached where the child was last: look around there.
		_target = _last_seen
		_set_state(State.SEARCH)


func _after_wait() -> void:
	if state == State.SEARCH or (state == State.LURE and not _final):
		_leave()
	elif state == State.LURE:
		start_chase(0.0)


## Walk away from the child, so hiding and distractions buy real time.
func _leave() -> void:
	var ids: Array = HouseGraph.NODES.keys()
	var from: Vector3 = _player.global_position
	ids.sort_custom(func(a: String, b: String) -> bool:
		return from.distance_to(HouseGraph.NODES[a]) > from.distance_to(HouseGraph.NODES[b]))
	_target = HouseGraph.NODES[ids[randi() % 6]]
	_set_state(State.LEAVE)
	get_tree().call_group("dialogue", "say", "", "His footsteps move away.", 2.0)


## Half the time he heads toward the child, otherwise anywhere.
func _pick_destination(anywhere: bool = false) -> void:
	if not anywhere and not _player.is_hidden and randf() < 0.5:
		_target = _player.global_position
	else:
		_target = HouseGraph.NODES[HouseGraph.NODES.keys().pick_random()]


## Reacts to the child climbing into a hiding spot.
func _watch_hiding() -> void:
	var hidden: bool = _player.is_hidden
	if hidden:
		var entry: Vector3 = _player.stand_position()
		var distance: float = _true_position.distance_to(entry)
		if not _was_hidden and state == State.CHASE:
			_target = entry
			_spot_checked = false
			# If he watched you climb in, he drags you out.
			if distance < 7.0 and _clear_line(_true_position, entry):
				_set_state(State.DRAG)
			else:
				_set_state(State.SEARCH)
		elif state == State.STALK and distance < 2.5 and not _spot_checked:
			_target = entry
			_set_state(State.SEARCH)
		if state == State.SEARCH and _wait > 0.0 and not _spot_checked and distance < 4.0:
			_spot_checked = true
			if _questions < max_questions and randf() < question_chance:
				_ask()
			else:
				_check_spot()
	else:
		_spot_checked = false
	_was_hidden = hidden


## He looks inside, or not.
func _check_spot() -> void:
	var spot: HideSpot = _player.hide_spot
	if spot == null:
		return
	var risk: float = 0.8 if spot.name == Game.last_hide else spot.risk * 0.5
	if randf() < risk:
		_catch()


## Nothing is said about it: tonight he simply goes where the child hid last night.
func _check_memory(delta: float) -> void:
	if _remember_wait < 0.0 or state != State.STALK:
		return
	_remember_wait -= delta
	if _remember_wait >= 0.0:
		return
	for node in get_tree().get_nodes_in_group("hide_spots"):
		var spot := node as HideSpot
		if spot.name == Game.last_hide:
			_target = Vector3(spot.global_position.x, floorf(spot.global_position.y / 4.0) * 4.0,
				spot.global_position.z)
			_set_state(State.SEARCH)
			_spot_checked = false


## A question through the door of the hiding spot. Only he and the game know if it is a lie.
func _ask() -> void:
	_asking = true
	_questions += 1
	var questions: Array = [
		["Are you in there?", true],
		["Is anyone coming to help you?", true],
		["Did you throw something at me?", Game.threw_bauble],
		["Did you open one of the red ones?", Game.opened_trap],
		["Do you have my snow globe?", Game.has_mistletoe],
	]
	var question: Array = questions.pick_random()
	var dialogue: Control = get_tree().get_first_node_in_group("dialogue")
	var answer: int = await dialogue.choose("Santa", question[0], ["Yes.", "No.", "(Stay silent)"], answer_time)
	if _done or Game.stage != Game.Stage.SEARCH:
		return
	# A noise pulled him away mid-question: he leaves without looking inside.
	if state != State.SEARCH:
		_asking = false
		return
	if not _player.is_hidden:
		_asking = false
		start_chase(0.0)
		return
	var truth: bool = question[1]
	if answer == 0 or answer == 1:
		if (answer == 0) == truth:
			# Honest, but now he has heard your voice.
			if randf() < 0.3:
				await dialogue.say("Santa", "Good child. I hear you.", 1.8)
				if not _done and _player.is_hidden:
					_catch()
				_asking = false
				return
			dialogue.say("Santa", "Good child.", 2.0)
		else:
			Game.lies_tonight += 1
			dialogue.say("Santa", "...All right.", 2.0)
		_asking = false
		_leave()
		return
	_asking = false
	_check_spot()
	if not _done:
		dialogue.say("Santa", "...Hm.", 1.5)


## In front of him, in range and with nothing solid between.
func _can_see_child() -> bool:
	if _player.is_hidden:
		return false
	var to: Vector3 = _player.global_position - _true_position
	if absf(to.y) > 1.5:
		return false
	var reach: float = sight_range + minf(Game.lies_last_night, 3) * 1.0
	var torch := _player.get_node("Head/Camera3D/Flashlight") as Node3D
	if torch.visible:
		reach = torch_sight_range
	elif _player.is_crouching:
		reach = crouch_sight_range
	var distance: float = to.length()
	if state == State.LURE or state == State.LEAVE:
		reach = 3.0  # distracted
	if distance > reach:
		return false
	var forward := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if state != State.CHASE and distance > 2.0 and forward.dot(to.normalized()) < 0.4:
		return false
	return _clear_line(_true_position, _player.global_position)


## Moves along the house graph toward a point. True once there (or as near as he can get).
func _travel(delta: float, target: Vector3, speed: float) -> bool:
	var to_target: float = _true_position.distance_to(target)
	if to_target < 0.6:
		return true
	var goal: Vector3 = target
	if absf(_true_position.y - target.y) < 0.5 and to_target < 5.0 and _clear_line(_true_position, target):
		_waypoint = _nearest_node(_true_position)
	else:
		goal = HouseGraph.NODES[_waypoint]
		if _true_position.distance_to(goal) < 0.05:
			var wanted: String = _nearest_node(target)
			if _waypoint == wanted:
				return true
			_waypoint = HouseGraph.next_hop(_waypoint, wanted)
			goal = HouseGraph.NODES[_waypoint]

	var door: Door = _closed_door_between(_true_position, _true_position.move_toward(goal, 0.8))
	if door != null:
		if door.is_locked:
			return true
		_door_wait += delta
		if _door_wait >= door_delay:
			door.shove_open(_true_position)
			_door_wait = 0.0
		return false

	_true_position = _true_position.move_toward(goal, speed * delta)
	_tick_clock(delta)
	_burst_wait -= delta
	if _burst_wait <= 0.0:
		_burst_wait = burst_interval
		_burst(goal)
	_step_time -= delta
	if _step_time <= 0.0:
		_step_time = 1.4 / speed
		_play(step_sound)
	return false


## The clock only moves while he does.
func _tick_clock(delta: float) -> void:
	_clock_time += delta
	if _clock_time >= seconds_per_minute:
		_clock_time = 0.0
		Game.advance_clock(1)


## seconds = 0 means until he loses the child.
func start_chase(seconds: float) -> void:
	if Game.stage != Game.Stage.SEARCH or _done:
		return
	_chase_time_left = seconds
	_lost_time = 0.0
	_last_seen = _player.global_position
	if state == State.CHASE:
		return
	_set_state(State.CHASE)
	_wait = 1.4  # a moment's warning before he runs
	_face_player()
	_play(spotted_sound)
	if chase_music != null:
		_music.stream = chase_music
		_music.play()
	Game.chase_changed.emit(true)


## Footsteps and presents: he comes to look, unless he is already busy.
func _on_noise(pos: Vector3, radius: float) -> void:
	if state == State.STALK and _true_position.distance_to(pos) <= radius * 1.5:
		_target = pos


## A thrown bauble or a music box: strong enough to pull him off a chase.
func _on_lure(pos: Vector3) -> void:
	if not visible or _done or _true_position.distance_to(pos) > hearing_range:
		return
	_target = pos
	_set_state(State.LURE)
	get_tree().call_group("dialogue", "say", "Santa", "...What was that?", 2.0)


func _on_clock_changed(minutes: int) -> void:
	for milestone: int in [20 * 60 + 45, 20 * 60 + 55, 20 * 60 + 59]:
		if minutes >= milestone and not milestone in _milestones:
			_milestones.append(milestone)
			if milestone == 20 * 60 + 59:
				_final = true
			# Deferred: the clock ticks from inside his own movement.
			start_chase.call_deferred(0.0)


## The sprig the child is standing under, once he is close enough to react to it.
func _protecting_sprig() -> MistletoeSpot:
	if _player.is_hidden:
		return null
	for node in get_tree().get_nodes_in_group("sprigs"):
		var sprig := node as MistletoeSpot
		if not sprig.protects(_player.global_position):
			continue
		var centre: Vector3 = sprig.floor_position()
		if absf(_true_position.y - centre.y) < 1.5 and _true_position.distance_to(centre) <= 4.5 \
				and _clear_line(_true_position, centre):
			return sprig
	return null


## His own rule: never under mistletoe. He paces until he can bring himself to tear it down.
func _circle(delta: float, sprig: MistletoeSpot) -> void:
	var centre: Vector3 = sprig.floor_position()
	if sprig.tested == 0.0:
		_circle_angle = atan2(_true_position.z - centre.z, _true_position.x - centre.x)
		_burst_wait = 0.0
	sprig.tested += delta
	_burst_wait -= delta
	if _burst_wait <= 0.0:
		_burst_wait = burst_interval
		var angle: float = _circle_angle + sprig.tested * 1.4
		var spot: Vector3 = centre + Vector3(cos(angle), 0.0, sin(angle)) * circle_radius
		if _clear_line(centre, spot):  # never through a wall
			_true_position = spot
			_burst(_player.global_position)
		_face_player()
	_waypoint = _nearest_node(_true_position)
	if sprig.tested >= circle_time:
		sprig.burn()
		start_chase(0.0)
		_wait = 1.5  # a short head start


## True if any part of him is on screen with nothing solid in the way.
func _is_seen() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	for height: float in [0.3, 1.1, 1.9]:
		var point: Vector3 = global_position + Vector3.UP * height
		if camera.is_position_in_frustum(point) and _ray(camera.global_position, point).is_empty():
			return true
	return false


## Ray against walls, floors and doors only.
func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [_player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query)


func _clear_line(from: Vector3, to: Vector3) -> bool:
	return _ray(from + Vector3.UP, to + Vector3.UP).is_empty()


func _closed_door_between(from: Vector3, to: Vector3) -> Door:
	var hit: Dictionary = _ray(from + Vector3.UP, to + Vector3.UP)
	if hit.is_empty():
		return null
	var door := hit["collider"] as Door
	return door if door != null and door.is_closed() else null


## Closest graph spot, preferring one with no wall in the way.
func _nearest_node(point: Vector3) -> String:
	var best: String = _waypoint
	var best_score: float = INF
	for id: String in HouseGraph.NODES:
		var spot: Vector3 = HouseGraph.NODES[id]
		var score: float = point.distance_to(spot) + absf(point.y - spot.y) * 3.0
		if score < best_score and not _clear_line(point, spot):
			score += 20.0
		if score < best_score:
			best_score = score
			best = id
	return best


func _face_player() -> void:
	var to: Vector3 = _player.global_position - global_position
	rotation.y = atan2(to.x, to.z)


func _first_sight() -> void:
	_seen_once = true
	_play(first_seen_sound)
	# A different wrong pose each night.
	var poses: Array[Vector3] = [Vector3(0.15, 0, 0), Vector3(0, 0.4, 0.1), Vector3(0, 0, 0.25)]
	_pose = poses[Game.loop % poses.size()]
	_reset_model()
	if Game.lies_last_night > 0:
		get_tree().call_group("dialogue", "say", "Santa", "You lied to me last night.", 3.0)
	elif not Game.past_answers.is_empty():
		var lines: Dictionary = {
			"yes": "All alone again.",
			"no": "Still lying to me?",
			"silent": "Still so quiet.",
		}
		get_tree().call_group("dialogue", "say", "Santa", lines[Game.past_answers.back()], 3.0)


## One stop-motion frame: jump to the real position in a new crooked pose.
func _burst(goal: Vector3) -> void:
	global_position = _true_position
	var to: Vector3 = goal - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = atan2(to.x, to.z)
	var model := $Model as Node3D
	model.rotation = _base_rotation + _pose + Vector3(0.12, 0.0, randf_range(-0.18, 0.18))
	model.position = _base_position + Vector3(0.0, randf_range(0.0, 0.08), 0.0)


func _reset_model() -> void:
	var model := $Model as Node3D
	model.rotation = _base_rotation + _pose
	model.position = _base_position


## Debug builds: T starts a chase during the search.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key != null and key.pressed and not key.echo and key.keycode == KEY_T:
		start_chase(0.0)


func _catch() -> void:
	if _done:
		return
	_done = true
	_stop_music()
	global_position = _true_position
	_player.frozen = true
	Game.player_caught()


func _stop_music() -> void:
	_music.stop()


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()


func _build_placeholder() -> void:
	var model := Node3D.new()
	model.name = "Model"
	add_child(model)
	var red := Color(0.5, 0.04, 0.04)
	_box(model, Vector3(0.75, 1.3, 0.5), Vector3(0, 0.65, 0), red)
	_box(model, Vector3(0.38, 0.4, 0.35), Vector3(0, 1.52, 0), Color(0.6, 0.48, 0.4))
	_box(model, Vector3(0.42, 0.28, 0.1), Vector3(0, 1.36, 0.17), Color(0.8, 0.8, 0.78))
	_box(model, Vector3(0.44, 0.24, 0.4), Vector3(0, 1.84, 0), red)
	for x: float in [-0.09, 0.09]:
		_box(model, Vector3(0.06, 0.035, 0.02), Vector3(x, 1.58, 0.18), Color.WHITE, true)


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow: bool = false) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
