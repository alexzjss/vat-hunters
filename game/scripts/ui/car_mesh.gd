extends RefCounted

## Peças do interior do carro: caixas de quina arredondada, botões, tubos e materiais.


static func material(color: Color, roughness := 0.5, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	if glow > 0.0:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = glow
	return result


static func chrome() -> StandardMaterial3D:
	return material(Color("#d6d8d4"), 0.22, 0.85)


static func add(parent: Node3D, mesh: Mesh, at: Vector3, skin: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = skin
	parent.add_child(node)
	return node


## Caixa com as quinas arredondadas, que pegam a luz como uma peça moldada.
static func box(parent: Node3D, size: Vector3, at: Vector3, skin: Material, radius := 0.004) -> MeshInstance3D:
	var half := size * 0.5
	var r := minf(radius, minf(half.x, minf(half.y, half.z)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		var us := _cuts(half[u], r)
		var vs := _cuts(half[v], r)
		for side: float in [-1.0, 1.0]:
			for i in range(us.size() - 1):
				for j in range(vs.size() - 1):
					var corners: Array[Vector2] = [Vector2(us[i], vs[j]), Vector2(us[i + 1], vs[j]),
						Vector2(us[i + 1], vs[j + 1]), Vector2(us[i], vs[j + 1])]
					var order := [0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]
					for k: int in order:
						var point := Vector3.ZERO
						point[axis] = side * half[axis]
						point[u] = corners[k].x
						point[v] = corners[k].y
						var inner := point.clamp(-(half - Vector3.ONE * r), half - Vector3.ONE * r)
						var normal := (point - inner).normalized()
						tool.set_normal(normal)
						tool.set_uv(Vector2(point[u], point[v]) * 4.0)
						tool.add_vertex(inner + normal * r)
	return add(parent, tool.commit(), at, skin)


static func _cuts(half: float, r: float) -> PackedFloat32Array:
	return PackedFloat32Array([-half, -half + r * 0.35, -half + r, half - r, half - r * 0.35, half])


## Cilindro deitado, com a tampa virada para quem está no banco.
static func knob(parent: Node3D, at: Vector3, radius: float, depth: float, skin: Material, sides := 28) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.92
	mesh.bottom_radius = radius
	mesh.height = depth
	mesh.radial_segments = sides
	var node := add(parent, mesh, at, skin)
	node.rotation.x = PI / 2.0
	return node


## Botão serrilhado com a marca do ponteiro, como os de rádio antigo.
static func dial(parent: Node3D, at: Vector3, radius: float, turn: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.z = turn
	parent.add_child(holder)
	knob(holder, Vector3(0, 0, 0.002), radius * 1.18, 0.004, material(Color("#101112"), 0.4, 0.5))
	knob(holder, Vector3(0, 0, 0.012), radius, 0.018, chrome())
	for i in range(20):
		var angle := TAU * i / 20.0
		var ridge := box(holder, Vector3(radius * 0.13, radius * 0.13, 0.017),
			Vector3(cos(angle), sin(angle), 0) * radius * 0.96 + Vector3(0, 0, 0.011), chrome(), 0.001)
		ridge.rotation.z = angle
	knob(holder, Vector3(0, 0, 0.022), radius * 0.72, 0.003, material(Color("#9fa19d"), 0.35, 0.9))
	box(holder, Vector3(radius * 0.14, radius * 0.62, 0.002), Vector3(0, radius * 0.36, 0.0245),
		material(Color("#1b1b1c"), 0.6), 0.0005)
	return holder


## Parafuso de fenda.
static func screw(parent: Node3D, at: Vector3, turn := 0.6) -> void:
	knob(parent, at, 0.0045, 0.003, chrome(), 12)
	box(parent, Vector3(0.0064, 0.0012, 0.001), at + Vector3(0, 0, 0.0017), material(Color("#202020"), 0.8), 0.0003).rotation.z = turn


## Cabo: um tubo fino pelos pontos dados.
static func tube(parent: Node3D, points: PackedVector3Array, radius: float, skin: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	var rings: Array[PackedVector3Array] = []
	for i in range(points.size()):
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(along)
		var ring := PackedVector3Array()
		for k in range(sides):
			var angle := TAU * k / sides
			ring.append(side * cos(angle) + up * sin(angle))
		rings.append(ring)
	for i in range(points.size() - 1):
		for k in range(sides):
			var n := (k + 1) % sides
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, n), Vector2i(i, k), Vector2i(i + 1, n), Vector2i(i, n)]:
				var normal := rings[corner.x][corner.y]
				tool.set_normal(normal)
				tool.add_vertex(points[corner.x] + normal * radius)
	var node := add(parent, tool.commit(), Vector3.ZERO, skin)
	(node.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
