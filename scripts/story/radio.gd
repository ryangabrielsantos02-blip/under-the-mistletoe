extends Interactable
## The radio downstairs. Switches the background music off and on.
## Once the lights burst it plays the song backwards and will not switch off.
## The music is every audio player in the "bgm" group, including the song made here.

const SONG := preload("res://assets/audio/bgm/2_08_Brenda_Lee_-_Rockin_Around_The_Christmas_Tree_(mp3.pm).mp3")
const REVERSED := preload("res://assets/audio/bgm/radio_reversed.mp3")
const VOLUME_DB: float = -14.0

var _on: bool = true
var _haunted: bool = false
var _music: AudioStreamPlayer


func _ready() -> void:
	super()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.5, 0.45)
	shape.shape = box
	add_child(shape)
	var music := AudioStreamPlayer.new()
	var song := SONG.duplicate() as AudioStreamMP3
	song.loop = true
	music.stream = song
	music.volume_db = VOLUME_DB
	music.autoplay = true
	music.add_to_group("bgm")
	add_child(music)
	_music = music
	Game.stage_changed.connect(_on_stage_changed)
	_refresh()


func interact(player: Node3D) -> void:
	super(player)
	var click := AudioStreamPlayer3D.new()
	click.stream = Synth.click()
	add_child(click)
	click.play()
	click.finished.connect(click.queue_free)
	if _haunted:
		get_tree().call_group("dialogue", "say", "You", "It won't turn off. It won't turn off!", 3.0)
		return
	_on = not _on
	for node in get_tree().get_nodes_in_group("bgm"):
		node.set("stream_paused", not _on)
	_refresh()


func _on_stage_changed(stage: int) -> void:
	if _haunted or stage < Game.Stage.BLACKOUT:
		return
	_haunted = true
	_on = true  # it switches itself back on
	for node in get_tree().get_nodes_in_group("bgm"):
		node.set("stream_paused", node != _music)
	var song := REVERSED.duplicate() as AudioStreamMP3
	song.loop = true
	_music.stream = song
	_music.play()
	_refresh()


func _refresh() -> void:
	prompt_text = "Turn the radio off" if _on else "Turn the radio on"
