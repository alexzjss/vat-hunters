extends RefCounted

const HeroItems := preload("res://scripts/hero_items.gd")
const MODEL_DIR := "res://assets/models/"


static func load_model(asset: String) -> Node3D:
	var model := _load_source(asset)
	return HeroItems.dress(model, asset.trim_prefix("equipment/")) if asset.begins_with("equipment/") else model


static func _load_source(asset: String) -> Node3D:
	var path := MODEL_DIR + asset + ".glb"
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := ResourceLoader.load(path) as PackedScene
		if scene != null:
			var model := scene.instantiate() as Node3D
			# Sem esta referência cada duplicate() relê a cena do disco.
			model.set_meta("source_scene", scene)
			return model
	if has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			return document.generate_scene(state) as Node3D
	return null


static func fit(model: Node3D, yaw: float, axis: int, size: float, anchor: Vector3) -> bool:
	var orientation := Basis(Vector3.UP, yaw)
	var bounds := mesh_bounds(model, Transform3D(orientation, Vector3.ZERO))
	if not bounds.has_volume():
		return false
	var ratio := size / bounds.size[axis]
	var center := bounds.get_center()
	var ground_center := Vector3(center.x, bounds.position.y, center.z)
	model.transform = Transform3D(orientation.scaled(Vector3.ONE * ratio), anchor - ratio * ground_center) * model.transform
	return true


static func mesh_bounds(node: Node3D, parent := Transform3D.IDENTITY) -> AABB:
	var transform := parent * node.transform
	var bounds := AABB()
	if node is MeshInstance3D and node.mesh != null:
		bounds = transform * node.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var child_bounds := mesh_bounds(child, transform)
			if child_bounds.has_volume():
				bounds = bounds.merge(child_bounds) if bounds.has_volume() else child_bounds
	return bounds
