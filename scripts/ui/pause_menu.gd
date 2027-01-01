extends ColorRect
## Esc pauses. Resume, restart the whole night, or go back to the menu.

var _resume: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0, 0, 0, 0.8)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_resume = _button(column, "Resume", func() -> void: _set_paused(false))
	_button(column, "Restart", _restart)
	_button(column, "Main menu", _main_menu)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	# Not over the "caught" or ending screens.
	for screen in get_tree().get_nodes_in_group("end_screen"):
		if (screen as CanvasItem).visible:
			return
	_set_paused(not get_tree().paused)
	get_viewport().set_input_as_handled()


func _set_paused(value: bool) -> void:
	get_tree().paused = value
	visible = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	if value:
		_resume.grab_focus()


func _restart() -> void:
	Game.new_run()
	get_tree().reload_current_scene()


func _main_menu() -> void:
	Game.new_run()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button
