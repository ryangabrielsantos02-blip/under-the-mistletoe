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
