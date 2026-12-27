extends RefCounted

const Finish := preload("res://shaders/farm_evidence.gdshader")
const SIDES := 16


static func _finish(kind: int, tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Finish
	material.set_shader_parameter(&"kind", kind)
	material.set_shader_parameter(&"tint", tint)
	return material


static func _attach(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var prop := MeshInstance3D.new()
	prop.mesh = mesh
	prop.material_override = material
	prop.position = at
	parent.add_child(prop)
	return prop


static func scatter_bones(parent: Node3D, at: Vector3) -> void:
	var ivory := _finish(0, Color("#bdae88"))
	_long_bone(parent, ivory, at + Vector3(-0.19, 0.027, 0.19), 0.56, 0.033, -0.31)
	_long_bone(parent, ivory, at + Vector3(0.12, 0.009, 0.29), 0.45, 0.026, 0.24)
	_fragment(parent, ivory, at + Vector3(0.02, 0.013, -0.16), 0.18, 0.016, 0.44)
	_fragment(parent, ivory, at + Vector3(-0.06, 0.008, -0.08), 0.155, 0.013, 0.68)
	_fragment(parent, ivory, at + Vector3(0.07, 0.025, -0.46), 0.105, 0.028, -0.27, true)


static func _long_bone(parent: Node3D, material: Material, at: Vector3, length: float, radius: float, yaw: float) -> void:
	var points := PackedVector3Array()
	var widths := PackedVector2Array()
	for i in range(25):
		var t := i / 24.0
		var epiphysis := exp(-pow((t - 0.1) * 15.0, 2)) + exp(-pow((1.0 - t - 0.1) * 14.0, 2))
		var closure := smoothstep(0.0, 0.07, minf(t, 1.0 - t))
		var shaft := (0.65 + epiphysis * 0.90) * radius * maxf(closure, 0.025)
		points.append(Vector3(sin(t * PI) * length * 0.067, sin(t * TAU) * 0.013, (t - 0.5) * length))
		widths.append(Vector2(shaft * (1.0 + epiphysis * 0.46), shaft * 0.77))
	_attach(parent, _bone_mesh(points, widths, true), material, at).rotation.y = yaw


static func _fragment(parent: Node3D, material: Material, at: Vector3, radius: float, width: float, yaw: float, jaw := false) -> void:
	var points := PackedVector3Array()
	var widths := PackedVector2Array()
	for i in range(19):
		var t := i / 18.0
		var angle := lerpf(-1.46, 1.46 if jaw else 1.12, t)
		var edge := pow(absf(t * 2.0 - 1.0), 4.0)
		points.append(Vector3(sin(angle) * radius, edge * (0.05 if jaw else 0.010), -cos(angle) * radius * 0.71))
		widths.append(Vector2(width * (1.0 - 0.54 * t), width * (0.82 + edge * 0.58)))
	_attach(parent, _bone_mesh(points, widths, false), material, at).rotation.y = yaw


static func _bone_mesh(points: PackedVector3Array, widths: PackedVector2Array, paired: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := points.size() - 1
	for i in range(points.size()):
		var tangent := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized()
		var right := Vector3.UP.cross(tangent).normalized()
		var up := tangent.cross(right)
		var t := float(i) / last
		for j in range(SIDES):
			var a := TAU * j / SIDES
			var lobes := 1.0 + cos(a * 2.0) * 0.25 * smoothstep(0.23, 0.49, absf(t - 0.5)) if paired else 1.0
			var grain := 1.0 + sin(a * 5.0 + i * 0.53) * 0.055 + cos(a * 3.0 - i * 0.38) * 0.066
			var offset := right * cos(a) * widths[i].x + up * sin(a) * widths[i].y
			surface.add_vertex(points[i] + offset * lobes * grain)
	for i in range(last):
		for j in range(SIDES):
			var a := i * SIDES + j
			var b := i * SIDES + (j + 1) % SIDES
			for index: int in [a, b + SIDES, b, a, a + SIDES, b + SIDES]:
				surface.add_index(index)
	for i in range(1, SIDES - 1):
		for index: int in [0, i, i + 1, last * SIDES, last * SIDES + i + 1, last * SIDES + i]:
			surface.add_index(index)
	surface.generate_normals()
	return surface.commit()


static func ledger(at: Vector3, register: bool) -> Node3D:
	var book := Node3D.new()
	book.name = "BarnRegister" if register else "FarmhouseDiary"
	book.position = at
	book.rotation.y = -0.13 if register else 0.19
	var binding := Node3D.new()
	book.add_child(binding)
	if register:
		binding.position = Vector3(0, -0.052, -0.26)
	var width := 0.215 if register else 0.25
	var length := 0.35 if register else 0.31
	var depth := 0.053 if register else 0.032
	var leather := _finish(1, Color("#533425") if register else Color("#473332"))
	var hide_edge := _finish(1, Color("#785137"))
	var paper := _finish(2, Color("#c7a774"))
	var ink := _finish(3, Color("#cab487"))
	var brass := _finish(4, Color("#9e7950"))
	var ribbon := _finish(1, Color("#5e2824"))
	for side in [-1.0, 1.0]:
		var center: float = side * (width * 0.5 + 0.001)
		var tilt: float = side * (0.105 if register else 0.06)
		var leaf := Node3D.new()
		leaf.position.x = center
		leaf.rotation.z = tilt
		binding.add_child(leaf)
		_slab(leaf, leather, Vector3(0, -depth * 0.55, 0), Vector3(width + 0.022, 0.011, length + 0.019))
		_slab(leaf, paper, Vector3.ZERO, Vector3(width, depth, length))
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(width, length)
		_attach(leaf, sheet, ink, Vector3.UP * (depth * 0.5 + 0.0007))
		for end in [-1.0, 1.0]:
			var x: float = side * (width * 0.5 - 0.010)
			var z: float = end * (length * 0.5 - 0.005)
			_slab(leaf, brass, Vector3(x, -depth * 0.55, z), Vector3(0.026, 0.015, 0.019))
			_slab(leaf, brass, Vector3(x + side * 0.011, -depth * 0.55, z - end * 0.010), Vector3(0.009, 0.015, 0.027))
	var spine := CylinderMesh.new()
	spine.top_radius = 0.014
	spine.bottom_radius = 0.015
	spine.height = length + 0.012
	spine.radial_segments = 12
	spine.rings = 1
	_attach(binding, spine, leather, Vector3.DOWN * depth * 0.44).rotation.x = PI / 2.0
	for z in [-0.37, -0.19, 0.19, 0.37]:
		_slab(binding, hide_edge, Vector3(0, -depth * 0.40, length * z), Vector3(0.036, 0.015, 0.012))
	var gutter := depth * 0.5 - width * 0.5 * sin(0.105 if register else 0.06)
	_slab(binding, paper, Vector3(0, gutter - 0.003, 0), Vector3(0.009, 0.005, length - 0.003))
	_slab(binding, ribbon, Vector3(0.013, gutter + 0.005, length * 0.37), Vector3(0.013, 0.002, length * 0.27)).rotation.y = 0.13
	_slab(binding, ribbon, Vector3(0.027, gutter - 0.009, length * 0.52), Vector3(0.013, 0.002, 0.039)).rotation.x = -0.75
	return book


static func _slab(parent: Node3D, material: Material, at: Vector3, size: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _attach(parent, mesh, material, at)
