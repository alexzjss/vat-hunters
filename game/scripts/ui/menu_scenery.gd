extends RefCounted

## A paisagem da estrada do menu: relevo, mata de pinheiros e o que cresce e cai à
## beira do caminho. Modelos e texturas CC0 do Poly Haven (ver CREDITS.md).

const HeroModel := preload("res://scripts/hero_model.gd")
const Art := preload("res://scripts/world/art.gd")
const Farm := preload("res://scripts/farm.gd")
const Forest := preload("res://scripts/farm_forest.gd")
const Needles := preload("res://shaders/menu_needles.gdshader")
const BareNeedles := preload("res://shaders/pine_needles.gdshader")
const Ground := preload("res://shaders/menu_ground.gdshader")

const BELT := 64.0
## Onde ficam os paredões de rocha em cada trecho (x, z).
const OUTCROPS: Array[Vector2] = [Vector2(13.0, 9.0), Vector2(-15.0, 34.0), Vector2(12.0, 46.0)]


## A mesma conta do shader do chão, para assentar cada coisa no relevo.
static func height(x: float, z: float) -> float:
	var k := TAU / BELT
	var away := absf(x)
	var side := 0.65 if x < 0.0 else 1.0
	var h := -0.05
	h -= 0.4 * smoothstep(4.6, 6.0, away) * (1.0 - smoothstep(6.4, 8.6, away))
	h += side * (0.7 * smoothstep(7.5, 11.0, away) + 2.6 * smoothstep(12.0, 34.0, away))
	var roll := 0.55 * sin(k * 2.0 * z + x * 0.23) + 0.3 * sin(k * 5.0 * z - x * 0.41) + 0.14 * sin(k * 11.0 * z + x * 1.1)
	return h + roll * side * smoothstep(7.0, 15.0, away) + 0.05 * sin(k * 17.0 * z + x * 2.3) * smoothstep(4.6, 6.0, away)


## O terreno, em duas faixas subdivididas, uma de cada lado do asfalto.
static func ground(world: Node3D) -> ShaderMaterial:
	var source := Farm.new()
	var soil: StandardMaterial3D = source._material(Color.WHITE, "forest_floor")
	source.free()
	var material := ShaderMaterial.new()
	material.shader = Ground
	material.set_shader_parameter("albedo", soil.albedo_texture)
	material.set_shader_parameter("albedo_normal", Art.texture("res://assets/textures/forest_floor_normal.jpg"))
	material.set_shader_parameter("gravel", Art.texture("res://assets/textures/gravel_albedo.jpg"))
	material.set_shader_parameter("gravel_normal", Art.texture("res://assets/textures/gravel_normal.jpg"))
	for piece: Array in [[Vector2(60, 300), Vector3(0, 0, -110), Vector2i(95, 299)], [Vector2(220, 120), Vector3(-140, 0, -200), Vector2i(110, 60)],
			[Vector2(220, 120), Vector3(140, 0, -200), Vector2i(110, 60)], [Vector2(500, 80), Vector3(0, -0.06, -300), Vector2i(125, 20)],
			[Vector2(220, 180), Vector3(-140, 0, -50), Vector2i(55, 45)], [Vector2(220, 180), Vector3(140, 0, -50), Vector2i(55, 45)]]:
		var mesh := PlaneMesh.new()
		mesh.size = piece[0]
		mesh.subdivide_width = piece[2].x
		mesh.subdivide_depth = piece[2].y
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = piece[1]
		node.material_override = material
		node.extra_cull_margin = 8.0
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(node)
	return material


## Um tufo: três lâminas de largura e altura diferentes, cruzadas e fora do centro.
static func tuft() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(3):
		var turn := Basis(Vector3.UP, k * PI / 3.0 + 0.2 * k * k)
		var shift := turn * Vector3(0, 0, 0.1 * (k - 1))
		var wide: float = [0.3, 0.22, 0.26][k]
		var tall: float = [0.5, 0.38, 0.29][k]
		var corners := [Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0)]
		for corner: Vector2 in corners:
			# O UV anda um pouco a cada lâmina, para os fios não se repetirem.
			tool.set_uv(Vector2(corner.x * 0.25 + 0.25 + k * 0.31, 1.0 - corner.y))
			tool.set_normal(turn.z)
			tool.add_vertex(turn * Vector3(corner.x * wide, corner.y * tall, 0) + shift)
	return tool.commit()


## Devolve os lotes de cada trecho de estrada, prontos para repetir: [malha, transformações, sombra, alcance].
static func layers() -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1747
	var result: Array[Array] = []
	_trees(result, rng)
	# Capim em tufos, denso perto do acostamento.
	_scatter(result, rng, "grass_medium_01", 750, 4.5, 15.0, 1.8, Vector2(2.4, 4.6), false, 55.0)
	_scatter(result, rng, "fern_02", 260, 5.8, 22.0, 1.5, Vector2(0.7, 1.45), false, 70.0)
	_scatter(result, rng, "weed_plant_02", 90, 4.6, 9.0, 1.0, Vector2(2.0, 4.0), false, 40.0)
	_scatter(result, rng, "shrub_04", 12, 6.0, 18.0, 1.0, Vector2(2.2, 4.0), true, 70.0)
	_scatter(result, rng, "rock_moss_set_01", 16, 6.2, 26.0, 1.4, Vector2(0.18, 0.62), true, 110.0, 0.22)
	_scatter(result, rng, "rock_09", 46, 4.4, 8.0, 1.0, Vector2(0.8, 3.0), false, 35.0)
	_scatter(result, rng, "tree_stump_01", 3, 7.5, 14.0, 1.0, Vector2(0.45, 0.8), true, 90.0)
	_scatter(result, rng, "dead_tree_trunk_02", 2, 8.0, 15.0, 1.0, Vector2(0.55, 0.85), true, 110.0)
	_scatter(result, rng, "dry_branches_medium_01", 14, 5.5, 13.0, 1.0, Vector2(0.8, 1.6), false, 45.0)
	_scatter(result, rng, "fir_sapling", 3, 7.5, 13.0, 1.0, Vector2(1.0, 2.2), true, 80.0)
	_scatter(result, rng, "shrub_02", 26, 6.5, 19.0, 1.3, Vector2(0.45, 0.95), true, 80.0)
	# Flores em touceiras, só onde o farol alcança.
	_scatter(result, rng, "flower_gazania", 70, 4.6, 9.5, 1.4, Vector2(1.1, 1.8), false, 45.0)
	_scatter(result, rng, "flower_ursinia", 45, 4.8, 10.0, 1.4, Vector2(1.2, 2.0), false, 45.0)
	_outcrops(result, rng)
	return result


## Paredões: pedras grandes amontoadas e meio enterradas nos barrancos.
static func _outcrops(result: Array[Array], rng: RandomNumberGenerator) -> void:
	var model := HeroModel.load_model("rock_moss_set_01")
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	var batches: Array[Array] = []
	for part in parts:
		batches.append([])
	for spot: Vector2 in OUTCROPS:
		for i in range(7):
			var pick := rng.randi() % parts.size()
			var mesh: MeshInstance3D = parts[pick]
			# A primeira é a grande; as outras se encostam nela.
			var scale := 2.1 if i == 0 else rng.randf_range(0.6, 1.3)
			var x := spot.x + (0.0 if i == 0 else rng.randf_range(-1.8, 2.2) * signf(spot.x))
			var z := spot.y + (0.0 if i == 0 else rng.randf_range(-3.6, 3.6))
			var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)) * mesh.transform.basis
			var box := mesh.mesh.get_aabb()
			var foot := basis * Vector3(box.get_center().x, box.position.y, box.get_center().z)
			var at := Vector3(x, height(x, z) - box.size.y * 0.28 * scale, z) - foot * scale
			batches[pick].append(Transform3D(basis.scaled(Vector3.ONE * scale), at))
	for i in range(parts.size()):
		if not batches[i].is_empty():
			result.append([(parts[i] as MeshInstance3D).mesh, batches[i], true, 0.0])
	model.free()


static func _trees(result: Array[Array], rng: RandomNumberGenerator) -> void:
	var source := Farm.new()
	var bark: StandardMaterial3D = source._material(Color("#8a776a"), "bark")
	source.free()
	var needles := ShaderMaterial.new()
	needles.shader = Needles
	needles.set_shader_parameter("branch", Art.texture("res://assets/textures/veg/fir_branch.png"))
	var batches: Array[Array] = [[], [], [], [], [], []]
	for side: float in [-1.0, 1.0]:
		var z := 0.0
		while z < BELT:
			for row in range(5):
				# À esquerda a mata é mais rala, para o sol e a serra aparecerem.
				if side < 0.0 and rng.randf() < 0.5:
					continue
				var x := side * (8.5 + row * 6.0 + rng.randf_range(0.0, 4.5) + (4.0 if side < 0.0 else 0.0))
				var at_z := fposmod(z + rng.randf_range(-1.8, 1.8), BELT)
				# Vão livre para o outdoor e o poste serem vistos.
				if _rock_clearing(x, at_z) or (x > 0.0 and x < 15.0 and absf(fposmod(at_z + BELT * 0.5, BELT) - BELT * 0.5 + 0.5) < 5.0):
					continue
				var tall := rng.randf_range(6.0, 13.5) * (1.0 if row > 0 else 0.85)
				var kind := rng.randi() % 5
				# Um tronco seco de vez em quando.
				if rng.randf() < 0.025:
					kind = 5
				var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * tall)
				batches[kind].append(Transform3D(basis, Vector3(x, height(x, at_z) - 0.15, at_z)))
			z += rng.randf_range(3.4, 5.0)
	var forest := Forest.new()
	forest.rng.seed = 4113
	var bare_needles := ShaderMaterial.new()
	bare_needles.shader = BareNeedles
	for kind in range(6):
		var mesh: ArrayMesh = forest._tree(bark, bare_needles, 5) if kind == 5 else _pine(bark, needles, kind)
		result.append([mesh, batches[kind], true, 0.0])
	forest.free()


static func _rock_clearing(x: float, z: float) -> bool:
	for spot: Vector2 in OUTCROPS:
		if signf(x) == signf(spot.x) and absf(x) < absf(spot.x) + 4.0 and absf(fposmod(z - spot.y + BELT * 0.5, BELT) - BELT * 0.5) < 5.0:
			return true
	return false


## Um pinheiro (altura 1): tronco afinado e andares de galhos recortados.
static func _pine(bark: Material, needles: Material, kind: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 301 + kind * 17
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 9
	for i in range(6):
		var t0 := i / 6.0
		var t1 := (i + 1) / 6.0
		var r0 := lerpf(0.022, 0.003, t0) * (1.5 if i == 0 else 1.0)
		var r1 := lerpf(0.022, 0.003, t1)
		for k in range(sides):
			var a := TAU * k / sides
			var b := TAU * (k + 1) / sides
			for corner: Array in [[a, t0, r0], [a, t1, r1], [b, t1, r1], [a, t0, r0], [b, t1, r1], [b, t0, r0]]:
				var out := Vector3(cos(corner[0]), 0, sin(corner[0]))
				wood.set_normal(out)
				wood.set_uv(Vector2(corner[0] / TAU * 2.0, corner[1] * 9.0))
				wood.add_vertex(out * corner[2] + Vector3.UP * corner[1])
	wood.generate_tangents()
	var mesh := wood.commit()
	mesh.surface_set_material(0, bark)

	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 17 + kind % 3 * 2
	var lowest := 0.12 + 0.05 * (kind % 2)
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
			# Os de baixo pendem; os do topo sobem.
			var dir := (out + Vector3.UP * (lerpf(-0.36, 0.5, t) + rng.randf_range(-0.08, 0.08))).normalized()
			var flat := dir.cross(Vector3.UP).normalized().rotated(dir, rng.randf_range(-0.75, 0.75))
			_card(leaves, Vector3.UP * (up + rng.randf_range(-0.018, 0.018)), dir * length, flat * length * 0.42, 0.75 + 0.25 * t)
	# A ponta.
	for k in range(3):
		var flat := Vector3.RIGHT.rotated(Vector3.UP, k * PI / 3.0) * 0.03
		_card(leaves, Vector3.UP * 0.9, Vector3.UP * 0.13, flat, 1.0)
	leaves.commit(mesh)
	mesh.surface_set_material(1, needles)
	return mesh


static func _card(tool: SurfaceTool, from: Vector3, along: Vector3, half: Vector3, shade: float) -> void:
	var normal := half.cross(along).normalized()
	if normal.y < 0.0:
		normal = -normal
	# Duas metades em V, para o galho não sumir visto de perfil.
	var sag := -normal * half.length() * 0.35
	for side: float in [-1.0, 1.0]:
		var points := [from, from + along, from + along + half * side + sag, from + half * side + sag]
		var uvs := [Vector2(0, 0.5), Vector2(1, 0.5), Vector2(1, 0.5 + side * 0.5), Vector2(0, 0.5 + side * 0.5)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(Color(shade, shade, shade))
			tool.set_normal(normal)
			tool.set_uv(uvs[i])
			tool.add_vertex(points[i])


## Espalha os modelos de um arquivo CC0 entre `near` e `far` metros do eixo.
static func _scatter(result: Array[Array], rng: RandomNumberGenerator, asset: String, count: int, near: float,
		far: float, crowd: float, sizes: Vector2, shadows: bool, reach: float, sink := 0.03) -> void:
	var model := HeroModel.load_model(asset)
	if model == null:
		return
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	var batches: Array[Array] = []
	for part in parts:
		batches.append([])
	for i in range(count):
		var pick := rng.randi() % parts.size()
		var mesh: MeshInstance3D = parts[pick]
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := side * (near + pow(rng.randf(), crowd) * (far - near))
		var z := rng.randf() * BELT
		var scale := rng.randf_range(sizes.x, sizes.y)
		# Cada peça do arquivo vem deslocada; assenta a base dela no chão.
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)) * mesh.transform.basis
		var box := mesh.mesh.get_aabb()
		var foot := basis * Vector3(box.get_center().x, box.position.y, box.get_center().z)
		# Pedra assenta um pouco enterrada.
		var at := Vector3(x, height(x, z) - box.size.y * sink * scale, z) - foot * scale
		batches[pick].append(Transform3D(basis.scaled(Vector3.ONE * scale), at))
	for i in range(parts.size()):
		if not batches[i].is_empty():
			result.append([(parts[i] as MeshInstance3D).mesh, batches[i], shadows, reach])
	model.free()
