## Pinheiros de altura 1, em duas versões: galhos recortados de perto e poucas cartas
## de longe. A forma vem do pinheiro do menu, com textura de galho do Poly Haven (CC0).
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const KINDS := 4


static func bark() -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#8a776a")
	skin.albedo_texture = Art.map("bark")
	skin.normal_texture = Art.map("bark", "normal")
	skin.normal_enabled = skin.normal_texture != null
	skin.roughness = 0.92
	return skin


static func needles() -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/world_needles.gdshader")
	skin.set_shader_parameter("branch", Art.texture("res://assets/textures/veg/fir_branch.png"))
	return skin


static func full(kind: int, wood: Material, leaf: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 301 + kind * 17
	var mesh := _trunk(wood, 8, 6)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 17 + kind % 3 * 2
	var lowest := 0.12 + 0.06 * (kind % 2)
	for i in range(tiers):
		var t := float(i) / (tiers - 1)
		var up := lerpf(lowest, 0.95, t)
		var count := 6 if t < 0.7 else 5
		var turn := rng.randf_range(0.0, TAU)
		var reach := lerpf(0.27 - 0.02 * (kind % 3), 0.045, pow(t, 0.9))
		for k in range(count):
			var angle := turn + TAU * k / count + rng.randf_range(-0.25, 0.25)
			var out := Vector3(cos(angle), 0, sin(angle))
			var length := reach * rng.randf_range(0.75, 1.15)
			var dir := (out + Vector3.UP * (lerpf(-0.36, 0.5, t) + rng.randf_range(-0.08, 0.08))).normalized()
			var flat := dir.cross(Vector3.UP).normalized().rotated(dir, rng.randf_range(-0.75, 0.75))
			_card(tool, Vector3.UP * (up + rng.randf_range(-0.018, 0.018)), dir * length, flat * length * 0.42, 0.75 + 0.25 * t, true)
	for k in range(3):
		_card(tool, Vector3.UP * 0.9, Vector3.UP * 0.13, Vector3.RIGHT.rotated(Vector3.UP, k * PI / 3.0) * 0.03, 1.0, true)
	tool.commit(mesh)
	mesh.surface_set_material(1, leaf)
	return mesh


## Para longe: doze andares de cinco cartas.
static func far(kind: int, wood: Material, leaf: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + kind * 7
	var mesh := _trunk(wood, 3, 1)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var t := i / 11.0
		var reach := lerpf(0.25, 0.06, pow(t, 0.9))
		var turn := rng.randf() * TAU
		for k in range(5):
			var angle := turn + TAU * k / 5.0
			var out := Vector3(cos(angle), 0, sin(angle))
			var dir := (out + Vector3.UP * lerpf(-0.42, 0.45, t)).normalized()
			var flat := dir.cross(Vector3.UP).normalized().rotated(dir, 0.75 * (1.0 if k % 2 == 0 else -1.0))
			_card(tool, Vector3.UP * lerpf(0.15, 0.94, t), dir * reach, flat * reach * 0.62, 0.72 + 0.25 * t, false)
	tool.commit(mesh)
	mesh.surface_set_material(1, leaf)
	return mesh


## Tronco seco com galhos quebrados.
static func dead(wood: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(tool, Vector3.ZERO, Vector3(0.02, 0.8, 0.01), 0.024, 0.008, 8)
	for i in range(22):
		var up := lerpf(0.2, 0.78, i / 21.0)
		var angle := i * 2.4
		var length := lerpf(0.17, 0.05, i / 21.0) * rng.randf_range(0.4, 1.2)
		var from := Vector3(0.02 * up, up, 0)
		_limb(tool, from, from + Vector3(cos(angle), rng.randf_range(-0.1, 0.45), sin(angle)) * length, 0.005, 0.0012, 4)
	tool.generate_tangents()
	var mesh := tool.commit()
	mesh.surface_set_material(0, wood)
	return mesh


static func _trunk(wood: Material, sides: int, rows: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rows):
		var a := float(i) / rows
		var b := float(i + 1) / rows
		_limb(tool, Vector3.UP * a, Vector3.UP * b, lerpf(0.022, 0.003, a) * (1.5 if i == 0 and rows > 1 else 1.0), lerpf(0.022, 0.003, b), sides)
	tool.generate_tangents()
	var mesh := tool.commit()
	mesh.surface_set_material(0, wood)
	return mesh


static func _limb(tool: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized()
	for k in range(sides):
		for corner: Array in [[k, a, ra], [k, b, rb], [k + 1, b, rb], [k, a, ra], [k + 1, b, rb], [k + 1, a, ra]]:
			var out := side.rotated(axis, -TAU * corner[0] / sides)
			tool.set_normal(out)
			tool.set_uv(Vector2(2.0 * corner[0] / sides, (corner[1] as Vector3).y * 9.0))
			tool.add_vertex(corner[1] + out * corner[2])


static func _card(tool: SurfaceTool, from: Vector3, along: Vector3, half: Vector3, shade: float, folded: bool) -> void:
	var normal := half.cross(along).normalized()
	if normal.y < 0.0:
		normal = -normal
	var sag := -normal * half.length() * 0.35 if folded else Vector3.ZERO
	var faces: Array = [[1.0, 0.5, 1.0], [-1.0, 0.5, 0.0]] if folded else [[0.0, 0.0, 1.0]]
	for face: Array in faces:
		var points: Array
		var uvs: Array
		if folded:
			points = [from, from + along, from + along + half * face[0] + sag, from + half * face[0] + sag]
			uvs = [Vector2(0, 0.5), Vector2(1, 0.5), Vector2(1, face[2]), Vector2(0, face[2])]
		else:
			points = [from - half, from + along - half, from + along + half, from + half]
			uvs = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(Color(shade, shade, shade))
			tool.set_normal(normal)
			tool.set_uv(uvs[i])
			tool.add_vertex(points[i])
