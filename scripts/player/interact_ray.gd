extends RayCast3D
## Under the camera. Shows the prompt for what the child is looking at.
## Left click (or E) uses it.

var _clicked: bool = false


func _ready() -> void:
	target_position = Vector3(0.0, 0.0, -2.5)
	collision_mask = 3  # layer 1 (walls, doors) + layer 2 (interactables)
	var body := owner as CollisionObject3D
	if body != null:
		add_exception(body)


func _unhandled_input(event: InputEvent) -> void:
	# The click that recaptures a free mouse must not also use something.
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_clicked = true


func _physics_process(_delta: float) -> void:
	var player := owner as Node3D
	if player != null and player.get("is_hidden"):
		var out: bool = _clicked or Input.is_action_just_pressed("interact")
		_clicked = false
		get_tree().call_group("prompt", "show_prompt", "[Click] Get out")
		if out and player.get("hide_spot") != null and not player.get("frozen"):
			player.get("hide_spot").leave(player)
		return
	var target: Object = get_collider() if is_colliding() else null
	var text: String = ""
	if target != null and target.has_method("get_prompt"):
		text = target.call("get_prompt")
		if _clicked or Input.is_action_just_pressed("interact"):
			target.call("interact", owner)
	_clicked = false
	get_tree().call_group("prompt", "show_prompt", text)
