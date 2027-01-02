extends CanvasLayer
## Tells you where he is without showing him: the screen shakes, the edges turn
## red and your heart beats faster the closer he gets.

@export var heartbeat_sound: AudioStream
@export var reach: float = 10.0     # metres at which you start to notice
@export var shake: float = 0.035

var santa: Node3D
var level: float = 0.0              # 0 = safe, 1 = on top of you

var _edge: ColorRect = ColorRect.new()
var _slats: Control = Control.new()
var _label: Label = Label.new()
var _audio: AudioStreamPlayer = AudioStreamPlayer.new()
var _beat_wait: float = 0.0
var _last_distance: float = 0.0
var _sample_wait: float = 0.0

@onready var _player: CharacterBody3D = get_tree().get_first_node_in_group("player")


func _ready() -> void:
	layer = 0   # under the HUD, so the text stays readable
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	float d = length((UV - 0.5) * vec2(1.2, 1.0));
	COLOR = vec4(0.25, 0.0, 0.0, smoothstep(0.25, 0.65, d) * strength);
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	_edge.material = material
	for control: Control in [_slats, _edge]:
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(control)
	_slats.draw.connect(_draw_slats)
	_slats.hide()
	_label.position = Vector2(0, 150)
	_label.size = Vector2(320, 14)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 9)
	_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	add_child(_audio)
	if heartbeat_sound == null:
		heartbeat_sound = Synth._make(0.32, func(t: float) -> float:
			var second: float = maxf(t - 0.17, 0.0)
			return sin(TAU * 55.0 * t) * exp(-t * 28.0) + (sin(TAU * 48.0 * second) * exp(-second * 30.0) * 0.7 if second > 0.0 else 0.0))
	_audio.stream = heartbeat_sound


func show_slats(on: bool) -> void:
	_slats.visible = on


func _process(delta: float) -> void:
	var camera := _player.get_node("Head/Camera3D") as Camera3D
	var target: float = 0.0
	var distance: float = 0.0
	if santa != null and santa.visible and camera.current \
			and absf(santa.global_position.y - _player.global_position.y) < 2.5:
		distance = santa.global_position.distance_to(_player.global_position)
		target = clampf((reach - distance) / (reach - 1.5), 0.0, 1.0)
	level = move_toward(level, target, 1.5 * delta)

	var amount: float = shake * level * level
	camera.h_offset = randf_range(-amount, amount)
	camera.v_offset = randf_range(-amount, amount)
	(_edge.material as ShaderMaterial).set_shader_parameter("strength", level * 0.7)

	_beat_wait -= delta
	if level > 0.05 and _beat_wait <= 0.0:
		_beat_wait = lerpf(1.3, 0.42, level)
		_audio.volume_db = lerpf(-16.0, 2.0, level)
		_audio.play()

	# Say which way it is going.
	_sample_wait -= delta
	if target <= 0.0:
		_label.text = ""
		_last_distance = 0.0
	elif _sample_wait <= 0.0:
		_sample_wait = 0.4
		if _last_distance > 0.0 and distance < _last_distance - 0.15:
			_label.text = "He's getting closer..."
		elif _last_distance > 0.0 and distance > _last_distance + 0.15:
			_label.text = "He's moving away..."
		elif distance < 3.0:
			_label.text = "He's right there."
		_last_distance = distance


## Looking out through a closet door.
func _draw_slats() -> void:
	var dark := Color(0.02, 0.012, 0.008)
	_slats.draw_rect(Rect2(0, 0, 320, 52), dark)
	_slats.draw_rect(Rect2(0, 188, 320, 52), dark)
	_slats.draw_rect(Rect2(0, 0, 48, 240), dark)
	_slats.draw_rect(Rect2(272, 0, 48, 240), dark)
	for i in 7:
		_slats.draw_rect(Rect2(48, 64 + i * 19, 224, 8), dark)
