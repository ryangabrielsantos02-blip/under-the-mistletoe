extends Interactable
## A closet or wardrobe you can hide in during the blackout.

var place: String         # used in hints: "the front hall closet"
var inside: Vector3       # floor under you while hidden
var yaw: float            # the way you face, looking out
var front: Vector3        # where he stands to listen
var doors: Array = []     # model doors to hide while you look out
var slats: bool = true    # draw slats over the view (the wardrobe has real ones)

var occupied: bool = false


func setup(data: Dictionary) -> void:
	place = data["place"]
	prompt_text = "Hide in " + place
	position = data["at"]
	inside = data["inside"]
	yaw = data["yaw"]
	front = data["front"]
	slats = data.get("slats", true)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = data["size"]
	shape.shape = box
	add_child(shape)


func interact(player: Node3D) -> void:
	if not enabled:
		return
	occupied = true
	player.set_hidden(true, inside)
	player.rotation.y = yaw
	player.get_node("Head").rotation.x = 0.0
	for door: Node3D in doors:
		door.hide()
	interacted.emit()


func leave() -> void:
	occupied = false
	for door: Node3D in doors:
		door.show()
