extends Node
## A clock you can hear everywhere in the house. When he is close, it stops.

@export var tick_sound: AudioStream  # empty = a built-in tick. Must loop
@export var silence_range: float = 8.0
@export var volume_db: float = -14.0

var _audio: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _player: Node3D = get_tree().get_first_node_in_group("player")
@onready var _santa: Node3D = get_node("../../Santa")


func _ready() -> void:
	_audio.stream = tick_sound if tick_sound != null else Synth.tick()
	_audio.volume_db = volume_db
	add_child(_audio)
	_audio.play()
	_audio.stream_paused = true


func _process(_delta: float) -> void:
	var stage: int = Game.stage
	var ticking: bool = stage == Game.Stage.CHORES or stage == Game.Stage.DOORBELL or stage == Game.Stage.SEARCH
	if stage == Game.Stage.SEARCH and _santa.visible \
			and _santa.global_position.distance_to(_player.global_position) < silence_range:
		ticking = false
	if _player.get("frozen"):
		ticking = false
	_audio.stream_paused = not ticking
