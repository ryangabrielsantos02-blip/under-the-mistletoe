class_name MistletoeSpot
extends Node3D
## A hung sprig. In the dark it glows, and his cult forbids taking anyone from under it.

const RADIUS: float = 1.3  # how close the child must stand

var tested: float = 0.0  # seconds he has spent circling it
var burned: bool = false

var _light: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	add_to_group("sprigs")
	_light.light_color = Color(0.4, 1.0, 0.5)
	_light.light_energy = 1.5
	_light.omni_range = 3.5
	_light.position.y = -0.3
	add_child(_light)
	Game.stage_changed.connect(func(stage: int) -> void: _light.visible = stage == Game.Stage.SEARCH)
	_light.visible = false


func protects(point: Vector3) -> bool:
	if burned or not is_visible_in_tree() or Game.stage != Game.Stage.SEARCH:
		return false
	var flat := Vector2(point.x - global_position.x, point.z - global_position.z)
	return flat.length() <= RADIUS and absf(point.y - floor_position().y) < 1.5


func floor_position() -> Vector3:
	return Vector3(global_position.x, floorf(global_position.y / 4.0) * 4.0, global_position.z)


func burn() -> void:
	burned = true
	Game.sprig_burned = true
	get_parent().hide()  # the leaves and this glow
	get_tree().call_group("dialogue", "say", "", "He tears the mistletoe down.", 2.5)
