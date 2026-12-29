extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
const OpenGrass := preload("res://addons/open_grass/open_grass_3d.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const Vegetation := preload("res://scripts/farm_vegetation.gd")
const TuftShader := preload("res://shaders/meadow_tuft.gdshader")
const GRASS_FIELD := Terrain.VALLEY
const GRASS_SAMPLES := Vector2i(313, 361)
const Forest := preload("res://scripts/farm_forest.gd")
const PineNeedles := preload("res://shaders/pine_needles.gdshader")
## Além disto a muda de ~130 mil triângulos vira um pinheiro da mata (~6 mil).
const SAPLING_DETAIL_RANGE := 16.0
const TABLETOP_THICKNESS := 0.068
const SCENERY_BUDGET_USEC := 2500
const CLEAR_AREAS := [
	Rect2(-13.1, -3.5, 10.2, 10.1),
	Rect2(5.0, -12.1, 10.0, 8.8),
	Rect2(-4.8, 12.5, 3.4, 7.4),
	Rect2(11.4, -23.0, 3.2, 4.2),
]

var models: Dictionary = {}
var _far_pine: ArrayMesh
var rng := RandomNumberGenerator.new()
const VALE_CLEAR_AREAS := [
	Rect2(-13.1, -3.5, 10.2, 10.1),
	Rect2(3.0, -34.1, 10.0, 8.8),
	Rect2(-4.8, 12.5, 3.4, 7.4),
]
const SAPLINGS: Array[Vector3] = [
	Vector3(-14, 0, -8), Vector3(-18, 0, 2), Vector3(7, 0, 2),
	Vector3(20, 0, -11), Vector3(8, 0, -21), Vector3(17, 0, -23),
	Vector3(-25.2, 0, -12), Vector3(-28.7, 0, -23.6), Vector3(-17.4, 0, -34.7),
	Vector3(12, 0, 36), Vector3(18, 0, 55), Vector3(-14, 0, 69),
	Vector3(13, 0, -52), Vector3(-18, 0, -71), Vector3(-44, 0, -56), Vector3(48, 0, -18),
]
const VALE_SAPLINGS: Array[Vector3] = [
	Vector3(-15, 0, -8), Vector3(-20, 0, 14), Vector3(9, 0, -6),
	Vector3(20, 0, -11), Vector3(-9, 0, -37), Vector3(19, 0, -40),
	Vector3(-33, 0, -18), Vector3(-30, 0, -42), Vector3(36, 0, -26),
	Vector3(12, 0, 36), Vector3(18, 0, 55), Vector3(-14, 0, 69),
	Vector3(-7, 0, -57), Vector3(-18, 0, -71), Vector3(28, 0, -74), Vector3(48, 0, -18),
]
var _clear_areas: Array = []
var extra_clear_areas: Array[Rect2] = []
var _scenery_deadline := 0
var scenery_populated := false


func populate() -> void:
	rng.seed = 7142
	_clear_areas = (VALE_CLEAR_AREAS if Terrain.vale_frio else CLEAR_AREAS) + Terrain.clearings()
	for at: Vector3 in (VALE_SAPLINGS if Terrain.vale_frio else SAPLINGS):
		if not _in_extra_clearing(Vector2(at.x, at.z), 0.4):
			_place("pine_sapling_small", at, rng.randf_range(3.4, 5.8), 1)
	_place("wooden_crate_02", Vector3(-10.9, 0, 6.0), 0.72, 0)
	_place("wooden_crate_02", Vector3(11.5, 0, -32) if Terrain.vale_frio else Vector3(13.5, 0, -10), 0.88, 0)
	_place("rock_09", Vector3(14.4, 0, -44) if Terrain.vale_frio else Vector3(14.4, 0, -22.6), 0.86, 0)
	_populate_scenery()


func _populate_scenery() -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		_scenery_deadline = Time.get_ticks_usec() + SCENERY_BUDGET_USEC
	await _grass()
	for i in range(445):
		var at := _terrain_point()
		if not _can_place(at):
			continue
		if i % 4 == 0:
			_place("dry_branches_medium_01", at, rng.randf_range(0.5, 1.5), 0)
		elif i % 4 == 1:
			_place("rock_09", at, rng.randf_range(0.28, 0.85), 0)
		else:
			_place("fern_02", at, rng.randf_range(0.25, 0.68), 1)
		await _scenery_budget()
	await _scatter_undergrowth()
	await _mossy_deadwood()
	await _meadow_tufts()
	release_models()
	scenery_populated = true


func _scenery_budget() -> void:
	if _scenery_deadline > 0 and Time.get_ticks_usec() >= _scenery_deadline:
		await get_tree().process_frame
		_scenery_deadline = Time.get_ticks_usec() + SCENERY_BUDGET_USEC


func _exit_tree() -> void:
	release_models()


func release_models() -> void:
	for asset: Array in models.values():
		if not asset.is_empty():
			asset[0].free()
	models.clear()


func _terrain_point() -> Vector3:
	return Vector3(rng.randf_range(-77.4, 77.4), 0.006, rng.randf_range(-95.4, 83.4))


func _in_extra_clearing(point: Vector2, margin := 0.0) -> bool:
	for area: Rect2 in extra_clear_areas:
		if area.grow(margin).has_point(point):
			return true
	return false


func _can_place(at: Vector3) -> bool:
	if Terrain.road_distance(at.x, at.z) < 1.82:
		return false
	var point := Vector2(at.x, at.z)
	return not _in_clearing(point)


func _in_clearing(point: Vector2, margin := 0.0) -> bool:
	for area: Rect2 in _clear_areas + extra_clear_areas:
		if area.grow(margin).has_point(point):
			return true
	return false


func _scatter_undergrowth() -> void:
	var patches: Array[Vector2] = [Vector2(4.7, 23), Vector2(6.2, 14.1), Vector2(-5.7, 11.2),
		Vector2(-14.1, 5.6), Vector2(5.7, 1.0), Vector2(-17.5, -9.3), Vector2(19.8, -12.3),
		Vector2(-8.2, -15.9), Vector2(-22.2, -22.4), Vector2(21.3, -26.1),
		Vector2(-24.7, -9.8), Vector2(-29.3, -19.4), Vector2(-18.3, -35.6), Vector2(-8.1, -34.2),
		Vector2(13.4, 35.2), Vector2(-2.1, 56.7), Vector2(-16.4, 72.4), Vector2(15.0, 67),
		Vector2(12.0, -41), Vector2(-5.7, -56.4), Vector2(-17.6, -67.3), Vector2(-5.6, -78.4),
		Vector2(-46.2, -37), Vector2(44, -20), Vector2(45, 25), Vector2(-49, 24)]
	patches.append_array([Vector2(-6.2, 9.6), Vector2(-10.9, 9.05), Vector2(-15.6, 6.6),
		Vector2(-25.8, -18.5), Vector2(-28.3, -22.7), Vector2(-31.4, -24.6)])
	var species: Array[String] = ["rock_moss_set_01", "tree_stump_01", "shrub_04", "fern_02", "dry_branches_medium_01"]
	var occupied: Array[Vector2] = []
	for center in patches:
		for i in range(14):
			var kind := i % species.size()
			var point := center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.35, 2.45)
			var clearance := 1.32 if kind == 0 else 0.78
			if Terrain.road_distance(point.x, point.y) < 1.82 + clearance:
				continue
			if _in_clearing(point, clearance):
				continue
			if occupied.any(func(at: Vector2) -> bool: return at.distance_to(point) < clearance + 0.32):
				continue
			var size := rng.randf_range(1.45, 2.15) if kind == 0 else rng.randf_range(0.55, 0.92)
			if kind == 2 or kind == 3:
				size = rng.randf_range(0.51, 1.08)
			var offset := -0.07 if kind < 2 else -0.011
			if _place(species[kind], Vector3(point.x, offset, point.y), size, 0) != null:
				occupied.append(point)
			await _scenery_budget()


func _mossy_deadwood() -> void:
	for at: Vector3 in [Vector3(-27.9, -0.04, -19.7), Vector3(-31.15, -0.03, -25.3), Vector3(17.2, -0.05, 30.8)]:
		var log := _place("dead_tree_trunk_02", at, 3.1, 0, -0.62 if at.x < -30.0 else 0.73)
		if log == null:
			continue
		var height := Vegetation.mesh_bounds(log, Transform3D.IDENTITY).size.y
		for side in [-1.0, 1.0]:
			_place("rock_moss_set_02", at + Vector3(side * 1.22, -0.07, side * 0.54), 0.72, 0)
		_place("moss_01", at + Vector3(0, height * 0.66, 0), 0.87, 0)
		await _scenery_budget()
	for point: Vector2 in [Vector2(-6.9, 9.32), Vector2(-8.9, 10.08), Vector2(-12.1, 8.73), Vector2(-27.1, -21.0)]:
		_place("rock_moss_set_02", Vector3(point.x, -0.08, point.y), 0.51, 0)
		_place("moss_01", Vector3(point.x + 0.25, -0.013, point.y), 0.29, 0)
		await _scenery_budget()


func _grass() -> void:
	var heights := Image.create_empty(GRASS_SAMPLES.x, GRASS_SAMPLES.y, false, Image.FORMAT_RF)
	var mask := Image.create_empty(GRASS_SAMPLES.x, GRASS_SAMPLES.y, false, Image.FORMAT_R8)
	var sample_spacing := GRASS_FIELD.size / Vector2(GRASS_SAMPLES - Vector2i.ONE)
	for z in range(GRASS_SAMPLES.y):
		for x in range(GRASS_SAMPLES.x):
			var point := GRASS_FIELD.position + Vector2(x, z) * sample_spacing
			var y := Terrain.height_at(point.x, point.y)
			heights.set_pixel(x, z, Color(y, 0, 0))
			var distance := Terrain.road_distance(point.x, point.y)
			if distance < 1.82 or _in_clearing(point):
				continue
			var pattern := sin(point.x * 0.82 + cos(point.y * 0.46)) * cos(point.y * 0.74)
			var clumps := lerpf(0.28, 0.99, smoothstep(-0.75, 0.76, pattern))
			var shoulder := smoothstep(1.82, 2.65, distance)
			var yard := 1.0 - smoothstep(6.4, 13.8, point.distance_to(Vector2(-8, 10)))
			mask.set_pixel(x, z, Color(clumps * shoulder * lerpf(1.0, 0.16, yard), 0, 0))
		await _scenery_budget()

	var grass := OpenGrass.new()
	grass.name = "FieldGrass"
	grass.apply_preset("meadow")
	grass.apply_quality("low")
	grass.radius = 28.0
	grass.density = 170.0
	grass.full_density_distance = 5.0
	grass.blade_height = 0.34
	grass.blade_width = 0.018
	grass.root_color = Color("#30372b")
	grass.tip_color = Color("#767d56")
	grass.dry_color = Color("#8c7552")
	grass.dryness = 0.54
	grass.clumping = 0.68
	grass.seed_heads = 0.08
	grass.wind_strength = 0.36
	grass.trail_recovery = 12.0
	grass.horizon_culling = false
	grass.terrain_rect = GRASS_FIELD
	grass.mask_rect = GRASS_FIELD
	grass.heightmap = ImageTexture.create_from_image(heights)
	grass.mask = ImageTexture.create_from_image(mask)
	add_child(grass)


func _meadow_tufts() -> void:
	var clusters := RandomNumberGenerator.new()
	clusters.seed = 67633
	var variants: Array[ArrayMesh] = []
	for asset in ["grass_medium_01", "grass_bermuda_01", "weed_plant_02"]:
		var model := Vegetation.load_model(asset)
		if model == null:
			continue
		_gather_grass_meshes(model, Transform3D.IDENTITY, variants)
		model.free()
		await _scenery_budget()
	if variants.is_empty():
		return
	for z in range(-5, 5):
		for x in range(-4, 4):
			var origin := Vector2(x, z) * 10.0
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
				tuft.name = "Tufts_%d_%d_%d" % [x, z, kind]
				tuft.multimesh = instances
				tuft.visibility_range_end = 19.0
				tuft.visibility_range_end_margin = 3.0
				tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tuft.extra_cull_margin = 0.32
				add_child(tuft)
			await _scenery_budget()


func _tuft_batches(origin: Vector2, clusters: RandomNumberGenerator, count: int) -> Array[Array]:
	var batches: Array[Array] = []
	for kind in range(count):
		batches.append([])
	var yard := origin.distance_to(Vector2(-10, 10)) <= 14.2 and origin.x <= 0.0 and origin.y >= 0.0
	var divisions := 33 if yard else 10
	var spacing := 10.0 / divisions
	for i in range(divisions * divisions):
		var cell := Vector2(i % divisions, floori(float(i) / divisions))
		var point := origin + (cell + Vector2(clusters.randf(), clusters.randf())) * spacing
		if Terrain.road_distance(point.x, point.y) < 2.10 or _in_clearing(point, 0.28):
			continue
		var patch := sin(point.x * 0.78 + point.y * 0.22) * sin(point.y * 1.12 - point.x * 0.36)
		if not yard and clusters.randf() > 0.58 + patch * 0.36:
			continue
		var at := Vector3(point.x, Terrain.height_at(point.x, point.y) - 0.025, point.y)
		var size := clusters.randf_range(0.24, 0.43) * (1.0 + 0.28 * patch)
		if yard:
			size *= 1.27
		var kind := count - 1 if count == 1 or clusters.randf() < 0.065 else clusters.randi_range(0, count - 2)
		var width := size * clusters.randf_range(1.0, 1.55) * (1.35 if yard else 1.0)
		if kind == count - 1:
			size *= 0.42
			width *= 0.42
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
			mesh.visibility_range_end = 25.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	match asset_name:
		"pine_sapling_small":
			_add_far_pines(pivot, instance)
			var trunk := CylinderShape3D.new()
			trunk.radius = size * 0.025
			trunk.height = minf(size, 2.4)
			_add_collider(pivot, trunk, trunk.height * 0.5)
		"wooden_crate_02", "wine_barrel_01", "rockingchair_01", "wooden_bookshelf_worn":
			var box := BoxShape3D.new()
			box.size = bounds.size * model_scale
			_add_collider(pivot, box, box.size.y * 0.5)
		"wooden_table_02":
			var top := BoxShape3D.new()
			top.size = Vector3(bounds.size.x, TABLETOP_THICKNESS, bounds.size.z) * model_scale
			_add_collider(pivot, top, bounds.size.y * model_scale - top.size.y * 0.5)
	return pivot


## As mudas somavam 6,4 dos 7,9 milhões de triângulos da fazenda: de longe entra a versão leve.
func _add_far_pines(pivot: Node3D, instance: Node3D) -> void:
	for node in instance.find_children("*", "MeshInstance3D", true, false):
		var sapling := node as MeshInstance3D
		var pose := sapling.transform
		var parent := sapling.get_parent() as Node3D
		while parent != pivot:
			pose = parent.transform * pose
			parent = parent.get_parent() as Node3D
		var bounds := pose * sapling.get_aabb()
		sapling.visibility_range_end = SAPLING_DETAIL_RANGE
		sapling.visibility_range_end_margin = 1.0
		var proxy := MeshInstance3D.new()
		proxy.mesh = _pine_proxy()
		proxy.visibility_range_begin = SAPLING_DETAIL_RANGE
		proxy.visibility_range_begin_margin = 1.0
		# A árvore da mata tem 1 m de altura.
		proxy.scale = Vector3.ONE * bounds.size.y
		proxy.position = Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
		pivot.add_child(proxy)


func _pine_proxy() -> ArrayMesh:
	if _far_pine == null:
		var bark: StandardMaterial3D = null
		if get_parent() != null and get_parent().has_method("_material"):
			bark = get_parent()._material(Color("#675750"), "bark")
		var needles := ShaderMaterial.new()
		needles.shader = PineNeedles
		var forest := Forest.new()
		forest.rng.seed = 911
		_far_pine = forest._tree(bark, needles, 0, true)
		forest.free()
	return _far_pine


func seat_crate_stack(lower: Node3D, upper: Node3D, floor_offset: float) -> void:
	if lower == null:
		return
	lower.position.y += floor_offset
	if upper == null:
		return
	var lower_visual := lower.get_node("Visual") as Node3D
	var lower_bounds := Vegetation.mesh_bounds(lower_visual, Transform3D.IDENTITY)
	upper.position.y = lower.position.y + lower_bounds.end.y


func _add_collider(parent: Node3D, shape: Shape3D, center_y: float) -> void:
	var body := StaticBody3D.new()
	body.position.y = center_y
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _load_model(asset_name: String) -> Array:
	var prototype := Vegetation.load_model(asset_name)
	if prototype == null:
		return []
	if asset_name in ["painted_wooden_chair_01", "wooden_table_02"]:
		_calibrate_wood(prototype)
	elif asset_name == "fancy_picture_frame_01":
		_tint_canvas(prototype)
	elif asset_name in ["pine_sapling_small", "fern_02", "shrub_04", "moss_01", "rock_moss_set_02", "dead_tree_trunk_02"]:
		Vegetation.filter_foliage(prototype)
	return [prototype, Vegetation.mesh_bounds(prototype, Transform3D.IDENTITY)]


func _tint_canvas(node: Node3D) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for index in range(node.mesh.get_surface_count()):
			var original := node.get_active_material(index) as StandardMaterial3D
			if original != null and original.resource_name.ends_with("_canvas"):
				var canvas := original.duplicate() as StandardMaterial3D
				canvas.albedo_color = Color("#706963")
				canvas.roughness = 0.89
				node.set_surface_override_material(index, canvas)
	for child in node.get_children():
		if child is Node3D:
			_tint_canvas(child)


func _calibrate_wood(node: Node3D) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for index in range(node.mesh.get_surface_count()):
			var original := node.get_active_material(index) as StandardMaterial3D
			if original == null:
				continue
			var material := original.duplicate() as StandardMaterial3D
			material.metallic = 0.0
			material.metallic_texture = null
			Surface.set_roughness(material, material.roughness_texture, 0.82, 0.92)
			node.set_surface_override_material(index, material)
	for child in node.get_children():
		if child is Node3D:
			_calibrate_wood(child)


func _mesh_bounds(node: Node3D, parent_transform: Transform3D) -> AABB:
	return Vegetation.mesh_bounds(node, parent_transform)
