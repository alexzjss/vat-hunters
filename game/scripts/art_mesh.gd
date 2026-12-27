extends RefCounted

const ClothShader := preload("res://shaders/field_cloth.gdshader")
const SURFACE_TEXTURES := "res://assets/textures/art/"
static var textures: Dictionary[String, Texture2D] = {}


static func texture(path: String) -> Texture2D:
	if not textures.has(path):
		var result: Texture2D
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			result = ResourceLoader.load(path) as Texture2D
		if result == null and has_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(path.ends_with("_normal.jpg"))
				result = ImageTexture.create_from_image(image)
		textures[path] = result
	return textures[path]


static func surface_maps(material: ShaderMaterial, finish: String) -> void:
	for channel: String in ["albedo", "normal", "roughness"]:
		material.set_shader_parameter("surface_" + channel, texture(SURFACE_TEXTURES + finish + "_" + channel + ".jpg"))


static func cloth(tint: String, thread: String, plaid := 0.0, haunt := 0.0, grime := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ClothShader
	material.set_shader_parameter(&"cloth", Color(tint))
	material.set_shader_parameter(&"thread", Color(thread))
	material.set_shader_parameter(&"plaid", plaid)
	material.set_shader_parameter(&"haunt", haunt)
	material.set_shader_parameter(&"grime", grime)
	surface_maps(material, "woven")
	return material


static func paint(tint: String, roughness := 0.82, metalness := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = roughness
	material.metallic = metalness
	return material


static func textured_paint(tint: String, finish: String, roughness: float, normal_strength: float) -> StandardMaterial3D:
	var material := paint(tint, roughness)
	var path := SURFACE_TEXTURES + finish
	material.albedo_texture = texture(path + "_albedo.jpg")
	material.normal_texture = texture(path + "_normal.jpg")
	material.normal_enabled = material.normal_texture != null
	material.normal_scale = normal_strength
	material.roughness_texture = texture(path + "_roughness.jpg")
	return material


static func mesh(parent: Node3D, at: Vector3, shape: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


static func box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, at, shape, material)


static func oval(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 20
	shape.rings = 10
	var result := mesh(parent, at, shape, material)
	result.scale = size
	return result


static func rod(parent: Node3D, from: Vector3, to: Vector3, base: float, tip: float, material: Material, sides := 16) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = sides
	shape.height = from.distance_to(to)
	shape.bottom_radius = base
	shape.top_radius = tip
	var result := mesh(parent, (from + to) * 0.5, shape, material)
	result.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	return result


static func seam(parent: Node3D, points: PackedVector3Array, radius: float, material: Material) -> void:
	for i in range(points.size() - 1):
		rod(parent, points[i], points[i + 1], radius, radius, material, 6)


static func loft(parent: Node3D, center: Vector3, rings: Array[Vector4], material: Material, sides := 32, wear := 0.0, sculpt := Callable(), folds: Array[Vector4] = []) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stride := sides + 1
	var steps := 4
	var rows := (rings.size() - 1) * steps
	for row in range(rows + 1):
		var interval := mini(row / steps, rings.size() - 2)
		var weight := float(row - interval * steps) / steps
		var a := rings[interval]
		var b := rings[interval + 1]
		var ring := a.cubic_interpolate(b, rings[maxi(interval - 1, 0)], rings[mini(interval + 2, rings.size() - 1)], weight)
		ring.x = lerpf(a.x, b.x, weight)
		for j in range(stride):
			var u := float(j) / sides
			var angle := TAU * u
			var rim := maxf(0.0, 1.0 - float(row) / steps)
			var rip := wear * (sin(angle * 5.0) + 0.6 * cos(angle * 9.0)) * rim
			var crease := 0.0
			for fold in folds:
				var twist := cos(angle + fold.w)
				var distance := (ring.x - fold.x - fold.z * twist * 0.8) / fold.z
				var ridge := exp(-distance * distance) - 0.52 * exp(-pow((distance + 0.92) * 1.25, 2.0))
				crease += ridge * fold.y * pow(0.5 + 0.5 * twist, 1.6)
			surface.set_uv(Vector2(u, ring.x))
			var point := Vector3(cos(angle) * (maxf(ring.y, 0.001) + crease), ring.x + rip, sin(angle) * (maxf(ring.z, 0.001) + crease) + ring.w)
			if sculpt.is_valid():
				sculpt.call(surface, point)
			else:
				surface.add_vertex(point)
	for row in range(rows):
		for j in range(sides):
			var i := row * stride + j
			for index: int in [i, i + 1, i + stride, i + 1, i + stride + 1, i + stride]:
				surface.add_index(index)
	surface.generate_normals()
	surface.generate_tangents()
	return mesh(parent, center, surface.commit(), material)


static func ribbon(parent: Node3D, pairs: Array[Vector3], material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var reverse := (pairs[1] - pairs[0]).cross(pairs[2] - pairs[0]).z > 0.0
	for row in range(pairs.size() / 2 - 1):
		var i := row * 2
		var indices := [i, i + 1, i + 2, i + 1, i + 3, i + 2]
		if reverse:
			indices.reverse()
		for j: int in indices:
			surface.set_uv(Vector2(j % 2 * 0.09, pairs[j].y))
			surface.add_vertex(pairs[j])
	surface.generate_normals()
	surface.generate_tangents()
	mesh(parent, Vector3.ZERO, surface.commit(), material)


static func hair_vertex(surface: SurfaceTool, point: Vector3) -> void:
	var angle := atan2(point.z, point.x)
	var ridge := cos(angle * 26.0 + sin(point.y * 28.0) * 0.9)
	point += Vector3(point.x, 0, point.z).normalized() * ridge * 0.002
	surface.add_vertex(point)


static func face(parent: Node3D, at: Vector3, skin: StandardMaterial3D, gaunt := false, wide := 1.0) -> void:
	var face_material := skin.duplicate() as StandardMaterial3D
	face_material.vertex_color_use_as_albedo = true
	var mask := loft(parent, at, [
		Vector4(-0.123, 0.013, 0.033, -0.034), Vector4(-0.112, 0.040, 0.053, -0.020),
		Vector4(-0.089, 0.058, 0.066, -0.008), Vector4(-0.071, 0.068, 0.072, -0.004),
		Vector4(-0.047, 0.071, 0.078, 0.0), Vector4(-0.027, 0.073, 0.082, 0.002),
		Vector4(0.004, 0.077, 0.087, 0.002), Vector4(0.029, 0.080, 0.084, 0.001),
		Vector4(0.046, 0.080, 0.080, 0.002), Vector4(0.067, 0.076, 0.072, 0.006),
		Vector4(0.096, 0.062, 0.062, 0.010), Vector4(0.114, 0.041, 0.043, 0.014),
		Vector4(0.124, 0.001, 0.002, 0.014)
	], face_material, 112, 0.0, _face_vertex.bind(gaunt))
	mask.scale.x = wide
	for side: float in [-1.0, 1.0]:
		var ear := oval(parent, at + Vector3(side * 0.075 * wide, -0.014, 0.017), Vector3(0.025, 0.052, 0.032), skin)
		ear.rotation.x = 0.23
		oval(parent, at + Vector3(side * 0.080 * wide, -0.014, 0.005),
			Vector3(0.009, 0.024, 0.006), paint("#414347" if gaunt else "#79594d"))


static func _bump(x: float, y: float, w: float, h: float) -> float:
	return exp(-pow(x / w, 2.0) - pow(y / h, 2.0))


static func _face_vertex(surface: SurfaceTool, point: Vector3, gaunt: bool) -> void:
	var x := point.x
	var y := point.y
	var outer := absf(x)
	var front := smoothstep(0.026, 0.066, -point.z)
	var eye_x := outer - 0.035
	var eye_y := y - 0.017 + eye_x * 0.12
	var orbit := _bump(eye_x, eye_y, 0.022, 0.021)
	var brow := _bump(outer - 0.039, y - 0.038, 0.030, 0.011)
	var cheek := _bump(outer - 0.054, y + 0.017, 0.024, 0.015)
	var hollow := _bump(outer - 0.053, y + 0.050, 0.032, 0.026)
	var bridge := _bump(x + y * 0.024, y + 0.003, 0.013, 0.043)
	var tip := _bump(x, y + 0.029, 0.018, 0.014)
	var ala := _bump(outer - 0.014, y + 0.037, 0.009, 0.008)
	var nostril := _bump(outer - 0.010, y + 0.041, 0.0052, 0.0041)
	var philtrum := _bump(x, y + 0.051, 0.005, 0.012)
	var lips := _bump(x, y + 0.068, 0.027, 0.011)
	var mouth_line := _bump(x, y + 0.068 - sin(x * 97.0) * 0.002, 0.027, 0.0034)
	var chin := _bump(x, y + 0.097, 0.035, 0.018)
	var crease := sin(200.0 * y + sin(x * 85.0) * 2.5) * 0.0014 * orbit
	point.z += front * (orbit * (0.023 if gaunt else 0.013) + hollow * (0.012 if gaunt else 0.005)
		+ nostril * 0.005 + mouth_line * 0.003 + philtrum * 0.002 + crease
		- brow * 0.010 - cheek * 0.010 - bridge * 0.026 - tip * 0.024 - ala * 0.012 - lips * 0.008 - chin * 0.010)
	var mottling := sin(x * 209.0 + sin(y * 145.0)) * cos(y * 129.0) * (0.10 if gaunt else 0.035)
	var tint := Color(0.88, 0.94, 0.97) if gaunt else Color(0.97, 0.94, 0.92)
	tint = tint.darkened(maxf(0.0, mottling + front * (orbit * (0.88 if gaunt else 0.30)
		+ nostril * 0.69 + hollow * (0.25 if gaunt else 0.13))))
	tint = tint.lerp(Color(0.28, 0.23, 0.27) if gaunt else Color(0.64, 0.32, 0.29), front * lips * 0.60)
	tint = tint.lerp(Color(0.105, 0.078, 0.084), front * mouth_line * 0.84)
	if not gaunt:
		var lid := Vector2(eye_x / 0.015, eye_y / 0.0068).length()
		var iris := Vector2((eye_x + 0.001) / 0.005, eye_y / 0.006).length()
		var whites := Color(0.66, 0.66, 0.57).lerp(Color(0.09, 0.13, 0.12), 1.0 - smoothstep(0.60, 1.0, iris))
		tint = tint.lerp(whites, front * (1.0 - smoothstep(0.69, 1.0, lid)))
	else:
		var vein_path := sin(y * 119.0 + x * 30.0) * 0.007 + 0.054
		var vein := _bump(outer - vein_path, y + 0.021, 0.0016, 0.044)
		tint = tint.lerp(Color(0.28, 0.36, 0.46), vein * 0.34 * front)
	surface.set_color(tint)
	surface.add_vertex(point)


static func boot(parent: Node3D, at: Vector3, leather: Material, sole: Material, lace: Material, heavy := false) -> void:
	var width := 1.10 if heavy else 1.0
	var shell := loft(parent, at, [
		Vector4(0.046, 0.070, 0.140, -0.060), Vector4(0.077, 0.075, 0.146, -0.062),
		Vector4(0.111, 0.073, 0.136, -0.057), Vector4(0.143, 0.068, 0.110, -0.039),
		Vector4(0.181, 0.062, 0.078, -0.003), Vector4(0.233, 0.063, 0.066, 0.012)
	], leather, 32, 0.0, Callable(), [Vector4(0.147, 0.007, 0.019, 1.6), Vector4(0.192, 0.004, 0.014, 1.2)])
	shell.scale.x = width
	var rim := loft(parent, at, [
		Vector4(0.027, 0.069, 0.139, -0.058), Vector4(0.043, 0.076, 0.146, -0.060),
		Vector4(0.061, 0.075, 0.147, -0.061)
	], sole, 32)
	rim.scale.x = width
	for row in range(5):
		var y := 0.136 + row * 0.017
		var z := -0.154 + row * 0.0175
		for side: float in [-1.0, 1.0]:
			var eye := at + Vector3(side * 0.032 * width, y, z)
			oval(parent, eye, Vector3(0.014, 0.010, 0.007), sole)
			if row < 4:
				rod(parent, eye, at + Vector3(-side * 0.030 * width, y + 0.017, z + 0.015), 0.0032, 0.0032, lace, 8)


static func hand(parent: Node3D, at: Vector3, side: float, glove: Material, skin: Material) -> void:
	var palm := oval(parent, at, Vector3(0.068, 0.077, 0.045), glove)
	palm.rotation.x = 0.23
	for i in range(4):
		var start := at + Vector3((i - 1.45) * 0.0165, -0.030, -0.005)
		var reach := 0.036 + (1.0 - absf(i - 1.35) * 0.52) * 0.018
		var knuckle := start + Vector3(side * 0.002, -reach * 0.45, -0.011)
		var tip := knuckle + Vector3(side * 0.003, -reach * 0.48, -0.014)
		rod(parent, start, knuckle, 0.0092, 0.008, glove, 12)
		oval(parent, knuckle, Vector3(0.016, 0.016, 0.016), skin)
		rod(parent, knuckle, tip, 0.0080, 0.0060, skin, 12)
		oval(parent, tip, Vector3(0.011, 0.013, 0.012), skin)
	var thumb := at + Vector3(-side * 0.025, -0.001, -0.007)
	var end := thumb + Vector3(-side * 0.018, -0.027, -0.025)
	rod(parent, thumb, end, 0.013, 0.010, glove, 12)
	oval(parent, end, Vector3(0.016, 0.021, 0.020), skin)
