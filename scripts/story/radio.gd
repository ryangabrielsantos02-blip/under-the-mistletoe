extends Interactable
## The radio downstairs. Switches the background music off and on.
## The music is every audio player in the "bgm" group, including the song made here.

const SONG := preload("res://assets/audio/bgm/2_08_Brenda_Lee_-_Rockin_Around_The_Christmas_Tree_(mp3.pm).mp3")
const VOLUME_DB: float = -14.0

var _on: bool = true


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
	_refresh()


func interact(player: Node3D) -> void:
	super(player)
	_on = not _on
	var click := AudioStreamPlayer3D.new()
	click.stream = Synth.click()
	add_child(click)
	click.play()
	click.finished.connect(click.queue_free)
	for node in get_tree().get_nodes_in_group("bgm"):
		node.set("stream_paused", not _on)
	_refresh()


func _refresh() -> void:
	prompt_text = "Turn the radio off" if _on else "Turn the radio on"
