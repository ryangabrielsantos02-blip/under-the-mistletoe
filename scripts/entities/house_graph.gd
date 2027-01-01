class_name HouseGraph
extends RefCounted
## The spots Santa walks between, and which ones connect. Matches tools/gen/house.py.

const NODES: Dictionary = {
	"h_end": Vector3(-17, 0, 3),
	"h_mid": Vector3(-12, 0, 3),
	"h_mouth": Vector3(-9, 0, 3),
	"c_hall": Vector3(-7, 0, 3),
	"c_mid": Vector3(-6, 0, 3),
	"c_dining": Vector3(-6, 0, 1),
	"c_living": Vector3(-5, 0, 3),
	"c_laundry": Vector3(-6, 0, 5),
	"d_coat": Vector3(-6, 0, -1),
	"d_mid": Vector3(-6, 0, -4),
	"d_kit": Vector3(-3, 0, -3),
	"k_dine": Vector3(-1, 0, -3),
	"k_mid": Vector3(1, 0, -3),
	"k_live": Vector3(1, 0, -1),
	"k_pantry": Vector3(3, 0, -3),
	"pa_west": Vector3(4.8, 0, -3),
	"pa_east": Vector3(5.2, 0, -4),
	"st_pantry": Vector3(7, 0, -4),
	"st_mid": Vector3(8, 0, -4),
	"st_back": Vector3(7, 0, -3),
	"st_far": Vector3(10, 0, -6),
	"l_kitchen": Vector3(1, 0, 1),
	"l_mid": Vector3(1, 0, 4),
	"l_coat": Vector3(-3, 0, 3),
	"l_laundry": Vector3(-3, 0, 7),
	"l_back": Vector3(5, 0, 3),
	"s_start": Vector3(-3.45, 0, 7),
	"s_bottom": Vector3(-3.45, 0, 9),
	"b_north": Vector3(7, 0, -1),
	"b_mid": Vector3(7, 0, 1),
	"b_living": Vector3(7, 0, 3),
	"b_bath": Vector3(7, 0, 6),
	"p_door": Vector3(9, 0, 1),
	"p_mid": Vector3(11, 0, 1),
	"bath_door": Vector3(9, 0, 6),
	"bath_mid": Vector3(10, 0, 6),
	"la_living": Vector3(-5, 0, 7),
	"la_coat": Vector3(-6, 0, 7),
	"s_top": Vector3(5, 4, 9),
	"u_land": Vector3(7, 4, 9),
	"u_hall_s": Vector3(7, 4, 5),
	"u_hall_mid": Vector3(7, 4, 1),
	"u_hall_n": Vector3(7, 4, -1),
	"yours_door": Vector3(7, 4, -3),
	"yours": Vector3(9, 4, -5),
	"play_door": Vector3(9, 4, 1),
	"play": Vector3(11, 4, 1),
	"gal_east": Vector3(4, 4, 1),
	"gal_mid": Vector3(0, 4, 1),
	"gal_west": Vector3(-4, 4, 1),
	"par_door": Vector3(-4, 4, -1),
	"par": Vector3(-6, 4, -4),
	"par_bath": Vector3(-3, 4, -3),
	"ub_door": Vector3(0, 4, -1),
	"ub_mid": Vector3(0, 4, -3),
	"ub_west": Vector3(-1, 4, -3),
	"ub_east": Vector3(1, 4, -3),
	"box_door": Vector3(4, 4, -1),
	"box_mid": Vector3(4, 4, -3),
	"box_west": Vector3(3, 4, -3),
}

const EDGES: Array = [
	["h_end", "h_mid"],
	["h_mid", "h_mouth"],
	["h_mouth", "c_hall"],
	["c_hall", "c_mid"],
	["c_mid", "c_dining"],
	["c_mid", "c_living"],
	["c_mid", "c_laundry"],
	["c_dining", "d_coat"],
	["d_coat", "d_mid"],
	["d_mid", "d_kit"],
	["d_kit", "k_dine"],
	["k_dine", "k_mid"],
	["k_mid", "k_live"],
	["k_mid", "k_pantry"],
	["k_pantry", "pa_west"],
	["pa_west", "pa_east"],
	["pa_east", "st_pantry"],
	["st_pantry", "st_mid"],
	["st_mid", "st_back"],
	["st_mid", "st_far"],
	["k_live", "l_kitchen"],
	["l_kitchen", "l_mid"],
	["l_mid", "l_coat"],
	["l_mid", "l_back"],
	["l_mid", "l_laundry"],
	["l_coat", "l_laundry"],
	["c_living", "l_coat"],
	["l_laundry", "la_living"],
	["la_living", "la_coat"],
	["la_coat", "c_laundry"],
	["l_laundry", "s_start"],
	["s_start", "s_bottom"],
	["s_bottom", "s_top"],
	["s_top", "u_land"],
	["st_back", "b_north"],
	["b_north", "b_mid"],
	["b_mid", "b_living"],
	["b_living", "b_bath"],
	["b_living", "l_back"],
	["b_mid", "p_door"],
	["p_door", "p_mid"],
	["b_bath", "bath_door"],
	["bath_door", "bath_mid"],
	["u_land", "u_hall_s"],
	["u_hall_s", "u_hall_mid"],
	["u_hall_mid", "u_hall_n"],
	["u_hall_n", "yours_door"],
	["yours_door", "yours"],
	["u_hall_mid", "play_door"],
	["play_door", "play"],
	["u_hall_mid", "gal_east"],
	["gal_east", "gal_mid"],
	["gal_mid", "gal_west"],
	["gal_west", "par_door"],
	["par_door", "par"],
	["par", "par_bath"],
	["par_bath", "ub_west"],
	["ub_west", "ub_mid"],
	["ub_mid", "ub_door"],
	["ub_door", "gal_mid"],
	["ub_mid", "ub_east"],
	["ub_east", "box_west"],
	["box_west", "box_mid"],
	["box_mid", "box_door"],
	["box_door", "gal_east"],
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
