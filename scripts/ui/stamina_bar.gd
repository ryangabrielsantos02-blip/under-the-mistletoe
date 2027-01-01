extends ProgressBar
## Only visible while stamina is not full. Turns red when the child is out of breath.


func _ready() -> void:
	show_percentage = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.6)))
	add_theme_stylebox_override("fill", _flat(Color.WHITE))
	hide()
	var player: Node = get_tree().get_first_node_in_group("player")
	player.stamina_changed.connect(_on_stamina_changed)


func _on_stamina_changed(amount: float, exhausted: bool) -> void:
	value = amount
	visible = amount < max_value
	(get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.8, 0.15, 0.1) if exhausted else Color.WHITE


func _flat(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	return box
