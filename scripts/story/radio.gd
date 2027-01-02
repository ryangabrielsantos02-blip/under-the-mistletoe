extends Interactable
## The radio downstairs. Switches the background music off and on.
## The music is every audio player in the "bgm" group.

var _on: bool = true


func _ready() -> void:
	super()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.5, 0.45)
	shape.shape = box
	add_child(shape)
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
