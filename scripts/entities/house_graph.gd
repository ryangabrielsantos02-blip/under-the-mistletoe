class_name HouseGraph
extends RefCounted
## The spots the Yule Man can stand on, and which ones connect. Matches tools/gen/house.py.

const NODES: Dictionary = {
	# Dining room, kitchen, study
	"d_west": Vector3(-10, 0, -6), "d_mid": Vector3(-8, 0, -6), "d_door": Vector3(-8, 0, -3),
	"d_kdoor": Vector3(-5, 0, -6), "k_ddoor": Vector3(-3, 0, -6), "k_mid": Vector3(0, 0, -6),
	"k_door": Vector3(0, 0, -3), "k_sdoor": Vector3(3, 0, -6), "st_kdoor": Vector3(5, 0, -6),
	"st_mid": Vector3(8, 0, -6), "st_door": Vector3(8, 0, -3), "st_east": Vector3(10, 0, -8),
	# Living room
	"l_ddoor": Vector3(-8, 0, -1), "l_kdoor": Vector3(0, 0, -1), "l_west": Vector3(-8, 0, 2),
	"l_mid": Vector3(-3, 0, 3), "l_east": Vector3(1, 0, 3), "l_pdoor": Vector3(3, 0, 2),
	"l_bdoor": Vector3(3, 0, 7),
	# Present room and bathroom
	"p_door": Vector3(8, 0, -1), "p_west": Vector3(5, 0, 2), "p_mid": Vector3(8, 0, 2),
	"bath_door": Vector3(5, 0, 7), "bath_mid": Vector3(8, 0, 8),
	# Front hall
	"h_mouth": Vector3(-11, 0, 4), "h_mid": Vector3(-16, 0, 4), "h_end": Vector3(-19, 0, 4),
	# Stairs
	"s_start": Vector3(-5, 0, 9), "s_bottom": Vector3(-4, 0, 9),
	"s_top": Vector3(4, 4, 9), "s_end": Vector3(5, 4, 9),
	# Upstairs
	"u_land": Vector3(6, 4, 6), "u_east": Vector3(6, 4, 2), "u_north": Vector3(6, 4, -1),
	"u_gal_mid": Vector3(0, 4, -1), "u_gal_west": Vector3(-8, 4, -1),
	"bed_p_door": Vector3(-8, 4, -3), "bed_p": Vector3(-8, 4, -6),
	"u_bath_door": Vector3(0, 4, -3), "u_bath": Vector3(0, 4, -6),
	"bed_c_door": Vector3(6, 4, -3), "bed_c": Vector3(8, 4, -6),
	"play_door": Vector3(7, 4, 2), "play": Vector3(10, 4, 2),
}

const EDGES: Array = [
	["d_west", "d_mid"], ["d_mid", "d_door"], ["d_mid", "d_kdoor"],
	["d_kdoor", "k_ddoor"], ["k_ddoor", "k_mid"], ["k_mid", "k_door"], ["k_mid", "k_sdoor"],
	["k_sdoor", "st_kdoor"], ["st_kdoor", "st_mid"], ["st_mid", "st_door"], ["st_mid", "st_east"],
	["d_door", "l_ddoor"], ["k_door", "l_kdoor"], ["st_door", "p_door"],
	["l_ddoor", "l_west"], ["l_ddoor", "l_kdoor"], ["l_west", "l_mid"], ["l_kdoor", "l_mid"],
	["l_kdoor", "l_east"], ["l_mid", "l_east"], ["l_east", "l_pdoor"], ["l_east", "l_bdoor"],
	["l_pdoor", "p_west"], ["p_west", "p_mid"], ["p_mid", "p_door"],
	["l_bdoor", "bath_door"], ["bath_door", "bath_mid"],
	["l_west", "h_mouth"], ["h_mouth", "h_mid"], ["h_mid", "h_end"],
	["l_west", "s_start"], ["l_mid", "s_start"], ["s_start", "s_bottom"],
	["s_bottom", "s_top"], ["s_top", "s_end"], ["s_end", "u_land"],
	["u_land", "u_east"], ["u_east", "u_north"], ["u_east", "play_door"], ["play_door", "play"],
	["u_north", "u_gal_mid"], ["u_gal_mid", "u_gal_west"], ["u_north", "bed_c_door"],
	["bed_c_door", "bed_c"], ["u_gal_mid", "u_bath_door"], ["u_bath_door", "u_bath"],
	["u_gal_west", "bed_p_door"], ["bed_p_door", "bed_p"],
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
