extends Node3D

const Terrain := preload("res://scripts/dam_terrain.gd")
const Vegetation := preload("res://scripts/farm_vegetation.gd")
const PineNeedles := preload("res://shaders/pine_needles.gdshader")
const TREE_COUNT := 840
const DETAIL_RANGE := 23.0
const BRANCH_DETAIL_RANGE := 32.0
const CANOPY_SITES: Array[Vector2] = [
	Vector2(-34, 10), Vector2(-37, -4), Vector2(-33, -18), Vector2(36, 12),
	Vector2(38, -8), Vector2(35, -20), Vector2(-18, 40), Vector2(14, 44),
	Vector2(-30, 34), Vector2(30, 36),
]
var rng := RandomNumberGenerator.new()
var perimeter_perches: Array[Vector3] = []
var _batches: Array[Array] = [[], [], [], [], [], []]
var _instances: Array[MultiMesh] = []
var _distant_instances: Array[MultiMesh] = []
var _detail_positions: Dictionary = {}
var _last_eye := Vector2(INF, INF)
var _last_forward := Vector2.ZERO
var _last_cone := 0.0


func populate(bark: StandardMaterial3D) -> void:
	rng.seed = 42197
	var needles := ShaderMaterial.new()
	needles.shader = PineNeedles
	var planted := 0
	var occupied := {}
	while planted < TREE_COUNT:
		var x := rng.randf_range(-84, 84)
		var z := rng.randf_range(-102, 88)
		var point := Vector2(x, z)
		# Sem árvores dentro da bacia do reservatório, no canal de saída ou na estrada.
		if Terrain._basin_depth(x, z) < 1.12:
			continue
		if absf(x) < 7.0 and z < Terrain.DAM_Z - 3.0 and z > Terrain.DAM_Z - 22.0:
			continue
		if absf(z - Terrain.DAM_Z) < 7.0 and absf(x) < Terrain.DAM_SPAN + 3.0:
			continue
		if Terrain.road_distance(x, z) < 2.6:
			continue
		if absf(point.x - Terrain.STATION_CENTER.x) < 7.0 and absf(point.y - Terrain.STATION_CENTER.y) < 6.4:
			continue
		if absf(point.x - Terrain.SHACK_CENTER.x) < 5.4 and absf(point.y - Terrain.SHACK_CENTER.y) < 5.0:
			continue
		if absf(point.x - Terrain.CONTROL_CENTER.x) < 6.0 and absf(point.y - Terrain.CONTROL_CENTER.y) < 5.4:
			continue
		if point.distance_to(Vector2(Terrain.OUTLET.x, Terrain.OUTLET.y)) < 7.5:
			continue
		if point.distance_to(Vector2(Terrain.SPAWN.x, Terrain.SPAWN.y)) < 6.0:
			continue
		var cell := Vector2i((point / 2.25).floor())
		if occupied.has(cell):
			continue
		occupied[cell] = true
		var kind := planted % _batches.size()
		planted += 1
		var height := rng.randf_range(7.6, 15.3)
		var spread := rng.randf_range(0.87, 1.20)
		var at := Vector3(x, Terrain.height_at(x, z) - 0.04, z)
		if point.length() >= 25.0 and point.length() <= 45.0:
			perimeter_perches.append(at + Vector3.UP * height * 0.48)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(height * spread, height, height * spread))
		_batches[kind].append(Transform3D(basis, at))
		if Terrain.VALLEY.has_point(point):
			var body := StaticBody3D.new()
			body.position = at + Vector3.UP * 1.35
			add_child(body)
			var collision := CollisionShape3D.new()
			var trunk := CylinderShape3D.new()
			trunk.radius = height * spread * (0.019 if kind < 4 else 0.024)
			trunk.height = 2.7
			collision.shape = trunk
			body.add_child(collision)
	for kind in range(_batches.size()):
		var mesh := _tree(bark, needles, kind)
		_instances.append(_add_tree_batch(mesh, _batches[kind].size(), true))
		var rng_state := rng.state
		var distant := _tree(bark, needles, kind, true)
		rng.state = rng_state
		_distant_instances.append(_add_tree_batch(distant, _batches[kind].size(), false))
	var graphical := DisplayServer.get_name() != "headless"
	set_process(graphical)
	if graphical:
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	_add_detail_canopy()
	_last_eye = Vector2(INF, INF)


func _add_tree_batch(mesh: Mesh, count: int, shadows: bool) -> MultiMesh:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = count
	instances.visible_instance_count = 0
	var trees := MultiMeshInstance3D.new()
	trees.multimesh = instances
	if not shadows:
		trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trees)
	return instances


func _add_detail_canopy() -> void:
	var prototype := Vegetation.load_model("fir_sapling")
	if prototype == null:
		return
	var bounds := Vegetation.mesh_bounds(prototype, Transform3D.IDENTITY)
	if bounds.size.y <= 0.001:
		prototype.free()
		return
	Vegetation.filter_foliage(prototype)
	var stand := Node3D.new()
	stand.name = "DetailCanopy"
	add_child(stand)
	for site in CANOPY_SITES:
		var nearest := Transform3D.IDENTITY
		var distance := INF
		for kind in range(_batches.size() - 1):
			for tree: Transform3D in _batches[kind]:
				if _detail_positions.has(tree.origin):
					continue
				var squared := site.distance_squared_to(Vector2(tree.origin.x, tree.origin.z))
				if squared < distance:
					nearest = tree
					distance = squared
		if is_inf(distance):
			continue
		var fir := prototype.duplicate() as Node3D
		stand.add_child(fir)
		var pose := nearest.scaled_local(Vector3(0.68, 1.0, 0.68) / bounds.size.y)
		pose.origin -= pose.basis * Vector3.UP * bounds.position.y
		fir.transform = pose
		fir.hide()
		_detail_positions[nearest.origin] = fir
	prototype.free()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var pose := camera.global_transform
	var eye := Vector2(pose.origin.x, pose.origin.z)
	var direction := -pose.basis.z
	var forward := Vector2(direction.x, direction.z)
	var viewport_size := get_viewport().get_visible_rect().size
	var half_width := tan(deg_to_rad(camera.fov * 0.5)) * viewport_size.aspect()
	var cone := forward.length() / sqrt(1.0 + half_width * half_width)
	forward = forward.normalized()
	if (eye.distance_squared_to(_last_eye) < 0.09 and forward.distance_squared_to(_last_forward) < 0.0004
			and is_equal_approx(cone, _last_cone)):
		return
	_last_eye = eye
	_last_forward = forward
	_last_cone = cone
	for at: Vector3 in _detail_positions:
		var fir: Node3D = _detail_positions[at]
		fir.visible = eye.distance_squared_to(Vector2(at.x, at.z)) < DETAIL_RANGE * DETAIL_RANGE
	for kind in range(_batches.size()):
		var count := 0
		var distant_count := 0
		var instances := _instances[kind]
		var distant := _distant_instances[kind]
		for tree: Transform3D in _batches[kind]:
			var relative := Vector2(tree.origin.x, tree.origin.z) - eye
			var distance_sq := relative.length_squared()
			if distance_sq > 95.0 * 95.0:
				continue
			if _detail_positions.has(tree.origin) and distance_sq < DETAIL_RANGE * DETAIL_RANGE:
				continue
			if distance_sq > 21.0 * 21.0 and relative.dot(forward) < sqrt(distance_sq) * cone - 12.0:
				continue
			if distance_sq < BRANCH_DETAIL_RANGE * BRANCH_DETAIL_RANGE:
				instances.set_instance_transform(count, tree)
				count += 1
			else:
				distant.set_instance_transform(distant_count, tree)
				distant_count += 1
		instances.visible_instance_count = count
		distant.visible_instance_count = distant_count


func _tree(bark: StandardMaterial3D, needles: ShaderMaterial, kind: int, distant := false) -> ArrayMesh:
	var wood := SurfaceTool.new()
	var leaves := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_material(bark)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_material(needles)
	var bare := kind == 5
	var lean := Vector3(rng.randf_range(-0.065, 0.065), 0, rng.randf_range(-0.058, 0.058))
	for i in range(5):
		var t := i / 5.0
		var next := (i + 1) / 5.0
		var root := 0.025 if kind >= 4 else 0.021
		_tube(wood, Vector3.UP * t + lean * t * t, Vector3.UP * next + lean * next * next,
			lerpf(root, 0.002, t), lerpf(root, 0.002, next), 9)
	for i in range(5):
		var angle := i * TAU / 5.0 + kind * 1.2
		var outward := Vector3(cos(angle), 0, sin(angle))
		var spread := 0.06 + 0.016 * sin(angle * 4.3)
		var elbow := outward * spread * 0.54 + Vector3.UP * 0.006
		_tube(wood, Vector3.UP * 0.031, elbow, 0.014, 0.007, 6)
		_tube(wood, elbow, outward * spread - Vector3.UP * 0.009, 0.007, 0.001, 5)
	var branches := 28 if bare else 64
	if distant:
		branches = 14 if bare else 32
	for i in range(branches):
		var t := float(i) / branches
		var tier := floorf(float(i) / 5.0)
		var up := lerpf(0.30 if bare else 0.22 + float(kind % 3) * 0.035, 0.98, t)
		if not bare:
			up = clampf(up + cos(TAU * t * 17.6) * 0.013, 0.20, 0.98)
		var angle := i * 2.39996 + tier * 0.45 + rng.randf_range(-0.38, 0.38)
		var outward := Vector3(cos(angle), 0, sin(angle))
		var lateral := outward.cross(Vector3.UP)
		var start := Vector3.UP * up + lean * up * up
		var length := pow(1.0 - t, 0.78) * rng.randf_range(0.19, 0.30) + 0.012
		if kind % 2 == 1:
			length *= 0.79
		var elbow := start + outward * length * 0.62 + Vector3.UP * length * (0.35 if bare else lerpf(-0.24, 0.14, t))
		var tip := start + outward * length + Vector3.UP * length * (0.73 if bare else lerpf(-0.16, 0.37, t))
		_tube(wood, start, elbow, length * 0.053, length * 0.027, 5)
		_tube(wood, elbow, tip, length * 0.027, 0.001, 5)
		var twigs := 1 if distant else (3 if bare else 5)
		for twig in range(twigs):
			var progress := (twig + 1) / (6.0 if not bare else 4.0)
			var base := start.lerp(elbow, progress / 0.62) if progress < 0.62 else elbow.lerp(tip, (progress - 0.62) / 0.38)
			var side := -1.0 if twig % 2 else 1.0
			var spread := (1.0 - progress * 0.75) * length * rng.randf_range(0.24, 0.46)
			var end := base + outward * spread * 0.63 + lateral * spread * side + Vector3.UP * spread * (0.68 if bare else lerpf(-0.24, 0.38, t))
			if bare:
				_tube(wood, base, end, 0.0034 * (1.0 - t), 0.0004, 4)
				_tube(wood, base.lerp(end, 0.57), end + Vector3.UP * spread * 0.5, 0.0014, 0.00025, 4)
			else:
				_tube(wood, base, end, length * 0.013, 0.0007, 3)
				_spray(leaves, base, end, spread * (2.1 if distant else 1.4), kind)
		if not bare:
			_spray(leaves, elbow.lerp(tip, 0.35), tip, length * 0.28, kind)
	wood.generate_normals()
	wood.generate_tangents()
	wood.index()
	var mesh := wood.commit()
	if not bare:
		leaves.index()
		leaves.commit(mesh)
	return mesh


func _tube(surface: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
	var axis := a.direction_to(b)
	var tangent := axis.cross(Vector3.FORWARD).normalized()
	if tangent.length_squared() < 0.01:
		tangent = axis.cross(Vector3.RIGHT).normalized()
	for i in range(sides):
		var u := float(i) / sides
		var v := float(i + 1) / sides
		var d0 := tangent.rotated(axis, u * TAU)
		var d1 := tangent.rotated(axis, v * TAU)
		_vertex(surface, a + d0 * ra, Vector2(u, a.y * 2.8))
		_vertex(surface, b + d1 * rb, Vector2(v, b.y * 2.8))
		_vertex(surface, a + d1 * ra, Vector2(v, a.y * 2.8))
		_vertex(surface, a + d0 * ra, Vector2(u, a.y * 2.8))
		_vertex(surface, b + d0 * rb, Vector2(u, b.y * 2.8))
		_vertex(surface, b + d1 * rb, Vector2(v, b.y * 2.8))


func _vertex(surface: SurfaceTool, at: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(at)


func _spray(surface: SurfaceTool, a: Vector3, b: Vector3, span: float, kind: int) -> void:
	var direction := a.direction_to(b)
	var cross := direction.cross(Vector3.UP).normalized()
	var base := Color("#233729") if kind < 2 else Color("#273d35")
	var tip := base.lightened(rng.randf_range(0.025, 0.12))
	var twist := rng.randf_range(-0.32, 0.32)
	for roll: float in [twist - 0.73, twist + 0.77]:
		var side := cross.rotated(direction, roll)
		var normal := side.cross(direction)
		var shoulder := a.lerp(b, 0.45) + normal * span * 0.10
		var end := b + direction * span * 0.25
		var points := [a - side * span * 0.26, a + side * span * 0.26,
			shoulder - side * span * 0.72, shoulder + side * span * 0.72,
			end - side * span * 0.42, end + side * span * 0.42]
		for i: int in [0, 2, 1, 1, 2, 3, 2, 4, 3, 3, 4, 5]:
			surface.set_normal(normal)
			var color := base.lerp(tip, floorf(i * 0.5) * 0.5)
			color.a = (twist + 0.32) / 0.64
			surface.set_color(color)
			_vertex(surface, points[i], Vector2(i % 2, floorf(i * 0.5) * 0.5))
