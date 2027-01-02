extends RefCounted
## Loads the clips in assets/characters/anims onto a Santa model.


static func load_onto(model: Node3D, clips: Array) -> AnimationPlayer:
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	var player: AnimationPlayer
	if players.is_empty():
		player = AnimationPlayer.new()
		model.add_child(player)
	else:
		player = players[0] as AnimationPlayer
	var library := AnimationLibrary.new()
	for clip: String in clips:
		var path: String = "res://assets/characters/anims/%s.fbx" % clip
		if not ResourceLoader.exists(path):
			continue
		var source: Node = (load(path) as PackedScene).instantiate()
		for other: AnimationPlayer in source.find_children("*", "AnimationPlayer", true, false):
			var names: PackedStringArray = other.get_animation_list()
			if not names.is_empty():
				var animation: Animation = other.get_animation(names[0]).duplicate()
				animation.loop_mode = Animation.LOOP_LINEAR
				_keep_in_place(animation)
				library.add_animation(clip, animation)
		source.free()
	player.add_animation_library("custom", library)
	return player


## Stops a clip from walking away from him: the hips keep their starting x and z.
static func _keep_in_place(animation: Animation) -> void:
	for track in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_POSITION_3D \
				or not str(animation.track_get_path(track)).contains("Hips"):
			continue
		var first: Vector3 = animation.track_get_key_value(track, 0)
		for key in animation.track_get_key_count(track):
			var value: Vector3 = animation.track_get_key_value(track, key)
			animation.track_set_key_value(track, key, Vector3(first.x, value.y, first.z))
