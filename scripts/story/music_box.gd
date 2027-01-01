class_name MusicBox
extends Interactable
## Wind it and get away: a few seconds later it plays, and he goes to it.

@export var wind_sound: AudioStream
@export var play_sound: AudioStream
@export var delay: float = 4.0
@export var rewind_time: float = 30.0

var _busy: bool = false


func _ready() -> void:
	super()
	prompt_text = "Wind the music box"
	Game.stage_changed.connect(func(_stage: int) -> void: _refresh())
	_refresh()


func interact(player: Node3D) -> void:
	if not enabled:
		return
	super(player)
	_busy = true
	_refresh()
	_play(wind_sound)
	get_tree().call_group("dialogue", "say", "", "It will play in a moment. Move.", 2.0)
	await get_tree().create_timer(delay, false).timeout
	_play(play_sound)
	Game.lure_made.emit(global_position)
	await get_tree().create_timer(rewind_time, false).timeout
	_busy = false
	_refresh()


func _refresh() -> void:
	set_enabled(Game.stage == Game.Stage.SEARCH and not _busy)


func _play(stream: AudioStream) -> void:
	if stream != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = stream
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
