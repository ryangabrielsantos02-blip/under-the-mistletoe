class_name Chore
extends Interactable
## A job from the parents' list. Shows "result" when done. Only usable during CHORES.

@export var done_sound: AudioStream
@export var work_sound: AudioStream  # repeats while the button is held

var task_id: String = ""
var result: Node3D = null
var marker: Label3D = null  # the hint above it
var _work: AudioStreamPlayer3D = null


func _ready() -> void:
	super()
	Game.stage_changed.connect(func(_stage: int) -> void: _refresh())
	Game.task_completed.connect(_on_task_completed)
	_refresh()


func _on_task_completed(_id: String) -> void:
	_refresh()


func set_working(working: bool) -> void:
	if work_sound == null:
		return
	if _work == null:
		_work = AudioStreamPlayer3D.new()
		var looped: AudioStream = work_sound.duplicate()
		if looped is AudioStreamWAV:
			looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
			looped.loop_end = int(looped.get_length() * looped.mix_rate)
		else:
			looped.set("loop", true)
		_work.stream = looped
		_work.unit_size = 6.0
		add_child(_work)
	if working:
		_work.play()
	else:
		_work.stop()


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
		marker.visible = enabled and task_id == Game.next_chore()  # one hint at a time
