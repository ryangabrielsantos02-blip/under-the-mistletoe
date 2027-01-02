extends CanvasLayer
## A phone held up to the screen: home screen, contacts, then the chat.
## Apps and contacts are clicked; replies are clicked or picked with keys 1-3.

signal picked(index: int)
signal chat_opened

const SIZE := Vector2(112.0, 228.0)  # about 9 : 19.5, like a real phone
const PAGE := Vector2(100.0, 196.0)

var _body: Panel
var _pages: Dictionary = {}
var _chat: VBoxContainer
var _replies: VBoxContainer
var _note: Label
var _options: Array = []


func _ready() -> void:
	layer = 0
	var view: Vector2 = get_viewport().get_visible_rect().size
	_body = Panel.new()
	_body.size = SIZE
	_body.position = Vector2((view.x - SIZE.x) / 2.0, view.y)
	_body.add_theme_stylebox_override("panel", _box(Color(0.05, 0.06, 0.09), 14, Color(0.35, 0.35, 0.4)))
	add_child(_body)

	var status := _label("11:15 PM", 7, PAGE.x)
	status.position = Vector2(6, 5)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(status)

	_build_home()
	_build_contacts()
	_build_chat()
	_show_page("home")

	create_tween().tween_property(_body, "position:y", view.y - SIZE.y - 6.0, 0.6) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_home() -> void:
	var page: Control = _page("home")
	var apps: Array = [["Messages", Color(0.2, 0.7, 0.35)], ["Camera", Color(0.4, 0.4, 0.45)],
		["Photos", Color(0.8, 0.5, 0.2)], ["Music", Color(0.75, 0.25, 0.4)],
		["Clock", Color(0.15, 0.15, 0.2)], ["Settings", Color(0.3, 0.35, 0.45)]]
	for i in apps.size():
		var icon := _button("", apps[i][1], 7)
		icon.position = Vector2(8 + (i % 3) * 31, 14 + floori(i / 3.0) * 40)
		icon.size = Vector2(22, 22)
		page.add_child(icon)
		var title := _label(apps[i][0], 6, 31.0)
		title.position = icon.position + Vector2(-4.5, 23)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page.add_child(title)
		if apps[i][0] == "Messages":
			icon.text = "2"  # unread
			icon.pressed.connect(_show_page.bind("contacts"))


func _build_contacts() -> void:
	var page: Control = _page("contacts")
	var back := _button("< Home", Color(0.1, 0.11, 0.15), 7)
	back.pressed.connect(_show_page.bind("home"))
	page.add_child(back)
	var rows: Array = [["Mom  (2 new)", Color(0.13, 0.35, 0.6)], ["Dad", Color(0.15, 0.16, 0.2)]]
	for i in rows.size():
		var row := _button(rows[i][0], rows[i][1], 8)
		row.position = Vector2(0, 20 + i * 34)
		page.add_child(row)
		row.size = Vector2(PAGE.x, 30)  # after adding, so the small font counts
		row.pressed.connect(_open_mom if i == 0 else _no_messages)
	_note = _label("", 7, PAGE.x)
	_note.position = Vector2(0, 94)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_note)


func _build_chat() -> void:
	var page: Control = _page("chat")
	var header := _label("Mom", 9, PAGE.x)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(header)

	var window := Control.new()
	window.position = Vector2(0, 14)
	window.size = Vector2(PAGE.x, 122)
	window.clip_contents = true
	page.add_child(window)
	# Anchored to the bottom, so old messages slide up and out of sight.
	_chat = VBoxContainer.new()
	_chat.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_chat.grow_vertical = Control.GROW_DIRECTION_BEGIN
	window.add_child(_chat)

	_replies = VBoxContainer.new()
	_replies.position = Vector2(0, 140)
	_replies.size = Vector2(PAGE.x, 56)
	_replies.add_theme_constant_override("separation", 2)
	page.add_child(_replies)


func _open_mom() -> void:
	_show_page("chat")
	chat_opened.emit()


func _no_messages() -> void:
	_note.text = "No new messages."


func _show_page(id: String) -> void:
	for key: String in _pages:
		(_pages[key] as Control).visible = key == id


func _page(id: String) -> Control:
	var page := Control.new()
	page.position = Vector2(6, 18)
	page.size = PAGE
	_body.add_child(page)
	_pages[id] = page
	return page


## Adds a bubble: Mom's on the left, yours on the right.
func add_message(text: String, mine: bool = false) -> void:
	var bubble := PanelContainer.new()
	var color := Color(0.13, 0.35, 0.6) if mine else Color(0.2, 0.21, 0.25)
	bubble.add_theme_stylebox_override("panel", _box(color, 6, color))
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if mine else Control.SIZE_SHRINK_BEGIN
	bubble.add_child(_label(text, 7, 86.0))
	_chat.add_child(bubble)


## Shows the reply buttons. Await "picked" for the answer.
func offer(options: Array) -> void:
	_options = options
	for i in options.size():
		var button := _button("%d. %s" % [i + 1, options[i]], Color(0.15, 0.16, 0.2), 6)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	if key != null and key.pressed and not key.echo and (_pages["chat"] as Control).visible:
		_pick(key.physical_keycode - KEY_1)


func _button(text: String, color: Color, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE  # so Enter still skips the intro
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["normal", "pressed"]:
		button.add_theme_stylebox_override(state, _box(color, 5, color))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.15), 5, Color(0.8, 0.8, 0.85)))
	return button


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
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(2)
	return box
