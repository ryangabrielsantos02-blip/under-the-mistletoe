class_name HouseGraph
extends RefCounted
## The spots the Yule Man can stand on, and which ones connect. Matches tools/gen/house.py.

const NODES: Dictionary = {
	# Kitchen
	"k_west": Vector3(-6, 0, -4), "k_door": Vector3(-2.4, 0, -3),
	"k_mid": Vector3(0, 0, -3), "k_east": Vector3(6, 0, -3),
	# Living room
	"l_door": Vector3(-2.4, 0, -1), "l_west": Vector3(-5.5, 0, 2),
	"l_mid": Vector3(-1, 0, 2), "l_east": Vector3(3, 0, 0), "l_bath": Vector3(3, 0, 3),
	# Present room and bathroom
	"p_door": Vector3(6, 0, -1), "p_mid": Vector3(5, 0, 0), "bath": Vector3(5, 0, 3),
	# Front hall
	"h_mouth": Vector3(-7, 0, 4), "h_mid": Vector3(-12, 0, 4), "h_end": Vector3(-15, 0, 4),
	# Stairs
	"s_start": Vector3(-5, 0, 5), "s_bottom": Vector3(-4, 0, 5),
	"s_top": Vector3(4, 4, 5), "s_end": Vector3(5, 4, 5),
	# Upstairs
	"u_land": Vector3(6, 4, 3), "u_east": Vector3(5, 4, -1),
	"u_mid": Vector3(0, 4, -1), "u_west": Vector3(-5, 4, -1),
	"bed_a": Vector3(-5, 4, -3), "u_bath": Vector3(0, 4, -3), "bed_b": Vector3(5, 4, -3),
}

const EDGES: Array = [
	["k_west", "k_door"], ["k_door", "k_mid"], ["k_mid", "k_east"],
	["k_door", "l_door"], ["k_east", "p_door"],
	["l_door", "l_west"], ["l_door", "l_mid"], ["l_west", "l_mid"],
	["l_mid", "l_east"], ["l_mid", "l_bath"], ["l_east", "l_bath"],
	["l_east", "p_mid"], ["p_mid", "p_door"], ["l_bath", "bath"],
	["l_west", "h_mouth"], ["h_mouth", "h_mid"], ["h_mid", "h_end"],
	["l_west", "s_start"], ["s_start", "s_bottom"], ["s_bottom", "s_top"],
	["s_top", "s_end"], ["s_end", "u_land"],
	["u_land", "u_east"], ["u_east", "u_mid"], ["u_mid", "u_west"],
	["u_west", "bed_a"], ["u_mid", "u_bath"], ["u_east", "bed_b"],
]


static func neighbours(id: String) -> Array[String]:
	var found: Array[String] = []
	for edge: Array in EDGES:
		if edge[0] == id:
			found.append(edge[1])
		elif edge[1] == id:
			found.append(edge[0])
	return found


## First step on the shortest route (fewest hops). Returns from_id if already there.
static func next_hop(from_id: String, to_id: String) -> String:
	if from_id == to_id:
		return from_id
	# Search backwards from the goal, so the parent of from_id is the next step.
	var parent: Dictionary = {to_id: to_id}
	var queue: Array[String] = [to_id]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for other in neighbours(current):
			if not parent.has(other):
				parent[other] = current
				queue.append(other)
	return parent.get(from_id, from_id)
