extends Node3D
## Winter night dressing, all in one node (add it under Story):
##  - the Silent Night props, placed by testing the real house with rays and shape queries,
##  - the window glass made see-through,
##  - snow falling over the whole town, but never inside the house.
## The props load from res://assets/silentnight/<name>/<name>.glb. Without them the
## props are simply skipped; the snow and the glass still work.

const PACK: String = "res://assets/silentnight/%s/%s.glb"
const UP: Vector3 = Vector3.UP

@export_group("Snow")
@export var snow_area: Rect2 = Rect2(-25.0, -50.0, 75.0, 85.0)   # x, z, width, depth
@export var house_min: Vector2 = Vector2(2.5, -19.0)             # the house footprint (x, z)
@export var house_max: Vector2 = Vector2(16.5, -0.5)
@export var snow_density: float = 0.12                           # flakes per square metre
@export var snow_height: float = 10.0
@export var fall_speed: float = 1.5

@export_group("Glass")
@export var glass_color: Color = Color(0.55, 0.65, 0.8, 0.16)

@export_group("Snowman")
@export var snowman_start: Vector3 = Vector3(9.5, 0.0, 7.0)      # front yard
@export var snowman_step: float = 1.3                            # closer each night
@export var snowman_closest_z: float = 2.0

var _flames: Array[OmniLight3D] = []
var _snowman: Node3D
var _friendly: Node3D   # stands there until the scary part
var _doors: Array[Node3D] = []


func _ready() -> void:
	# The house builds its collision and doors on its first frames.
	for i in 4:
		await get_tree().physics_frame
	for door in get_node("../../House/Doors").get_children():
		_doors.append(door as Node3D)
	_clear_glass()
	_decor()
	_snow()
	Game.stage_changed.connect(_on_stage_changed)


func _process(_delta: float) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	for i in _flames.size():
		_flames[i].light_energy = 0.5 + 0.18 * sin(t * 9.0 + i * 2.0) + 0.1 * sin(t * 23.0 + i)


# ------------------------------------------------------------------ window glass

func _clear_glass() -> void:
	var model: Node = get_node_or_null("../../House/Model/House")
	if model == null:
		return
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = glass_color
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var meshes: Array[Node] = model.find_children("Glass*", "MeshInstance3D", true, false)
	meshes.append_array(model.find_children("glass*", "MeshInstance3D", true, false))
	for node in meshes:
		var mesh_instance := node as MeshInstance3D
		for surface in mesh_instance.mesh.get_surface_count():
			mesh_instance.set_surface_override_material(surface, glass)
	print("Window glass made clear on %d meshes" % meshes.size())


# ------------------------------------------------------------------ props

func _decor() -> void:
	# Living room: the tree in a corner, torn gifts beside it, a NOEL sign on the far wall.
	var living: Vector3 = _anchor("Living")
	var tree_spot: Vector3 = _best_spot(living, 0.0, 0.7, 1.5, 4.5, true)
	if tree_spot != Vector3.INF:
		var tree := _place("christmas_tree_small", tree_spot, randf() * TAU, true)
		_light(tree_spot + Vector3(0, 1.6, 0), Color(1.0, 0.7, 0.4), 0.7, 4.0)
		for i in 3:
			var around: Vector3 = _best_spot(tree_spot, 0.0, 0.35, 0.7, 1.4, false)
			if around != Vector3.INF:
				_place("gift_box_torn", around, randf() * TAU, false)
		if tree == null:
			push_warning("Silent Night models not found in res://assets/silentnight")
	# Dining room: candles on the table, found by dropping a ray onto whatever is highest.
	var dining: Vector3 = _anchor("Dining")
	var table: Dictionary = _ray(Vector3(dining.x, 2.4, dining.z), Vector3(dining.x, 0.2, dining.z))
	if not table.is_empty() and table["position"].y > 0.55:
		_place("candles", table["position"], 0.0, false)
		_flame(table["position"] + Vector3(0, 0.45, 0))

	# Your room: the torn teddy bear on the floor.
	var yours: Vector3 = _anchor("Yours")
	var bear_spot: Vector3 = _best_spot(yours, 4.25, 0.25, 0.8, 3.0, false)
	if bear_spot != Vector3.INF:
		_place("teddy_bear_torn", bear_spot, randf() * TAU, false)

	# The wreath on the front door, inside and out (it swings with the door).
	_wreath()

	# The street: two candy-cane lamps and the snowman in the front yard.
	for x: float in [snowman_start.x - 7.0, snowman_start.x + 4.0]:
		var lamp := _place("lamppost_candy_cane", Vector3(x, 0.0, snowman_start.z + 1.0), PI, false)
		if lamp != null:
			_outside_light(Vector3(x, 2.7, snowman_start.z + 0.4))
	_snowman = _place("snowman_evil", snowman_start, 0.0, false)
	if _snowman != null:
		_snowman.basis = Basis.looking_at(Vector3(0, 0, 1), UP)   # faces the house
		_move_snowman()
	_friendly = _friendly_snowman()
	_friendly.position = snowman_start
	add_child(_friendly)
	_update_snowman()


func _on_stage_changed(_stage: int) -> void:
	_update_snowman()


## An ordinary snowman until the blackout, then the evil one takes its place.
func _update_snowman() -> void:
	var scary: bool = Game.stage >= Game.Stage.BLACKOUT
	if _snowman != null:
		_snowman.visible = scary
		_move_snowman()
	if _friendly != null:
		_friendly.visible = not scary


## Three snowballs, coal eyes, a carrot nose and a red scarf. Faces -Z, toward the house.
func _friendly_snowman() -> Node3D:
	var root := Node3D.new()
	var white := Color(0.88, 0.9, 0.95)
	var coal := Color(0.04, 0.04, 0.05)
	for ball: Array in [[0.5, 0.45], [0.36, 1.12], [0.25, 1.62]]:   # radius, height
		var sphere := SphereMesh.new()
		sphere.radius = ball[0]
		sphere.height = ball[0] * 2.0
		sphere.radial_segments = 10
		sphere.rings = 6
		_part(root, sphere, Vector3(0, ball[1], 0), white)
	for x: float in [-0.08, 0.08]:
		var eye := BoxMesh.new()
		eye.size = Vector3(0.05, 0.05, 0.05)
		_part(root, eye, Vector3(x, 1.69, -0.24), coal)
	var nose := CylinderMesh.new()
	nose.top_radius = 0.0
	nose.bottom_radius = 0.045
	nose.height = 0.22
	nose.radial_segments = 6
	_part(root, nose, Vector3(0, 1.61, -0.34), Color(0.95, 0.45, 0.1)).rotation.x = -PI / 2.0
	var scarf := CylinderMesh.new()
	scarf.top_radius = 0.23
	scarf.bottom_radius = 0.26
	scarf.height = 0.1
	scarf.radial_segments = 10
	_part(root, scarf, Vector3(0, 1.41, 0), Color(0.75, 0.08, 0.1))
	return root


func _part(root: Node3D, mesh: PrimitiveMesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	root.add_child(instance)
	return instance


## The evil one is a little closer every night.
func _move_snowman() -> void:
	if _snowman == null:
		return
	var z: float = maxf(snowman_start.z - snowman_step * Game.loop, snowman_closest_z)
	_snowman.global_position = Vector3(snowman_start.x, 0.0, z)


func _wreath() -> void:
	var door := get_node_or_null("../../House/Doors/Door") as Node3D
	if door == null:
		return
	var box: AABB = AABB()
	var first: bool = true
	for node in door.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		var part: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
		box = part if first else box.merge(part)
		first = false
	if first:
		return
	var center: Vector3 = box.get_center()
	for side: float in [-1.0, 1.0]:   # -1 = inside (house is toward -z), +1 = outside
		var wreath := _place("wreath", Vector3(center.x, 1.55, center.z + side * (box.size.z * 0.5 + 0.08)), 0.0, false)
		if wreath == null:
			return
		wreath.basis = Basis.looking_at(Vector3(0, 0, -side), UP)
		wreath.reparent(door)


# ------------------------------------------------------------------ snow

func _snow() -> void:
	var area_end: Vector2 = snow_area.end
	var strips: Array[Rect2] = [
		Rect2(snow_area.position.x, house_max.y, snow_area.size.x, area_end.y - house_max.y),               # front
		Rect2(snow_area.position.x, snow_area.position.y, snow_area.size.x, house_min.y - snow_area.position.y),  # back
		Rect2(snow_area.position.x, house_min.y, house_min.x - snow_area.position.x, house_max.y - house_min.y),  # west
		Rect2(house_max.x, house_min.y, area_end.x - house_max.x, house_max.y - house_min.y),               # east
	]
	var flake := QuadMesh.new()
	flake.size = Vector2(0.1, 0.1)
	var flake_material := StandardMaterial3D.new()
	flake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake_material.albedo_color = Color(0.9, 0.93, 1.0)
	flake.material = flake_material
	var lifetime: float = snow_height / fall_speed
	for rect in strips:
		if rect.size.x <= 0.5 or rect.size.y <= 0.5:
			continue
		var particles := GPUParticles3D.new()
		var process := ParticleProcessMaterial.new()
		process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		process.emission_box_extents = Vector3(rect.size.x * 0.5, 0.1, rect.size.y * 0.5)
		process.direction = Vector3(0.12, -1.0, 0.05)
		process.spread = 6.0
		process.initial_velocity_min = fall_speed * 0.85
		process.initial_velocity_max = fall_speed * 1.25
		process.gravity = Vector3.ZERO
		particles.process_material = process
		particles.draw_pass_1 = flake
		particles.amount = mini(int(rect.size.x * rect.size.y * snow_density), 4000)
		particles.lifetime = lifetime
		particles.preprocess = lifetime
		particles.local_coords = false
		particles.visibility_aabb = AABB(Vector3(-rect.size.x * 0.5 - 3.0, -snow_height - 2.0, -rect.size.y * 0.5 - 3.0),
				Vector3(rect.size.x + 6.0, snow_height + 4.0, rect.size.y + 6.0))
		particles.position = Vector3(rect.get_center().x, snow_height, rect.get_center().y)
		add_child(particles)


# ------------------------------------------------------------------ helpers

func _anchor(light_name: String) -> Vector3:
	var light := get_node_or_null("../../House/Lights/" + light_name) as Node3D
	if light == null:
		return Vector3.ZERO
	var y: float = 4.25 if light.global_position.y > 5.0 else 0.05
	return Vector3(light.global_position.x, y, light.global_position.z)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query)


## A free floor spot around a point: on the floor, clear of furniture, away from doors.
## edge = prefer the spot farthest from the centre (corners and walls).
func _best_spot(center: Vector3, floor_y: float, radius: float, min_d: float, max_d: float, edge: bool) -> Vector3:
	var fy: float = floor_y if floor_y > 0.0 else (center.y if center.y > 1.0 else 0.05)
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = radius
	var best: Vector3 = Vector3.INF
	var best_score: float = -INF
	var d: float = min_d
	while d <= max_d:
		for i in 12:
			var a: float = TAU * i / 12.0
			var p: Vector3 = Vector3(center.x + cos(a) * d, 0.0, center.z + sin(a) * d)
			var hit: Dictionary = _ray(Vector3(p.x, fy + 1.8, p.z), Vector3(p.x, fy - 0.6, p.z))
			if hit.is_empty() or absf(hit["position"].y - fy) > 0.35:
				continue
			p.y = hit["position"].y
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, radius + 0.12, 0))
			query.collision_mask = 1
			if not space.intersect_shape(query, 1).is_empty():
				continue
			if _near_door(p):
				continue
			var score: float = d if edge else -d + randf() * 0.2
			if score > best_score:
				best_score = score
				best = p
		d += 0.3
	return best


func _near_door(p: Vector3) -> bool:
	for door in _doors:
		if Vector2(door.global_position.x - p.x, door.global_position.z - p.z).length() < 1.7 \
				and absf(door.global_position.y - p.y) < 2.5:
			return true
	return false


func _place(model_name: String, pos: Vector3, yaw: float, solid: bool) -> Node3D:
	var path: String = PACK % [model_name, model_name]
	if not ResourceLoader.exists(path):
		return null
	var node := (load(path) as PackedScene).instantiate() as Node3D
	add_child(node)
	node.global_position = pos
	node.rotation.y = yaw
	_nearest(node)
	if solid:
		var box: AABB = AABB()
		var first: bool = true
		for child in node.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := child as MeshInstance3D
			var part: AABB = mesh_instance.global_transform * mesh_instance.get_aabb()
			box = part if first else box.merge(part)
			first = false
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(box.size.x * 0.7, box.size.y, box.size.z * 0.7)
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
		body.global_position = box.get_center()
	return node


## PSX look: crisp pixels on the atlas texture.
func _nearest(root: Node) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as BaseMaterial3D
			if material != null:
				var copy := material.duplicate() as BaseMaterial3D
				copy.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mesh_instance.set_surface_override_material(surface, copy)


## A light that the blackout switches off with the rest of the house lights.
func _light(pos: Vector3, color: Color, energy: float, range_m: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_m
	get_node("../../House/Lights").add_child(light)
	light.global_position = pos
	return light


func _flame(pos: Vector3) -> void:
	_flames.append(_light(pos, Color(1.0, 0.6, 0.25), 0.5, 3.0))


## Street lamps stay on in the blackout: the only light outside.
func _outside_light(pos: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.85, 0.6)
	light.light_energy = 1.2
	light.omni_range = 9.0
	add_child(light)
	light.global_position = pos
