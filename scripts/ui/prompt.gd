extends Label
## The "[E] ..." text on the HUD.


func _ready() -> void:
	add_to_group("prompt")
	text = ""


func show_prompt(value: String) -> void:
	text = value
