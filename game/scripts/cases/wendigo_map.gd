## Vale do Corvo: acampamento, trilha na mata e mina de prata sob a neve.
## O piso jogável é plano (y = 0); o relevo sobe só fora dele.
## Reaproveita de farm.gd os materiais PBR, o Maverick, as lanternas e a colisão.
extends "res://scripts/farm.gd"

const Forest3D := preload("res://scripts/farm_forest.gd")
const CaseAudio := preload("res://scripts/case_audio.gd")

const SNOW := Color("#c3ccd8")
const SNOW_PACKED := Color("#6f7b8d")
const ROCK := Color("#b4aca4")
const LOG := Color("#a8917d")
const BOUNDS := Rect2(-70, -106, 140, 136)
const MINE_MOUTH_Z := -66.0
const OUTDOOR_AMBIENT := 0.34
## Vale mais escuro que os outros mapas que herdam deste.
const DEEP_AMBIENT := 0.2
const FOG_NIGHT := Color("#46566b")
const DEEP_FOG := Color("#303b49")
const DEEP_SNOW := Color("#848f9f")
const FOG_MINE := Color("#0b0908")
const TRAIL_Z := -33.0
const VILA_X := 30.0
## O nível de baixo fica afastado para o norte: chega-se só pelo elevador.
const LOWER_Z := -134.0
const HILL_HEIGHT := 2.4
const HILL_TOP := Rect2(-69, -32, 17, 28)
const HILL_RAMP := Rect2(-52, -22, 8, 8)
## Áreas fechadas até a ficha conferir: vila (etapa 1), trilha (2) e mina (3).
const CLOSED_REGIONS: Array[Rect2] = [Rect2(30.5, -32.5, 40, 62), Rect2(-70, -66, 140, 32.5), Rect2(-20, -108, 40, 41.5)]
## Áreas caminháveis da mina (x, z, largura, profundidade).
const MINE_ROOMS: Array[Rect2] = [
	Rect2(-3, -90, 6, 24),
	Rect2(-16, -80, 13, 6),
	Rect2(3, -86, 13, 6),
	Rect2(-8, -104, 16, 14),
]
## Nível de baixo: estação do elevador, corredor e três galerias.
const LOWER_ROOMS: Array[Rect2] = [
	Rect2(-5, -150, 10, 10),
	Rect2(-16, -156, 32, 6),
	Rect2(-15, -172, 6, 16),
	Rect2(-3, -172, 6, 16),
	Rect2(9, -172, 6, 16),
]
## Galerias da esquerda para a direita: número pintado hoje. A 1 era a antiga 3.
const DOOR_X: Array[float] = [-12.0, 0.0, 12.0]
const DOOR_NUMBERS: Array[String] = ["2", "3", "1"]
const RIGHT_DOOR := 2
const DOOR_Z := -156.2
const LIFT_UP := Vector3(2.2, 1.2, -97.0)
const LIFT_DOWN := Vector3(2.2, 1.2, -142.0)
const ARRIVE_UP := Vector3(0, 0.05, -95.0)
const ARRIVE_DOWN := Vector3(0, 0.05, -144.0)
const NORA_AT := Vector3(12, 0, -170)
## Prédios: centro, tamanho e lado da porta (+1 leste, -1 oeste).
const BUILDINGS := [
	{"name": "Refeitorio", "at": Vector3(-12, 0, -8), "size": Vector2(9, 7), "door": 1.0},
	{"name": "Alojamento", "at": Vector3(12, 0, -10), "size": Vector2(9, 7), "door": -1.0},
	{"name": "Enfermaria", "at": Vector3(-12, 0, -23), "size": Vector2(9, 7), "door": 1.0},
	{"name": "Escritorio", "at": Vector3(12, 0, -23), "size": Vector2(9, 7), "door": -1.0},
	{"name": "CabanaDoRadio", "at": Vector3(13, 0, -52), "size": Vector2(7, 6), "door": -1.0},
	{"name": "Cozinha", "at": Vector3(-13, 0, 6), "size": Vector2(8, 6), "door": 1.0},
	{"name": "Armazem", "at": Vector3(12, 0, 5), "size": Vector2(8, 6), "door": -1.0},
	{"name": "Torre", "at": Vector3(-60, 2.4, -12), "size": Vector2(7, 6), "door": 1.0},
	{"name": "Barraco1", "at": Vector3(40, 0, -24), "size": Vector2(8, 6), "door": 1.0},
	{"name": "Barraco2", "at": Vector3(60, 0, -24), "size": Vector2(8, 6), "door": -1.0},
	{"name": "Barraco3", "at": Vector3(40, 0, -6), "size": Vector2(8, 6), "door": 1.0},
	{"name": "Barraco4", "at": Vector3(60, 0, -6), "size": Vector2(8, 6), "door": -1.0},
	{"name": "ArmazemVila", "at": Vector3(40, 0, 10), "size": Vector2(8, 6), "door": 1.0},
	{"name": "Lavanderia", "at": Vector3(60, 0, 10), "size": Vector2(8, 6), "door": -1.0},
	{"name": "CabanaDaTrilha", "at": Vector3(-20, 0, -58), "size": Vector2(7, 6), "door": 1.0},
]
## Clareiras dos pontos intermediários, sem árvores.
const CLEARINGS: Array[Rect2] = [
	Rect2(-7, 8, 9, 16), # carro
	Rect2(-37, 1, 10, 10), # galpão do lenhador
	Rect2(31, -23, 9, 9), # caminhão encalhado
	Rect2(-34, -47, 9, 9), # capela em ruínas
	Rect2(24, -48, 8, 8), # jirau de caça
	Rect2(38, -63, 22, 20), # cemitério e memorial
	Rect2(46, -34, 12, 48), # rua da vila
	Rect2(-68, -30, 16, 26), # alto do morro
]
## As duas primeiras começam acesas.
const CAMPFIRES: Array[Vector3] = [Vector3(2.4, 0, -4), Vector3(-2.4, 0, -28), Vector3(-3, 0, -50), Vector3(3.6, 0, -62),
	Vector3(-29, 0, 4), Vector3(52, 0, -13), Vector3(43, 0, -48), Vector3(-53, 2.4, -18), Vector3(0, 0, -87)]
## Galhos de onde a criatura observa (só ao ar livre).
const PERCHES: Array[Vector3] = [
	Vector3(-22, 6.5, 2), Vector3(21, 6.5, 0), Vector3(-23, 7.0, -16), Vector3(23, 6.5, -18),
	Vector3(-9, 7.5, -36), Vector3(10, 7.0, -38), Vector3(-18, 6.5, -48), Vector3(22, 7.0, -54),
	Vector3(-11, 7.0, -60), Vector3(11, 6.5, -61), Vector3(-16, 6.5, 14), Vector3(15, 7.0, 16),
	Vector3(-40, 7.0, -4), Vector3(-42, 7.5, -28), Vector3(34, 7.0, 6), Vector3(34, 7.0, -28),
	Vector3(54, 7.0, 18), Vector3(32, 7.5, -52), Vector3(-38, 7.0, -50), Vector3(62, 7.0, -40),
]
## Malha de navegação: trilhas, portas e galerias.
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
	Vector3(-24, 0, 7), Vector3(-31, 0, 5), Vector3(-37, 0, -6), Vector3(-33, 0, -17), # 34-37
	Vector3(-44, 0, -18), Vector3(-53, 2.4, -18), Vector3(-58, 2.4, -12), # 38-40
	Vector3(25, 0, -1), Vector3(30, 0, -3), Vector3(35, 0, -8), Vector3(44, 0, -14), # 41-44
	Vector3(47, 0, -24), Vector3(53, 0, -24), Vector3(53, 0, -6), Vector3(46, 0, -6), # 45-48
	Vector3(53, 0, -13), Vector3(53, 0, 10), Vector3(35, 0, -18), # 49-51
	Vector3(-18, 0, -38), Vector3(-29, 0, -42), Vector3(-25, 0, -52), Vector3(-14, 0, -58), # 52-55
	Vector3(20, 0, -46), Vector3(28, 0, -44), Vector3(34, 0, -50), Vector3(42, 0, -51), # 56-59
	Vector3(50, 0, -53), Vector3(47, 0, -59), # 60-61
	Vector3(0, 0, -145), Vector3(0, 0, -153), Vector3(-12, 0, -153), Vector3(12, 0, -153), # 62-65
	Vector3(-12, 0, -160), Vector3(0, 0, -160), Vector3(12, 0, -160), # 66-68
	Vector3(-12, 0, -168), Vector3(0, 0, -168), Vector3(12, 0, -168), # 69-71
]
const NAV_LINKS := [
	[0, 1], [1, 2], [2, 3], [1, 4], [4, 5], [1, 6], [6, 7], [2, 4], [2, 6], [2, 8], [2, 10],
	[3, 8], [8, 9], [3, 10], [10, 11], [3, 12], [12, 13], [13, 14], [13, 15], [14, 15],
	[15, 16], [16, 17], [15, 18], [18, 19], [19, 20], [20, 21], [20, 22], [22, 23], [22, 24],
	[24, 25], [25, 26], [25, 27], [0, 28], [0, 29], [28, 30], [29, 31], [30, 8], [31, 10],
	[32, 14], [33, 13],
	[28, 34], [34, 35], [35, 36], [36, 37], [30, 37], [37, 38], [38, 39], [39, 40],
	[29, 41], [31, 41], [41, 42], [42, 43], [43, 44], [44, 45], [45, 46], [46, 49], [49, 47],
	[49, 48], [47, 50], [43, 51], [51, 44],
	[32, 52], [52, 53], [53, 54], [54, 55], [55, 14], [32, 54],
	[33, 56], [56, 57], [57, 58], [58, 59], [59, 60], [59, 61], [60, 61], [17, 56],
	[62, 63], [63, 64], [63, 65], [64, 66], [63, 67], [65, 68], [66, 69], [67, 70], [68, 71],
]
const RADIO_AT := Vector3(13.4, 1.05, -54.2)

var _environment: Environment
var clue_points: Array[Vector3] = []
var gallery_doors: Array[Node3D] = []
var gallery_open := [false, false, false]
var _clues: Dictionary = {}
var _trunks: StaticBody3D
## Distância das encostas; o hospital reaproveita os valores de fábrica.
var _ridge_x := 48.0
var _ridge_north := -120.0
var _moon: DirectionalLight3D
var _ambient := OUTDOOR_AMBIENT
var _fog_tone := FOG_NIGHT
var _rng := RandomNumberGenerator.new()
var gates: Array[Node3D] = []
var gate_open := [false, false, false]
var campfire_lights: Array[OmniLight3D] = []
var campfire_fx: Array[Node3D] = []
var snow: CPUParticles3D
var cage: Node3D
var _noise_normal: NoiseTexture2D


func _enter_tree() -> void:
	pass


func _ready() -> void:
	_rng.seed = 311
	_build_sky()
	# Noite fechada: pouco luar e névoa a poucos passos.
	_environment.fog_density = 0.99
	_environment.fog_depth_begin = 2.0
	_environment.fog_depth_end = 29.0
	_environment.fog_depth_curve = 0.8
	_environment.fog_light_energy = 0.85
	_environment.fog_sky_affect = 0.97
	_environment.volumetric_fog_density = 0.04
	_environment.background_energy_multiplier = 0.08
	_ambient = DEEP_AMBIENT
	_fog_tone = DEEP_FOG
	_environment.ambient_light_energy = _ambient
	_environment.fog_light_color = _fog_tone
	_moon.light_energy = 0.2
	(_snow_material(SNOW) as StandardMaterial3D).albedo_color = DEEP_SNOW
	_ridge_x = 84.0
	_ridge_north = -196.0
	_ground()
	_bounds()
	_car()
	_hill()
	for data: Dictionary in BUILDINGS:
		_cabin(data)
	_camp_props()
	_vila_props()
	_tower_props()
	_trail_props()
	_waypoints()
	_cemetery()
	_mine()
	_lower_level()
	_gates()
	_campfires()
	_forest()
	_mist()
	_ridges()
	_road_block()
	_snowfall()
	_wind()
	_omens()
	for i in range(_clues.size()):
		clue_points.append(_clues[i])


## Altura do chão: plano em quase tudo, menos no morro da torre.
static func floor_height(at: Vector3) -> float:
	var point := Vector2(at.x, at.z)
	if HILL_TOP.has_point(point):
		return HILL_HEIGHT
	if HILL_RAMP.has_point(point):
		return HILL_HEIGHT * clampf((HILL_RAMP.end.x - at.x) / HILL_RAMP.size.x, 0.0, 1.0)
	return 0.0


static func is_lower(at: Vector3) -> bool:
	return at.z < LOWER_Z


func follow(eye: Vector3) -> void:
	if snow != null:
		snow.position = Vector3(eye.x, eye.y + 7.5, eye.z)
		# Dentro da mina não neva, e o fundo escurece em vez de ficar azul.
		var outside := eye.z > MINE_MOUTH_Z
		snow.emitting = outside
		snow.visible = outside
		var depth := clampf((MINE_MOUTH_Z - eye.z) / 6.0, 0.0, 1.0)
		_environment.fog_light_color = _fog_tone.lerp(FOG_MINE, depth)
		_environment.ambient_light_color = Color("#6d86a8").lerp(Color("#8d7562"), depth)
		# Lá embaixo não entra luar: um preenchimento fraco mantém paredes e portas legíveis.
		_environment.ambient_light_energy = OUTDOOR_AMBIENT * 2.4 if is_lower(eye) else _ambient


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
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().use_taa = true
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
	_moon = moon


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
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = height * 2.0
	sphere.is_hemisphere = false
	sphere.radial_segments = 18
	sphere.rings = 9
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.position = at
	mesh.scale.z = squash
	add_child(mesh)
	return mesh


func _ground() -> void:
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(160, 1, 220)
	_shape_collision(self, Vector3(0, -0.5, -68), floor_box)
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 240)
	var ground := MeshInstance3D.new()
	ground.name = "SnowGround"
	ground.mesh = plane
	ground.material_override = _snow_material(SNOW)
	ground.position = Vector3(0, 0, -68)
	add_child(ground)
	_footprints()
	var rng := RandomNumberGenerator.new()
	rng.seed = 811
	for i in range(420):
		var at := Vector3(rng.randf_range(-69, 69), 0.0, rng.randf_range(-64, 28))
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


## Verdadeiro em caminho, prédio, fogueira, clareira ou no morro.
func _blocked(at: Vector3, margin: float) -> bool:
	for data: Dictionary in BUILDINGS:
		var center: Vector3 = data.at
		var size: Vector2 = data.size
		if absf(at.x - center.x) < size.x / 2.0 + margin and absf(at.z - center.z) < size.y / 2.0 + margin:
			return true
	for fire in CAMPFIRES:
		if Vector2(at.x - fire.x, at.z - fire.z).length() < margin + 0.8:
			return true
	var point := Vector2(at.x, at.z)
	for clearing in CLEARINGS:
		if clearing.grow(margin - 1.0).has_point(point):
			return true
	if HILL_RAMP.grow(1.5).has_point(point):
		return true
	var flat := Vector3(at.x, 0, at.z)
	for link: Array in NAV_LINKS:
		var a: Vector3 = NAV_POINTS[link[0]]
		var b: Vector3 = NAV_POINTS[link[1]]
		a.y = 0.0
		b.y = 0.0
		if flat.distance_to(Geometry3D.get_closest_point_to_segment(flat, a, b)) < margin:
			return true
	return false


func _bounds() -> void:
	for side: float in [-1.0, 1.0]:
		_wall_collision(Vector3(side * 70.0, 4, -18), Vector3(1, 10, 100))
	_wall_collision(Vector3(0, 3, 29), Vector3(142, 8, 1))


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
		_box(table + Vector3(-1.0, 0.35, -1.4 + i * 1.3), Vector3(0.5, 0.7, 0.5), LOG, true, "wood")
	# 1 — diário da enfermeira.
	var bed := Vector3(-14.6, 0, -23)
	for i in range(2):
		var cot := bed + Vector3(0, 0, -1.8 + i * 3.6)
		_box(cot + Vector3.UP * 0.4, Vector3(1.9, 0.18, 0.95), LOG, true, "wood")
		_box(cot + Vector3.UP * 0.55, Vector3(1.8, 0.14, 0.88), Color("#8d887c"), false, "plaster")
	var stand := Vector3(-13.6, 0, -23)
	_box(stand + Vector3.UP * 0.45, Vector3(0.6, 0.9, 0.6), LOG, true, "wood")
	var diary := stand + Vector3(0, 0.93, 0)
	add_child(Evidence.ledger(diary, false))
	# 2 — rádio do alojamento, com a voz gravada de um sumido.
	var shelf := Vector3(14.6, 0, -10)
	for i in range(3):
		var bunk := Vector3(13.2, 0, -12.4 + i * 2.4)
		_box(bunk + Vector3.UP * 0.4, Vector3(1.9, 0.2, 0.9), LOG, true, "wood")
		_box(bunk + Vector3.UP * 0.55, Vector3(1.8, 0.12, 0.84), Color("#5f6358"), false, "ground")
	_box(shelf + Vector3.UP * 0.5, Vector3(0.6, 1.0, 1.0), LOG, true, "wood")
	var radio := shelf + Vector3(0, 1.14, 0)
	_radio_set(radio)
	# Escritório: arquivo e mesa do VF-17, com a folha de 1978.
	_table(Vector3(14.2, 0, -23))
	for i in range(3):
		_box(Vector3(15.6, 0.7, -25.6 + i * 0.8), Vector3(0.6, 1.4, 0.7), METAL, true, "metal")
	_clue(15, _paper(Vector3(14.0, 1.17, -23), Color("#c9b88c")))
	_clue(0, roster)
	_clue(2, Vector3(-60.6, HILL_HEIGHT + 1.17, -14.2))
	# Cabide com o ponto do guincho, no alojamento.
	var shelf2 := Vector3(9.6, 0, -12.6)
	_box(shelf2 + Vector3.UP * 0.5, Vector3(0.7, 1.0, 0.5), LOG, true, "wood")
	_clue(1, _paper(shelf2 + Vector3.UP * 1.02, Color("#d5c59a")))
	# Armazém: sacos, prateleiras e o registro do gerador.
	for i in range(3):
		_box(Vector3(15.2, 0.5 + i * 0.5, 3.0 + i * 0.2), Vector3(0.9, 0.5, 0.7), Color("#7d6f58"), true, "ground")
	_table(Vector3(13.5, 0, 6))
	_clue(3, _paper(Vector3(13.4, 1.17, 6), Color("#bfb08c")))
	# Cozinha do Remo: fogão, panela, facas e o caderno de fiado.
	_box(Vector3(-15.8, 0.5, 4.2), Vector3(1.2, 1.0, 0.8), METAL, true, "metal")
	_cylinder(Vector3(-15.8, 1.2, 4.2), 0.3, 0.3, 0.36, METAL, 16, "metal")
	_table(Vector3(-13, 0, 6))
	for i in range(3):
		_box(Vector3(-13.4 + i * 0.16, 1.17, 5.75), Vector3(0.04, 0.015, 0.32), Color("#8a8f94"), false, "metal")
	_clue(19, _paper(Vector3(-12.7, 1.17, 6.1), Color("#c4b896")))


## Vila dos operários: barracos, armazém, lavanderia e o varal no meio da rua.
func _vila_props() -> void:
	for data: Dictionary in BUILDINGS:
		var name: String = data.name
		if not name.begins_with("Barraco"):
			continue
		var at: Vector3 = data.at
		var back: float = -float(data.door)
		for i in range(2):
			var bunk := at + Vector3(back * 2.4, 0, -1.6 + i * 3.2)
			_box(bunk + Vector3.UP * 0.4, Vector3(1.9, 0.2, 0.9), LOG, true, "wood")
			_box(bunk + Vector3.UP * 0.55, Vector3(1.8, 0.12, 0.84), Color("#5f6358"), false, "ground")
			_box(bunk + Vector3(0, 1.35, 0), Vector3(1.9, 0.12, 0.9), LOG, false, "wood")
		_box(at + Vector3(0, 0.35, -2.2), Vector3(0.9, 0.7, 0.55), LOG, true, "wood")
		_cylinder(at + Vector3(0, 0.3, 1.9), 0.26, 0.3, 0.6, METAL, 12, "metal")
	_clue(4, _paper(Vector3(40, 0.73, -26.2), Color("#d8cba6")))
	_clue(5, _paper(Vector3(60, 0.73, -26.2), Color("#c9b88c")))
	_clue(20, _paper(Vector3(40.4, 0.73, -8.2), Color("#e2d9bf")))
	_clue(21, _paper(Vector3(59.6, 0.73, -8.2), Color("#efe8d4")))
	_table(Vector3(39, 0, 10))
	for i in range(4):
		_box(Vector3(37, 0.3 + i * 0.55, 12.2), Vector3(1.6, 0.5, 0.45), LOG, true, "wood")
	_clue(6, _paper(Vector3(39, 1.17, 10), Color("#bfb08c")))
	# Lavanderia: tanques e o diário.
	for i in range(3):
		_box(Vector3(62.4, 0.45, 8.0 + i * 1.6), Vector3(0.9, 0.9, 1.3), ROCK, true, "stone")
	_table(Vector3(59, 0, 10))
	_clue(8, _paper(Vector3(59, 1.17, 10), Color("#d9c3b0")))
	# Varal: postes, corda, lençóis e um meio pendurado.
	for x: float in [49.5, 56.5]:
		_box(Vector3(x, 1.2, 2.5), Vector3(0.14, 2.4, 0.14), LOG, true, "wood")
	_box(Vector3(53, 2.3, 2.5), Vector3(7.0, 0.03, 0.03), Color("#8d8271"))
	for i in range(3):
		var sheet := _box(Vector3(50.6 + i * 2.1, 1.65, 2.5), Vector3(1.3, 1.25, 0.04), Color("#b9bcc0"), false, "plaster")
		sheet.rotation.y = 0.09 * (i - 1)
		if i == 2:
			sheet.position.y = 1.1
			sheet.rotation.z = 0.5
	_clue(7, _paper(Vector3(54.2, 1.55, 2.62), Color("#cfc29c")))
	# Bilhete anônimo na soleira do barraco 3.
	_clue(18, _paper(Vector3(44.4, 0.06, -5.2), Color("#b8ad90")))
	for spot: Vector3 in [Vector3(50, 0, -30), Vector3(56, 0, -30), Vector3(49.5, 0, 14), Vector3(57, 0, 14)]:
		_woodpile(spot)


## Torre de rádio no alto do morro: mastro, estais, mesa e gerador mudo.
func _tower_props() -> void:
	var top := HILL_HEIGHT
	var mast := Vector3(-64, top, -24)
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]:
			var leg := _box(mast + Vector3(x * 0.6, 7.0, z * 0.6), Vector3(0.12, 14.0, 0.12), METAL, false, "metal")
			leg.rotation = Vector3(-z * 0.035, 0, x * 0.035)
	for i in range(9):
		var y := 1.0 + i * 1.5
		var half := 0.95 - y * 0.035
		for side: float in [-1.0, 1.0]:
			_box(mast + Vector3(0, y, side * half), Vector3(half * 2.0, 0.07, 0.07), METAL, false, "metal")
			_box(mast + Vector3(side * half, y, 0), Vector3(0.07, 0.07, half * 2.0), METAL, false, "metal")
	_wall_collision(mast + Vector3.UP * 2.0, Vector3(1.8, 4.0, 1.8))
	var beacon := _box(mast + Vector3.UP * 14.1, Vector3(0.25, 0.25, 0.25), Color("#a01c14"))
	_glow(beacon, Color("#ff2a1a"), 3.0)
	_table(Vector3(-60.6, top, -14.2))
	add_child(Evidence.ledger(Vector3(-60.6, top + 1.16, -14.2), true))
	_radio_set(Vector3(-60.0, top + 1.2, -14.2))
	_box(Vector3(-56, top + 0.45, -8), Vector3(1.4, 0.9, 0.9), Color("#3c4436"), true, "metal")
	for i in range(5):
		_box(Vector3(-58.0 + i * 1.3, top + 0.04, -20.0 - i * 0.6), Vector3(1.6, 0.05, 0.06), Color("#1c1c1e"))


## Pontos intermediários nas matas: abrigo, investigação e rota de fuga.
func _waypoints() -> void:
	# Galpão do lenhador: meia parede, telhado e toras.
	var shed := Vector3(-34, 0, 7)
	for x: float in [-2.4, 2.4]:
		for z: float in [-1.6, 1.6]:
			_box(shed + Vector3(x, 1.3, z), Vector3(0.2, 2.6, 0.2), LOG, true, "wood")
	_box(shed + Vector3(0, 2.75, 0), Vector3(5.6, 0.14, 4.0), Color("#3d3a3c"), false, "wood")
	_snow_box(shed + Vector3(0, 2.9, 0), Vector3(5.4, 0.16, 3.8))
	_box(shed + Vector3(0, 0.9, 1.7), Vector3(5.0, 1.8, 0.16), LOG, true, "wood")
	_woodpile(shed + Vector3(-1.2, 0, 0.9))
	_table(shed + Vector3(1.3, 0, 0.4))
	_clue(22, _paper(shed + Vector3(1.3, 1.17, 0.4), Color("#c9bb98")))
	# Caminhão encalhado com a carga de cal.
	var truck := Vector3(36, 0, -19.5)
	_box(truck + Vector3(0, 1.0, 0), Vector3(4.6, 0.5, 2.1), Color("#3d4a3e"), true, "metal")
	_box(truck + Vector3(1.7, 1.9, 0), Vector3(1.6, 1.4, 2.0), Color("#46553f"), true, "metal")
	_box(truck + Vector3(2.52, 2.15, 0), Vector3(0.04, 0.6, 1.6), Color("#141a1e"), false, "metal")
	for x: float in [-1.5, 1.6]:
		for z: float in [-1.1, 1.1]:
			var wheel := _cylinder(truck + Vector3(x, 0.55, z), 0.55, 0.55, 0.34, Color("#17181a"), 16)
			wheel.rotation.x = PI / 2.0
	for i in range(8):
		_box(truck + Vector3(-1.8 + (i % 4) * 0.8, 1.45 + (i / 4) * 0.34, -0.3 + (i % 3) * 0.3), Vector3(0.7, 0.32, 0.5),
			Color("#a9a69b"), false, "plaster")
	_clue(23, _paper(truck + Vector3(2.55, 1.5, 0.3), Color("#d9d2bd")))
	# Capela em ruínas na trilha oeste.
	var chapel := Vector3(-30, 0, -45)
	for i in range(3):
		_box(chapel + Vector3(-2.6, 0.5 + i * 0.35, -0.8 + i * 0.5), Vector3(0.4, 1.2 + i * 0.8, 2.0), ROCK, true, "stone")
	_box(chapel + Vector3(0, 1.4, -2.4), Vector3(4.6, 2.8, 0.4), ROCK, true, "stone")
	_box(chapel + Vector3(0, 3.6, -2.4), Vector3(0.16, 1.4, 0.16), LOG, false, "wood")
	_box(chapel + Vector3(0, 3.9, -2.4), Vector3(0.8, 0.16, 0.16), LOG, false, "wood")
	_box(chapel + Vector3(0, 0.55, -1.6), Vector3(1.6, 1.1, 0.7), ROCK, true, "stone")
	_lantern(chapel + Vector3(0.5, 1.35, -1.55), 1.2).omni_range = 5.0
	_clue(24, _paper(chapel + Vector3(-0.4, 1.12, -1.5), Color("#d8c9a4")))
	# Jirau de caça sobre quatro pés, entre o rádio e o cemitério.
	var stand := Vector3(28, 0, -46.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(stand + Vector3(x, 1.6, z), Vector3(0.16, 3.2, 0.16), LOG, true, "bark")
	_box(stand + Vector3(0, 3.2, 0), Vector3(2.6, 0.14, 2.6), LOG, false, "wood")
	for side: float in [-1.2, 1.2]:
		_box(stand + Vector3(side, 3.75, 0), Vector3(0.1, 0.1, 2.5), LOG, false, "wood")
	_lantern(stand + Vector3(1.1, 1.8, 1.05), 1.4).omni_range = 6.0
	# Cabana da trilha: a caderneta do cozinheiro.
	var cabin := Vector3(-21.5, 0, -58)
	_table(cabin)
	_clue(12, _paper(cabin + Vector3.UP * 1.17, Color("#c4b896")))


## Cemitério dos mineiros e o memorial de 1978.
func _cemetery() -> void:
	var stone := Vector3(49, 0, -59)
	_box(stone + Vector3.UP * 1.1, Vector3(3.2, 2.2, 0.45), ROCK, true, "granite")
	_box(stone + Vector3.UP * 2.3, Vector3(3.5, 0.2, 0.6), ROCK.darkened(0.2), false, "granite")
	_box(stone + Vector3(0, 1.3, 0.24), Vector3(1.9, 1.1, 0.03), Color("#4c4a44"), false, "metal")
	_box(stone + Vector3(0.45, 0.95, 0.265), Vector3(0.7, 0.13, 0.008), ROCK)
	_clue(9, stone + Vector3(0, 1.4, 0.3))
	for i in range(12):
		var at := Vector3(41.0 + (i % 4) * 4.6, 0, -47.0 - (i / 4) * 4.4)
		var cross := _box(at + Vector3.UP * 0.55, Vector3(0.14, 1.1, 0.14), LOG, false, "wood")
		cross.rotation.z = _rng.randf_range(-0.14, 0.14)
		_box(at + Vector3.UP * 0.82, Vector3(0.6, 0.12, 0.1), LOG, false, "wood")
		_mound(at + Vector3(0, 0, 0.9), 0.75, 0.16, _snow_material(SNOW), 1.6)
	var grave := Vector3(54.8, 0, -51.4)
	for i in range(7):
		_box(grave + Vector3(_rng.randf_range(-0.25, 0.25), 0.2, _rng.randf_range(-0.15, 0.15)), Vector3(0.07, 0.07, 0.07),
			Color("#8c2f36").lightened(_rng.randf() * 0.25))
	_clue(10, _paper(grave + Vector3(0, 0.27, 0.2), Color("#e4d6bd")))
	var watch := Vector3(43.5, 0, -45.5)
	add_child(Evidence.stopped_watch(watch + Vector3.UP * 0.06))
	_clue(11, watch + Vector3.UP * 0.1)
	for i in range(30):
		var x := 38.5 + i * 0.75
		_box(Vector3(x, 0.45, -63.2), Vector3(0.09, 0.9, 0.09), METAL, false, "metal")
	_box(Vector3(49.4, 0.8, -63.2), Vector3(22.0, 0.07, 0.07), METAL, false, "metal")
	_lantern(Vector3(39.5, 2.0, -44.0), 2.0).omni_range = 8.0
	_lantern(Vector3(49, 2.7, -58.4), 1.6).omni_range = 6.0


func _woodpile(at: Vector3) -> void:
	for row in range(3):
		for i in range(4 - row):
			var piece := _cylinder(at + Vector3(-0.45 + i * 0.3 + row * 0.15, 0.14 + row * 0.25, 0), 0.13, 0.14, 0.9, LOG, 9, "bark")
			piece.rotation.x = PI / 2.0
	_wall_collision(at + Vector3.UP * 0.35, Vector3(1.3, 0.7, 0.9))


## Folha de papel sobre uma superfície; devolve o ponto examinável.
func _paper(at: Vector3, tint: Color) -> Vector3:
	var sheet := _box(at, Vector3(0.2, 0.012, 0.27), tint, false, "plaster")
	sheet.rotation.y = _rng.randf_range(-0.6, 0.6)
	for i in range(4):
		var line := _box(at + Vector3(0, 0.008, -0.07 + i * 0.045), Vector3(0.13, 0.002, 0.008), Color("#2c2a2c"))
		line.rotation.y = sheet.rotation.y
	return at + Vector3.UP * 0.03


func _clue(index: int, at: Vector3) -> void:
	_clues[index] = at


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
	# 4 — varal de ossos quebrados.
	var rack := Vector3(-9.6, 0, -46)
	for side: float in [-1.0, 1.0]:
		_box(rack + Vector3(0, 1.1, side * 1.4), Vector3(0.14, 2.2, 0.14), LOG, true, "wood")
	_box(rack + Vector3(0, 2.15, 0), Vector3(0.1, 0.1, 3.0), LOG, false, "wood")
	for i in range(9):
		var bone := _cylinder(rack + Vector3(0, 1.55 + 0.12 * sin(i * 2.1), -1.2 + i * 0.3), 0.024, 0.034,
			0.55 + 0.2 * (i % 2), Color("#c8bda4"), 7)
		bone.rotation.z = 0.25 * sin(i * 3.3)
	# 5 — relatório de 1978 na cabana do rádio.
	var desk := Vector3(14.6, 0, -52)
	_table(desk)
	var report := desk + Vector3(-0.2, 1.16, 0)
	add_child(Evidence.ledger(report, true))
	_clue(16, report)
	_radio_set(RADIO_AT)
	radio_sound = CaseAudio.spatial(self, CaseAudio.loop(CaseAudio.clip("res://assets/audio/radio_am.ogg")), -13.0, 15.0,
		RADIO_AT, &"Ambience")
	radio_sound.autoplay = true
	if radio_sound.stream != null:
		radio_sound.play()


func _mine() -> void:
	var rock := _material(ROCK, "granite")
	_carve(MINE_ROOMS, -108, int(MINE_MOUTH_Z))
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	# Paredão externo com a boca da mina e a massa da montanha por cima.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 37.2, 3.0, MINE_MOUTH_Z - 0.6), Vector3(68.0, 6.0, 1.4), ROCK, true, "granite")
		for i in range(32):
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
	_clue(13, board + Vector3(0.1, 0, 0))
	_clue(14, badge)
	_despensa()


## Rocha em volta das áreas caminháveis (grade de 1 m), teto e saliências.
func _carve(rooms: Array[Rect2], from_z: int, to_z: int) -> void:
	var rock := _material(ROCK, "granite")
	for z in range(from_z, to_z):
		var start := 0
		var run := 0
		for x in range(-20, 21):
			var solid := x < 20 and _is_rock(rooms, Vector2(x + 0.5, z + 0.5))
			if solid:
				if run == 0:
					start = x
				run += 1
			elif run > 0:
				var wall := _box(Vector3(start + run / 2.0, 1.9, z + 0.5), Vector3(run, 3.8, 1.0), ROCK, true, "granite")
				wall.name = "MineWall"
				run = 0
	for room in rooms:
		var center := room.get_center()
		_box(Vector3(center.x, 0.012, center.y), Vector3(room.size.x, 0.02, room.size.y), Color("#8a7a6a"), false, "ground")
		_box(Vector3(center.x, 3.9, center.y), Vector3(room.size.x + 2.0, 0.4, room.size.y + 0.2), ROCK.darkened(0.25), true, "granite")
		if Atmosphere.forward_effects():
			var clear := FogVolume.new()
			clear.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
			clear.size = Vector3(room.size.x, 3.4, room.size.y)
			clear.position = Vector3(center.x, 1.8, center.y)
			var material := FogMaterial.new()
			material.density = -0.05
			clear.material = material
			add_child(clear)
		# Rugosidade: blocos salientes rompem as paredes retas.
		for i in range(int(room.size.x + room.size.y)):
			var along := _rng.randf()
			var side := _rng.randi_range(0, 3)
			var spot := Vector2(room.position.x + along * room.size.x, room.position.y if side == 0 else room.end.y)
			if side >= 2:
				spot = Vector2(room.position.x if side == 2 else room.end.x, room.position.y + along * room.size.y)
			var inward := (room.get_center() - spot).sign() * 0.1
			if not _is_rock(rooms, spot - inward * 4.0):
				continue
			var lump := _mound(Vector3(spot.x, _rng.randf_range(0.2, 3.2), spot.y), _rng.randf_range(0.25, 0.65),
				_rng.randf_range(0.2, 0.55), rock)
			lump.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf())


func _is_rock(rooms: Array[Rect2], point: Vector2) -> bool:
	for room in rooms:
		if room.has_point(point):
			return false
	for room in rooms:
		if room.grow(1.6).has_point(point):
			return true
	return false


## Câmara do elevador: ganchos, ossos e o guincho que desce ao nível lacrado.
func _despensa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i in range(40):
		var bone := _cylinder(Vector3(rng.randf_range(-7.4, -1.0), 0.06, rng.randf_range(-103.4, -94.0)), 0.022, 0.03,
			rng.randf_range(0.2, 0.55), Color("#bfb298"), 6)
		bone.rotation = Vector3(PI / 2.0, rng.randf() * TAU, 0)
	_lift(Vector3(0, 0, -99.5), LIFT_UP)


## Plataforma, torre do guincho e alavanca do elevador.
func _lift(at: Vector3, lever: Vector3) -> void:
	_box(at + Vector3.UP * 0.05, Vector3(3.4, 0.1, 3.4), METAL, false, "metal")
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.7, 1.7]:
			_box(at + Vector3(x, 1.8, z), Vector3(0.18, 3.6, 0.18), LOG, false, "wood")
		_cylinder(at + Vector3(x, 2.4, 0), 0.02, 0.02, 2.8, METAL, 6)
	_box(at + Vector3.UP * 3.55, Vector3(3.6, 0.2, 0.3), LOG, false, "wood")
	_box(Vector3(lever.x, 0.5, lever.z), Vector3(0.4, 1.0, 0.4), METAL, true, "metal")
	var arm := _box(lever + Vector3(0, 0.05, 0), Vector3(0.06, 0.5, 0.06), Color("#8c3a2a"), false, "metal")
	arm.rotation.x = 0.5
	_lantern(Vector3(lever.x + 0.4, 2.4, lever.z), 2.2).omni_range = 8.0


## Nível lacrado: três galerias fechadas por tábuas, com o número pintado.
func _lower_level() -> void:
	_carve(LOWER_ROOMS, -176, -136)
	_lift(Vector3(0, 0, -142.5), LIFT_DOWN)
	for side: float in [-0.55, 0.55]:
		_box(Vector3(side, 0.05, -153), Vector3(0.09, 0.08, 16.0), METAL, false, "metal")
		_box(Vector3(0, 0.05, -153 + side), Vector3(30.0, 0.08, 0.09), METAL, false, "metal")
	for spot: Vector3 in [Vector3(-4.4, 2.3, -148), Vector3(-15.4, 2.3, -153), Vector3(15.4, 2.3, -153), Vector3(-13.6, 2.3, -166),
			Vector3(1.6, 2.3, -166), Vector3(13.6, 2.3, -166)]:
		_lantern(spot, 2.2).omni_range = 8.0
	# Luz de apoio igual nas três galerias: nenhuma se entrega pela claridade.
	for x: float in DOOR_X:
		_interior_light(Vector3(x, 3.2, -154.4), 1.4, 6.0)
	var notice := Vector3(-4.85, 1.5, -144)
	_box(notice, Vector3(0.05, 0.7, 0.55), Color("#b4a67f"), false, "plaster")
	for i in range(5):
		_box(notice + Vector3(0.03, 0.2 - i * 0.1, 0), Vector3(0.004, 0.02, 0.4), Color("#2c2a2c"))
	_clue(17, notice + Vector3(0.08, 0, 0))
	for i in range(3):
		var door := Node3D.new()
		door.name = "GalleryDoor%s" % DOOR_NUMBERS[i]
		add_child(door)
		var x: float = DOOR_X[i]
		for n in range(6):
			var plank := _box(Vector3(x, 0.3 + n * 0.55, DOOR_Z), Vector3(6.2, 0.42, 0.14), LOG.darkened(0.05 * (n % 3)), false, "wood")
			plank.rotation.z = 0.04 * sin(n * 3.0 + i)
			plank.reparent(door)
		var number := Label3D.new()
		number.text = DOOR_NUMBERS[i]
		number.font_size = 200
		number.pixel_size = 0.005
		number.modulate = Color("#b8b0a0")
		number.outline_size = 0
		number.position = Vector3(x, 2.0, DOOR_Z + 0.1)
		door.add_child(number)
		var body := _shape_collision(door, Vector3(x, 1.8, DOOR_Z), BoxShape3D.new())
		(body.get_child(0) as CollisionShape3D).shape.size = Vector3(6.2, 3.6, 0.4)
		gallery_doors.append(door)
	cage = Node3D.new()
	cage.name = "Cage"
	cage.position = Vector3(NORA_AT.x, 0, NORA_AT.z + 1.0)
	add_child(cage)
	for i in range(9):
		var bar := _cylinder(cage.position + Vector3(-1.2 + i * 0.3, 0.8, 0.0), 0.03, 0.03, 1.6, LOG, 7, "wood")
		bar.reparent(cage)
	var coat := Vector3(NORA_AT.x - 2.4, 1.2, -163)
	_box(coat, Vector3(0.24, 0.72, 0.5), Color("#7a2f2a"), false, "plaster")
	for i in range(70):
		var bone := _cylinder(Vector3(_rng.randf_range(9.4, 14.6), 0.06, _rng.randf_range(-171.6, -158.0)), 0.022, 0.03,
			_rng.randf_range(0.2, 0.55), Color("#bfb298"), 6)
		bone.rotation = Vector3(PI / 2.0, _rng.randf() * TAU, 0)
	for i in range(3):
		_cylinder(Vector3(10.0 + i * 1.9, 3.1, -166), 0.014, 0.014, 1.2, METAL, 6)
		_box(Vector3(10.0 + i * 1.9, 2.0, -166), Vector3(0.45, 1.1, 0.3), Color("#3b2320"), false, "plaster")


func open_gallery(index: int) -> void:
	if gallery_open[index]:
		return
	gallery_open[index] = true
	gallery_doors[index].visible = false
	for body: CollisionShape3D in gallery_doors[index].find_children("*", "CollisionShape3D", true, false):
		body.set_deferred(&"disabled", true)


## Galeria errada: o teto vem abaixo por trás das tábuas.
func collapse_gallery(index: int) -> void:
	var rock := _material(ROCK, "granite")
	for i in range(26):
		var lump := _mound(Vector3(DOOR_X[index] + _rng.randf_range(-2.8, 2.8), _rng.randf_range(0.1, 2.2),
			DOOR_Z + _rng.randf_range(0.1, 1.0)), _rng.randf_range(0.3, 0.8), _rng.randf_range(0.25, 0.6), rock)
		lump.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf())


## Vila (cerca a leste), trilha (cerca ao norte) e boca da mina (tábuas).
func _gates() -> void:
	for index in range(3):
		var gate := Node3D.new()
		gate.name = "Gate%d" % (index + 1)
		add_child(gate)
		var at := Vector3(VILA_X, 0, -3) if index == 0 else Vector3(0, 0, TRAIL_Z if index == 1 else MINE_MOUTH_Z - 0.6)
		var width := 6.0 if index < 2 else 6.2
		for i in range(5):
			var plank := _box(Vector3(0, 0.35 + i * 0.45, 0), Vector3(width, 0.2, 0.14), LOG.darkened(0.06 * i), false, "wood")
			plank.rotation.z = 0.05 * sin(i * 3.0)
			plank.reparent(gate, false)
		var body := _shape_collision(gate, Vector3(0, 1.3, 0), BoxShape3D.new())
		(body.get_child(0) as CollisionShape3D).shape.size = Vector3(width, 2.6, 0.4)
		gate.position = at
		gate.rotation.y = PI / 2.0 if index == 0 else 0.0
		gates.append(gate)
	# Cercas de troncos fecham a mata dos dois lados de cada porteira.
	for side: float in [-1.0, 1.0]:
		for i in range(134):
			var x := side * (3.2 + i * 0.5)
			_cylinder(Vector3(x, 1.1, TRAIL_Z + 0.12 * sin(i * 1.7)), 0.13, 0.17, 2.2 + 0.25 * sin(i * 2.3), LOG, 8, "bark")
		_wall_collision(Vector3(side * 36.6, 1.6, TRAIL_Z), Vector3(67.2, 3.2, 0.5))
	for span: Vector2 in [Vector2(-32.8, -6.0), Vector2(0.0, 29.0)]:
		for i in range(int((span.y - span.x) / 0.5)):
			var z := span.x + i * 0.5
			_cylinder(Vector3(VILA_X + 0.12 * sin(i * 1.7), 1.1, z), 0.13, 0.17, 2.2 + 0.25 * sin(i * 2.3), LOG, 8, "bark")
		_wall_collision(Vector3(VILA_X, 1.6, (span.x + span.y) / 2.0), Vector3(0.5, 3.2, span.y - span.x))


func set_gate(number: int, open: bool) -> void:
	var index := number - 1
	if gate_open[index] == open:
		return
	gate_open[index] = open
	var gate := gates[index]
	gate.visible = not open
	for body: CollisionShape3D in gate.find_children("*", "CollisionShape3D", true, false):
		body.set_deferred(&"disabled", open)


## Morro da torre: platô de rocha com neve e uma rampa única de subida.
func _hill() -> void:
	var rock := _material(ROCK.darkened(0.3), "granite")
	var top := Vector3(HILL_TOP.get_center().x, 0, HILL_TOP.get_center().y)
	var block := _box(top + Vector3.UP * (HILL_HEIGHT / 2.0 - 0.02), Vector3(HILL_TOP.size.x, HILL_HEIGHT, HILL_TOP.size.y),
		ROCK.darkened(0.3), true, "granite")
	block.name = "Hill"
	_snow_box(top + Vector3.UP * (HILL_HEIGHT - 0.01), Vector3(HILL_TOP.size.x, 0.04, HILL_TOP.size.y))
	var rise := atan2(HILL_HEIGHT, HILL_RAMP.size.x)
	var length := Vector2(HILL_HEIGHT, HILL_RAMP.size.x).length()
	var center := Vector3(HILL_RAMP.get_center().x, HILL_HEIGHT / 2.0 - 0.2 * cos(rise), HILL_RAMP.get_center().y)
	var ramp := _snow_box(center, Vector3(length, 0.4, HILL_RAMP.size.y), SNOW_PACKED)
	ramp.rotation.z = -rise
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, 0.4, HILL_RAMP.size.y)
	_shape_collision(self, center, shape).rotation.z = -rise
	for i in range(48):
		var side := i % 3
		var at := Vector3(HILL_TOP.end.x, 0, HILL_TOP.position.y + i * 0.6)
		if side == 1:
			at = Vector3(HILL_TOP.position.x + i * 0.36, 0, HILL_TOP.position.y)
		elif side == 2:
			at = Vector3(HILL_TOP.position.x + i * 0.36, 0, HILL_TOP.end.y)
		if HILL_RAMP.grow(1.2).has_point(Vector2(at.x, at.z)):
			continue
		_mound(at + Vector3.UP * _rng.randf_range(0.2, 1.2), _rng.randf_range(0.6, 1.3), _rng.randf_range(0.6, 1.2), rock)


## Sinais estranhos à beira das trilhas: feixes pendurados e rastros arrastados.
## Não marcam lugar de prova: estão espalhados pelo mapa inteiro.
func _omens() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	var bone := Color("#b9ae96")
	var stain := Color("#2b0d0c")
	for i in range(62):
		var link: Array = NAV_LINKS[i]
		var a: Vector3 = NAV_POINTS[link[0]]
		var b: Vector3 = NAV_POINTS[link[1]]
		if a.z < MINE_MOUTH_Z or b.z < MINE_MOUTH_Z or a.distance_to(b) < 6.0:
			continue
		var side := a.direction_to(b).cross(Vector3.UP).normalized() * (1.9 if i % 2 == 0 else -1.9)
		var at := a.lerp(b, rng.randf_range(0.3, 0.7)) + side
		at.y = floor_height(at)
		if i % 3 == 0:
			for n in range(9):
				var drop := _box(a.lerp(b, 0.25 + n * 0.055) + Vector3(rng.randf_range(-0.2, 0.2), floor_height(at) + 0.008, rng.randf_range(-0.2, 0.2)),
					Vector3(rng.randf_range(0.14, 0.5), 0.004, rng.randf_range(0.2, 0.7)), stain)
				drop.rotation.y = atan2(b.x - a.x, b.z - a.z) + rng.randf_range(-0.3, 0.3)
			continue
		var top := at + Vector3.UP * rng.randf_range(2.1, 2.7)
		_cylinder(top + Vector3.UP * 0.7, 0.008, 0.008, 1.4, Color("#4a4038"), 5)
		for n in range(5):
			var stick := _cylinder(top, 0.016, 0.022, rng.randf_range(0.5, 0.85), bone if n < 2 else LOG.darkened(0.45), 6)
			stick.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, n * PI / 5.0 + 0.3)
		_mound(top + Vector3.UP * 0.12, 0.1, 0.13, _material(bone, "plaster"))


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
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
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


## Mata fechada entre as áreas, em blocos para o motor descartar o que não se vê.
func _forest() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 5150
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	needles.set_shader_parameter(&"snow", 0.85)
	var bark := _material(Color("#4f4540"), "bark")
	var meshes: Array[ArrayMesh] = []
	for kind in range(6):
		meshes.append(builder._tree(bark, needles, kind, true))
	builder.free()
	_trunks = StaticBody3D.new()
	_trunks.name = "Trunks"
	add_child(_trunks)
	var cells: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 1978
	var planted := 0
	# Grade sorteada: cobre tudo por igual, sem clarões ao acaso.
	var spacing := 2.5
	var z := -64.0
	while z < 46.0:
		var x := -84.0
		while x < 84.0:
			var at := Vector3(x + rng.randf_range(-1.3, 1.3), 0, z + rng.randf_range(-1.3, 1.3))
			x += spacing
			var inside := BOUNDS.has_point(Vector2(at.x, at.z))
			if inside and (_blocked(at, 1.45) or HILL_TOP.grow(0.5).has_point(Vector2(at.x, at.z))):
				continue
			if absf(at.z - TRAIL_Z) < 1.3 or (absf(at.x - VILA_X) < 1.3 and at.z > TRAIL_Z):
				continue
			var height := rng.randf_range(6.5, 13.5)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(height, height, height))
			var key := Vector3i(planted % 6, floori(at.x / 20.0), floori(at.z / 20.0))
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D(basis, at))
			planted += 1
			if inside:
				var trunk := CylinderShape3D.new()
				trunk.radius = height * 0.022
				trunk.height = 3.0
				var shape := CollisionShape3D.new()
				shape.shape = trunk
				shape.position = at + Vector3.UP * 1.5
				_trunks.add_child(shape)
		z += spacing
	for key: Vector3i in cells:
		var node := _scatter(meshes[key.x], cells[key], null)
		node.visibility_range_end = 46.0
	_saplings(meshes)
	_undergrowth()


## Pinheiros baixos, sem colisão: tapam a vista na altura dos olhos.
func _saplings(meshes: Array[ArrayMesh]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var cells: Dictionary = {}
	var placed := 0
	var tries := 0
	while placed < 2300 and tries < 9000:
		tries += 1
		var at := Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-63, 30))
		if _blocked(at, 1.25) or HILL_TOP.grow(0.5).has_point(Vector2(at.x, at.z)) \
				or absf(at.z - TRAIL_Z) < 1.2 or absf(at.x - VILA_X) < 1.2:
			continue
		var height := rng.randf_range(1.8, 4.2)
		var key := Vector3i(placed % 5, floori(at.x / 20.0), floori(at.z / 20.0))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(height * 1.25, height, height * 1.25)), at))
		placed += 1
	for key: Vector3i in cells:
		var node := _scatter(meshes[key.x], cells[key], null)
		node.visibility_range_end = 40.0


## Troncos caídos, tocos e pedras entre as árvores.
func _undergrowth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var placed := 0
	var tries := 0
	while placed < 260 and tries < 4000:
		tries += 1
		var at := Vector3(rng.randf_range(-68, 68), 0, rng.randf_range(-62, 26))
		if _blocked(at, 1.4) or HILL_TOP.grow(1.0).has_point(Vector2(at.x, at.z)):
			continue
		placed += 1
		match placed % 3:
			0:
				var log_fallen := _cylinder(at + Vector3.UP * 0.22, 0.2, 0.26, rng.randf_range(1.8, 4.0), LOG.darkened(0.3), 8, "bark")
				log_fallen.rotation = Vector3(0, rng.randf() * TAU, PI / 2.0)
			1:
				_cylinder(at + Vector3.UP * 0.3, 0.24, 0.34, 0.6, LOG.darkened(0.25), 9, "bark")
				_mound(at + Vector3.UP * 0.62, 0.3, 0.09, _snow_material(SNOW))
			2:
				var stone := _mound(at, rng.randf_range(0.4, 1.0), rng.randf_range(0.3, 0.7), _material(ROCK.darkened(0.25), "granite"))
				stone.rotation = Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)
				_mound(at + Vector3.UP * 0.4, 0.45, 0.14, _snow_material(SNOW))


## Névoa rasteira entre os troncos; aparece também no renderizador Compatibility.
func _mist() -> void:
	var card := Atmosphere._soft_card(Vector2(10, 3.0), Color("#8496ac"), 0.2)
	var material := card.material as StandardMaterial3D
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.proximity_fade_enabled = Atmosphere.forward_effects()
	material.proximity_fade_distance = 1.2
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 2.0
	material.distance_fade_max_distance = 9.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var poses: Array = []
	while poses.size() < 320:
		var at := Vector3(rng.randf_range(-68, 68), rng.randf_range(0.5, 1.1), rng.randf_range(-62, 26))
		if not _blocked(at, 0.5):
			at.y += floor_height(at)
			poses.append(Transform3D(Basis.IDENTITY, at))
	_scatter(card, poses, null).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


## Encostas fecham o vale além dos limites jogáveis.
func _ridges() -> void:
	var rock := _material(ROCK.darkened(0.45), "granite")
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(56):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := 45.0 - (i / 2) * 6.0
		var at := Vector3(side * rng.randf_range(_ridge_x, _ridge_x + 8.0), 0, z)
		var radius := rng.randf_range(9, 15)
		var height := rng.randf_range(8, 17)
		_mound(at, radius, height, rock)
		_mound(at + Vector3.UP * height * 0.62, radius * 0.66, height * 0.42, _snow_material(SNOW))
	var count := int(_ridge_x / 6.0)
	for i in range(count):
		var at := Vector3(-_ridge_x + i * _ridge_x * 2.0 / (count - 1), 0, _ridge_north)
		_mound(at, 12.0, 18.0, rock)
		_mound(at + Vector3.UP * 11.0, 8.0, 8.0, _snow_material(SNOW))


func _road_block() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for i in range(34):
		_mound(Vector3(rng.randf_range(-10, 7), rng.randf_range(0.0, 0.9), rng.randf_range(27.6, 31.0)),
			rng.randf_range(0.8, 2.2), rng.randf_range(0.5, 1.4), _snow_material(SNOW))
	var fallen := _cylinder(Vector3(-2, 1.1, 27.2), 0.34, 0.42, 13.0, LOG, 12, "bark")
	fallen.rotation = Vector3(0, 0.14, PI / 2.0 - 0.06)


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
