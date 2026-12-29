## Acabamento do cenário da Fazenda (mesmo padrão do hospital): texturas CC0 do
## Poly Haven, quinas chanfradas em madeira e pedra, móveis e objetos modelados.
## Só o Vale Frio estende este arquivo; os outros mapas seguem com farm.gd.
extends "res://scripts/farm.gd"

const Kit := preload("res://scripts/scenery_kit.gd")

## textura antiga -> [arquivo, repetições por metro, rugosidade, clareamento].
## A cor de cada peça multiplica a textura, por isso o clareamento.
const LOOKS := {
	"wood": ["farm_wood", 0.62, 0.92, 0.45], "wood_floor": ["farm_floor", 0.55, 0.85, 0.5],
	"plaster": ["farm_plaster", 0.45, 0.94, 0.12], "stone": ["farm_stone", 0.55, 0.85, 0.25],
	"granite": ["farm_stone", 0.8, 0.8, 0.15],
}
## Espessura do chanfro nas quinas.
const BEVEL := 0.016

var _props: Dictionary[String, Node3D] = {}
var _bevels: Dictionary[Vector3, ArrayMesh] = {}
var _straw: ArrayMesh


func _material(color: Color, texture := "") -> StandardMaterial3D:
	if not LOOKS.has(texture):
		return super(color, texture)
	var key := "farm:" + texture + color.to_html()
	if not _materials.has(key):
		var look: Array = LOOKS[texture]
		var path := "res://assets/textures/" + (look[0] as String)
		var material := StandardMaterial3D.new()
		material.albedo_color = color.lightened(look[3])
		material.albedo_texture = _texture(path + "_albedo.jpg")
		material.normal_texture = _texture(path + "_normal.jpg")
		material.normal_enabled = material.normal_texture != null
		material.roughness = look[2]
		material.roughness_texture = _texture(path + "_roughness.jpg")
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * float(look[1])
		_materials[key] = material
	return _materials[key]


## Tábuas e pedras ganham quinas chanfradas, que pegam a luz da lanterna.
func _box(at: Vector3, size: Vector3, color: Color, solid := false, texture := "") -> MeshInstance3D:
	if not LOOKS.has(texture) or minf(size.x, minf(size.y, size.z)) < BEVEL * 3.0:
		return super(at, size, color, solid, texture)
	if not _bevels.has(size):
		_bevels[size] = Kit.bevel_box(size, BEVEL)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _bevels[size]
	mesh.material_override = _material(color, texture)
	mesh.position = at
	add_child(mesh)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


func _surface(mesh: Mesh, material: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	(parent if parent != null else self).add_child(node)
	return node


## Um modelo CC0 (caminho sob assets/models), com a frente em +Z antes do giro.
func _prop(asset: String, at: Vector3, yaw := 0.0, scale_by := Vector3.ONE) -> Node3D:
	if not _props.has(asset):
		_props[asset] = HeroModel.load_model(asset)
	var holder := Node3D.new()
	holder.name = asset.get_file()
	add_child(holder)
	holder.position = at
	holder.rotation.y = yaw
	holder.scale = scale_by
	if _props[asset] != null:
		holder.add_child(_props[asset].duplicate())
	return holder


func _exit_tree() -> void:
	for source: Node3D in _props.values():
		if source != null:
			source.free()
	_props.clear()


func _soft(size: Vector3, sag: float, seed_value: int, color: Color, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var material := _material_cloth(color)
	return _surface(Kit.soft_box(size, sag, seed_value), material, at, parent)


func _material_cloth(color: Color) -> StandardMaterial3D:
	var key := "cloth:" + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.albedo_texture = _texture("res://assets/textures/hosp_fabric_albedo.jpg")
		material.normal_texture = _texture("res://assets/textures/hosp_fabric_normal.jpg")
		material.normal_enabled = material.normal_texture != null
		material.roughness = 1.0
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 2.2
		_materials[key] = material
	return _materials[key]


## Fardo de feno: miolo estufado, palha solta espetada em volta e dois arames.
func _bale(at: Vector3, size: Vector3, seed_value: int) -> Node3D:
	var root := Node3D.new()
	root.name = "HayBale"
	add_child(root)
	root.position = at
	var hay := _material(Color("#a89258"), "")
	hay.albedo_texture = _texture("res://assets/textures/ground_albedo.jpg")
	hay.uv1_triplanar = true
	hay.uv1_scale = Vector3.ONE * 2.4
	_surface(Kit.soft_box(size * 0.95, -0.01, seed_value), hay, Vector3.ZERO, root)
	var blade := Color("#cdb76f")
	if _straw == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(0.006, 0.17)
		var material := StandardMaterial3D.new()
		material.albedo_color = blade
		material.roughness = 0.75
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material = material
		var tool := SurfaceTool.new()
		tool.create_from(quad, 0)
		_straw = tool.commit()
		_straw.surface_set_material(0, material)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blades := MultiMesh.new()
	blades.transform_format = MultiMesh.TRANSFORM_3D
	blades.mesh = _straw
	blades.instance_count = 260
	var half := size / 2.0
	for i in range(blades.instance_count):
		var axis := i % 3
		var p := Vector3(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y), rng.randf_range(-half.z, half.z))
		p[axis] = half[axis] * (1.0 if rng.randf() < 0.5 else -1.0) * 0.97
		var lay := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0 + rng.randf_range(-0.6, 0.6))
		blades.set_instance_transform(i, Transform3D(lay, p))
	var tufts := MultiMeshInstance3D.new()
	tufts.multimesh = blades
	root.add_child(tufts)
	for x: float in [-0.28, 0.28]:
		for band: Array in [[Vector3(0, half.y, 0), Vector3(0.014, 0.012, size.z * 0.98)], [Vector3(0, 0, half.z), Vector3(0.014, size.y * 0.98, 0.012)],
				[Vector3(0, 0, -half.z), Vector3(0.014, size.y * 0.98, 0.012)]]:
			var wire := BoxMesh.new()
			wire.size = band[1]
			_surface(wire, _material(Color("#4a3f30")), band[0] + Vector3(x * size.x, 0, 0), root)
	return root


## Banco de capela ou de varanda, com encosto virado para `yaw`.
func _bench(at: Vector3, yaw: float, width: float) -> void:
	_prop("farm/painted_wooden_bench", at, yaw, Vector3(width / 1.16, 1.0, 1.0))


## Cama de ferro com colchão afundado, travesseiro e cobertor.
func _cot(at: Vector3, seed_value: int) -> void:
	var bed := _prop("hospital/old_bed_frame", at, 0.0, Vector3(1.15, 0.85, 0.93))
	_soft(Vector3(0.8, 0.16, 1.78), 0.05, seed_value, Color("#9a957f"), Vector3(0, 0.55, 0), bed)
	_soft(Vector3(0.52, 0.12, 0.34), 0.02, seed_value + 1, Color("#b9ad91"), Vector3(0.02, 0.67, -0.66), bed).rotation.y = 0.2 * sin(seed_value)
	var blanket: Color = [Color("#5a4038"), Color("#46523f"), Color("#3f4656")][seed_value % 3]
	_soft(Vector3(0.88, 0.07, 1.05), 0.03, seed_value + 2, blanket, Vector3(0.02, 0.65, 0.32), bed).rotation.y = 0.08 * cos(seed_value * 2.0)


## Cômoda com gavetas em relevo e puxadores; `at` é a base, a frente é +Z.
func _chest(at: Vector3, size: Vector3) -> void:
	_box(at + Vector3.UP * (size.y * 0.5), size, TRIM, true, "wood")
	_box(at + Vector3.UP * (size.y + 0.02), Vector3(size.x + 0.08, 0.05, size.z + 0.08), WOOD.darkened(0.15), false, "wood")
	for row in range(3):
		var y := size.y * (0.2 + row * 0.29)
		_box(at + Vector3(0, y, size.z * 0.5 + 0.008), Vector3(size.x - 0.1, size.y * 0.24, 0.022), WOOD, false, "wood")
		for x: float in [-size.x * 0.22, size.x * 0.22]:
			_cylinder(at + Vector3(x, y, size.z * 0.5 + 0.035), 0.022, 0.016, 0.03, METAL, 10, "metal").rotation.x = PI / 2.0


## Frontão de tábuas: fecha o triângulo que ficava aberto sob o telhado.
func _gable_wall(at: Vector3, half_width: float, eave: float, rise: float, color: Color) -> void:
	var boards := int(half_width * 2.0 / 0.24)
	for i in range(boards):
		var x := -half_width + (i + 0.5) * half_width * 2.0 / boards
		var high := rise * (1.0 - absf(x) / half_width)
		if high > 0.06:
			_box(at + Vector3(x, eave + high * 0.5, 0), Vector3(half_width * 2.0 / boards - 0.012, high, 0.1),
				color.darkened(0.08 * (i % 3)), false, "wood")


## Janela em arco com vitral apagado, caixilho de pedra e travessas.
func _arch_window(at: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.rotation.y = yaw
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#1b2636")
	glass.roughness = 0.08
	glass.metallic = 0.5
	glass.emission_enabled = true
	glass.emission = Color("#2c425c")
	glass.emission_energy_multiplier = 0.6
	var pane := QuadMesh.new()
	pane.size = Vector2(0.62, 1.0)
	_surface(pane, glass, Vector3(0, 0, 0.012), root)
	var top := CylinderMesh.new()
	top.top_radius = 0.31
	top.bottom_radius = 0.31
	top.height = 0.006
	_surface(top, glass, Vector3(0, 0.5, 0.01), root).rotation.x = PI / 2.0
	var stone := _material(STONE, "granite")
	for i in range(9):
		var angle := PI * i / 8.0
		var block := _surface(Kit.bevel_box(Vector3(0.15, 0.1, 0.14), BEVEL), stone,
			Vector3(cos(angle) * 0.37, 0.5 + sin(angle) * 0.37, 0.04), root)
		block.rotation.z = angle + PI / 2.0
	for side: float in [-1.0, 1.0]:
		for i in range(5):
			_surface(Kit.bevel_box(Vector3(0.12, 0.2, 0.14), BEVEL), stone, Vector3(side * 0.37, -0.42 + i * 0.22, 0.04), root)
	_surface(Kit.bevel_box(Vector3(0.96, 0.1, 0.22), BEVEL), stone, Vector3(0, -0.58, 0.07), root)
	for bar: Array in [[Vector3(0, 0.15, 0.025), Vector3(0.022, 1.3, 0.02)], [Vector3(0, -0.12, 0.025), Vector3(0.62, 0.022, 0.02)],
			[Vector3(0, 0.3, 0.025), Vector3(0.62, 0.022, 0.02)]]:
		var lead := BoxMesh.new()
		lead.size = bar[1]
		_surface(lead, _material(METAL), bar[0], root)


## Tapete: pano liso (a malha irregular atravessaria uma peça tão fina).
func _rug(at: Vector3, size: Vector2, color: Color, border: Color) -> void:
	var outer := BoxMesh.new()
	outer.size = Vector3(size.x, 0.008, size.y)
	_surface(outer, _material_cloth(border), at + Vector3.UP * 0.006)
	var inner := BoxMesh.new()
	inner.size = Vector3(size.x - 0.24, 0.008, size.y - 0.24)
	_surface(inner, _material_cloth(color), at + Vector3.UP * 0.009)


## Camisa pendurada: tronco, mangas caídas e gola.
func _shirt(at: Vector3, color: Color, seed_value: int) -> void:
	_soft(Vector3(0.36, 0.56, 0.05), 0.0, seed_value, color, at)
	for side: float in [-1.0, 1.0]:
		_soft(Vector3(0.11, 0.5, 0.045), 0.0, seed_value + 3, color.darkened(0.08),
			at + Vector3(side * 0.22, -0.02, 0)).rotation.z = side * 0.14
		_soft(Vector3(0.1, 0.05, 0.06), 0.0, seed_value + 5, color.lightened(0.1),
			at + Vector3(side * 0.06, 0.29, 0.005)).rotation.z = side * 0.5


## Saco de estopa amarrado: barriga cheia, gargalo e boca aberta.
func _sack(at: Vector3, scale_by: float, turn: float) -> void:
	# [altura, raio] de baixo para cima.
	var rings: Array = [[0.0, 0.14], [0.05, 0.24], [0.2, 0.27], [0.38, 0.23], [0.5, 0.14], [0.56, 0.06], [0.6, 0.065], [0.68, 0.11]]
	var noise := FastNoiseLite.new()
	noise.seed = int(turn * 100.0) + 3
	noise.frequency = 3.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 22
	var point := func(ring: Array, step: int) -> Vector3:
		var angle := TAU * (step % around) / around
		var p := Vector3(cos(angle) * ring[1], ring[0], sin(angle) * ring[1])
		return p * (1.0 + noise.get_noise_3dv(p) * 0.22)
	for r in range(rings.size() - 1):
		for i in range(around):
			for vertex: Vector3 in [point.call(rings[r], i), point.call(rings[r + 1], i), point.call(rings[r + 1], i + 1),
					point.call(rings[r], i), point.call(rings[r + 1], i + 1), point.call(rings[r], i + 1)]:
				surface.add_vertex(vertex)
	surface.index()
	surface.generate_normals()
	var cloth := _material_cloth(Color("#8b7a58")).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sack := _surface(surface.commit(), cloth, at)
	sack.scale = Vector3.ONE * scale_by
	sack.rotation = Vector3(0, turn, sin(turn * 3.0) * 0.06)
	_cylinder(at + Vector3.UP * 0.565 * scale_by, 0.068 * scale_by, 0.068 * scale_by, 0.03, Color("#4a3f30"), 12)
