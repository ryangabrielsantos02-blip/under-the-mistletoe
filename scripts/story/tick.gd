extends Node
## A clock you can hear everywhere in the house. When he is close, it stops.

const TICK: AudioStream = preload("res://assets/audio/sfx/clock_tick.ogg")

@export var tick_sound: AudioStream  # empty = clock_tick.ogg. Played once a second
@export var silence_range: float = 8.0
@export var volume_db: float = -14.0

var _audio: AudioStreamPlayer = AudioStreamPlayer.new()
var _since: float = 0.0

@onready var _player: Node3D = get_tree().get_first_node_in_group("player")
@onready var _santa: Node3D = get_node_or_null("../../Santa")


func _ready() -> void:
	_audio.stream = tick_sound if tick_sound != null else TICK
	_audio.volume_db = volume_db
	add_child(_audio)


func _process(delta: float) -> void:
	var stage: int = Game.stage
	var ticking: bool = stage == Game.Stage.CHORES or stage == Game.Stage.DOORBELL \
		or stage == Game.Stage.SANTA or stage == Game.Stage.SEARCH
	if stage == Game.Stage.SEARCH and _santa != null and _santa.visible \
			and _santa.global_position.distance_to(_player.global_position) < silence_range:
		ticking = false
	if _player.get("frozen"):
		ticking = false
	_since += delta
	if ticking and _since >= 1.0:
		_since = 0.0
		_audio.play()
