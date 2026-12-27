extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
const OpenGrass := preload("res://addons/open_grass/open_grass_3d.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const TuftShader := preload("res://shaders/meadow_tuft.gdshader")
const GRASS_FIELD := Terrain.VALLEY
const GRASS_SAMPLES := Vector2i(313, 361)
const TABLETOP_THICKNESS := 0.068
const CLEAR_AREAS := [
	Rect2(-13.1, -3.5, 10.2, 10.1),
	Rect2(5.0, -12.1, 10.0, 8.8),
	Rect2(-4.8, 12.5, 3.4, 7.4),
	Rect2(11.4, -23.0, 3.2, 4.2),
]

var models: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _clear_areas := CLEAR_AREAS + Terrain.LANDMARK_CLEARINGS


func populate() -> void:
	rng.seed = 7142
	_grass()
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
	for at: Vector3 in [
		Vector3(-14, 0, -8), Vector3(-18, 0, 2), Vector3(7, 0, 2),
		Vector3(20, 0, -11), Vector3(8, 0, -21), Vector3(17, 0, -23),
		Vector3(-25.2, 0, -12), Vector3(-28.7, 0, -23.6), Vector3(-17.4, 0, -34.7),
		Vector3(12, 0, 36), Vector3(18, 0, 55), Vector3(-14, 0, 69),
		Vector3(13, 0, -52), Vector3(-18, 0, -71), Vector3(-44, 0, -56), Vector3(48, 0, -18),
	]:
		_place("pine_sapling_small", at, rng.randf_range(3.4, 5.8), 1)
	_place("wooden_crate_02", Vector3(-10.9, 0, 6.0), 0.72, 0)
	_place("wooden_crate_02", Vector3(13.5, 0, -10), 0.88, 0)
	_place("rock_09", Vector3(14.4, 0, -22.6), 0.86, 0)
	_scatter_undergrowth()
	_meadow_tufts()
	release_models()


func release_models() -> void:
	for asset: Array in models.values():
		if not asset.is_empty():
			asset[0].free()
	models.clear()


func _terrain_point() -> Vector3:
	return Vector3(rng.randf_range(-77.4, 77.4), 0.006, rng.randf_range(-95.4, 83.4))


func _can_place(at: Vector3) -> bool:
	if Terrain.road_distance(at.x, at.z) < 1.82:
		return false
	var point := Vector2(at.x, at.z)
	return not _in_clearing(point)


func _in_clearing(point: Vector2, margin := 0.0) -> bool:
	for area: Rect2 in _clear_areas:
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
			mask.set_pixel(x, z, Color(clumps * shoulder, 0, 0))

	var grass := OpenGrass.new()
	grass.name = "FieldGrass"
	grass.apply_preset("meadow")
	grass.apply_quality("low")
	grass.radius = 36.0
	grass.density = 230.0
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
	var material := ShaderMaterial.new()
	material.shader = TuftShader
	var variants: Array[ArrayMesh] = []
	for kind in range(3):
		variants.append(_tuft_mesh(material, clusters, kind))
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
				tuft.visibility_range_end = 29.0
				tuft.visibility_range_end_margin = 4.0
				tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tuft.extra_cull_margin = 0.32
				add_child(tuft)


func _tuft_batches(origin: Vector2, clusters: RandomNumberGenerator, count: int) -> Array[Array]:
	var batches: Array[Array] = []
	for kind in range(count):
		batches.append([])
	for i in range(36):
		var center := origin + Vector2(clusters.randf(), clusters.randf()) * 10.0
		for j in range(6):
			var point := center + Vector2.from_angle(clusters.randf() * TAU) * clusters.randf_range(0.14, 1.15)
			if Terrain.road_distance(point.x, point.y) < 2.10 or _in_clearing(point, 0.34):
				continue
			var at := Vector3(point.x, Terrain.height_at(point.x, point.y) - 0.025, point.y)
			var size := clusters.randf_range(0.53, 1.18)
			var basis := Basis(Vector3.UP, clusters.randf() * TAU).scaled(Vector3(size, size * clusters.randf_range(0.72, 1.22), size))
			batches[(i + j) % count].append(Transform3D(basis, at))
	return batches


func _tuft_mesh(material: ShaderMaterial, shapes: RandomNumberGenerator, kind: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var tips: Array[Color] = [Color("#657146"), Color("#816c45"), Color("#516240")]
	for blade in range(10):
		var direction := Vector3.FORWARD.rotated(Vector3.UP, blade * 2.39996)
		var cross := direction.cross(Vector3.UP)
		var tall := shapes.randf_range(0.18, 0.36) * (1.42 if blade < 3 else 0.86)
		var lean := shapes.randf_range(0.12, 0.41)
		var base := direction * shapes.randf_range(0.013, 0.104)
		var width := shapes.randf_range(0.012, 0.024) * (1.4 if kind == 2 else 1.0)
		var start := blade * 13
		for ring in range(4):
			var t := ring / 4.0
			var center := base + direction * lean * t * t + Vector3.UP * (t - t * t * t * 0.35) * tall
			var w := width * (0.67 + sin(t * PI) * 0.5 - t * 0.49)
			for side in range(-1, 2):
				surface.set_color(Color("#252e21").lerp(tips[kind], t))
				surface.set_uv(Vector2((side + 1) * 0.5, t))
				surface.add_vertex(center + cross * side * w + direction * w * (0.42 if side == 0 else 0.0))
		var tip := start + 12
		surface.set_color(tips[kind])
		surface.set_uv(Vector2(0.5, 1.0))
		surface.add_vertex(base + direction * lean + Vector3.UP * tall * 0.65)
		for ring in range(3):
			for side in range(2):
				var a := start + ring * 3 + side
				for index in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
					surface.add_index(index)
		for index in [tip - 3, tip, tip - 2, tip - 2, tip, tip - 1]:
			surface.add_index(index)
	surface.generate_normals()
	return surface.commit()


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
	match asset_name:
		"pine_sapling_small":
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


func seat_crate_stack(lower: Node3D, upper: Node3D, floor_offset: float) -> void:
	if lower == null:
		return
	lower.position.y += floor_offset
	if upper == null:
		return
	var lower_visual := lower.get_node("Visual") as Node3D
	var lower_bounds := _mesh_bounds(lower_visual, Transform3D.IDENTITY)
	upper.position.y = lower.position.y + lower_bounds.end.y


func _add_collider(parent: Node3D, shape: Shape3D, center_y: float) -> void:
	var body := StaticBody3D.new()
	body.position.y = center_y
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
	if asset_name in ["painted_wooden_chair_01", "wooden_table_02"]:
		_calibrate_wood(prototype)
	elif asset_name == "fancy_picture_frame_01":
		_tint_canvas(prototype)
	elif asset_name in ["pine_sapling_small", "fern_02", "shrub_04"]:
		_filter_foliage(prototype)
	return [prototype, _mesh_bounds(prototype, Transform3D.IDENTITY)]


func _filter_foliage(node: Node3D) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for i in range(node.mesh.get_surface_count()):
			var source := node.get_active_material(i) as StandardMaterial3D
			if source == null:
				continue
			var material := source.duplicate() as StandardMaterial3D
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = 0.42
				if RenderingServer.get_current_rendering_method() == "forward_plus":
					material.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE_AND_TO_ONE
					material.alpha_antialiasing_edge = 0.50
			node.set_surface_override_material(i, material)
	for child in node.get_children():
		if child is Node3D:
			_filter_foliage(child)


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
