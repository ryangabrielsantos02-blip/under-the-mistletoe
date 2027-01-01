extends ColorRect
## "He found you." Covers the screen until the child tries again.

var _button: Button = Button.new()


func _ready() -> void:
	add_to_group("end_screen")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0, 0, 0, 0.92)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(column)
	var label := Label.new()
	label.text = "He found you."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	_button.text = "Try again"
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.pressed.connect(Game.try_again)
	column.add_child(_button)
	hide()
	Game.caught.connect(_on_caught)


func _on_caught() -> void:
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_button.grab_focus()
