extends RayCast3D
## Under the camera. Shows the prompt for what the child is looking at.
## Left click (or E) uses it. Long jobs are held until the ring fills.

const HoldRing := preload("res://scripts/ui/hold_ring.gd")

var _clicked: bool = false
var _holding: Interactable = null
var _held: float = 0.0
var _ring: HoldRing = HoldRing.new()


func _ready() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_ring)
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


func _physics_process(delta: float) -> void:
	var player := owner as Node3D
	if player != null and player.get("is_hidden"):
		_stop_hold()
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
		var pressed: bool = _clicked or Input.is_action_just_pressed("interact")
		var job := target as Interactable
		if job != null and job.hold_time > 0.0:
			if pressed and job.enabled:
				_stop_hold()
				_holding = job
				_held = 0.0
				job.set_working(true)
		elif pressed:
			target.call("interact", owner)
	_update_hold(target, delta)
	_clicked = false
	get_tree().call_group("prompt", "show_prompt", text)


## Letting go, looking away or being frozen by the story starts the job over.
func _update_hold(target: Object, delta: float) -> void:
	var down: bool = Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _holding == null or target != _holding or not _holding.enabled or not down or owner.get("frozen"):
		_stop_hold()
		return
	_held += delta
	_ring.set_progress(_held / _holding.hold_time)
	if _held >= _holding.hold_time:
		var job: Interactable = _holding
		_stop_hold()
		job.interact(owner)


func _stop_hold() -> void:
	if is_instance_valid(_holding):
		_holding.set_working(false)
	_holding = null
	_ring.set_progress(0.0)
