extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
const CLEAR_AREAS := [
	Rect2(-13.1, -3.5, 10.2, 10.1),
	Rect2(5.0, -12.1, 10.0, 8.8),
	Rect2(-4.8, 12.5, 3.4, 7.4),
	Rect2(11.4, -23.0, 3.2, 4.2),
]

var models: Dictionary = {}
var rng := RandomNumberGenerator.new()


func populate() -> void:
	rng.seed = 7142
	_grass()
	for i in range(180):
		var at := _terrain_point()
		if not _can_place(at):
			continue
		if i % 4 == 0:
			_place("dry_branches_medium_01", at, rng.randf_range(0.5, 1.5), 0)
		elif i % 4 == 1:
			_place("rock_09", at, rng.randf_range(0.28, 0.85), 0)
		else:
			_place("fern_02", at, rng.randf_range(0.25, 0.68), 1)
	for at: Vector3 in [
		Vector3(-14, 0, -8), Vector3(-18, 0, 2), Vector3(7, 0, 2),
		Vector3(20, 0, -11), Vector3(8, 0, -21), Vector3(17, 0, -23),
	]:
		_place("pine_sapling_small", at, rng.randf_range(3.4, 5.8), 1)
	_place("wooden_crate_02", Vector3(-10.9, 0, 6.0), 0.72, 0)
	_place("wooden_crate_02", Vector3(13.5, 0, -10), 0.88, 0)
	_place("rock_09", Vector3(14.4, 0, -22.6), 0.86, 0)
	for asset: Array in models.values():
		if not asset.is_empty():
			asset[0].free()
	models.clear()


func _terrain_point() -> Vector3:
	return Vector3(rng.randf_range(-29.4, 29.4), 0.006, rng.randf_range(-33.4, 25.4))


func _can_place(at: Vector3) -> bool:
	if Terrain.road_distance(at.x, at.z) < 1.82:
		return false
	var point := Vector2(at.x, at.z)
	for area: Rect2 in CLEAR_AREAS:
		if area.has_point(point):
			return false
	return true


func _grass() -> void:
	var blade_rng := RandomNumberGenerator.new()
	blade_rng.seed = 68
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#5c664a")
	material.roughness = 0.95
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	surface.set_material(material)
	for i in range(11):
		var angle := blade_rng.randf_range(0, TAU)
		var horizontal := Vector3(cos(angle), 0, sin(angle))
		var width := horizontal.cross(Vector3.UP) * blade_rng.randf_range(0.012, 0.027)
		var base := horizontal * blade_rng.randf_range(0.02, 0.16)
		var height := blade_rng.randf_range(0.18, 0.59)
		var middle := base + Vector3.UP * height * 0.56 + horizontal * 0.036
		var tip := base + Vector3.UP * height + horizontal * blade_rng.randf_range(0.07, 0.22)
		var dark := Color("#626452")
		var leaf := Color("#a8ac87")
		var pale := Color("#d9cda1")
		_triangle(surface, base - width, base + width, middle + width * 0.69, dark, dark, leaf)
		_triangle(surface, base - width, middle + width * 0.69, middle - width * 0.69, dark, leaf, leaf)
		_triangle(surface, middle - width * 0.69, middle + width * 0.69, tip, leaf, leaf, pale)
	surface.generate_normals()
	var tuft := surface.commit()
	var patches: Array[Transform3D] = []
	for i in range(13800):
		var at := _terrain_point()
		if not _can_place(at):
			continue
		var density := sin(at.x * 0.82) * cos(at.z * 0.74)
		if density < -0.16 and rng.randf() < 0.74:
			continue
		at.y += Terrain.height_at(at.x, at.z)
		var size := rng.randf_range(0.55, 1.36)
		patches.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = tuft
	batch.instance_count = patches.size()
	for i in range(patches.size()):
		batch.set_instance_transform(i, patches[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "FieldGrass"
	grass.multimesh = batch
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	surface.set_color(ca)
	surface.add_vertex(a)
	surface.set_color(cb)
	surface.add_vertex(b)
	surface.set_color(cc)
	surface.add_vertex(c)


func _place(asset_name: String, at: Vector3, size: float, height_axis: int) -> void:
	if not models.has(asset_name):
		models[asset_name] = _load_model(asset_name)
	var asset: Array = models[asset_name]
	if asset.is_empty():
		return
	var prototype: Node3D = asset[0]
	var bounds: AABB = asset[1]
	var dimension: float = bounds.size.y if height_axis == 1 else maxf(bounds.size.x, bounds.size.z)
	if dimension <= 0.0:
		return
	var pivot := Node3D.new()
	pivot.set_meta("asset", asset_name)
	pivot.position = at + Vector3.UP * Terrain.height_at(at.x, at.z)
	pivot.rotation.y = rng.randf() * TAU
	add_child(pivot)
	var model_scale := size / dimension
	var instance := prototype.duplicate() as Node3D
	var model_base := bounds.get_center()
	model_base.y = bounds.position.y
	instance.position -= model_base
	var visual := Node3D.new()
	visual.scale = Vector3.ONE * model_scale
	pivot.add_child(visual)
	visual.add_child(instance)
	match asset_name:
		"pine_sapling_small":
			var trunk := CylinderShape3D.new()
			trunk.radius = size * 0.025
			trunk.height = minf(size, 2.4)
			_add_collider(pivot, trunk, trunk.height)
		"wooden_crate_02":
			var crate := BoxShape3D.new()
			crate.size = bounds.size * model_scale
			_add_collider(pivot, crate, crate.size.y)


func _add_collider(parent: Node3D, shape: Shape3D, height: float) -> void:
	var body := StaticBody3D.new()
	body.position.y = height * 0.5
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _load_model(asset_name: String) -> Array:
	var path := "res://assets/models/" + asset_name + ".glb"
	var prototype: Node3D
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := ResourceLoader.load(path) as PackedScene
		if scene != null:
			prototype = scene.instantiate() as Node3D
	if prototype == null and has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			prototype = document.generate_scene(state) as Node3D
	if prototype == null:
		return []
	return [prototype, _mesh_bounds(prototype, Transform3D.IDENTITY)]


func _mesh_bounds(node: Node3D, parent_transform: Transform3D) -> AABB:
	var transform := parent_transform * node.transform
	var bounds := AABB()
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		bounds = transform * mesh.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var child_bounds := _mesh_bounds(child, transform)
			if child_bounds.has_volume():
				bounds = bounds.merge(child_bounds) if bounds.has_volume() else child_bounds
	return bounds
