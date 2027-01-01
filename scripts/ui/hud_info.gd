extends Control
## Clock (top right) and what to do next (top left).

@onready var _clock: Label = $Clock
@onready var _goal: Label = $Goal


func _ready() -> void:
	add_to_group("hud_info")
	Game.clock_changed.connect(func(_minutes: int) -> void: _clock.text = Game.clock_text())
	_clock.text = Game.clock_text()
	_goal.text = ""


## Used by the "caught" rewind.
func show_time(minutes: int) -> void:
	_clock.text = "%d:%02d" % [floori(minutes / 60.0) % 12, minutes % 60]


func set_goal(text: String) -> void:
	_goal.text = text
