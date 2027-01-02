extends Node3D
## Quiet house noise: the fridge humming while there is power, and the odd creak.

var _hum: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _creak: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _wait: float = 20.0

@onready var _player: Node3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	var stream := Synth._make(1.0, func(t: float) -> float:
		return sin(TAU * 60.0 * t) * 0.2 + sin(TAU * 120.0 * t) * 0.08 + randf_range(-0.015, 0.015))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.mix_rate)
	_hum.stream = stream
	_hum.position = Vector3(14.7, 1.2, -11.8)
	_hum.unit_size = 3.0
	_hum.max_distance = 14.0
	_hum.volume_db = -14.0
	add_child(_hum)
	_creak.unit_size = 5.0
	_creak.volume_db = -12.0
	add_child(_creak)


func _process(delta: float) -> void:
	var blackout: Node = get_node_or_null("../Story/Blackout")
	var powered: bool = blackout == null or not blackout.is_dark
	if powered != _hum.playing:
		_hum.playing = powered
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(18.0, 40.0)
	_creak.position = _player.global_position \
		+ Vector3(randf_range(-5.0, 5.0), randf_range(0.0, 3.0), randf_range(-5.0, 5.0))
	_creak.stream = Synth.creak()
	_creak.pitch_scale = randf_range(0.5, 0.9)
	_creak.play()
