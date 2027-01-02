extends Control
## Clock (top right). What to do next is said as the child's own thoughts.

@onready var _clock: Label = $Clock
@onready var _goal: Label = $Goal

const REMIND_AFTER: float = 30.0

var _thought: String = ""
var _wait: float = 0.0


func _ready() -> void:
	add_to_group("hud_info")
	Game.clock_changed.connect(func(_minutes: int) -> void: _clock.text = Game.clock_text())
	_clock.text = Game.clock_text()
	_goal.text = ""


## Used by the "caught" rewind.
func show_time(minutes: int) -> void:
	_clock.text = "%d:%02d" % [floori(minutes / 60.0) % 12, minutes % 60]


func set_goal(text: String) -> void:
	if text == _thought:
		return
	_thought = text
	_wait = 0.3


## Thinks it once the dialogue box is free, and again if you linger.
func _process(delta: float) -> void:
	if _thought == "":
		return
	_wait -= delta
	if _wait > 0.0:
		return
	var dialogue: Control = get_tree().get_first_node_in_group("dialogue")
	if dialogue == null or dialogue.visible:
		_wait = 0.5
		return
	dialogue.say("You", _thought, 4.5)
	_wait = REMIND_AFTER
