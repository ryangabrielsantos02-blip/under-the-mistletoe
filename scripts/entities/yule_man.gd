extends Node3D
## Stalks the child during SEARCH. He only moves while nobody is looking at him.
## Put your model in as a child named exactly "Model".

@export var step_interval: float = 1.4
@export var start_grace: float = 6.0
@export var steps_per_minute: int = 3  # unseen moves for each clock minute
@export var lunge_range: float = 4.5
@export var lunge_delay: float = 1.2
@export var catch_range: float = 1.3
@export var door_delay: float = 2.0

@export_group("Mistletoe")
@export var circle_time: float = 6.0  # how long he tests a sprig before it burns out
@export var circle_radius: float = 2.0

@export_group("Chase")
@export var chase_speed: float = 2.6  # the child walks 3.0 and sprints 4.8
@export var burst_interval: float = 0.09  # stop-motion: how often he visibly moves
@export var chase_windup: float = 1.0  # frozen moment before he starts running
@export var lose_time: float = 14.0  # seconds without seeing the child before he gives up
@export var chase_catch_range: float = 0.9

@export_group("Sounds")
@export var step_sound: AudioStream
@export var first_seen_sound: AudioStream
@export var lunge_sound: AudioStream
@export var chase_music: AudioStream  # set it to loop in the Import tab

var _node: String = "bed_p"
var _step_wait: float = 0.0
var _door_wait: float = 0.0
var _lunge_wait: float = 0.0
var _noise_time: float = 0.0
var _noise_position: Vector3
var _wander: String = "l_mid"
var _seen_close: bool = false
var _seen_once: bool = false
var _hide_time: float = 0.0
var _hide_checked: bool = false
var _done: bool = false
var _circle_angle: float = 0.0
var _steps: int = 0
var _chasing: bool = false
var _final: bool = false  # 8:59, he never gives up
var _chase_time_left: float = 0.0  # 0 = no time limit
var _lost_time: float = 0.0
var _windup: float = 0.0
var _burst_wait: float = 0.0
var _true_position: Vector3  # where he really is between bursts
var _waypoint: String = ""
var _milestones: Array[int] = []
var _pose: Vector3 = Vector3.ZERO
var _base_rotation: Vector3
var _base_position: Vector3
var _music: AudioStreamPlayer = AudioStreamPlayer.new()
var _audio: AudioStreamPlayer3D = AudioStreamPlayer3D.new()

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	add_child(_audio)
	if not has_node("Model"):
		_build_placeholder()
	var model := $Model as Node3D
	_base_rotation = model.rotation
	_base_position = model.position
	add_child(_music)
	Game.clock_changed.connect(_on_clock_changed)
	Game.chase_requested.connect(start_chase)
	Game.globe_found.connect(func() -> void: start_chase(0.0))
	Game.stage_changed.connect(_on_stage_changed)
	Game.noise_made.connect(_on_noise)
	_set_active(false)


func _on_stage_changed(stage: int) -> void:
	_set_active(stage == Game.Stage.SEARCH)


func _set_active(on: bool) -> void:
	visible = on
	set_physics_process(on)
	if not on:
		_end_chase()
		return
	# Start at the spot farthest from the child.
	var best: float = -1.0
	for id: String in HouseGraph.NODES:
		var distance: float = _player.global_position.distance_to(HouseGraph.NODES[id])
		if distance > best:
			best = distance
			_node = id
	global_position = HouseGraph.NODES[_node]
	_step_wait = start_grace
	_done = false


func _on_noise(pos: Vector3, radius: float) -> void:
	if global_position.distance_to(pos) <= radius * 1.5:
		_noise_position = pos
		_noise_time = 6.0


func _physics_process(delta: float) -> void:
	if _done:
		return
	var sprig: MistletoeSpot = _protecting_sprig()
	if sprig != null:
		_circle(delta, sprig)
		return
	if _chasing:
		_chase(delta)
		return
	_noise_time -= delta
	var distance: float = global_position.distance_to(_player.global_position)
	var same_floor: bool = absf(global_position.y - _player.global_position.y) < 1.5

	if _is_seen():
		_face_player()
		_lunge_wait = 0.0
		if same_floor and distance <= lunge_range:
			_seen_close = true
		if not _seen_once:
			_first_sight()
		return

	if _player.is_hidden:
		_seen_close = false
		_check_hide_spot(delta, distance)
	else:
		_hide_time = 0.0
		_hide_checked = false
		var near: bool = same_floor and _clear_line(global_position, _player.global_position)
		if near and distance <= catch_range and _step_wait <= delta:
			_catch()
			return
		# Seen nearby and then looked away from: he comes.
		if near and _seen_close and distance <= lunge_range:
			_lunge_wait += delta
			if _lunge_wait >= lunge_delay:
				_lunge()
			return
		_lunge_wait = 0.0

	_step_wait -= delta
	if _step_wait <= 0.0:
		_step(delta)


## The sprig the child is standing under, once he is close enough to react to it.
func _protecting_sprig() -> MistletoeSpot:
	if _player.is_hidden:
		return null
	for node in get_tree().get_nodes_in_group("sprigs"):
		var sprig := node as MistletoeSpot
		if not sprig.protects(_player.global_position):
			continue
		var centre: Vector3 = sprig.floor_position()
		var from: Vector3 = _true_position if _chasing else global_position
		if absf(from.y - centre.y) < 1.5 and from.distance_to(centre) <= lunge_range \
				and _clear_line(from, centre):
			return sprig
	return null


## He cannot come under it. He paces round it until it burns out.
func _circle(delta: float, sprig: MistletoeSpot) -> void:
	var centre: Vector3 = sprig.floor_position()
	var from: Vector3 = _true_position if _chasing else global_position
	if sprig.tested == 0.0:
		_circle_angle = atan2(from.z - centre.z, from.x - centre.x)
		_burst_wait = 0.0
	sprig.tested += delta
	_seen_close = false
	_lunge_wait = 0.0
	if not _seen_once and _is_seen():
		_first_sight()

	_burst_wait -= delta
	if _burst_wait <= 0.0:
		_burst_wait = burst_interval
		var angle: float = _circle_angle + sprig.tested * 1.4
		var spot: Vector3 = centre + Vector3(cos(angle), 0.0, sin(angle)) * circle_radius
		if _clear_line(centre, spot):  # never through a wall
			_true_position = spot
			_burst(_player.global_position)
		_face_player()

	if sprig.tested >= circle_time:
		sprig.burn()
		# A short head start before he comes on.
		_windup = 1.5
		_step_wait = 2.0
	_true_position = global_position
	_node = _nearest_node(global_position)
	_waypoint = _node


func _step(delta: float) -> void:
	var target: String
	if _noise_time > 0.0:
		target = _nearest_node(_noise_position)
	elif _player.is_hidden:
		if _node == _wander:
			_wander = HouseGraph.NODES.keys().pick_random()
		target = _wander
	else:
		target = _nearest_node(_player.global_position)

	var goal: Vector3
	var next: String = _node
	if _node == target and not _player.is_hidden \
			and _clear_line(global_position, _player.global_position):
		# Same spot as the child: close in directly.
		goal = global_position.move_toward(_player.global_position, 1.2)
	else:
		next = HouseGraph.next_hop(_node, target)
		goal = HouseGraph.NODES[next]
	if goal.is_equal_approx(global_position):
		_step_wait = step_interval
		return

	var door: Door = _closed_door_between(global_position, goal)
	if door != null:
		if door.is_locked:
			_step_wait = step_interval
			return
		_door_wait += delta
		if _door_wait >= door_delay:
			door.shove_open(global_position)
			_door_wait = 0.0
			_step_wait = step_interval
		return

	_door_wait = 0.0
	_node = next
	global_position = goal
	_face_player()
	_step_wait = step_interval
	_steps += 1
	if _steps % steps_per_minute == 0:
		Game.advance_clock(1)
	_play(step_sound)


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
	var best: String = _node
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
	var poses: Array[Vector3] = [Vector3(0.3, 0, 0), Vector3(0, 0.6, 0.12), Vector3(0, 0, 0.35)]
	_pose = poses[Game.loop % poses.size()]
	_reset_model()
	if not Game.past_answers.is_empty():
		var lines: Dictionary = {
			"yes": "All alone again.",
			"no": "Still lying to me?",
			"silent": "Still so quiet.",
		}
		get_tree().call_group("dialogue", "say", "Yule Man", lines[Game.past_answers.back()], 3.0)


func _on_clock_changed(minutes: int) -> void:
	for milestone: int in [20 * 60 + 45, 20 * 60 + 55, 20 * 60 + 59]:
		if minutes >= milestone and not milestone in _milestones:
			_milestones.append(milestone)
			if milestone == 20 * 60 + 59:
				_final = true
			# Deferred: the clock ticks from inside his own step.
			start_chase.call_deferred(0.0)


## seconds = 0 means until the child hides or he loses them.
func start_chase(seconds: float) -> void:
	if Game.stage != Game.Stage.SEARCH or _done:
		return
	_chase_time_left = seconds
	_lost_time = 0.0
	if _chasing:
		return
	_chasing = true
	_windup = chase_windup
	_burst_wait = 0.0
	_true_position = global_position
	_waypoint = _nearest_node(global_position)
	_face_player()
	_play(first_seen_sound)
	if chase_music != null:
		_music.stream = chase_music
		_music.play()
	Game.chase_changed.emit(true)


func _end_chase() -> void:
	if not _chasing:
		return
	_chasing = false
	_music.stop()
	_node = _nearest_node(_true_position)
	global_position = _true_position
	_step_wait = step_interval * 2.0
	_seen_close = false
	_lunge_wait = 0.0
	_reset_model()
	Game.chase_changed.emit(false)


func _chase(delta: float) -> void:
	if not _seen_once and _is_seen():
		_first_sight()
	if _windup > 0.0:
		_windup -= delta
		return

	var target: Vector3 = _player.global_position
	var same_floor: bool = absf(_true_position.y - target.y) < 0.5
	var sees_child: bool = not _player.is_hidden and _clear_line(_true_position, target)

	if not _final:
		_lost_time = 0.0 if sees_child else _lost_time + delta
		var timed_out: bool = false
		if _chase_time_left > 0.0:
			_chase_time_left -= delta
			timed_out = _chase_time_left <= 0.0
		if _player.is_hidden or _lost_time >= lose_time or timed_out:
			_end_chase()
			return

	var reach: float = _true_position.distance_to(target)
	if reach <= chase_catch_range or (_final and _player.is_hidden and reach <= catch_range):
		_catch()
		return

	var goal: Vector3 = target
	if not (same_floor and (sees_child or (_final and reach < 2.0))):
		goal = HouseGraph.NODES[_waypoint]
		if _true_position.distance_to(goal) < 0.05:
			var wanted: String = _nearest_node(target)
			if _waypoint == wanted:
				goal = target
			else:
				_waypoint = HouseGraph.next_hop(_waypoint, wanted)
				goal = HouseGraph.NODES[_waypoint]
	else:
		_waypoint = _nearest_node(_true_position)

	var ahead: Vector3 = _true_position.move_toward(goal, 0.8)
	var door: Door = _closed_door_between(_true_position, ahead)
	if door != null and not door.is_locked:
		_door_wait += delta
		if _door_wait >= door_delay:
			door.shove_open(_true_position)
			_door_wait = 0.0
	else:
		_true_position = _true_position.move_toward(goal, chase_speed * delta)

	_burst_wait -= delta
	if _burst_wait <= 0.0:
		_burst_wait = burst_interval
		_burst(goal)


## One stop-motion frame: jump to the real position in a new crooked pose.
func _burst(goal: Vector3) -> void:
	global_position = _true_position
	var to: Vector3 = goal - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = atan2(to.x, to.z)
	var model := $Model as Node3D
	model.rotation = _base_rotation + _pose + Vector3(0.25, 0.0, randf_range(-0.18, 0.18))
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


func _check_hide_spot(delta: float, distance: float) -> void:
	if distance > 2.0 or _hide_checked:
		return
	_hide_time += delta
	if _hide_time >= 5.0:
		_hide_checked = true
		var spot: HideSpot = _player.hide_spot
		if spot != null and randf() < spot.risk:
			_catch()


func _lunge() -> void:
	var behind: Vector3 = _player.global_basis.z
	global_position = _player.global_position + behind * 0.8
	_face_player()
	_play(lunge_sound)
	_catch()


func _catch() -> void:
	if _done:
		return
	_done = true
	_music.stop()
	_player.frozen = true
	Game.player_caught()


func _play(stream: AudioStream) -> void:
	if stream != null:
		_audio.stream = stream
		_audio.play()


func _build_placeholder() -> void:
	var model := Node3D.new()
	model.name = "Model"
	add_child(model)
	_box(model, Vector3(0.6, 1.7, 0.35), Vector3(0, 0.85, 0), Color(0.04, 0.05, 0.05))
	_box(model, Vector3(0.4, 0.45, 0.35), Vector3(0, 1.95, 0), Color(0.5, 0.52, 0.5))
	for x: float in [-0.09, 0.09]:
		_box(model, Vector3(0.06, 0.04, 0.02), Vector3(x, 2.0, 0.18), Color.WHITE, true)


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
