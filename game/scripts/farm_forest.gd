extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
var rng := RandomNumberGenerator.new()


func populate(bark: StandardMaterial3D) -> void:
	rng.seed = 19273
	var needles := StandardMaterial3D.new()
	needles.vertex_color_use_as_albedo = true
	needles.cull_mode = BaseMaterial3D.CULL_DISABLED
	needles.roughness = 0.99
	needles.backlight_enabled = true
	needles.backlight = Color("#172b24")
	var batches: Array[Array] = [[], [], [], [], [], []]
	for i in range(245):
		var x := rng.randf_range(-37, 37)
		var z := rng.randf_range(-41, 33)
		if absf(x) < 18.0 and z > -16.0 and z < 24.0:
			continue
		if Vector2(x, z).distance_to(Vector2(13, -21)) < 4.4 or Terrain.road_distance(x, z) < 2.5:
			continue
		var kind := i % batches.size()
		var height := rng.randf_range(7.6, 15.3)
		var spread := rng.randf_range(0.87, 1.20)
		var at := Vector3(x, Terrain.height_at(x, z) - 0.04, z)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(height * spread, height, height * spread))
		batches[kind].append(Transform3D(basis, at))
		if absf(x) < 29.6 and z > -33.6 and z < 25.6:
			var body := StaticBody3D.new()
			body.position = at + Vector3.UP * 1.35
			add_child(body)
			var collision := CollisionShape3D.new()
			var trunk := CylinderShape3D.new()
			trunk.radius = height * spread * (0.019 if kind < 4 else 0.024)
			trunk.height = 2.7
			collision.shape = trunk
			body.add_child(collision)
	for kind in range(batches.size()):
		var mesh := _tree(bark, needles, kind >= 4, kind)
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = batches[kind].size()
		for i in range(instances.instance_count):
			instances.set_instance_transform(i, batches[kind][i])
		var trees := MultiMeshInstance3D.new()
		trees.multimesh = instances
		add_child(trees)
	for ring in range(3):
		_ridge(ring)


func _tree(bark: StandardMaterial3D, needles: StandardMaterial3D, bare: bool, kind: int) -> ArrayMesh:
	var wood := SurfaceTool.new()
	var leaves := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_material(bark)
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaves.set_material(needles)
	var lean := Vector3(rng.randf_range(-0.047, 0.047), 0, rng.randf_range(-0.044, 0.044))
	for i in range(5):
		var t := i / 5.0
		var next := (i + 1) / 5.0
		var root := 0.025 if bare else 0.021
		_tube(wood, Vector3.UP * t + lean * t * t, Vector3.UP * next + lean * next * next,
			lerpf(root, 0.002, t), lerpf(root, 0.002, next), 9)
	for i in range(34 if bare else 68):
		var t := i / (34.0 if bare else 68.0)
		var up := lerpf(0.32 if bare else 0.18, 0.98, t)
		var angle := i * 2.39996 + rng.randf_range(-0.38, 0.38)
		var outward := Vector3(cos(angle), 0, sin(angle))
		var lateral := outward.cross(Vector3.UP)
		var start := Vector3.UP * up + lean * up * up
		var length := pow(1.0 - t, 0.83) * rng.randf_range(0.13, 0.24) + 0.012
		if kind % 2 == 1:
			length *= 0.82
		var elbow := start + outward * length * 0.62 + Vector3.UP * length * (-0.14 if not bare else 0.35)
		var tip := start + outward * length + Vector3.UP * length * (0.03 if not bare else 0.73)
		_tube(wood, start, elbow, length * 0.053, length * 0.027, 5)
		_tube(wood, elbow, tip, length * 0.027, 0.001, 5)
		for twig in range(9 if not bare else 4):
			var progress := (twig + 2) / (11.0 if not bare else 6.0)
			var base := start.lerp(elbow, progress / 0.62) if progress < 0.62 else elbow.lerp(tip, (progress - 0.62) / 0.38)
			var side := -1.0 if twig % 2 else 1.0
			var spread := (1.0 - progress * 0.75) * length * rng.randf_range(0.24, 0.46)
			var end := base + outward * spread * 0.63 + lateral * spread * side + Vector3.UP * spread * (0.68 if bare else 0.20)
			if bare:
				_tube(wood, base, end, 0.0034 * (1.0 - t), 0.0004, 4)
				_tube(wood, base.lerp(end, 0.57), end + Vector3.UP * spread * 0.5, 0.0014, 0.00025, 4)
			else:
				_spray(leaves, base, end, spread, kind)
		if not bare:
			_spray(leaves, elbow.lerp(tip, 0.35), tip, length * 0.28, kind)
	wood.generate_normals()
	wood.generate_tangents()
	var mesh := wood.commit()
	if not bare:
		leaves.generate_normals()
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
	var base := Color("#1c3528") if kind < 2 else Color("#203a33")
	var tip := base.lightened(rng.randf_range(0.035, 0.11))
	for side: float in [-1.0, 1.0]:
		var fold := a.lerp(b, 0.44) + cross * side * span * 0.21
		var fringe := a.lerp(b, 0.70) + cross * side * span * 0.29 - Vector3.UP * span * 0.10
		for point: Vector3 in [a, fold, fringe, a, fringe, b]:
			surface.set_color(base.darkened(0.15))
			surface.add_vertex(point)
	for i in range(8):
		var t := i / 8.0
		var root := a.lerp(b, t)
		var w := span * (0.68 * sin(t * PI) + 0.22)
		for side: float in [-1.0, 1.0]:
			var aim := cross * side * w + direction * w * rng.randf_range(0.27, 0.67) + Vector3.UP * w * rng.randf_range(-0.42, 0.46)
			surface.set_color(base)
			surface.add_vertex(root)
			surface.set_color(tip)
			surface.add_vertex(root + aim)
			surface.set_color(base)
			surface.add_vertex(root + direction * span * 0.19)


func _ridge(ring: int) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	surface.set_material(material)
	var vertices := PackedVector3Array()
	for i in range(257):
		var angle := i * TAU / 256.0
		var distance := 59.0 + 21.5 * ring + 7.0 * sin(angle * 4.0 + ring)
		var height := 6.2 + 4.4 * ring + 4.6 * sin(angle * 4.0 + ring) + 3.3 * cos(angle * 7.0 - ring)
		height += 2.0 * sin(angle * 12.0 + ring) + rng.randf_range(-0.75, 0.8)
		vertices.append(Vector3(cos(angle) * distance, height, sin(angle) * distance))
	for i in range(256):
		var a := vertices[i]
		var b := vertices[i + 1]
		for point: Vector3 in [a, b, Vector3(b.x, -12, b.z), a, Vector3(b.x, -12, b.z), Vector3(a.x, -12, a.z)]:
			surface.set_color(Color("#283c44").lightened(ring * 0.025) if point.y > -12.0 else Color("#172930"))
			surface.add_vertex(point)
	var geometry := MeshInstance3D.new()
	geometry.mesh = surface.commit()
	geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(geometry)
