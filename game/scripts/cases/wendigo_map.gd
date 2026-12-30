## Vale do Corvo: acampamento, trilha na mata e mina de prata sob a neve.
## O piso jogável é plano (y = 0); o relevo sobe só fora dele.
## Reaproveita de farm.gd os materiais PBR, o Maverick, as lanternas e a colisão.
extends "res://scripts/farm.gd"

const Weather := preload("res://scripts/weather.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Forest3D := preload("res://scripts/farm_forest.gd")
const CaseAudio := preload("res://scripts/case_audio.gd")

const SNOW := Color("#c3ccd8")
const SNOW_PACKED := Color("#6f7b8d")
const ROCK := Color("#b4aca4")
const LOG := Color("#a8917d")
const BOUNDS := Rect2(-32, -106, 64, 136)
const MINE_MOUTH_Z := -66.0
const OUTDOOR_AMBIENT := 0.34
const FOG_NIGHT := Color("#46566b")
const FOG_MINE := Color("#0b0908")
const GATE_Z: Array[float] = [-33.0, -66.0]
## Lado dos blocos de árvores e distância até onde valem os ramos completos.
const GROVE_SIZE := 16.0
const GROVE_DETAIL := 24.0
## Áreas caminháveis da mina (x, z, largura, profundidade).
const MINE_ROOMS: Array[Rect2] = [
	Rect2(-3, -90, 6, 24),
	Rect2(-16, -80, 13, 6),
	Rect2(3, -86, 13, 6),
	Rect2(-8, -104, 16, 14),
]
## Prédios do acampamento: centro, tamanho e lado da porta (+1 leste, -1 oeste).
const BUILDINGS := [
	{"name": "Refeitorio", "at": Vector3(-12, 0, -8), "size": Vector2(9, 7), "door": 1.0},
	{"name": "Alojamento", "at": Vector3(12, 0, -10), "size": Vector2(9, 7), "door": -1.0},
	{"name": "Enfermaria", "at": Vector3(-12, 0, -23), "size": Vector2(9, 7), "door": 1.0},
	{"name": "Escritorio", "at": Vector3(12, 0, -23), "size": Vector2(9, 7), "door": -1.0},
	{"name": "CabanaDoRadio", "at": Vector3(13, 0, -52), "size": Vector2(7, 6), "door": -1.0},
]
const CAMPFIRES: Array[Vector3] = [Vector3(2.4, 0, -4), Vector3(-2.4, 0, -28), Vector3(-3, 0, -50), Vector3(3.6, 0, -62)]
## Galhos de onde a criatura observa (só ao ar livre).
const PERCHES: Array[Vector3] = [
	Vector3(-22, 6.5, 2), Vector3(21, 6.5, 0), Vector3(-23, 7.0, -16), Vector3(23, 6.5, -18),
	Vector3(-9, 7.5, -36), Vector3(10, 7.0, -38), Vector3(-18, 6.5, -48), Vector3(22, 7.0, -54),
	Vector3(-11, 7.0, -60), Vector3(11, 6.5, -61), Vector3(-16, 6.5, 14), Vector3(15, 7.0, 16),
	# Cinturão fechado em volta do acampamento, para ele saltar de tronco em tronco.
	Vector3(-21, 6.8, -7), Vector3(-22, 7.2, -25), Vector3(-19, 6.6, -34), Vector3(-23, 7.0, -41),
	Vector3(-20, 6.8, -56), Vector3(-21, 7.0, 9), Vector3(-11, 6.8, 19),
	Vector3(20, 7.0, 9), Vector3(20, 6.8, -9), Vector3(21, 6.6, -27), Vector3(17, 7.2, -33),
	Vector3(19, 6.8, -46), Vector3(17, 7.0, -62), Vector3(9, 6.6, 22),
	# Travessias por cima da trilha.
	Vector3(-5.5, 7.4, -29.5), Vector3(5.5, 7.2, -37), Vector3(-5.5, 7.0, -45), Vector3(5.5, 7.4, -49),
	Vector3(-5.5, 7.2, -57), Vector3(5.5, 7.0, -60),
]
## Malha de navegação no chão: portas, trilha e galerias.
const NAV_POINTS: Array[Vector3] = [
	Vector3(0, 0, 10), Vector3(0, 0, -6), Vector3(0, 0, -16), Vector3(0, 0, -28), # 0-3
	Vector3(-6, 0, -8), Vector3(-10, 0, -8), Vector3(6, 0, -10), Vector3(10, 0, -10), # 4-7
	Vector3(-6, 0, -23), Vector3(-10, 0, -23), Vector3(6, 0, -23), Vector3(10, 0, -23), # 8-11
	Vector3(0, 0, -33), Vector3(0, 0, -42), Vector3(-8, 0, -45), Vector3(0, 0, -52), # 12-15
	Vector3(8, 0, -52), Vector3(12, 0, -52), Vector3(0, 0, -62), Vector3(0, 0, -68), # 16-19
	Vector3(0, 0, -77), Vector3(-10, 0, -77), Vector3(0, 0, -83), Vector3(10, 0, -83), # 20-23
	Vector3(0, 0, -90), Vector3(0, 0, -96), Vector3(4, 0, -100), Vector3(-5, 0, -99), # 24-27
	Vector3(-18, 0, 4), Vector3(18, 0, 4), Vector3(-19, 0, -16), Vector3(19, 0, -16), # 28-31
	Vector3(-19, 0, -44), Vector3(20, 0, -40), # 32-33
]
const NAV_LINKS := [
	[0, 1], [1, 2], [2, 3], [1, 4], [4, 5], [1, 6], [6, 7], [2, 4], [2, 6], [2, 8], [2, 10],
	[3, 8], [8, 9], [3, 10], [10, 11], [3, 12], [12, 13], [13, 14], [13, 15], [14, 15],
	[15, 16], [16, 17], [15, 18], [18, 19], [19, 20], [20, 21], [20, 22], [22, 23], [22, 24],
	[24, 25], [25, 26], [25, 27], [0, 28], [0, 29], [28, 30], [29, 31], [30, 8], [31, 10],
	[30, 32], [32, 14], [31, 33], [33, 13],
]
const RADIO_AT := Vector3(13.4, 1.05, -54.2)

var _environment: Environment
var clue_points: Array[Vector3] = []
var gates: Array[Node3D] = []
var gate_open := [false, false]
var campfire_lights: Array[OmniLight3D] = []
var campfire_fx: Array[Node3D] = []
var snow: CPUParticles3D
var cage: Node3D
## Some nas cenas de estrada: fecha o caminho só depois que os caçadores passam.
var road_block: Node3D
## Porta da gaiola onde um caçador é preso; gira quando aberta.
var hunter_door: Node3D
var _noise_normal: NoiseTexture2D
var _lumps: Array[ArrayMesh] = []
var _prototypes: Dictionary = {}


func _enter_tree() -> void:
	pass


func _ready() -> void:
	_build_sky()
	_ground()
	_bounds()
	_car()
	for data: Dictionary in BUILDINGS:
		_cabin(data)
	_camp_props()
	_trail_props()
	_mine()
	_gates()
	_campfires()
	_supplies()
	_forest()
	_perch_trees()
	_ridges()
	_road_block()
	_snowfall()
	_wind()
	Weather.mist(self, Rect2(-26, -20, 52, 62), 14, Weather.flat, Color("#7488a2"), 61)


func follow(eye: Vector3) -> void:
	if snow != null:
		snow.position = Vector3(eye.x, 9.0, eye.z)
		# Dentro da mina não neva, e o fundo escurece em vez de ficar azul.
		var outside := eye.z > MINE_MOUTH_Z
		snow.emitting = outside
		snow.visible = outside
		var depth := clampf((MINE_MOUTH_Z - eye.z) / 6.0, 0.0, 1.0)
		_environment.fog_light_color = FOG_NIGHT.lerp(FOG_MINE, depth)
		_environment.ambient_light_color = Color("#6d86a8").lerp(Color("#8d7562"), depth)


static func inside_mine(at: Vector3) -> bool:
	return at.z < MINE_MOUTH_Z


func _build_sky() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	world.environment = environment
	var forward := Atmosphere.forward_effects()
	environment.background_mode = Environment.BG_SKY
	environment.background_energy_multiplier = 0.16
	var material := ShaderMaterial.new()
	material.shader = Atmosphere.NightSky
	var panorama := _texture("res://assets/textures/sky_overcast.hdr")
	if panorama != null:
		material.set_shader_parameter(&"panorama", panorama)
		material.set_shader_parameter(&"has_panorama", true)
	material.set_shader_parameter(&"cloud_steps", 6)
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.sky.sky_material = material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#6d86a8")
	environment.ambient_light_energy = OUTDOOR_AMBIENT
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.86
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = FOG_NIGHT
	_environment = environment
	environment.fog_light_energy = 0.6
	environment.fog_density = 0.93
	environment.fog_depth_begin = 8.0
	environment.fog_depth_end = 52.0
	environment.fog_depth_curve = 1.2
	environment.fog_sky_affect = 0.75
	if forward:
		Settings.smooth(get_viewport())
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.016
		environment.volumetric_fog_albedo = Color("#8496ac")
		environment.volumetric_fog_anisotropy = 0.6
		environment.volumetric_fog_length = 40.0
		environment.glow_enabled = true
		environment.glow_intensity = 0.35
		environment.glow_hdr_threshold = 0.95
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-34, -28, 0)
	moon.light_color = Color("#94b0dc")
	moon.light_energy = 0.42
	moon.shadow_enabled = true
	moon.shadow_blur = 2.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 45.0
	moon.shadow_bias = 0.045
	moon.shadow_normal_bias = 0.8
	add_child(moon)


func _snow_material(tint: Color) -> StandardMaterial3D:
	var key := "snow" + tint.to_html()
	if not _materials.has(key):
		if _noise_normal == null:
			var noise := FastNoiseLite.new()
			noise.seed = 4
			noise.frequency = 0.035
			noise.fractal_octaves = 4
			_noise_normal = NoiseTexture2D.new()
			_noise_normal.width = 512
			_noise_normal.height = 512
			_noise_normal.seamless = true
			_noise_normal.as_normal_map = true
			_noise_normal.bump_strength = 4.0
			_noise_normal.noise = noise
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.72
		material.normal_enabled = true
		material.normal_texture = _noise_normal
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.28
		material.rim_enabled = true
		material.rim = 0.25
		_materials[key] = material
	return _materials[key]


func _snow_box(at: Vector3, size: Vector3, tint := SNOW) -> MeshInstance3D:
	var mesh := _box(at, size, tint)
	mesh.material_override = _snow_material(tint)
	return mesh


func _mound(at: Vector3, radius: float, height: float, material: Material, squash := 1.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _lump(_materials.size() + get_child_count())
	mesh.material_override = material
	mesh.position = at
	mesh.scale = Vector3(radius, height, radius * squash)
	add_child(mesh)
	return mesh


## Monte irregular de raio 1 (neve soprada, pedra): nada de bola lisa.
func _lump(pick: int) -> ArrayMesh:
	const VARIANTS := 6
	var which := posmod(pick, VARIANTS)
	if _lumps.is_empty():
		var noise := FastNoiseLite.new()
		noise.frequency = 1.0
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		sphere.radial_segments = 24
		sphere.rings = 12
		var arrays := sphere.get_mesh_arrays()
		var round_points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for variant in range(VARIANTS):
			noise.seed = 40 + variant
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			for point in round_points:
				var bulge := 1.0 + 0.45 * noise.get_noise_3dv(point * 1.1) + 0.2 * noise.get_noise_3dv(point * 3.0)
				tool.add_vertex(point * bulge)
			for index: int in arrays[Mesh.ARRAY_INDEX]:
				tool.add_index(index)
			tool.generate_normals()
			_lumps.append(tool.commit())
	return _lumps[which]


func _ground() -> void:
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(90, 1, 170)
	_shape_collision(self, Vector3(0, -0.5, -38), floor_box)
	var plane := PlaneMesh.new()
	plane.size = Vector2(130, 260)
	var ground := MeshInstance3D.new()
	ground.name = "SnowGround"
	ground.mesh = plane
	ground.material_override = _snow_material(SNOW)
	ground.position = Vector3(0, 0, -38)
	add_child(ground)
	_footprints()
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	for i in range(170):
		var at := Vector3(rng.randf_range(-31, 31), 0.0, rng.randf_range(-64, 28))
		if _blocked(at, 1.6):
			continue
		_mound(at, rng.randf_range(0.6, 2.0), rng.randf_range(0.07, 0.22), _snow_material(SNOW), rng.randf_range(0.6, 1.5))


## Pegadas dos três sumidos: levam do carro à boca da mina.
func _footprints() -> void:
	var step := SphereMesh.new()
	step.radius = 0.1
	step.height = 0.02
	step.radial_segments = 10
	step.rings = 4
	var poses: Array = []
	var route: Array[int] = [0, 1, 2, 3, 12, 13, 15, 18, 19]
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in range(route.size() - 1):
		var a: Vector3 = NAV_POINTS[route[i]]
		var b: Vector3 = NAV_POINTS[route[i + 1]]
		var forward := a.direction_to(b)
		var right := forward.cross(Vector3.UP)
		for n in range(int(a.distance_to(b) / 0.55)):
			for walker: float in [-0.7, 0.45]:
				var at := a + forward * (n * 0.55 + walker) + right * (walker + (0.13 if n % 2 == 0 else -0.13))
				var yaw := atan2(forward.x, forward.z) + rng.randf_range(-0.2, 0.2)
				poses.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.8, 0.45, 1.5)), at + Vector3.UP * 0.004))
	_scatter(step, poses, _snow_material(SNOW_PACKED))


## Verdadeiro em caminho, prédio, fogueira ou na área do carro.
func _blocked(at: Vector3, margin: float) -> bool:
	for data: Dictionary in BUILDINGS:
		var center: Vector3 = data.at
		var size: Vector2 = data.size
		if absf(at.x - center.x) < size.x / 2.0 + margin and absf(at.z - center.z) < size.y / 2.0 + margin:
			return true
	for fire in CAMPFIRES:
		if at.distance_to(fire) < margin + 0.8:
			return true
	if Rect2(-7, 8, 9, 16).grow(margin).has_point(Vector2(at.x, at.z)):
		return true
	for link: Array in NAV_LINKS:
		var a: Vector3 = NAV_POINTS[link[0]]
		var b: Vector3 = NAV_POINTS[link[1]]
		if at.distance_to(Geometry3D.get_closest_point_to_segment(at, a, b)) < margin:
			return true
	return false


func _bounds() -> void:
	for side: float in [-1.0, 1.0]:
		_wall_collision(Vector3(side * 32.0, 3, -18), Vector3(1, 8, 100))
	_wall_collision(Vector3(0, 3, 29), Vector3(66, 8, 1))


func _wall_collision(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_shape_collision(self, at, shape)


## Cabana de troncos com porta virada para o caminho e neve no telhado.
func _cabin(data: Dictionary) -> void:
	var at: Vector3 = data.at
	var size: Vector2 = data.size
	var door: float = data.door
	var half := size / 2.0
	_box(at + Vector3(0, 0.02, 0), Vector3(size.x, 0.04, size.y), Color("#6a5c50"), false, "wood_floor")
	_box(at + Vector3(-door * half.x, 1.5, 0), Vector3(0.24, 3.0, size.y), LOG, true, "wood")
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(0, 1.5, side * half.y), Vector3(size.x, 3.0, 0.24), LOG, true, "wood")
		var segment := (size.y - 2.2) / 2.0
		_box(at + Vector3(door * half.x, 1.5, side * (1.1 + segment / 2.0)), Vector3(0.24, 3.0, segment), LOG, true, "wood")
		for course in range(8):
			var log_end := _cylinder(at + Vector3(0, 0.2 + course * 0.37, side * (half.y + 0.06)), 0.14, 0.14,
				size.x + 0.5, LOG.darkened(0.05 * (course % 3)), 8, "bark")
			log_end.rotation.z = PI / 2.0
		var roof := _box(at + Vector3(0, 3.55, side * half.y * 0.5), Vector3(size.x + 0.9, 0.14, half.y * 1.25),
			Color("#3d3a3c"), false, "wood")
		roof.rotation.x = side * 0.42
		var cap := _snow_box(at + Vector3(0, 3.68, side * half.y * 0.5), Vector3(size.x + 0.7, 0.18, half.y * 1.2))
		cap.rotation.x = side * 0.42
	_box(at + Vector3(door * half.x, 2.62, 0), Vector3(0.24, 0.76, 2.2), LOG, true, "wood")
	_window(at + Vector3(-1.8, 1.6, half.y + 0.16))
	_lantern(at + Vector3(door * (half.x + 0.28), 2.25, 1.45), 2.2).omni_range = 7.0
	_interior_light(at + Vector3(-door * (half.x - 0.8), 2.2, -half.y + 1.0), 1.3, 5.5)


func _camp_props() -> void:
	# 0 — lista do refeitório.
	var table := Vector3(-13, 0, -8)
	_table(table)
	var roster := table + Vector3(0.1, 1.16, 0.05)
	add_child(Evidence.ledger(roster, true))
	for i in range(3):
		_model("remanso/dining_chair_02", table + Vector3(-1.1, 0.04, -1.3 + i * 1.3), PI * 0.5 + 0.2 * (i - 1), true)
	# 1 — diário da enfermeira.
	var bed := Vector3(-14.6, 0, -23)
	for i in range(2):
		var cot := bed + Vector3(0, 0, -1.8 + i * 3.6)
		_model("hospital/old_bed_frame", cot + Vector3.UP * 0.04, PI * 0.5, true)
		_box(cot + Vector3.UP * 0.55, Vector3(1.8, 0.14, 0.88), Color("#8d887c"), false, "plaster")
	var stand := Vector3(-13.6, 0, -23)
	_model("remanso/painted_wooden_nightstand", stand, PI * 0.5, true, 1.5)
	var diary := stand + Vector3(0, 0.93, 0)
	add_child(Evidence.ledger(diary, false))
	# 2 — rádio do alojamento, com a voz gravada de um sumido.
	var shelf := Vector3(14.6, 0, -10)
	for i in range(3):
		var bunk := Vector3(13.2, 0, -12.4 + i * 2.4)
		_model("hospital/old_bed_frame", bunk + Vector3.UP * 0.04, PI * 0.5, true)
		_box(bunk + Vector3.UP * 0.55, Vector3(1.8, 0.12, 0.84), Color("#5f6358"), false, "ground")
	_box(shelf + Vector3.UP * 0.5, Vector3(0.6, 1.0, 1.0), LOG, true, "wood")
	var radio := shelf + Vector3(0, 1.14, 0)
	_radio_set(radio)
	# Escritório: arquivo e mesa do VF-17 (cenário).
	_table(Vector3(14.2, 0, -23))
	for z: float in [-25.5, -24.3]:
		_model("hospital/drawer_cabinet", Vector3(16.05, 0.04, z), -PI * 0.5, true)
	clue_points = [roster, diary + Vector3.UP * 0.05, radio]


## Modelo do Poly Haven (CC0) já creditado, com colisão pela caixa da malha.
func _model(asset: String, at: Vector3, yaw := 0.0, solid := false, scale_by := 1.0) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = asset.get_file()
	pivot.position = at
	pivot.rotation.y = yaw
	add_child(pivot)
	if not _prototypes.has(asset):
		_prototypes[asset] = HeroModel.load_model(asset)
	var source := _prototypes[asset] as Node3D
	if source == null:
		return pivot
	var model := source.duplicate() as Node3D
	model.scale *= scale_by
	pivot.add_child(model)
	if solid:
		var bounds := HeroModel.mesh_bounds(model)
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		_shape_collision(pivot, bounds.get_center(), shape)
	return pivot


func _exit_tree() -> void:
	for source: Variant in _prototypes.values():
		if source != null:
			(source as Node3D).free()
	_prototypes.clear()


## Fogões, lampiões, barris e caixas: o que um acampamento deixa para trás.
func _supplies() -> void:
	# Um fogão por cabana, no canto do fundo.
	for stove: Vector3 in [Vector3(-15.7, 0, -10.5), Vector3(-15.7, 0, -20.5), Vector3(10.6, 0, -12.6),
			Vector3(15.6, 0, -20.6), Vector3(15.6, 0, -50.2)]:
		_model("remanso/barrel_stove", stove + Vector3.UP * 0.04, 0.0, true, 1.15)
		_cylinder(stove + Vector3(0, 2.0, 0), 0.08, 0.08, 2.0, METAL, 8, "metal")
	_model("remanso/brass_pot_01", Vector3(-15.7, 1.03, -10.5))
	_model("remanso/vintage_oil_lamp", Vector3(-12.55, 1.19, -8.2), 0.0, false, 0.55)
	_model("remanso/vintage_oil_lamp", Vector3(14.0, 1.19, -22.8), 0.0, false, 0.55)
	for spot: Array in [["wine_barrel_01", -7.0, -11.3, 0.0], ["wine_barrel_01", -7.1, -12.2, 1.1],
			["wooden_crate_02", -6.9, -4.8, 0.4], ["wooden_crate_02", 7.0, -6.8, 1.7], ["hospital/portable_generator", 7.0, -26.0, -1.4],
			["wine_barrel_01", 7.2, -19.8, 0.0], ["wooden_crate_02", -7.0, -26.2, 2.8], ["wooden_bucket_01", -6.8, -20.4, 0.0],
			["hospital/cardboard_box_01", 9.0, -25.8, 0.3], ["hospital/cardboard_box_01", 9.4, -25.6, 1.9],
			["wooden_crate_02", -14.8, -74.7, 0.2], ["wine_barrel_01", 14.9, -81.0, 0.0], ["wooden_bucket_01", -14.6, -78.9, 0.0]]:
		_model(spot[0], Vector3(spot[1], 0.02, spot[2]), spot[3], true)
	# Na trilha, tocos e troncos caídos sob a neve.
	for spot: Array in [["tree_stump_01", -6.0, -37.0, 0.5], ["dead_tree_trunk_02", 7.5, -45.0, 1.9],
			["tree_stump_01", 5.0, -58.0, 2.4], ["dead_tree_trunk_02", -7.5, -56.0, -0.4]]:
		_model(spot[0], Vector3(spot[1], 0.1, spot[2]), spot[3], true)


func _radio_set(at: Vector3) -> void:
	_box(at, Vector3(0.3, 0.26, 0.46), Color("#4a3c30"), false, "wood")
	_box(at + Vector3(-0.155, 0.02, -0.08), Vector3(0.012, 0.14, 0.18), METAL, false, "metal")
	var dial := _box(at + Vector3(-0.157, 0.03, 0.12), Vector3(0.012, 0.07, 0.1), Color("#f0b060"))
	_glow(dial, Color("#ffb255"), 1.4)


func _trail_props() -> void:
	# 3 — marcas de garra a três metros de altura.
	var trunk := Vector3(-3.6, 0, -40)
	_cylinder(trunk + Vector3.UP * 3.0, 0.42, 0.55, 6.0, LOG, 14, "bark")
	_wall_collision(trunk + Vector3.UP * 3.0, Vector3(0.8, 6.0, 0.8))
	for i in range(4):
		var mark := _box(trunk + Vector3(0.5, 2.5, -0.18 + i * 0.12), Vector3(0.05, 0.9, 0.028), Color("#c9ab85"))
		mark.rotation.x = 0.35
	var claws := trunk + Vector3(0.62, 1.9, 0)
	# 4 — varal de ossos quebrados.
	var rack := Vector3(-9.6, 0, -46)
	for side: float in [-1.0, 1.0]:
		_box(rack + Vector3(0, 1.1, side * 1.4), Vector3(0.14, 2.2, 0.14), LOG, true, "wood")
	_box(rack + Vector3(0, 2.15, 0), Vector3(0.1, 0.1, 3.0), LOG, false, "wood")
	for i in range(9):
		var bone := _cylinder(rack + Vector3(0, 1.55 + 0.12 * sin(i * 2.1), -1.2 + i * 0.3), 0.024, 0.034,
			0.55 + 0.2 * (i % 2), Color("#c8bda4"), 7)
		bone.rotation.z = 0.25 * sin(i * 3.3)
	var bones_at := rack + Vector3(0.15, 1.5, 0)
	# 5 — relatório de 1978 na cabana do rádio.
	var desk := Vector3(14.6, 0, -52)
	_table(desk)
	var report := desk + Vector3(-0.2, 1.16, 0)
	add_child(Evidence.ledger(report, true))
	_radio_set(RADIO_AT)
	radio_sound = CaseAudio.spatial(self, CaseAudio.loop(CaseAudio.clip("res://assets/audio/radio_am.ogg")), -13.0, 15.0,
		RADIO_AT, &"Ambience")
	radio_sound.autoplay = true
	if radio_sound.stream != null:
		radio_sound.play()
	clue_points.append_array([claws, bones_at, report])


func _mine() -> void:
	var rock := _material(ROCK, "granite")
	# Grade de 1 m: coluna de rocha em toda célula vizinha de uma área caminhável.
	for z in range(-108, int(MINE_MOUTH_Z)):
		var start := 0
		var run := 0
		for x in range(-20, 21):
			var solid := x < 20 and _is_rock(Vector2(x + 0.5, z + 0.5))
			if solid:
				if run == 0:
					start = x
				run += 1
			elif run > 0:
				var size := Vector3(run, 3.8, 1.0)
				var wall := _box(Vector3(start + run / 2.0, 1.9, z + 0.5), size, ROCK, true, "granite")
				wall.name = "MineWall"
				run = 0
	for room in MINE_ROOMS:
		var center := room.get_center()
		_box(Vector3(center.x, 0.012, center.y), Vector3(room.size.x, 0.02, room.size.y), Color("#8a7a6a"), false, "ground")
		_box(Vector3(center.x, 3.9, center.y), Vector3(room.size.x + 2.0, 0.4, room.size.y + 0.2), ROCK.darkened(0.25), true, "granite")
		if Atmosphere.forward_effects():
			var clear := FogVolume.new()
			clear.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
			clear.size = Vector3(room.size.x, 3.4, room.size.y)
			clear.position = Vector3(center.x, 1.8, center.y)
			var material := FogMaterial.new()
			material.density = -0.04
			clear.material = material
			add_child(clear)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	# Rugosidade: blocos salientes rompem as paredes retas.
	for room in MINE_ROOMS:
		for i in range(int(room.size.x + room.size.y)):
			var along := rng.randf()
			var side := rng.randi_range(0, 3)
			var spot := Vector2(room.position.x + along * room.size.x, room.position.y if side == 0 else room.end.y)
			if side >= 2:
				spot = Vector2(room.position.x if side == 2 else room.end.x, room.position.y + along * room.size.y)
			var inward := (room.get_center() - spot).sign() * 0.1
			if not _is_rock(spot - inward * 4.0):
				continue
			var lump := _mound(Vector3(spot.x, rng.randf_range(0.2, 3.2), spot.y), rng.randf_range(0.25, 0.65),
				rng.randf_range(0.2, 0.55), rock)
			lump.rotation = Vector3(rng.randf(), rng.randf(), rng.randf())
	# Paredão externo com a boca da mina e a massa da montanha por cima.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 17.8, 3.0, MINE_MOUTH_Z - 0.6), Vector3(29.2, 6.0, 1.4), ROCK, true, "granite")
		for i in range(14):
			_mound(Vector3(side * (4.0 + i * 2.2), 5.6 + sin(i * 2.7), MINE_MOUTH_Z - 1.4), 2.0, 1.6, rock)
			_mound(Vector3(side * (4.0 + i * 2.2), 7.0 + sin(i * 2.7), MINE_MOUTH_Z - 0.9), 1.5, 0.45, _snow_material(SNOW))
	_box(Vector3(0, 4.9, MINE_MOUTH_Z - 0.6), Vector3(6.6, 2.4, 1.6), ROCK, true, "granite")
	for side: float in [-3.6, 3.6]:
		_lantern(Vector3(side, 2.4, MINE_MOUTH_Z + 0.35), 2.4).omni_range = 8.0
	# Escoras de madeira, trilhos e lamparinas.
	for i in range(6):
		var z := MINE_MOUTH_Z - 0.4 - i * 4.4
		for side: float in [-1.0, 1.0]:
			_box(Vector3(side * 2.8, 1.7, z), Vector3(0.26, 3.4, 0.26), LOG, false, "wood")
		_box(Vector3(0, 3.45, z), Vector3(5.9, 0.3, 0.3), LOG, false, "wood")
	for side: float in [-0.55, 0.55]:
		_box(Vector3(side, 0.05, -78), Vector3(0.09, 0.08, 23.0), METAL, false, "metal")
	for spot: Vector3 in [Vector3(2.6, 2.3, -72), Vector3(-2.6, 2.3, -84), Vector3(-9, 2.3, -74.4), Vector3(9, 2.3, -80.4),
			Vector3(-7.4, 2.3, -97), Vector3(7.4, 2.3, -99)]:
		_lantern(spot, 2.6).omni_range = 8.0
	# 6 — mapa da mina; 7 — crachá; 8 — casaco.
	var board := Vector3(-15.6, 1.5, -77)
	_box(board, Vector3(0.08, 1.1, 1.6), LOG, false, "wood")
	_box(board + Vector3(0.05, 0, 0), Vector3(0.02, 0.9, 1.4), Color("#b4a67f"), false, "plaster")
	for i in range(5):
		_box(board + Vector3(0.065, -0.3 + i * 0.15, -0.2 + 0.1 * sin(i * 4.0)), Vector3(0.008, 0.025, 0.7), Color("#4a2a22"))
	var cart := Vector3(13.6, 0, -83)
	_box(cart + Vector3.UP * 0.55, Vector3(1.4, 0.8, 1.0), METAL, true, "metal")
	for side: float in [-0.55, 0.55]:
		_cylinder(cart + Vector3(side, 0.2, 0.52), 0.2, 0.2, 0.08, METAL, 14, "metal").rotation.x = PI / 2.0
	var badge := cart + Vector3(-0.4, 0.99, 0.2)
	_box(badge, Vector3(0.09, 0.012, 0.13), Color("#b99a55"), false, "metal")
	var peg := Vector3(2.55, 0, -89.4)
	_box(peg + Vector3.UP * 0.9, Vector3(0.12, 1.8, 0.12), LOG, false, "wood")
	var coat := peg + Vector3(-0.18, 1.25, 0.05)
	_box(coat, Vector3(0.24, 0.72, 0.5), Color("#7a2f2a"), false, "plaster")
	for side: float in [-1.0, 1.0]:
		var sleeve := _box(coat + Vector3(0, -0.02, side * 0.32), Vector3(0.16, 0.6, 0.14), Color("#6c2a26"), false, "plaster")
		sleeve.rotation.x = side * 0.3
	clue_points.append_array([board + Vector3(0.1, 0, 0), badge, coat])
	_despensa()


func _is_rock(point: Vector2) -> bool:
	for room in MINE_ROOMS:
		if room.has_point(point):
			return false
	for room in MINE_ROOMS:
		if room.grow(1.6).has_point(point):
			return true
	return false


## Câmara final: ganchos, ossos e a gaiola onde Nora está presa.
func _despensa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i in range(60):
		var bone := _cylinder(Vector3(rng.randf_range(-7.4, -1.0), 0.06, rng.randf_range(-103.4, -94.0)), 0.022, 0.03,
			rng.randf_range(0.2, 0.55), Color("#bfb298"), 6)
		bone.rotation = Vector3(PI / 2.0, rng.randf() * TAU, 0)
	for i in range(5):
		var x := -5.0 + i * 2.4
		_cylinder(Vector3(x, 3.1, -101.5), 0.014, 0.014, 1.2, METAL, 6)
		_box(Vector3(x, 2.0, -101.5), Vector3(0.45, 1.1, 0.3), Color("#3b2320"), false, "plaster")
	cage = Node3D.new()
	cage.name = "Cage"
	cage.position = Vector3(5.2, 0, -101.6)
	add_child(cage)
	for i in range(9):
		var bar := _cylinder(cage.position + Vector3(-1.2 + i * 0.3, 0.8, 0.9), 0.03, 0.03, 1.6, LOG, 7, "wood")
		bar.reparent(cage)
	_hunter_cage(Vector3(-5.2, 0, -101.4))


## Gaiola de estacas para um caçador: 2,2 m de lado, aberta só pela porta da frente.
func _hunter_cage(at: Vector3) -> void:
	hunter_door = Node3D.new()
	hunter_door.name = "HunterCageDoor"
	add_child(hunter_door)
	# Gira na estaca da esquerda.
	hunter_door.position = at + Vector3(-1.05, 0, 1.0)
	for i in range(8):
		var x := -1.05 + i * 0.3
		for z: float in [-1.0, 1.0]:
			var bar := _cylinder(at + Vector3(x, 0.8, z), 0.03, 0.035, 1.6, LOG, 7, "wood")
			if z > 0.0:
				bar.reparent(hunter_door)
	for i in range(1, 6):
		for x: float in [-1.05, 1.05]:
			_cylinder(at + Vector3(x, 0.8, -1.0 + i * 0.33), 0.03, 0.035, 1.6, LOG, 7, "wood")
	for z: float in [-1.0, 1.0]:
		var rail := _box(at + Vector3(0, 1.58, z), Vector3(2.2, 0.09, 0.09), LOG, false, "wood")
		if z > 0.0:
			rail.reparent(hunter_door)


func _gates() -> void:
	for index in range(GATE_Z.size()):
		var gate := Node3D.new()
		gate.name = "Gate%d" % (index + 1)
		add_child(gate)
		var z := GATE_Z[index] - (0.0 if index == 0 else 0.6)
		var width := 6.0 if index == 0 else 6.2
		for i in range(5):
			var plank := _box(Vector3(0, 0.35 + i * 0.45, z), Vector3(width, 0.2, 0.14), LOG.darkened(0.06 * i), false, "wood")
			plank.rotation.z = 0.05 * sin(i * 3.0)
			plank.reparent(gate)
		var body := _shape_collision(gate, Vector3(0, 1.3, z), BoxShape3D.new())
		(body.get_child(0) as CollisionShape3D).shape.size = Vector3(width, 2.6, 0.4)
		gates.append(gate)
	# Cerca de troncos fecha a mata dos dois lados da primeira porteira.
	for side: float in [-1.0, 1.0]:
		for i in range(58):
			var x := side * (3.2 + i * 0.5)
			_cylinder(Vector3(x, 1.1, GATE_Z[0] + 0.12 * sin(i * 1.7)), 0.13, 0.17, 2.2 + 0.25 * sin(i * 2.3), LOG, 8, "bark")
		_wall_collision(Vector3(side * 17.6, 1.6, GATE_Z[0]), Vector3(29.2, 3.2, 0.5))


func set_gate(number: int, open: bool) -> void:
	var index := number - 1
	if gate_open[index] == open:
		return
	gate_open[index] = open
	var gate := gates[index]
	gate.visible = not open
	for body: CollisionShape3D in gate.find_children("*", "CollisionShape3D", true, false):
		body.set_deferred(&"disabled", open)


func _campfires() -> void:
	for at in CAMPFIRES:
		for i in range(9):
			var angle := i * TAU / 9.0
			_box(at + Vector3(cos(angle) * 0.55, 0.09, sin(angle) * 0.55), Vector3(0.24, 0.18, 0.22), ROCK, false, "stone")
		for i in range(3):
			var stick := _cylinder(at + Vector3.UP * 0.16, 0.07, 0.08, 0.9, Color("#3a2b22"), 8, "bark")
			stick.rotation = Vector3(PI / 2.0 - 0.2, i * TAU / 3.0, 0)
		var light := OmniLight3D.new()
		light.position = at + Vector3.UP * 0.8
		light.light_color = Color("#ff8e3c")
		light.light_energy = 3.4
		light.omni_range = 9.0
		light.shadow_enabled = true
		light.hide()
		add_child(light)
		campfire_lights.append(light)
		campfire_fx.append(null)


func set_campfire(index: int, lit: bool) -> void:
	campfire_lights[index].visible = lit
	if lit and campfire_fx[index] == null:
		campfire_fx[index] = ItemFx.ritual_fire(self, CAMPFIRES[index], Vector2(0.3, 0.3))
	elif not lit and campfire_fx[index] != null:
		campfire_fx[index].queue_free()
		campfire_fx[index] = null


func _forest() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 5150
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	needles.set_shader_parameter(&"snow", 0.85)
	var bark := _material(Color("#4f4540"), "bark")
	# Três feitios: pinheiro comum, do cinturão (saia alta) e o que cobre a trilha.
	# Cada um tem a versão leve usada de longe.
	var near: Array[ArrayMesh] = []
	var far: Array[ArrayMesh] = []
	for crown: float in [-1.0, 0.58, 0.78]:
		for kind in range(5 if crown >= 0.0 else 6):
			near.append(builder._tree(bark, needles, kind, false, crown))
			far.append(builder._tree(bark, needles, kind, true, crown))
	builder.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1978
	var groves: Dictionary = {}
	var taken: Array[Vector2] = []
	var planted := 0
	var tries := 0
	while planted < 640 and tries < 9000:
		tries += 1
		var at := Vector3(rng.randf_range(-46, 46), 0, rng.randf_range(-64, 44))
		if (BOUNDS.has_point(Vector2(at.x, at.z)) and _blocked(at, 2.6)) or absf(at.z - GATE_Z[0]) < 1.5 \
				or (at.z > 26.0 and absf(at.x + 1.5) < 5.5):
			continue
		if _screens_perch(at, 8.0):
			continue
		var height := rng.randf_range(7.0, 13.5)
		_plant(groves, taken, planted % 6, at, height, 1.0, rng.randf() * TAU)
		planted += 1
	# Cinturão: pinheiros juntos e largos em volta do acampamento e da trilha.
	planted = 0
	tries = 0
	while planted < 320 and tries < 12000:
		tries += 1
		var at := Vector3(rng.randf_range(14, 31) * (1.0 if tries % 2 == 0 else -1.0), 0, rng.randf_range(-64, 27))
		if _blocked(at, 1.8) or absf(at.z - GATE_Z[0]) < 1.5 or not _room(taken, at, 1.5) or _screens_perch(at, 13.0):
			continue
		_plant(groves, taken, 6 + planted % 5, at, rng.randf_range(10.0, 14.5), 1.4, rng.randf() * TAU)
		planted += 1
	# Trilha: troncos dos dois lados e copas que se encontram por cima.
	var row := 0
	for z in range(-64, -27, 3):
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * rng.randf_range(3.6, 4.6), 0, z + rng.randf_range(-1.0, 1.0) + side)
			if _blocked(at, 1.2) or absf(at.z - GATE_Z[0]) < 1.5:
				continue
			_plant(groves, taken, 11 + row % 5, at, rng.randf_range(11.0, 13.5), 2.15, rng.randf() * TAU)
			row += 1
	for key: Vector3i in groves:
		var poses: Array = groves[key]
		_grove(near[key.x], poses, 0.0, GROVE_DETAIL)
		_grove(far[key.x], poses, GROVE_DETAIL, 0.0)


func _room(taken: Array[Vector2], at: Vector3, gap: float) -> bool:
	var flat := Vector2(at.x, at.z)
	if PERCHES.any(func(spot: Vector3) -> bool: return Vector2(spot.x, spot.z).distance_to(flat) < gap):
		return false
	return not taken.any(func(other: Vector2) -> bool: return other.distance_to(flat) < gap)


## Fresta do lado de dentro de cada poleiro: o vulto aparece entre os galhos.
func _screens_perch(at: Vector3, reach: float) -> bool:
	var flat := Vector2(at.x, at.z)
	return PERCHES.any(func(spot: Vector3) -> bool:
		var from := Vector2(spot.x, spot.z)
		var to := from - Vector2(signf(spot.x) * reach, 0)
		return flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, from, to)) < 2.8)


## Agrupa por feitio e por bloco de terreno, para o motor descartar o que não se vê.
func _plant(groves: Dictionary, taken: Array[Vector2], shape: int, at: Vector3, height: float, spread: float, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(height * spread, height, height * spread))
	var key := Vector3i(shape, floori(at.x / GROVE_SIZE), floori(at.z / GROVE_SIZE))
	if not groves.has(key):
		groves[key] = []
	groves[key].append(Transform3D(basis, at))
	taken.append(Vector2(at.x, at.z))
	if BOUNDS.has_point(Vector2(at.x, at.z)):
		var trunk := CylinderShape3D.new()
		trunk.radius = height * 0.022
		trunk.height = 3.0
		_shape_collision(self, at + Vector3.UP * 1.5, trunk)


## Um bloco de árvores visível só na faixa de distância pedida (0 = sem limite).
func _grove(mesh: Mesh, poses: Array, from: float, to: float) -> void:
	var center := Vector3.ZERO
	for pose: Transform3D in poses:
		center += pose.origin / poses.size()
	var local: Array = []
	for pose: Transform3D in poses:
		local.append(Transform3D(pose.basis, pose.origin - center))
	var node := _scatter(mesh, local, null)
	node.position = center
	node.visibility_range_begin = from
	node.visibility_range_end = to


func _scatter(mesh: Mesh, poses: Array, material: Material) -> MultiMeshInstance3D:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = poses.size()
	for i in range(poses.size()):
		instances.set_instance_transform(i, poses[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	node.material_override = material
	add_child(node)
	return node


## Um pinheiro morto com galho grosso sob cada poleiro: a criatura se apoia em algo.
func _perch_trees() -> void:
	for spot in PERCHES:
		var side := 1.0 if spot.x > 0.0 else -1.0
		var trunk := Vector3(spot.x + side * 1.3, 0, spot.z)
		var height := spot.y + 3.0
		_cylinder(trunk + Vector3.UP * height / 2.0, 0.12, 0.34, height, LOG.darkened(0.35), 10, "bark")
		_wall_collision(trunk + Vector3.UP * 1.5, Vector3(0.5, 3.0, 0.5))
		var limb := _cylinder(Vector3(spot.x + side * 0.2, spot.y - 0.03, spot.z), 0.14, 0.24, 2.6, LOG.darkened(0.35), 8, "bark")
		limb.rotation.z = side * PI / 2.0
		var snow_cap := _snow_box(Vector3(spot.x + side * 0.8, spot.y + 0.16, spot.z), Vector3(1.1, 0.06, 0.24))
		snow_cap.rotation.z = side * 0.03


## Encostas fecham o vale além dos limites jogáveis.
func _ridges() -> void:
	var rock := _material(ROCK.darkened(0.45), "granite")
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(56):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 45.0 - (i / 2) * 6.0
		var at := Vector3(side * rng.randf_range(48, 56), 0, z)
		var radius := rng.randf_range(9, 15)
		var height := rng.randf_range(8, 17)
		_mound(at, radius, height, rock)
		_mound(at + Vector3.UP * height * 0.62, radius * 0.66, height * 0.42, _snow_material(SNOW))
	for i in range(9):
		var at := Vector3(-48 + i * 12, 0, -120)
		_mound(at, 12.0, 18.0, rock)
		_mound(at + Vector3.UP * 11.0, 8.0, 8.0, _snow_material(SNOW))


func _road_block() -> void:
	road_block = Node3D.new()
	road_block.name = "RoadBlock"
	add_child(road_block)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for i in range(34):
		var drift := _mound(Vector3(rng.randf_range(-10, 7), rng.randf_range(0.0, 0.9), rng.randf_range(27.6, 31.0)),
			rng.randf_range(0.8, 2.2), rng.randf_range(0.5, 1.4), _snow_material(SNOW))
		drift.reparent(road_block)
	var fallen := _cylinder(Vector3(-2, 1.1, 27.2), 0.34, 0.42, 13.0, LOG, 12, "bark")
	fallen.rotation = Vector3(0, 0.14, PI / 2.0 - 0.06)
	fallen.reparent(road_block)
	# Os dois sulcos da estrada por onde se chega.
	for side: float in [-0.8, 0.8]:
		_snow_box(Vector3(-1.0 + side, 0.006, 41.0), Vector3(0.42, 0.012, 30.0), SNOW_PACKED)


func _snowfall() -> void:
	snow = CPUParticles3D.new()
	snow.name = "Snowfall"
	snow.amount = 900
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.local_coords = false
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(16, 0.5, 16)
	snow.direction = Vector3(0.35, -1, 0.1)
	snow.spread = 8.0
	snow.gravity = Vector3.ZERO
	snow.initial_velocity_min = 1.1
	snow.initial_velocity_max = 1.9
	snow.scale_amount_min = 0.6
	snow.scale_amount_max = 1.3
	var flake := Atmosphere._soft_card(Vector2(0.04, 0.04), Color("#e8eef6"), 0.85)
	snow.mesh = flake
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)


func _wind() -> void:
	var wind := CaseAudio.spatial(self, CaseAudio.loop(CaseAudio.clip("res://assets/audio/wind.ogg")), -6.0, 120.0,
		Vector3(0, 6, -20), &"Ambience", 0.0, 40.0)
	wind.autoplay = true
	if wind.stream != null:
		wind.play()
