extends Node3D

const SEGMENTS := 240
const SLOPE_STEPS := 16
const CREST := 0.62


func build(rock: Texture2D, rock_normal: Texture2D, forest: Texture2D) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/farm_landscape.gdshader")
	material.set_shader_parameter("rock", rock)
	material.set_shader_parameter("rock_normal", rock_normal)
	material.set_shader_parameter("forest", forest)
	var trees := material.duplicate() as ShaderMaterial
	trees.set_shader_parameter("treeline", true)
	for layer in range(3):
		_add_mesh(_mountain(layer), material)
		_add_mesh(_treelines(layer), trees)


func _add_mesh(mesh: ArrayMesh, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _slope(layer: int, theta: float, t: float) -> Vector3:
	var phase := layer * 0.94
	var direction := Vector2(cos(theta), sin(theta))
	var folded := sin(4.0 * theta + phase) * 6.3 + cos(7.0 * theta - phase) * 4.2
	var corner_extent := minf(84.0 / maxf(absf(direction.x), 0.01), 96.0 / maxf(absf(direction.y), 0.01))
	var radius := maxf(98.0, corner_extent) + layer * 39.0 + t * (43.0 + layer * 8.0)
	radius += folded * (t * 0.79 + 0.21)
	var summit := 14.5 + layer * 11.6 + folded * 0.89 + sin(theta * 11.0 + phase) * 2.8
	summit += sin(21.0 * theta - phase) * 0.76 + sin(37.0 * theta + phase) * 0.42
	var slope := pow(maxf(sin(PI * pow(t, 1.45)), 0.0), 1.21)
	var gullies := (sin(theta * 17.0 - t * 3.4 + phase) + cos(theta * 29.0 + t * 5.1)) * sin(t * PI) * 1.05
	return Vector3(direction.x * radius, lerpf(-4.2, summit, slope) + gullies, direction.y * radius)


func _mountain(layer: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(SLOPE_STEPS + 1):
		var t := r / float(SLOPE_STEPS)
		for i in range(SEGMENTS):
			var theta := i * TAU / SEGMENTS
			var p := _slope(layer, theta, t)
			var exposure := 0.48 + sin(theta * 12.0 + t * 4.9) * 0.24 + cos(theta * 23.0 - t * 7.5) * 0.21
			var altitude := clampf(p.y / (17.0 + layer * 11.6), 0.0, 1.0)
			surface.set_color(Color(exposure, altitude, layer / 2.0))
			surface.set_uv(Vector2(p.x, p.z) * 0.10)
			surface.add_vertex(p)
	for r in range(SLOPE_STEPS):
		for i in range(SEGMENTS):
			var a := r * SEGMENTS + i
			var b := r * SEGMENTS + (i + 1) % SEGMENTS
			for index: int in [a, a + SEGMENTS, b + SEGMENTS, a, b + SEGMENTS, b]:
				surface.add_index(index)
	surface.generate_normals()
	surface.generate_tangents()
	return surface.commit()


func _treelines(layer: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 38191 + layer
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for row in range(4):
		var samples := 480 + layer * 72 + row * 22
		for i in range(samples):
			var theta := (i + rng.randf()) * TAU / samples
			var stand := sin(theta * 19.0 + layer) * 0.46 + cos(theta * 41.0 - row) * 0.22
			if stand + rng.randf() < -0.20:
				continue
			var t := CREST - row * 0.075 + rng.randf_range(-0.037, 0.038)
			var base := _slope(layer, theta, t) - Vector3.UP * 0.18
			var height := rng.randf_range(1.5, 4.55) * (1.0 + layer * 0.10 + stand * 0.24)
			var width := height * rng.randf_range(0.13, 0.23)
			var tint := Color(rng.randf_range(0.24, 0.67) + row * 0.05, 0, layer / 2.0)
			var yaw := theta + rng.randf_range(-0.34, 0.34)
			var axis := Vector3(-sin(yaw), 0, cos(yaw))
			index = _conifer(surface, index, base, axis, height, width, tint, rng)
	return surface.commit()


func _conifer(surface: SurfaceTool, index: int, base: Vector3, axis: Vector3, height: float, width: float, tint: Color, rng: RandomNumberGenerator) -> int:
	surface.set_color(tint)
	surface.set_normal(Vector3.UP.cross(axis))
	surface.add_vertex(base - axis * width * 0.10)
	surface.add_vertex(base + axis * width * 0.10)
	var tiers := rng.randi_range(4, 6)
	var lean := rng.randf_range(-0.33, 0.33) * width
	for row in range(tiers * 2):
		var fraction := 0.12 + float(row) * 0.79 / (tiers * 2 - 1)
		var span := width * pow(1.0 - fraction, 0.88) * (1.12 if row % 2 == 0 else 0.47)
		var center := base + Vector3.UP * height * fraction + axis * lean * fraction
		var left := center - axis * span * rng.randf_range(0.73, 1.20)
		var right := center + axis * span * rng.randf_range(0.76, 1.24)
		left.y += height * rng.randf_range(-0.018, 0.018)
		right.y += height * rng.randf_range(-0.018, 0.018)
		surface.add_vertex(left)
		surface.add_vertex(right)
		for vertex in [index, index + 2, index + 3, index, index + 3, index + 1]:
			surface.add_index(vertex)
		index += 2
	surface.add_vertex(base + Vector3.UP * height + axis * lean)
	surface.add_index(index)
	surface.add_index(index + 2)
	surface.add_index(index + 1)
	return index + 3
