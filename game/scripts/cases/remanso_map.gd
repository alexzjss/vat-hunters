## Remanso Fundo (Caso 5): estrada, casarão, rio com ponte e cidade, numa noite
## de névoa sem chuva. Roteiro em docs/casos/CASO_5_MULHER_DE_BRANCO.md.
## Norte é -z. O piso jogável é plano; só o andar de cima do casarão sobe.
extends "res://scripts/cases/remanso_town.gd"

const Figures := preload("res://scripts/creatures/remanso_figures.gd")
const CarInterior := preload("res://scripts/car/car_interior.gd")

const LIMITS := Rect2(-42, -170, 68, 268)
## Eixo da pista, do sul para o norte: o trajeto da direção semiguiada.
const ROAD: Array[Vector2] = [
	Vector2(9, 98), Vector2(8.5, 86), Vector2(6, 74), Vector2(2, 62), Vector2(0, 50), Vector2(0, 36),
	Vector2(0, -20), Vector2(0, -60), Vector2(0, -172),
]
const ROAD_HALF := 4.0
## Faixa do rio (z) e largura livre da ponte.
const RIVER := Vector2(-50, -40)
const BRIDGE_HALF := 4.6

## Onde a mulher aparece na estrada, na chegada e na cena final.
const APPARITION_AT := Vector3(4.2, 0, 68)
const CAR_BROKEN := Vector3(1.8, 0, 19)
## O carro volta num destes pontos, sempre longe da vista.
const CAR_RETURNS: Array[Vector3] = [Vector3(-6.5, 0, -66), Vector3(2, 0, -163), Vector3(2, 0, -54)]
const SPAWNS: Array[Vector3] = [Vector3(-2.2, 0.05, 23), Vector3(-2.2, 0.05, 20.5)]

## Nove provas na ordem do roteiro (três por etapa).
const PROOF_SPOTS: Array[Vector3] = [
	Vector3(-23.4, 1.17, -123.0), Vector3(-13.6, 1.18, -88.6), Vector3(-13.6, 1.18, -87.6),
	Vector3(-17.0, 1.56, -102.2), Vector3(12.0, 1.18, -142.6), Vector3(14.2, 0.9, -86.8),
	Vector3(-20.6, FLOOR_2 + 0.66, 6.6), Vector3(-12.4, 0.9, -104.4), Vector3(13.6, 0.9, -106.0),
	# Pistas falsas e objetos sem relação.
	Vector3(16.2, 1.0, -74.0), Vector3(-28.2, 0.88, 10.0), Vector3(-14.5, 0.86, -143.8),
	Vector3(-17.8, 1.0, -71.55), Vector3(-31.0, FLOOR_2 + 0.41, 20.0), Vector3(-20.7, 0.88, 13.6),
]
const ITEM_SPOTS := {
	"lanterna": Vector3(-17.8, 0.98, -70.6), "radios": Vector3(-17.8, 0.98, -72.5), "ferro": Vector3(-17.8, 0.98, -73.4),
	"sal": Vector3(-10.4, 0.6, -90.5), "gravador": Vector3(13.6, 0.92, -105.2),
}
## Morador: posição e giro (a frente do boneco é -Z).
const NPC_SPOTS := {
	"cida": [Vector3(-14.5, 0.05, -88), -PI * 0.5],
	"amaro": [Vector3(-12.2, 0.05, -72.5), -PI * 0.5],
	"bento": [Vector3(-13.0, 0.05, -122.5), -PI * 0.5],
	"sales": [Vector3(15.3, 0.05, -88.2), PI * 0.5],
	"zefa": [Vector3(-12.5, 0.05, -143.0), -PI * 0.5],
}

var car: Node3D
var npcs: Dictionary = {}


func _ready() -> void:
	_build_sky()
	_environment.ambient_light_energy = 0.55
	_environment.fog_depth_begin = 10.0
	_environment.fog_depth_end = 72.0
	_ground()
	_road()
	_river()
	_mansion()
	_town()
	_car_node()
	_markers()
	_figures()
	_vegetation()
	_forest()
	_ridges()
	_bounds()
	_wind()
	_bake()
	Weather.mist(self, Rect2(-26, -130, 52, 160), 26, Weather.flat, Color("#46525f"), 83)


func follow(_eye: Vector3) -> void:
	pass


func road_x(z: float) -> float:
	for i in range(ROAD.size() - 1):
		var a := ROAD[i]
		var b := ROAD[i + 1]
		if z <= a.y and z >= b.y:
			return lerpf(a.x, b.x, inverse_lerp(a.y, b.y, z))
	return ROAD[0].x if z > ROAD[0].y else ROAD[-1].x


func _ground() -> void:
	# Duas margens, com o leito do rio entre elas.
	for span: Vector2 in [Vector2(RIVER.y, 130), Vector2(-200, RIVER.x)]:
		var size := Vector3(140, 1, span.y - span.x)
		var center := Vector3(-8, -0.5, (span.x + span.y) * 0.5)
		var shape := BoxShape3D.new()
		shape.size = size
		_shape_collision(self, center, shape)
		var plane := PlaneMesh.new()
		plane.size = Vector2(size.x, size.z)
		var ground := _mesh(plane, Vector3(center.x, 0, center.z), Color("#7d8272"), "forest_floor")
		ground.name = "Ground%d" % int(span.x)
	# Terra batida na rua da cidade e no quintal.
	_box(Vector3(0, 0.004, -110), Vector3(17, 0.008, 112), Color("#8a7d6c"), false, "mud_road")
	_box(Vector3(-23, 0.003, 15), Vector3(28, 0.006, 30), Color("#7a7062"), false, "ground")


## Faixa contínua que segue o eixo, na altura dada.
func _ribbon(from_x: float, to_x: float, y: float, color: Color, texture: String, z_from := 98.0, z_to := -172.0) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := z_from
	while z > z_to:
		var next := maxf(z_to, z - 2.0)
		var quad: Array[Vector3] = [
			Vector3(road_x(z) + from_x, y, z), Vector3(road_x(z) + to_x, y, z),
			Vector3(road_x(next) + to_x, y, next), Vector3(road_x(next) + from_x, y, next),
		]
		for index: int in [0, 2, 1, 0, 3, 2]:
			surface.set_normal(Vector3.UP)
			surface.set_tangent(Plane(1, 0, 0, 1))
			surface.set_uv(Vector2(quad[index].x, quad[index].z))
			surface.add_vertex(quad[index])
		z = next
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = _material(color, texture)
	add_child(mesh)


func _road() -> void:
	_ribbon(-ROAD_HALF - 1.2, ROAD_HALF + 1.2, 0.012, Color("#8c8578"), "gravel")
	_ribbon(-ROAD_HALF, ROAD_HALF, 0.022, Color("#4e5056"), "gravel")
	for side: float in [-ROAD_HALF + 0.25, ROAD_HALF - 0.37]:
		_ribbon(side, side + 0.12, 0.03, Color("#77766c"), "")
	var z := 96.0
	while z > -170.0:
		var dash := _box(Vector3(road_x(z), 0.031, z), Vector3(0.13, 0.004, 1.6), Color("#b79a45"))
		dash.rotation.y = atan2(road_x(z - 1.0) - road_x(z + 1.0), -2.0) + PI
		z -= 3.6
	# Remendos, rachaduras e a marca de freada onde o carro morreu.
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in range(70):
		var at_z := rng.randf_range(-165, 92)
		var patch := _box(Vector3(road_x(at_z) + rng.randf_range(-3.2, 3.2), 0.027 + 0.0001 * (i % 5), at_z),
			Vector3(rng.randf_range(0.04, 0.9), 0.002, rng.randf_range(0.2, 2.2)), Color("#2b2c30"))
		patch.rotation.y = rng.randf_range(-0.8, 0.8)
	for side: float in [-0.75, 0.75]:
		_box(Vector3(1.8 + side, 0.03, 25), Vector3(0.2, 0.002, 8.0), Color("#17181a"))
	_road_sign(Vector3(road_x(90) + 6.0, 0, 90), "REMANSO FUNDO  3 km")
	_road_sign(Vector3(6.0, 0, -58), "BEM-VINDOS A\nREMANSO FUNDO")
	_road_sign(Vector3(-6.0, 0, -30), "PONTE ESTREITA")
	# Fim da pista: barreira.
	for i in range(5):
		_box(Vector3(-4.0 + i * 2.0, 0.8, -171), Vector3(1.7, 0.3, 0.14), Color("#c7b89a") if i % 2 == 0 else Color("#8a3a30"), false, "wood")


func _road_sign(at: Vector3, text: String) -> void:
	for x: float in [-0.9, 0.9]:
		_box(at + Vector3(x, 0.9, -0.08), Vector3(0.1, 1.8, 0.1), WOOD_DARK, false, "wood")
	_sign(at + Vector3.UP * 1.75, text, 0.0, PAPER, 0.004, Vector2(2.4, 0.9))


func _river() -> void:
	var mid := (RIVER.x + RIVER.y) * 0.5
	var width := RIVER.y - RIVER.x
	_box(Vector3(-8, -1.7, mid), Vector3(140, 0.2, width), Color("#3f4038"), false, "ground")
	for z: float in [RIVER.x, RIVER.y]:
		_box(Vector3(-8, -0.85, z), Vector3(140, 1.7, 0.3), Color("#6a6458"), false, "stone")
	var water := _flat(Color(0.03, 0.07, 0.09, 0.93), 0.04, 0.5).duplicate() as StandardMaterial3D
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.02
	var normal := NoiseTexture2D.new()
	normal.width = 512
	normal.height = 512
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 2.5
	normal.noise = noise
	water.normal_enabled = true
	water.normal_texture = normal
	water.normal_scale = 0.35
	water.uv1_scale = Vector3(30, 3, 1)
	var plane := PlaneMesh.new()
	plane.size = Vector2(140, width)
	_mesh(plane, Vector3(-8, -0.55, mid), Color.WHITE).material_override = water
	# Ponte de madeira sobre pilares de pedra.
	_box(Vector3(0, -0.07, mid), Vector3(BRIDGE_HALF * 2.0, 0.14, width + 0.6), WOOD_DARK, true, "wood")
	var z := RIVER.x
	while z <= RIVER.y:
		_box(Vector3(0, 0.035, z), Vector3(BRIDGE_HALF * 2.0, 0.02, 0.42), WOOD_MID.darkened(0.04 * (int(absf(z) * 3.0) % 4)), false, "wood")
		z += 0.48
	for x: float in [-BRIDGE_HALF, BRIDGE_HALF]:
		_box(Vector3(x, 0.95, mid), Vector3(0.14, 0.12, width + 0.6), WOOD_MID, false, "wood")
		var post := RIVER.x
		while post <= RIVER.y + 0.1:
			_box(Vector3(x, 0.48, post), Vector3(0.18, 0.96, 0.18), WOOD_DARK, false, "wood")
			post += 2.5
		_wall_collision(Vector3(x, 1.0, mid), Vector3(0.2, 2.0, width + 0.6))
		for pier: float in [mid - 2.5, mid + 2.5]:
			_box(Vector3(x * 0.8, -1.0, pier), Vector3(0.9, 1.7, 1.2), Color("#8a8580"), false, "stone")
	# Margens intransponíveis fora da ponte.
	for side: float in [-1.0, 1.0]:
		var span := 70.0 - BRIDGE_HALF
		for bank: float in [RIVER.x, RIVER.y]:
			_wall_collision(Vector3(side * (BRIDGE_HALF + span * 0.5), 1.0, bank), Vector3(span, 2.0, 0.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in range(60):
		var at := Vector3(rng.randf_range(-45, 30), -0.55, RIVER.x + 0.4 if i % 2 == 0 else RIVER.y - 0.4)
		if absf(at.x) > BRIDGE_HALF + 0.5:
			_prop("rock_09", at, rng.randf_range(0.4, 1.0), rng.randf() * TAU)


## O Maverick como nó próprio: some, reaparece e, depois, é dirigido.
func _car_node() -> void:
	car = Node3D.new()
	car.name = "Car"
	add_child(car)
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
		# A frente deste carro é +Z; o acabamento da cabine é medido com a frente em -Z.
		var shell := Node3D.new()
		shell.rotation.y = PI
		car.add_child(shell)
		shell.add_child(model)
		CarInterior.apply(shell, model)
	else:
		if model != null:
			model.free()
		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.9, 0.9, 4.5)
		body.mesh = box
		body.position.y = 0.75
		body.material_override = _flat(Color("#0c0d10"), 0.2, 0.7)
		car.add_child(body)
	_collision(car, Vector3(0, 0.75, 0), Vector3(1.94, 1.3, 4.5))
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.68, 0.75, 2.3)
		beam.rotation_degrees = Vector3(-6, 180, 0)
		beam.light_color = Color("#ffe2bc")
		beam.light_energy = 5.0
		beam.light_volumetric_fog_energy = 2.0
		beam.spot_range = 22
		beam.spot_angle = 18
		Atmosphere.fade_light(beam, 34.0)
		car.add_child(beam)
	# A frente do modelo olha para +z; na chegada ele aponta para o norte.
	set_car(CAR_BROKEN, PI, true)


func set_car(at: Vector3, yaw: float, present: bool) -> void:
	car.position = at
	car.rotation.y = yaw
	car.visible = present
	for shape: CollisionShape3D in car.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred(&"disabled", not present)


## Papéis onde cada prova deve aparecer.
func _markers() -> void:
	clue_points = PROOF_SPOTS.duplicate()
	for index in range(PROOF_SPOTS.size()):
		add_child(Evidence.ledger(PROOF_SPOTS[index] - Vector3.UP * 0.02, index % 2 == 0))


func _figures() -> void:
	for id: String in NPC_SPOTS:
		var figure := Figures.build(id)
		figure.position = NPC_SPOTS[id][0]
		figure.rotation.y = NPC_SPOTS[id][1]
		add_child(figure)
		npcs[id] = figure


## Verdadeiro onde não deve nascer mato nem árvore.
func _occupied(x: float, z: float, margin: float) -> bool:
	if absf(x - road_x(z)) < ROAD_HALF + 1.2 + margin:
		return true
	if z > RIVER.x - margin and z < RIVER.y + margin:
		return true
	var point := Vector2(x, z)
	if Rect2(-39, -2, 32, 34).grow(margin).has_point(point) or Rect2(-10, 8, 6, 14).grow(margin).has_point(point):
		return true
	for key: String in LOTS:
		if lot_rect(key).grow(margin + 2.0).has_point(point):
			return true
	for area: Rect2 in [CHAPEL.grow(2.0), CEMETERY, SQUARE]:
		if area.grow(margin).has_point(point):
			return true
	return absf(x) < 8.5 and z < -54.0 and z > -166.0


func _tuft_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in range(14):
		var yaw := rng.randf() * TAU
		var side := Vector3(cos(yaw), 0, sin(yaw)) * 0.016
		var base := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
		var tip := base + Vector3(rng.randf_range(-0.16, 0.16), rng.randf_range(0.22, 0.5), rng.randf_range(-0.16, 0.16))
		for vertex: Vector3 in [base - side, base + side, tip]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()


func _vegetation() -> void:
	var blades := StandardMaterial3D.new()
	blades.albedo_color = Color("#56624a")
	blades.roughness = 0.95
	blades.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 660
	# Em blocos, para o que está longe não ser desenhado.
	var blocks := {}
	var planted := 0
	while planted < 14000:
		var x := rng.randf_range(-44, 30)
		var z := rng.randf_range(-170, 98)
		if _occupied(x, z, 0.0):
			continue
		var key := Vector2i(floori(x / 24.0), floori(z / 24.0))
		if not blocks.has(key):
			blocks[key] = []
		var scale := rng.randf_range(0.6, 1.5)
		blocks[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), Vector3(x, 0, z)))
		planted += 1
	var tuft := _tuft_mesh()
	for key: Vector2i in blocks:
		var center := Vector3((key.x + 0.5) * 24.0, 0, (key.y + 0.5) * 24.0)
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = tuft
		instances.instance_count = blocks[key].size()
		for i in range(instances.instance_count):
			var pose: Transform3D = blocks[key][i]
			pose.origin -= center
			instances.set_instance_transform(i, pose)
		var node := MultiMeshInstance3D.new()
		node.multimesh = instances
		node.material_override = blades
		node.position = center
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 48.0
		add_child(node)
	planted = 0
	while planted < 210:
		var x := rng.randf_range(-42, 26)
		var z := rng.randf_range(-168, 96)
		if _occupied(x, z, 0.6):
			continue
		var asset: String = ["fern_02", "shrub_04", "weed_plant_02", "dry_branches_medium_01", "rock_09"][planted % 5]
		var height: float = [0.6, 1.0, 0.5, 0.3, 0.45][planted % 5]
		var plant := _prop(asset, Vector3(x, 0, z), height * rng.randf_range(0.7, 1.4), rng.randf() * TAU)
		if plant != null:
			for mesh: MeshInstance3D in plant.find_children("*", "MeshInstance3D", true, false):
				mesh.visibility_range_end = 34.0
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		planted += 1


func _forest() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 5151
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	var bark := _material(Color("#4f4540"), "bark")
	var meshes: Array[ArrayMesh] = []
	for kind in range(6):
		meshes.append(builder._tree(bark, needles, kind, true))
	builder.free()
	var batches := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 92
	var planted := 0
	while planted < 900:
		var x := rng.randf_range(-70, 55)
		var z := rng.randf_range(-190, 118)
		if _occupied(x, z, 2.2):
			continue
		var key := Vector3i(planted % 6, floori(x / 40.0), floori(z / 40.0))
		if not batches.has(key):
			batches[key] = []
		var height := rng.randf_range(8.0, 15.0)
		batches[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * height), Vector3(x, 0, z)))
		if LIMITS.has_point(Vector2(x, z)):
			_wall_collision(Vector3(x, 1.2, z), Vector3(0.5, 2.4, 0.5))
		planted += 1
	for key: Vector3i in batches:
		_scatter(meshes[key.x], batches[key], null)


func _ridges() -> void:
	var soil := _material(Color("#2a332e"), "forest_floor")
	var rng := RandomNumberGenerator.new()
	rng.seed = 405
	for i in range(64):
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(-8 + side * rng.randf_range(70, 80), 0, 125.0 - (i / 2) * 10.0)
		_mound(at, rng.randf_range(12, 18), rng.randf_range(8, 16), soil)
	for i in range(9):
		for z: float in [-215.0, 145.0]:
			_mound(Vector3(-60 + i * 15, 0, z), 15.0, rng.randf_range(9, 16), soil)


func _bounds() -> void:
	var center := LIMITS.get_center()
	for x: float in [LIMITS.position.x - 0.5, LIMITS.end.x + 0.5]:
		_wall_collision(Vector3(x, 3, center.y), Vector3(1, 8, LIMITS.size.y))
	for z: float in [LIMITS.position.y - 0.5, LIMITS.end.y + 0.5]:
		_wall_collision(Vector3(center.x, 3, z), Vector3(LIMITS.size.x, 8, 1))


## Junta as peças estáticas do mesmo material, por quadra: a mesma cena com uma
## fração das chamadas de desenho. Quadras pequenas respeitam o limite de luzes
## por objeto do renderizador de compatibilidade.
func _bake() -> void:
	const CELL := 10.0
	var groups := {}
	for child in get_children():
		var piece := child as MeshInstance3D
		if piece == null or piece.material_override == null or piece.mesh == null or piece.name.begins_with("Ground"):
			continue
		if not piece.visible or piece.mesh.get_surface_count() != 1 or piece.visibility_range_end > 0.0 or not piece.scale.is_equal_approx(Vector3.ONE):
			continue
		var key := [piece.material_override, floori(piece.position.x / CELL), floori(piece.position.z / CELL), piece.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(piece)
	for key: Array in groups:
		var surface := SurfaceTool.new()
		for piece: MeshInstance3D in groups[key]:
			surface.append_from(piece.mesh, 0, piece.transform)
		var merged := MeshInstance3D.new()
		merged.mesh = surface.commit()
		merged.material_override = key[0]
		merged.cast_shadow = key[3]
		add_child(merged)
		for piece: MeshInstance3D in groups[key]:
			# A colisão fica; só o desenho avulso sai.
			for body in piece.get_children():
				body.reparent(self)
			remove_child(piece)
			piece.free()
