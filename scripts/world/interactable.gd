class_name Interactable
extends StaticBody3D
## Anything the child can use with E. Sits on collision layer 2 so it never blocks walking.

signal interacted

@export var prompt_text: String = "Use"
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0


func get_prompt() -> String:
	return "[Click] %s" % prompt_text if enabled else ""


func interact(_player: Node3D) -> void:
	if not enabled:
		return
	if OS.is_debug_build():
		print("Used: %s" % name)
	interacted.emit()


## Turning it off also removes it from the ray, so it never hides what is behind it.
func set_enabled(value: bool) -> void:
	enabled = value
	for child in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", not value)
