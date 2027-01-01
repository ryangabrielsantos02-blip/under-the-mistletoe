class_name HideSpot
extends Interactable
## Climb in to hide. Click or E again to get out.

@export var enter_sound: AudioStream

var risk: float = 0.3  # chance he finds the child after 5 seconds beside it
var hide_offset: Vector3 = Vector3.ZERO
var facing: float = 0.0


func _ready() -> void:
	super()
	add_to_group("hide_spots")


func interact(player: Node3D) -> void:
	if not enabled:
		return
	super(player)
	player.hide_spot = self
	Game.tonight_hide = name
	player.set_hidden(true, global_position + hide_offset)
	player.rotation.y = facing
	_play()


func leave(player: Node3D) -> void:
	player.set_hidden(false)
	player.hide_spot = null
	_play()


func _play() -> void:
	if enter_sound != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = enter_sound
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
