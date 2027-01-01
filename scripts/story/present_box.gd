class_name PresentBox
extends Interactable
## One present. It holds the snow globe, a trap, or a riddle about the globe's room.

enum Content { GLOBE, TRAP, RIDDLE }

@export var open_sound: AudioStream
@export var trap_sound: AudioStream
@export var globe_sound: AudioStream

const NOISE_RADIUS: float = 12.0
const TRAP_CHASE_SECONDS: float = 16.0

var content: Content = Content.RIDDLE
var riddle: String = ""
var opened: bool = false
var lid: Node3D = null


func _ready() -> void:
	super()
	prompt_text = "Open the present"
	Game.stage_changed.connect(func(_stage: int) -> void: _refresh())
	_refresh()


func interact(player: Node3D) -> void:
	if not enabled:
		return
	super(player)
	opened = true
	_refresh()
	if lid != null:
		lid.position += Vector3(0.35, -0.4, 0.0)
		lid.rotation.z = -0.6
	Game.make_noise(global_position, NOISE_RADIUS)
	_play(open_sound)
	match content:
		Content.GLOBE:
			_play(globe_sound)
			_say("A snow globe, with mistletoe inside. The tag says: For when he comes.")
			Game.take_globe()
		Content.TRAP:
			Game.opened_trap = true
			_play(trap_sound)
			_say("It's empty. Something inside it starts to ring...")
			Game.chase_requested.emit(TRAP_CHASE_SECONDS)
		Content.RIDDLE:
			_say(riddle)
			if not Game.has_mistletoe:
				Game.globe_hint = riddle
				get_tree().call_group("story_goal", "update_goal")


func _refresh() -> void:
	set_enabled(Game.stage == Game.Stage.SEARCH and not opened)


func _say(text: String) -> void:
	get_tree().call_group("dialogue", "say", "", text, 4.0)


func _play(stream: AudioStream) -> void:
	if stream != null:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = stream
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
