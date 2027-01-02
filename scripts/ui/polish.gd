extends CanvasLayer
## Old-tape look over the 3D view (under the HUD), a fade in from black,
## a crosshair dot and small time cards when a new part starts.

const SHADER: String = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
float noise(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 from_centre = SCREEN_UV - 0.5;
	// Colours drift apart towards the edges, like a worn lens.
	vec2 shift = from_centre * 0.007;
	vec3 c = vec3(texture(screen, SCREEN_UV + shift).r, texture(screen, SCREEN_UV).g,
		texture(screen, SCREEN_UV - shift).b);
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, 0.82);
	c += vec3(-0.006, 0.0, 0.012) * (1.0 - grey);  // cold shadows
	c += (noise(floor(FRAGCOORD.xy) + floor(TIME * 18.0) * 7.31) - 0.5) * 0.07;
	c *= 1.0 - 0.06 * step(1.0, mod(floor(FRAGCOORD.y), 2.0));  // scanlines
	c *= 1.0 - smoothstep(0.15, 0.6, dot(from_centre, from_centre)) * 0.9;
	COLOR = vec4(c, 1.0);
}"""

var _cards: CanvasLayer = CanvasLayer.new()
var _card: Label = Label.new()
var _shown: Array[String] = []
var _bars: Array[ColorRect] = []  # letterbox, top and bottom
var _letterbox: float = 0.0


func _ready() -> void:
	add_to_group("polish")
	layer = 0
	var film := ColorRect.new()
	film.set_anchors_preset(Control.PRESET_FULL_RECT)
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	film.material = material
	add_child(film)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.45)
	dot.position = Vector2(159, 119)
	dot.size = Vector2(2, 2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)

	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
	_cards.layer = 2
	add_child(_cards)
	_card.position = Vector2(10, 128)
	_card.add_theme_font_size_override("font_size", 11)
	_card.add_theme_constant_override("outline_size", 4)
	_card.add_theme_color_override("font_outline_color", Color.BLACK)
	_card.modulate.a = 0.0
	_cards.add_child(_card)

	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.add_child(black)
	var fade := create_tween()
	fade.tween_property(black, "modulate:a", 0.0, 2.0)
	fade.tween_callback(black.queue_free)

	Game.stage_changed.connect(_on_stage_changed)


func _on_stage_changed(stage: int) -> void:
	if stage == Game.Stage.BLACKOUT:
		card("11:59 PM\nLights out")
	elif stage == Game.Stage.SEARCH:
		card("11:59 PM\nHide and seek")


## Cutscene cameras drift a little, as if someone were holding them.
func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var cutscene: bool = camera != null and camera.get_parent().name != "Head"
	# Black bars slide in whenever the story has the camera.
	_letterbox = move_toward(_letterbox, 22.0 if cutscene else 0.0, delta * 60.0)
	_bars[0].size = Vector2(320, _letterbox)
	_bars[1].position = Vector2(0, 240.0 - _letterbox)
	_bars[1].size = Vector2(320, _letterbox)
	if not cutscene:
		return
	var t: float = Time.get_ticks_msec() / 1000.0
	camera.h_offset = sin(t * 0.9) * 0.012 + sin(t * 2.3) * 0.004
	camera.v_offset = cos(t * 1.3) * 0.009


## A short cutaway: the camera slides from one spot to another while it turns
## from one target to the next, then hands the view back.
func shot(from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3, seconds: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player.get("is_hidden"):
		return
	var was_frozen: bool = player.get("frozen")
	player.set("frozen", true)
	var previous: Camera3D = get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.fov = 60.0
	get_tree().current_scene.add_child(camera)
	var start := Transform3D(Basis(), from).looking_at(look_from)
	camera.global_transform = start
	camera.make_current()
	var tween := camera.create_tween()
	tween.tween_property(camera, "global_transform",
		Transform3D(Basis(), to).looking_at(look_to), seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	await get_tree().create_timer(0.4, false).timeout
	previous.make_current()
	camera.queue_free()
	player.set("frozen", was_frozen)


## Types the card out, holds it, fades it. Each one shows once.
func card(text: String) -> void:
	if text in _shown:
		return
	_shown.append(text)
	_card.text = text
	_card.visible_ratio = 0.0
	_card.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_card, "visible_ratio", 1.0, text.length() * 0.07)
	tween.tween_interval(3.0)
	tween.tween_property(_card, "modulate:a", 0.0, 1.0)
