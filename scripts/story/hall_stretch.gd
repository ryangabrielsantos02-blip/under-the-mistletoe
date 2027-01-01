extends Node
## Without the globe, the front door never gets closer: the child is quietly
## carried one hall light back. The hall looks the same all along, so it does not show.

const TRIGGER_X: float = -17.0
const STEP_BACK: float = 4.0

@export var stretch_sound: AudioStream

var _count: int = 0
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	add_child(_audio)


func _physics_process(_delta: float) -> void:
	if Game.stage != Game.Stage.SEARCH or Game.has_mistletoe:
		return
	var pos: Vector3 = _player.global_position
	if pos.x >= TRIGGER_X or pos.y > 2.0 or absf(pos.z - 4.0) > 1.0:
		return
	_player.global_position.x += STEP_BACK
	_player.reset_physics_interpolation()
	_count += 1
	if stretch_sound != null:
		_audio.stream = stretch_sound
		_audio.play()
	if _count == 2:
		get_tree().call_group("dialogue", "say", "", "The door is no closer.", 2.5)
