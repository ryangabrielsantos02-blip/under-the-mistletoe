class_name Chore
extends Interactable
## A job from the parents' list. Shows "result" when done. Only usable during CHORES.

@export var done_sound: AudioStream

var task_id: String = ""
var result: Node3D = null
var marker: Label3D = null  # the hint above it


func _ready() -> void:
	super()
	Game.stage_changed.connect(func(_stage: int) -> void: _refresh())
	_refresh()


func interact(player: Node3D) -> void:
	if not enabled:
		return
	super(player)
	if result != null:
		result.show()
	if done_sound != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = done_sound
		add_child(audio)
		audio.play()
	Game.complete_task(task_id)
	_refresh()


func _refresh() -> void:
	set_enabled(Game.stage == Game.Stage.CHORES and not task_id in Game.done_tasks)
	if marker != null:
		marker.visible = enabled
