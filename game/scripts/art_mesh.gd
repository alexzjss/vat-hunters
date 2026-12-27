extends RefCounted

const ClothShader := preload("res://shaders/field_cloth.gdshader")


static func cloth(tint: String, thread: String, plaid := 0.0, haunt := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ClothShader
	material.set_shader_parameter(&"cloth", Color(tint))
	material.set_shader_parameter(&"thread", Color(thread))
	material.set_shader_parameter(&"plaid", plaid)
	material.set_shader_parameter(&"haunt", haunt)
	return material


static func paint(tint: String, roughness := 0.82, metalness := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = roughness
	material.metallic = metalness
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


static func loft(parent: Node3D, center: Vector3, rings: Array[Vector4], material: Material, sides := 16, wear := 0.0) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(rings.size() - 1):
		for j in range(sides):
			for corner: Vector2i in [Vector2i(row, j), Vector2i(row, j + 1), Vector2i(row + 1, j),
					Vector2i(row, j + 1), Vector2i(row + 1, j + 1), Vector2i(row + 1, j)]:
				var ring := rings[corner.x]
				var u := float(corner.y) / sides
				var angle := TAU * u
				var rip := wear * (sin(angle * 5.0) + 0.6 * cos(angle * 9.0)) if corner.x == 0 else 0.0
				surface.set_uv(Vector2(u, ring.x))
				surface.add_vertex(Vector3(cos(angle) * ring.y, ring.x + rip, sin(angle) * ring.z + ring.w))
	surface.generate_normals()
	return mesh(parent, center, surface.commit(), material)


static func face(parent: Node3D, center: Vector3, skin: Material, shade: Material, sockets: Material, eyes: Material, gaunt := false) -> void:
	loft(parent, center, [
		Vector4(-0.124, 0.016, 0.039, -0.043), Vector4(-0.106, 0.048, 0.067, -0.017),
		Vector4(-0.067, 0.068, 0.077, -0.006), Vector4(-0.018, 0.077, 0.082, 0.0),
		Vector4(0.030, 0.082, 0.080, 0.002), Vector4(0.082, 0.070, 0.067, 0.010),
		Vector4(0.112, 0.046, 0.055, 0.011), Vector4(0.123, 0.001, 0.001, 0.011)
	], skin, 20)
	for side: float in [-1.0, 1.0]:
		oval(parent, center + Vector3(side * 0.075, -0.017, 0.008), Vector3(0.029, 0.050, 0.032), skin)
		var orbit := oval(parent, center + Vector3(side * 0.038, 0.017, -0.073), Vector3(0.052, 0.034 if gaunt else 0.015, 0.020), sockets)
		orbit.rotation.z = side * -0.12
		oval(parent, center + Vector3(side * 0.034, 0.015, -0.084), Vector3(0.015, 0.008, 0.006), eyes)
		oval(parent, center + Vector3(side * 0.041, 0.034, -0.076), Vector3(0.049, 0.014, 0.017), shade)
		if gaunt:
			var cheek := oval(parent, center + Vector3(side * 0.055, -0.020, -0.066), Vector3(0.050, 0.026, 0.025), skin)
			cheek.rotation.z = side * 0.29
	oval(parent, center + Vector3(0.0, -0.002, -0.081), Vector3(0.025, 0.066, 0.038), skin)
	oval(parent, center + Vector3(0.0, -0.029, -0.094), Vector3(0.037, 0.020, 0.026), skin)
	oval(parent, center + Vector3(0.0, -0.064, -0.083), Vector3(0.047, 0.010, 0.016), shade)
