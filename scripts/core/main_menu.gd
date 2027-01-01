extends Control
## Title screen.

@export var music: AudioStream  # set it to loop in the Import tab


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var back := ColorRect.new()
	back.color = Color(0.02, 0.03, 0.06)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "Under the Mistletoe"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)
	_button(column, "Start", _start).grab_focus()
	_button(column, "Quit", func() -> void: get_tree().quit())
	var keys := Label.new()
	keys.text = "WASD move  Shift sprint  Ctrl crouch\nClick use  Right click throw  F flashlight\nQ globe  Esc pause"
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.add_theme_font_size_override("font_size", 8)
	column.add_child(keys)
	if music != null:
		var audio := AudioStreamPlayer.new()
		audio.stream = music
		add_child(audio)
		audio.play()


func _start() -> void:
	Game.new_run()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button
