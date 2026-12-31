extends Node
## Cuts every room light during BLACKOUT and SEARCH, and brings them back otherwise.

@export var dark_ambient: Color = Color(0.12, 0.17, 0.35)
@export var dark_energy: float = 0.3
@export var power_cut_sound: AudioStream

var is_dark: bool = false

var _environment: Environment
var _normal_color: Color
var _normal_energy: float
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_audio)
	var world := get_node("../../WorldEnvironment") as WorldEnvironment
	# A copy, so the dark values never stick to the saved resource.
	_environment = world.environment.duplicate()
	world.environment = _environment
	_normal_color = _environment.ambient_light_color
	_normal_energy = _environment.ambient_light_energy
	Game.stage_changed.connect(_on_stage_changed)


func _on_stage_changed(stage: int) -> void:
	var dark: bool = stage == Game.Stage.BLACKOUT or stage == Game.Stage.SEARCH
	if dark == is_dark:
		return
	is_dark = dark
	if dark:
		_cut_power()
	else:
		_set_lights(true)


func _cut_power() -> void:
	for i in 3:
		_set_lights(false)
		await get_tree().create_timer(0.08, false).timeout
		_set_lights(true)
		await get_tree().create_timer(0.12, false).timeout
	if not is_dark:
		return
	_set_lights(false)
	if power_cut_sound != null:
		_audio.stream = power_cut_sound
		_audio.play()


func _set_lights(on: bool) -> void:
	for light in get_node("../../House/Lights").get_children():
		(light as Light3D).visible = on
	_environment.ambient_light_color = _normal_color if on else dark_ambient
	_environment.ambient_light_energy = _normal_energy if on else dark_energy
