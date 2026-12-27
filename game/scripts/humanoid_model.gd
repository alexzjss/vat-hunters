extends RefCounted


static func instantiate(path: String) -> Node3D:
	if path.is_empty():
		return null
	var has_source := FileAccess.file_exists(path)
	if (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")) and ResourceLoader.exists(path):
		var packed := ResourceLoader.load(path) as PackedScene
		if packed != null:
			return packed.instantiate() as Node3D
	if not has_source:
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path, state) != OK:
		return null
	return document.generate_scene(state) as Node3D


static func pose_standing(model: Node3D) -> void:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null or not player.has_animation(&"Standing"):
		push_error("Humanoid model has no Standing pose: " + model.name)
		return
	player.play(&"Standing")
	player.advance(0.0)
	player.pause()
