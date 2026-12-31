extends SpotLight3D
## Under the camera. F switches it on and off.

@export var click_sound: AudioStream

var _audio: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	spot_range = 9.0
	spot_angle = 28.0
	light_energy = 2.0
	light_color = Color(1.0, 0.93, 0.8)
	position = Vector3(0.15, -0.15, 0.0)
	visible = false
	add_child(_audio)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight"):
		visible = not visible
		if click_sound != null:
			_audio.stream = click_sound
			_audio.play()
