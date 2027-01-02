extends Node3D
## Builds the chore objects in code. All positions are in the table below.
## The other props still use the old house layout, so they stay off until their act is rebuilt.
## Block shapes for now; the Christmas models replace them later.

const CHORES: Array[Dictionary] = [
	{"id": "back_door", "prompt": "Lock the back door", "pos": Vector3(11.6, 1.2, -17.25),
		"hit": Vector3(2.4, 2.4, 0.1)},
	{"id": "porch", "prompt": "Turn off the porch light", "pos": Vector3(6.6, 1.6, -2.4),
		"hit": Vector3(0.4, 0.35, 0.15)},
	{"id": "dishes", "prompt": "Put away the dishes", "pos": Vector3(13.8, 1.15, -16.9),
		"hit": Vector3(0.9, 0.4, 0.6), "hold": 2.5},
	{"id": "laundry", "prompt": "Do the laundry", "pos": Vector3(8.0, 0.8, -15.4),
		"hit": Vector3(1.1, 1.4, 1.1), "hold": 4.0},
	{"id": "table", "prompt": "Clear the table", "pos": Vector3(12.6, 1.15, -8.7),
		"hit": Vector3(2.7, 0.35, 1.6), "hold": 3.0},
	{"id": "trash", "prompt": "Bag up the trash", "pos": Vector3(11.4, 0.6, -12.3),
		"hit": Vector3(1.0, 1.3, 1.0), "hold": 3.5},
]

## offset = where the child's feet go while hidden, facing = which way they look.
const HIDES: Array[Dictionary] = [
	{"name": "Couch", "prompt": "Hide behind the couch", "pos": Vector3(3.6, 0.45, 0.95),
		"size": Vector3(1.8, 0.9, 0.7), "offset": Vector3(0, -0.95, -0.4), "facing": PI,
		"risk": 0.4, "color": Color(0.25, 0.3, 0.2)},
	{"name": "Sideboard", "prompt": "Hide in the sideboard", "pos": Vector3(-9.3, 1.1, -7.4),
		"size": Vector3(1.0, 2.2, 0.9), "offset": Vector3(0, -1.1, 0), "facing": -PI * 0.75,
		"risk": 0.3, "color": Color(0.28, 0.17, 0.09)},
	{"name": "PantryShelf", "prompt": "Hide in the pantry", "pos": Vector3(5.3, 1.1, -5.4),
		"size": Vector3(1.0, 2.2, 0.9), "offset": Vector3(0, -1.1, 0), "facing": PI * 0.75,
		"risk": 0.25, "color": Color(0.28, 0.17, 0.09)},
	{"name": "Basket", "prompt": "Hide in the laundry", "pos": Vector3(-9.3, 0.6, 9.3),
		"size": Vector3(1.0, 1.2, 0.9), "offset": Vector3(0, -0.6, 0), "facing": -PI * 0.25,
		"risk": 0.25, "color": Color(0.6, 0.55, 0.4)},
	{"name": "Tub", "prompt": "Hide in the tub", "pos": Vector3(11.1, 0.3, 7.4),
		"size": Vector3(1.5, 0.6, 0.9), "offset": Vector3(0, -0.6, 0), "facing": PI * 0.25,
		"risk": 0.35, "color": Color(0.8, 0.82, 0.85)},
	{"name": "Closet", "prompt": "Hide in the closet", "pos": Vector3(-9.3, 5.1, -7.4),
		"size": Vector3(1.0, 2.2, 0.9), "offset": Vector3(0, -1.1, 0), "facing": -PI * 0.75,
		"risk": 0.2, "color": Color(0.28, 0.17, 0.09)},
	{"name": "UpstairsTub", "prompt": "Hide in the tub", "pos": Vector3(1.1, 4.3, -5.4),
		"size": Vector3(1.5, 0.6, 0.9), "offset": Vector3(0, -0.6, 0), "facing": PI,
		"risk": 0.3, "color": Color(0.8, 0.82, 0.85)},
	{"name": "Crate", "prompt": "Hide in the big box", "pos": Vector3(5.3, 4.7, -5.3),
		"size": Vector3(1.1, 1.4, 1.1), "offset": Vector3(0, -0.7, 0), "facing": PI * 0.75,
		"risk": 0.2, "color": Color(0.45, 0.33, 0.18)},
	{"name": "Wardrobe", "prompt": "Hide in your wardrobe", "pos": Vector3(11.3, 5.1, -7.4),
		"size": Vector3(1.0, 2.2, 0.9), "offset": Vector3(0, -1.1, 0), "facing": PI * 0.75,
		"risk": 0.35, "color": Color(0.28, 0.17, 0.09)},
]

## One possible spot per room. Each night six rooms get a present:
## three are red (the globe and two traps), three hold a clue.
const PRESENTS: Array[Dictionary] = [
	{"room": "dining", "pos": Vector3(-9.2, 0.25, -0.8)},
	{"room": "kitchen", "pos": Vector3(-1.2, 0.25, -5.2)},
	{"room": "study", "pos": Vector3(11.2, 0.25, -2.8)},
	{"room": "present", "pos": Vector3(13.2, 0.25, 3.2)},
	{"room": "laundry", "pos": Vector3(-9.2, 0.25, 6.8)},
	{"room": "parents", "pos": Vector3(-2.8, 4.25, -6.6)},
	{"room": "upper_bath", "pos": Vector3(-1.3, 4.25, -5.3)},
	{"room": "boxroom", "pos": Vector3(2.8, 4.25, -5.3)},
	{"room": "child", "pos": Vector3(6.8, 4.25, -7.2)},
	{"room": "playroom", "pos": Vector3(13.2, 4.25, 3.2)},
]

const RIDDLES: Dictionary = {
	"dining": ["Where the family sits to eat.", "Downstairs, through the coat room, north.",
		"Near the table you set tonight."],
	"kitchen": ["Look where supper is made.", "Between the dining table and the pantry.",
		"Downstairs, north of the living room."],
	"study": ["Downstairs, where Dad does his paperwork.", "Past the pantry.",
		"At the top of the back hall, ground floor."],
	"present": ["The room where the wrapping is done.", "Downstairs, off the back hall.",
		"Below the playroom."],
	"laundry": ["Where wet clothes tumble.", "Downstairs, off the coat room, to the south.",
		"By the foot of the stairs, through the west door."],
	"parents": ["Where Mom and Dad sleep.", "Upstairs, the far western room.",
		"At the west end of the gallery."],
	"upper_bath": ["Upstairs, where the water runs.", "Between Mom and Dad and the old boxes.",
		"Above the kitchen."],
	"boxroom": ["Where old things are packed away.", "Upstairs, off the gallery, to the east.",
		"Among the cardboard."],
	"child": ["Where you woke up tonight.", "Upstairs, the north-east bedroom.",
		"Above the study."],
	"playroom": ["Where your toys are.", "Upstairs, off the hall, to the east.",
		"Above the wrapping room."],
}


## Things to lure him with, and the shrine that shows what he worships.
const BAUBLES: Array[Vector3] = [
	Vector3(-2.0, 0.15, 2.0), Vector3(12.0, 0.15, -0.8), Vector3(-8.0, 0.15, -2.0),
	Vector3(3.4, 0.15, -1.0), Vector3(2.0, 4.15, 1.4), Vector3(6.6, 4.15, 7.0),
	Vector3(-5.0, 0.15, 9.0),
]
const MUSIC_BOXES: Array[Vector3] = [
	Vector3(3.0, 0.9, 7.4), Vector3(13.3, 0.9, -1.3), Vector3(-2.7, 0.9, -7.3), Vector3(13.3, 4.9, -1.3),
]


## Small wrong things as the list gets shorter: after this many chores, a sound from
## somewhere the child is not, and what they tell themselves about it.
const UNEASE: Dictionary = {
	2: {"sound": preload("res://assets/audio/sfx/far_dishes.ogg"), "pos": Vector3(13.8, 1.2, -16.0),
		"line": "...Did something move in the kitchen? Probably the plates settling."},
	4: {"sound": preload("res://assets/audio/sfx/footstep_2.ogg"), "pos": Vector3(10.0, 5.0, -8.0),
		"line": "Was that upstairs? ...No. Old house. It does that."},
	5: {"sound": preload("res://assets/audio/sfx/door_close.ogg"), "pos": Vector3(10.0, 5.0, -3.0),
		"line": "Okay. I know I didn't leave a door open up there."},
}


func _ready() -> void:
	for data in CHORES:
		_build(data)
	Game.task_completed.connect(_on_task_completed)


func _on_task_completed(_task_id: String) -> void:
	var count: int = Game.done_tasks.size()
	if not UNEASE.has(count):
		return
	await get_tree().create_timer(1.5, false).timeout
	if Game.stage != Game.Stage.CHORES:
		return
	var beat: Dictionary = UNEASE[count]
	var audio := AudioStreamPlayer3D.new()
	audio.stream = beat["sound"]
	audio.position = beat["pos"]
	audio.unit_size = 8.0
	add_child(audio)
	audio.play()
	audio.finished.connect(audio.queue_free)
	get_tree().call_group("dialogue", "say", "You", beat["line"], 3.5)


## For the later acts, once their positions fit the new house.
func _build_later_acts() -> void:
	for pos in BAUBLES:
		var bauble := Bauble.new()
		bauble.position = pos
		bauble.add_child(_shape(Vector3(0.35, 0.3, 0.35)))
		add_child(bauble)
	for pos in MUSIC_BOXES:
		var music_box := MusicBox.new()
		music_box.position = pos
		music_box.add_child(_shape(Vector3(0.4, 0.35, 0.4)))
		music_box.add_child(_mesh(Vector3(0.35, 0.22, 0.25), Vector3.ZERO, Color(0.55, 0.4, 0.1)))
		music_box.add_child(_mesh(Vector3(0.5, 0.75, 0.4), Vector3(0, -0.5, 0), Color(0.3, 0.18, 0.1)))
		add_child(music_box)
	var shrine := Shrine.new()
	shrine.position = Vector3(9.0, 0.0, -7.5)
	add_child(shrine)
	_build_presents()
	for data in HIDES:
		_build_hide(data)


## Debug builds: M hangs every sprig, for testing safe spots after a stage jump.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if OS.is_debug_build() and key != null and key.pressed and not key.echo and key.keycode == KEY_M:
		for child in get_children():
			var chore := child as Chore
			if chore != null and chore.task_id.begins_with("mistletoe"):
				chore.result.show()


func _build(data: Dictionary) -> void:
	var id: String = data["id"]
	var pos: Vector3 = data["pos"]
	var hit: Vector3 = data["hit"]

	var chore := Chore.new()
	chore.name = id
	chore.task_id = id
	chore.prompt_text = data["prompt"]
	chore.position = pos
	chore.hold_time = data.get("hold", 0.0)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = hit
	shape.shape = box
	chore.add_child(shape)

	var result := Node3D.new()
	result.visible = id in Game.done_tasks
	chore.add_child(result)
	chore.result = result

	chore.done_sound = {"back_door": Synth.rattle(), "porch": preload("res://assets/audio/sfx/light_switch.ogg"),
		"dishes": preload("res://assets/audio/sfx/far_dishes.ogg"),
		"table": preload("res://assets/audio/sfx/far_dishes.ogg")}.get(id)
	# A floating hint, seen through walls until the chore is done.
	var marker := Label3D.new()
	marker.text = data["prompt"] + "\nv"
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.fixed_size = true
	marker.pixel_size = 0.002
	marker.font_size = 24
	marker.modulate = Color(1.0, 0.85, 0.4, 0.85)
	marker.position.y = 0.6
	chore.add_child(marker)
	chore.marker = marker
	# The model already has the door, switch and plates, so these are only hit boxes.
	if id == "porch":
		chore.interacted.connect(func() -> void: (get_node("../House/Lights/Porch") as Light3D).hide())
	add_child(chore)


func _build_presents() -> void:
	var order: Array = range(PRESENTS.size())
	order.shuffle()
	order.resize(6)
	var globe_room: String = PRESENTS[order[0]]["room"]
	var lines: Array = (RIDDLES[globe_room] as Array).duplicate()
	lines.shuffle()
	var wrapping: Array[Color] = [Color(0.15, 0.4, 0.2), Color(0.15, 0.2, 0.55), Color(0.75, 0.75, 0.8)]
	for i in order.size():
		var present := PresentBox.new()
		present.name = "Present_" + str(PRESENTS[order[i]]["room"])
		present.position = PRESENTS[order[i]]["pos"]
		var red: bool = i < 3
		if i == 0:
			present.content = PresentBox.Content.GLOBE
		elif red:
			present.content = PresentBox.Content.TRAP
		else:
			present.riddle = lines[i - 3]
		var color: Color = Color(0.7, 0.05, 0.05) if red else wrapping[i - 3]
		present.add_child(_shape(Vector3(0.5, 0.5, 0.5)))
		present.add_child(_mesh(Vector3(0.45, 0.4, 0.45), Vector3(0, -0.05, 0), color))
		var lid := _mesh(Vector3(0.5, 0.1, 0.5), Vector3(0, 0.18, 0), color.darkened(0.25))
		lid.add_child(_mesh(Vector3(0.52, 0.11, 0.08), Vector3.ZERO, Color(0.9, 0.75, 0.3)))
		present.add_child(lid)
		present.lid = lid
		add_child(present)


func _build_hide(data: Dictionary) -> void:
	var size: Vector3 = data["size"]
	var spot := HideSpot.new()
	spot.name = data["name"]
	spot.prompt_text = data["prompt"]
	spot.position = data["pos"]
	spot.hide_offset = data["offset"]
	spot.facing = data["facing"]
	spot.risk = data["risk"]
	spot.add_child(_shape(size))
	spot.add_child(_mesh(size, Vector3.ZERO, data["color"]))
	# A slightly smaller solid body so the child cannot walk through it.
	var solid := StaticBody3D.new()
	solid.add_child(_shape(size - Vector3.ONE * 0.1))
	spot.add_child(solid)
	add_child(spot)


func _shape(size: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	return shape


func _mesh(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	instance.mesh = mesh
	instance.position = pos
	return instance
