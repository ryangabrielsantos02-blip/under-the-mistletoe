extends RayCast3D
## Under the camera. Shows the prompt for what the child is looking at.


func _ready() -> void:
	target_position = Vector3(0.0, 0.0, -2.5)
	collision_mask = 3  # layer 1 (walls, doors) + layer 2 (interactables)
	var body := owner as CollisionObject3D
	if body != null:
		add_exception(body)


func _physics_process(_delta: float) -> void:
	var target: Object = get_collider() if is_colliding() else null
	var text: String = ""
	if target != null and target.has_method("get_prompt") and not Door.is_grabbing:
		text = target.call("get_prompt")
		if Input.is_action_just_pressed("interact"):
			target.call("interact", owner)
	get_tree().call_group("prompt", "show_prompt", text)
