extends Node3D
## The living room clock. Faces +Z. The hands follow Game.clock_minutes.

@export var tick_sound: AudioStream  # set it to loop in the Import tab
@export var chime_sound: AudioStream

var _hour: Node3D
var _minute: Node3D
var _tick: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _chime: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func _ready() -> void:
	_box(self, Vector3(0.7, 0.7, 0.04), Vector3.ZERO, Color(0.85, 0.82, 0.7))
	_box(self, Vector3(0.05, 0.08, 0.02), Vector3(0, 0.29, 0.03), Color.BLACK)  # 12 mark
	_hour = _hand(0.18, 0.05, 0.035)
	_minute = _hand(0.27, 0.03, 0.05)
	_tick.stream = tick_sound
	_chime.stream = chime_sound
	add_child(_tick)
	add_child(_chime)
	Game.clock_changed.connect(func(_minutes: int) -> void: _update_hands())
	Game.stage_changed.connect(_on_stage_changed)
	_update_hands()


func _on_stage_changed(stage: int) -> void:
	var stopped: bool = stage == Game.Stage.BLACKOUT or stage == Game.Stage.SEARCH
	if stopped:
		_tick.stop()
	elif tick_sound != null and not _tick.playing:
		_tick.play()
	if stage == Game.Stage.ENDING and chime_sound != null:
		_chime.play()


func _update_hands() -> void:
	_minute.rotation.z = -TAU * (Game.clock_minutes % 60) / 60.0
	_hour.rotation.z = -TAU * (Game.clock_minutes % 720) / 720.0


func _hand(length: float, width: float, depth: float) -> Node3D:
	var pivot := Node3D.new()
	add_child(pivot)
	_box(pivot, Vector3(width, length, 0.01), Vector3(0, length / 2.0, depth), Color.BLACK)
	return pivot


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
