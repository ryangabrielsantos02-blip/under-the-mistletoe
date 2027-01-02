extends Control
## The box at the bottom of the screen. say() shows a line, choose() waits for keys 1-3.

signal picked(index: int)

var _option_count: int = 0
var _token: int = 0
var _typing: Tween = null

@onready var _line: Label = $Box/Line
@onready var _choices: Label = $Box/Choices


func _ready() -> void:
	add_to_group("dialogue")
	hide()


func say(speaker: String, text: String, seconds: float = 3.0) -> void:
	_token += 1
	var mine: int = _token
	_show(speaker, text, "")
	# Subtitles type themselves out.
	_line.visible_ratio = 0.0
	if _typing != null:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_line, "visible_ratio", 1.0, minf(text.length() * 0.025, seconds * 0.5))
	await get_tree().create_timer(seconds, false).timeout
	if mine == _token:
		hide()


## Returns the picked index, or -1 if time ran out or another line took over.
func choose(speaker: String, text: String, options: Array, seconds: float = 0.0) -> int:
	_token += 1
	var lines: PackedStringArray = []
	for i in options.size():
		lines.append("%d. %s" % [i + 1, options[i]])
	_show(speaker, text, "\n".join(lines))
	_option_count = options.size()
	var mine: int = _token
	if seconds > 0.0:
		get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
			if mine == _token:
				cancel())
	var index: int = await picked
	if mine == _token:
		hide()
	return index


## Drops an open question.
func cancel() -> void:
	if _option_count > 0:
		_option_count = 0
		picked.emit(-1)
		hide()


func _show(speaker: String, text: String, choices: String) -> void:
	if _typing != null:
		_typing.kill()
	_line.visible_ratio = 1.0
	if _option_count > 0:
		_option_count = 0
		picked.emit(-1)
	_line.text = text if speaker == "" else "%s: %s" % [speaker, text]
	_choices.text = choices
	_choices.visible = choices != ""
	_option_count = 0
	show()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _option_count == 0:
		return
	var index: int = key.physical_keycode - KEY_1
	if index >= 0 and index < _option_count:
		_option_count = 0
		picked.emit(index)
