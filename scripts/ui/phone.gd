extends CanvasLayer
## A phone held up to the screen: chat bubbles and reply buttons (click, or keys 1-3).

signal picked(index: int)

const SCREEN := Vector2(85.0, 8.0)

var _body: Panel
var _chat: VBoxContainer
var _replies: VBoxContainer
var _options: Array = []


func _ready() -> void:
	layer = 0
	_body = Panel.new()
	_body.size = Vector2(150, 224)
	_body.position = Vector2(SCREEN.x, 240.0)
	_body.add_theme_stylebox_override("panel", _box(Color(0.05, 0.06, 0.09), 12, Color(0.35, 0.35, 0.4)))
	add_child(_body)

	var header := _label("Mom", 10, 138.0)
	header.position = Vector2(6, 5)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(header)

	var window := Control.new()
	window.position = Vector2(6, 22)
	window.size = Vector2(138, 130)
	window.clip_contents = true
	_body.add_child(window)
	# Anchored to the bottom, so old messages slide up and out of sight.
	_chat = VBoxContainer.new()
	_chat.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_chat.grow_vertical = Control.GROW_DIRECTION_BEGIN
	window.add_child(_chat)

	_replies = VBoxContainer.new()
	_replies.position = Vector2(6, 156)
	_replies.size = Vector2(138, 62)
	_replies.add_theme_constant_override("separation", 2)
	_body.add_child(_replies)

	create_tween().tween_property(_body, "position:y", SCREEN.y, 0.5).set_trans(Tween.TRANS_CUBIC)


func _process(_delta: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Adds a bubble: Mom's on the left, yours on the right.
func add_message(text: String, mine: bool = false) -> void:
	var bubble := PanelContainer.new()
	var color := Color(0.13, 0.35, 0.6) if mine else Color(0.2, 0.21, 0.25)
	bubble.add_theme_stylebox_override("panel", _box(color, 6, color))
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	bubble.add_child(_label(text, 8, 112.0))
	_chat.add_child(bubble)


## Shows the reply buttons. Await "picked" for the answer.
func offer(options: Array) -> void:
	_options = options
	for i in options.size():
		var button := Button.new()
		button.text = "%d. %s" % [i + 1, options[i]]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.focus_mode = Control.FOCUS_NONE  # so Enter still skips the intro
		button.add_theme_font_size_override("font_size", 7)
		button.pressed.connect(_pick.bind(i))
		_replies.add_child(button)


func _pick(index: int) -> void:
	if index < 0 or index >= _options.size():
		return
	_options = []
	for button in _replies.get_children():
		button.queue_free()
	picked.emit(index)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		_pick(key.physical_keycode - KEY_1)


func _label(text: String, font_size: int, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size.x = width
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _box(color: Color, radius: int, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(4)
	return box
