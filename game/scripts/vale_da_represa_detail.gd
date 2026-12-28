extends Node3D

const Terrain := preload("res://scripts/vale_da_represa_terrain.gd")
const Vegetation := preload("res://scripts/farm_vegetation.gd")
const TuftShader := preload("res://shaders/meadow_tuft.gdshader")

var models: Dictionary = {}
var rng := RandomNumberGenerator.new()


func populate() -> void:
	rng.seed = 91377
	_scatter_models()
	_meadow_tufts()


func _exit_tree() -> void:
	for asset: Array in models.values():
		if not asset.is_empty():
			asset[0].free()
	models.clear()


func _scatter_models() -> void:
	for i in range(92):
		var upstream := i < 34
		var side := -1.0 if i % 2 else 1.0
		var x: float
		var z: float
		if upstream:
			x = side * rng.randf_range(15.0, 42.0)
			z = rng.randf_range(-63.0, -24.0)
		else:
			x = side * rng.randf_range(9.5, 35.0)
			z = rng.randf_range(-3.0, 43.0)
		if not _can_place(x, z):
			continue
		match i % 5:
			0:
				_place("rock_09", Vector3(x, -0.04, z), rng.randf_range(0.35, 0.92), 0)
			1:
				_place("rock_moss_set_01", Vector3(x, -0.07, z), rng.randf_range(1.65, 2.65), 0)
			2:
				_place("fern_02", Vector3(x, -0.015, z), rng.randf_range(0.62, 1.25), 1)
			3:
				_place("shrub_04", Vector3(x, -0.015, z), rng.randf_range(0.58, 1.05), 1)
			_:
				_place("dry_branches_medium_01", Vector3(x, -0.01, z), rng.randf_range(0.52, 1.25), 0)

	for i in range(20):
		var side := -1.0 if i % 2 else 1.0
		var x := side * rng.randf_range(7.4, 12.5)
		var z := rng.randf_range(-1.0, 38.0)
		if not _can_place(x, z, 0.25):
			continue
		_place("rock_moss_set_02", Vector3(x, -0.08, z), rng.randf_range(0.48, 1.08), 0)
		if i % 3 == 0:
			_place("moss_01", Vector3(x + side * 0.28, -0.012, z + rng.randf_range(-0.4, 0.4)), rng.randf_range(0.25, 0.48), 0)

	for cluster in [
		[Vector2(11.5, 7.5), 3.1], [Vector2(17.5, 13.5), 2.55], [Vector2(8.5, 2.5), 2.1],
		[Vector2(-10.5, 5.5), 2.65], [Vector2(-17.0, 14.0), 3.0], [Vector2(23.0, 24.0), 2.35],
	]:
		var point: Vector2 = cluster[0]
		_place("rock_moss_set_01", Vector3(point.x, -0.08, point.y), cluster[1], 0)
		_place("fern_02", Vector3(point.x + 0.9, -0.015, point.y + 0.45), rng.randf_range(1.0, 1.55), 1)
		_place("weed_plant_02", Vector3(point.x - 0.75, -0.015, point.y - 0.35), rng.randf_range(0.55, 0.92), 1)
	for log_spot in [Vector2(12.5, 10.5), Vector2(-13.5, 8.0), Vector2(20.0, 27.5)]:
		_place("dead_tree_trunk_02", Vector3(log_spot.x, -0.05, log_spot.y), rng.randf_range(4.2, 5.2), 0)

	for i in range(10):
		var side := -1.0 if i % 2 else 1.0
		var upstream := i < 4
		var x := side * rng.randf_range(13.0, 31.0)
		var z := rng.randf_range(-52.0, -27.0) if upstream else rng.randf_range(1.0, 37.0)
		if not _can_place(x, z):
			continue
		var log := _place("dead_tree_trunk_02", Vector3(x, -0.05, z), rng.randf_range(3.1, 4.4), 0)
		if log != null and i % 2 == 0:
			_place("moss_01", Vector3(x + side * 0.35, 0.18, z), rng.randf_range(0.45, 0.78), 0)


func _can_place(x: float, z: float, water_margin := 0.0) -> bool:
	if Terrain.road_distance(x, z) < 2.05:
		return false
	if z > -8.0 and absf(x) < 7.0:
		return false
	return Terrain.water_corridor_weight(x, z) < 0.68 + water_margin


func _meadow_tufts() -> void:
	var variants: Array[ArrayMesh] = []
	for asset in ["grass_medium_01", "grass_bermuda_01", "weed_plant_02"]:
		var model := Vegetation.load_model(asset)
		if model == null:
			continue
		_gather_grass_meshes(model, Transform3D.IDENTITY, variants)
		model.free()
	if variants.is_empty():
		return
	var clusters := RandomNumberGenerator.new()
	clusters.seed = 67631
	for z in range(-2, 43, 10):
		for x in range(-35, 36, 10):
			_add_tuft_cell(Vector2(x, z), clusters, variants)
	for z in range(-62, -22, 10):
		for x in range(-40, 41, 10):
			_add_tuft_cell(Vector2(x, z), clusters, variants)


func _add_tuft_cell(origin: Vector2, clusters: RandomNumberGenerator, variants: Array[ArrayMesh]) -> void:
	var batches := _tuft_batches(origin, clusters, variants.size())
	for kind in range(variants.size()):
		if batches[kind].is_empty():
			continue
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = variants[kind]
		instances.instance_count = batches[kind].size()
		for i in range(instances.instance_count):
			instances.set_instance_transform(i, batches[kind][i])
		var tuft := MultiMeshInstance3D.new()
		tuft.name = "RepresaTufts_%d_%d_%d" % [int(origin.x), int(origin.y), kind]
		tuft.multimesh = instances
		tuft.visibility_range_end = 48.0
		tuft.visibility_range_end_margin = 3.5
		tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tuft.extra_cull_margin = 0.32
		add_child(tuft)


func _tuft_batches(origin: Vector2, clusters: RandomNumberGenerator, count: int) -> Array[Array]:
	var batches: Array[Array] = []
	for kind in range(count):
		batches.append([])
	var divisions := 8
	var spacing := 10.0 / divisions
	for i in range(divisions * divisions):
		var cell := Vector2(i % divisions, floori(float(i) / divisions))
		var point := origin + (cell + Vector2(clusters.randf(), clusters.randf())) * spacing
		if not _can_place(point.x, point.y, 0.08):
			continue
		var patch := sin(point.x * 0.78 + point.y * 0.22) * sin(point.y * 1.12 - point.x * 0.36)
		if clusters.randf() > 0.90 + patch * 0.18:
			continue
		var at := Vector3(point.x, Terrain.height_at(point.x, point.y) - 0.025, point.y)
		var size := clusters.randf_range(0.55, 0.95) * (1.0 + 0.24 * patch)
		var kind := count - 1 if count == 1 or clusters.randf() < 0.07 else clusters.randi_range(0, count - 2)
		var width := size * clusters.randf_range(1.0, 1.55)
		if kind == count - 1:
			size *= 0.46
			width *= 0.46
		var basis := Basis(Vector3.UP, clusters.randf() * TAU).scaled(Vector3(width, size, width))
		batches[kind].append(Transform3D(basis, at))
	return batches


func _gather_grass_meshes(node: Node3D, parent: Transform3D, variants: Array[ArrayMesh]) -> void:
	var pose := parent * node.transform
	if node is MeshInstance3D and node.mesh is ArrayMesh:
		var source: ArrayMesh = node.mesh
		var bounds := pose * source.get_aabb()
		var pivot := bounds.get_center()
		pivot.y = bounds.position.y
		var mesh := ArrayMesh.new()
		for i in range(source.get_surface_count()):
			var maps := source.surface_get_material(i) as StandardMaterial3D
			if maps == null or bounds.size.y <= 0.001:
				continue
			var material := ShaderMaterial.new()
			material.shader = TuftShader
			material.set_shader_parameter("albedo_map", maps.albedo_texture)
			material.set_shader_parameter("normal_map", maps.normal_texture)
			material.set_shader_parameter("arm_map", maps.roughness_texture)
			var arrays := source.surface_get_arrays(i)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for j in range(vertices.size()):
				vertices[j] = (pose * vertices[j] - pivot) / bounds.size.y
			arrays[Mesh.ARRAY_VERTEX] = vertices
			mesh.add_surface_from_arrays(source.surface_get_primitive_type(i), arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		if mesh.get_surface_count() > 0:
			variants.append(mesh)
	for child in node.get_children():
		if child is Node3D:
			_gather_grass_meshes(child, pose, variants)


func _place(asset_name: String, at: Vector3, size: float, height_axis: int, yaw := INF) -> Node3D:
	if not models.has(asset_name):
		models[asset_name] = _load_model(asset_name)
	var asset: Array = models[asset_name]
	if asset.is_empty():
		return null
	var prototype: Node3D = asset[0]
	var bounds: AABB = asset[1]
	var dimension: float = bounds.size.y if height_axis == 1 else maxf(bounds.size.x, bounds.size.z)
	if dimension <= 0.0:
		return null
	var pivot := Node3D.new()
	pivot.set_meta("asset", asset_name)
	pivot.position = at + Vector3.UP * Terrain.height_at(at.x, at.z)
	pivot.rotation.y = rng.randf() * TAU if is_inf(yaw) else yaw
	add_child(pivot)
	var model_scale := size / dimension
	var instance := prototype.duplicate() as Node3D
	var model_base := bounds.get_center()
	model_base.y = bounds.position.y
	instance.position -= model_base
	var visual := Node3D.new()
	visual.name = "Visual"
	visual.scale = Vector3.ONE * model_scale
	pivot.add_child(visual)
	visual.add_child(instance)
	if asset_name in ["fern_02", "shrub_04", "dry_branches_medium_01", "moss_01"]:
		for child in instance.find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			mesh.visibility_range_end = 27.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pivot


func _load_model(asset_name: String) -> Array:
	var prototype := Vegetation.load_model(asset_name)
	if prototype == null:
		return []
	if asset_name in ["fern_02", "shrub_04", "moss_01", "rock_moss_set_02", "dead_tree_trunk_02"]:
		Vegetation.filter_foliage(prototype)
	return [prototype, Vegetation.mesh_bounds(prototype, Transform3D.IDENTITY)]
