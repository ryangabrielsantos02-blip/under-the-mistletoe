class_name Interactable
extends StaticBody3D
## Anything the child can use with E. Sits on collision layer 2 so it never blocks walking.

signal interacted

@export var prompt_text: String = "Use"
@export var enabled: bool = true
@export var hold_time: float = 0.0  # seconds the button must be held; 0 = a single press


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0


func get_prompt() -> String:
	if not enabled:
		return ""
	return ("[Hold Click] %s" if hold_time > 0.0 else "[Click] %s") % prompt_text


func interact(_player: Node3D) -> void:
	if not enabled:
		return
	if OS.is_debug_build():
		print("Used: %s" % name)
	interacted.emit()


## Long jobs: called when the button goes down, and again when it is let go or the job is done.
func set_working(_working: bool) -> void:
	pass


## Turning it off also removes it from the ray, so it never hides what is behind it.
func set_enabled(value: bool) -> void:
	enabled = value
	for child in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", not value)
