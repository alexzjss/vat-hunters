## Vila Restolho (Caso 7): praça em festa, casas com interior, milharal e o pomar
## morto da figueira, numa noite de névoa sem chuva. Roteiro em
## docs/casos/CASO_7_ESPANTALHO.md. Norte é -z. O piso jogável é plano.
extends "res://scripts/cases/remanso_kit.gd"

const Figures := preload("res://scripts/creatures/vila_figures.gd")
const Story := preload("res://scripts/cases/vila_story.gd")

const LIMITS := Rect2(-40, -98, 80, 138)
const SQUARE := Rect2(-13, -16, 26, 24)
const FIG_AT := Vector3(0, 0, -89)
const ROOTS: Array[Vector3] = [Vector3(-3.6, 0, -87.5), Vector3(3.6, 0, -87.5), Vector3(0, 0, -84.8)]
## O poste sem ninguém, na praça: "o poste dele".
const EMPTY_POST := Vector3(0, 0, -7)
## Postes dos quatro que caçam, o do aliado e os dois onde se amarra um caçador.
const HOMES: Array[Vector3] = [Vector3(-19, 0, -58), Vector3(18, 0, -55), Vector3(-25, 0, -68), Vector3(23, 0, -69)]
const ALLY_HOME := Vector3(-10, 0, -70)
const BIND_POSTS: Array[Vector3] = [Vector3(-12, 0, -54), Vector3(12, 0, -65)]
## De onde o cerco final parte.
const SIEGE_STARTS: Array[Vector3] = [Vector3(-14, 0, -80), Vector3(14, 0, -80), Vector3(-17, 0, -94), Vector3(17, 0, -94)]

## Casas: retângulo (x, z), lado da porta (+1 leste, -1 oeste), tom e parede.
const HOUSES := {
	"pensao": [Rect2(-25, -8, 10, 12), 1.0, Color("#b7a48c"), "vila_siding"],
	"armazem": [Rect2(-25, 8, 9, 10), 1.0, Color("#9d8d76"), "vila_siding"],
	"paroquial": [Rect2(-24, -16, 8, 6), 1.0, Color("#c5bda9"), "vila_whitewash"],
	"igreja": [Rect2(-25, -31, 11, 13), 1.0, Color("#d2cbb8"), "vila_whitewash"],
	"torre": [Rect2(-28, -44, 8, 8), 1.0, Color("#8e8a80"), "vila_iron"],
	"cooperativa": [Rect2(15, -14, 12, 16), -1.0, Color("#a39a8a"), "vila_iron"],
	"correio": [Rect2(15, 5, 8, 8), -1.0, Color("#a98f7a"), "vila_siding"],
	"costureira": [Rect2(15, -30, 9, 9), -1.0, Color("#b59f95"), "vila_siding"],
	"escola": [Rect2(15, -45, 11, 11), -1.0, Color("#bfb7a0"), "vila_whitewash"],
}
## Na ordem de VilaStory.DOCUMENTS.
const PROOF_SPOTS: Array[Vector3] = [
	Vector3(-6, 1.45, -12.9), Vector3(-13.82, 1.45, -20.8), Vector3(19, 0.9, -10), Vector3(26.8, 1.6, -6),
	Vector3(-22, 0.9, -5), Vector3(-18, 1.08, 0.5),
	Vector3(-18, 1.08, 2.0), Vector3(20, 0.9, 8.4), Vector3(-19.82, 1.45, -37.8), Vector3(-25, 0.9, -41.5),
	Vector3(-23, 1.1, -24.5), Vector3(25.82, 1.3, -41), Vector3(22, 0.9, -1), Vector3(14.82, 1.2, -22.6),
	Vector3(20, 0.9, -27), Vector3(24.5, 0.9, -12),
	# Fotos.
	Vector3(6, 1.6, -12.9), Vector3(-24.82, 1.6, -2), Vector3(-24.82, 1.6, -28.5), Vector3(26.8, 1.6, -2),
	Vector3(25.82, 1.6, -37.5),
	# Cantiga, pistas falsas e objetos sem relação.
	Vector3(19, 0.82, -40), Vector3(8.6, 1.0, -11), Vector3(-13.82, 1.45, -27.5), Vector3(20, 0.9, 9.6),
	Vector3(-15.82, 1.45, 16), Vector3(-22, 0.9, -3.7), Vector3(-18.6, 0.66, -22), Vector3(26.8, 1.5, 0.8),
	Vector3(-9, 1.35, -12.9),
]
const NPC_SPOTS := {
	"zulmira": [Vector3(-9.6, 0, 1.6), -PI * 0.5],
	"anibal": [Vector3(12.6, 0, -6), PI * 0.5],
	"nair": [Vector3(-12.6, 0, -23.8), -PI * 0.5],
}
## Onde se aceita cada oferta: o bolo, o capô do carro e a cama.
const OFFER_SPOTS := {"zulmira": Vector3(-7.6, 0.92, 1.6), "anibal": Vector3(-3, 1.05, 18.2), "nair": Vector3(-22, 0.65, -14)}
## Repetições por metro das texturas da vila.
## Até onde o milho tem a folha inteira.
const NEAR_CORN := 20.0
const TILING := {
	"vila_soil": 0.3, "vila_cobble": 0.42, "vila_siding": 0.5, "vila_iron": 0.45, "vila_burlap": 2.0,
	"vila_thatch": 0.6, "vila_figbark": 0.55, "vila_drygrass": 0.28, "vila_tiles": 0.5, "vila_whitewash": 0.4,
}
const CORN_SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D veins : source_color, filter_linear_mipmap_anisotropic;
void vertex() {
	// O vento balança só o alto do pé.
	vec3 origin = MODEL_MATRIX[3].xyz + vec3(float(INSTANCE_ID) * 0.37);
	float bend = VERTEX.y * VERTEX.y * 0.012;
	VERTEX.x += sin(TIME * 1.1 + origin.x * 0.6 + origin.z * 0.3) * bend;
	VERTEX.z += cos(TIME * 0.8 + origin.z * 0.5) * bend * 0.7;
}
void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// As cores dos vértices são sRGB.
	ALBEDO = pow(COLOR.rgb, vec3(1.5)) * texture(veins, UV).rgb * 1.45;
	ROUGHNESS = 0.82;
	BACKLIGHT = ALBEDO * 0.3;
}
"

var npcs: Dictionary = {}
var fig: Node3D
var root_fires: Array[Node3D] = []
var root_wet: Array[MeshInstance3D] = []
var tree_fire: Node3D
var festival_lights: Array[OmniLight3D] = []


func _ready() -> void:
	_build_sky()
	_environment.ambient_light_energy = 0.85
	_environment.fog_depth_begin = 9.0
	_environment.fog_depth_end = 60.0
	_ground()
	_car()
	for key: String in HOUSES:
		_house(key)
	_square()
	_pension()
	_store()
	_parish()
	_church()
	_tower()
	_cooperative()
	_post_office()
	_seamstress()
	_school()
	_posts()
	_orchard()
	_markers()
	_figures()
	_vegetation()
	_corn()
	_forest()
	_ridges()
	_bounds()
	_wind()
	_bake()


func follow(_eye: Vector3) -> void:
	pass


func _material(color: Color, texture := "") -> StandardMaterial3D:
	var material := super(color, texture)
	if TILING.has(texture):
		material.uv1_scale = Vector3.ONE * float(TILING[texture])
		material.normal_scale = 1.0
	return material


func _ground() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(160, 1, 200)
	_shape_collision(self, Vector3(0, -0.5, -30), shape)
	# Em placas: o renderizador de compatibilidade limita as luzes por malha.
	for x in range(-4, 4):
		for z in range(-6, 4):
			var plane := PlaneMesh.new()
			plane.size = Vector2(22, 22)
			var field := z * 22 + 11 < -40
			var tile := _mesh(plane, Vector3(x * 22 + 11, 0, z * 22 + 11), Color("#cbbb9c") if field else Color("#b4ad8c"),
				"vila_soil" if field else "vila_drygrass")
			tile.name = "Ground_%d_%d" % [x, z]
	_box(SQUARE_center(), Vector3(SQUARE.size.x, 0.02, SQUARE.size.y), Color("#b3aa9c"), false, "vila_cobble")
	# A estrada por onde chegam e as trilhas de terra.
	_box(Vector3(-3, 0.006, 52), Vector3(6, 0.012, 88), Color("#6e675c"), false, "gravel")
	for strip: Array in [[Vector3(0, 0.008, -46), Vector3(3.4, 0.012, 60)], [Vector3(0, 0.009, -61), Vector3(66, 0.012, 2.6)],
			[Vector3(-14, 0.01, -19), Vector3(2.0, 0.012, 34)], [Vector3(13.6, 0.01, -20), Vector3(2.4, 0.012, 52)],
			[Vector3(-13, 0.011, -40), Vector3(26, 0.012, 2.2)]]:
		_box(strip[0], strip[1], Color("#a8967c"), false, "vila_soil")


static func SQUARE_center() -> Vector3:
	return Vector3(SQUARE.get_center().x, 0.008, SQUARE.get_center().y)


## Casca comum: piso, quatro paredes com porta e janelas, telhado e um lampião.
func _house(key: String) -> void:
	var data: Array = HOUSES[key]
	var rect: Rect2 = data[0]
	var east: bool = data[1] > 0.0
	var tone: Color = data[2]
	var texture: String = data[3]
	var tall := 5.0 if key == "igreja" else (3.6 if key == "cooperativa" else 3.0)
	_box(Vector3(rect.get_center().x, 0.02, rect.get_center().y), Vector3(rect.size.x, 0.03, rect.size.y), WOOD_MID, false, "wood_floor")
	var front := rect.end.x if east else rect.position.x
	var back := rect.position.x if east else rect.end.x
	var depth := rect.size.y
	var width := rect.size.x
	var door: Array = [depth * 0.5, 1.9 if key == "igreja" else 1.5, 0.0, 2.45, "door"]
	var openings: Array = [door]
	if depth >= 8.0:
		openings.append([1.4, 1.2, 1.0, 2.3, "window"])
		openings.append([depth - 1.4, 1.2, 1.0, 2.3, "window"])
	_wall(Vector2(front, rect.position.y), Vector2(front, rect.end.y), 0.0, tall, tone, texture, openings)
	_wall(Vector2(back, rect.position.y), Vector2(back, rect.end.y), 0.0, tall, tone, texture)
	for z: float in [rect.position.y, rect.end.y]:
		_wall(Vector2(rect.position.x, z), Vector2(rect.end.x, z), 0.0, tall, tone, texture, [[width * 0.5, 1.2, 1.0, 2.3, "window"]])
	_pitched_roof(rect, tall, 1.9 if key == "igreja" else 1.3, Color("#8a6e62") if key != "torre" else Color("#6a645e"), tone, width > depth)
	var middle := Vector3(rect.get_center().x, 2.3, rect.get_center().y)
	_tube_part(middle, 0.11, 0.2, _flat(Color("#e8a85a"), 0.4, 0.0, 1.8), 10)
	_rod(middle + Vector3.UP * 0.1, middle + Vector3.UP * 0.7, 0.008, _flat(IRON, 0.5, 0.7))
	_dim_light(middle - Vector3.UP * 0.15, Color("#ffb46a"), 2.4, maxf(rect.size.x, rect.size.y) * 0.95)


## Fio de bandeirolas e lâmpadas entre dois postes.
func _bunting(from: Vector3, to: Vector3, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var previous := from
	var steps := 14
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var point := from.lerp(to, t) + Vector3.DOWN * sin(t * PI) * 0.55
		_rod(previous, point, 0.006, _flat(IRON, 0.6, 0.4))
		var mid := (previous + point) * 0.5
		if i % 2 == 0:
			_ball_part(mid + Vector3.DOWN * 0.07, 0.045, _flat(Color("#ffc272"), 0.4, 0.0, 2.6))
		else:
			var tones := [Color("#8a3a30"), Color("#b8923c"), Color("#4a6650"), Color("#3f5670")]
			var flag := PrismMesh.new()
			flag.size = Vector3(0.2, 0.26, 0.005)
			var node := MeshInstance3D.new()
			node.mesh = flag
			node.material_override = _flat(tones[rng.randi() % tones.size()], 0.95)
			node.position = mid + Vector3.DOWN * 0.15
			node.rotation = Vector3(0, atan2(-(to.z - from.z), to.x - from.x), PI)
			add_child(node)
		previous = point


## Prato com bolo, garrafas e canecas sobre uma mesa de festa.
func _feast(at: Vector3, yaw: float) -> void:
	var table := _prop("vila/wooden_picnic_table", at, 0.8, yaw, Vector3(1.8, 0.8, 1.4))
	if table == null:
		_desk(at, Vector2(1.8, 0.9))
	_prop("vila/carrot_cake", at + Vector3(-0.35, 0.8, 0), 0.16, yaw)
	_prop("jug_01", at + Vector3(0.45, 0.8, 0.1), 0.34, yaw)
	for i in range(3):
		_tube_part(at + Vector3(0.05 + i * 0.18, 0.85, -0.18 + 0.12 * (i % 2)), 0.04, 0.1, _flat(Color("#8d8478"), 0.35, 0.6), 10)


func _square() -> void:
	for corner: Vector3 in [Vector3(-11, 0, -14), Vector3(11, 0, -14), Vector3(-11, 0, 6), Vector3(11, 0, 6)]:
		_lamp_post(corner)
	var high := Vector3.UP * 3.9
	_bunting(Vector3(-11, 0, -14) + high, Vector3(11, 0, -14) + high, 1)
	_bunting(Vector3(-11, 0, 6) + high, Vector3(11, 0, 6) + high, 2)
	_bunting(Vector3(-11, 0, -14) + high, Vector3(11, 0, 6) + high, 3)
	_bunting(Vector3(11, 0, -14) + high, Vector3(-11, 0, 6) + high, 4)
	for at: Vector3 in [Vector3(-7, 3.2, -1), Vector3(7, 3.2, 0), Vector3(0, 3.4, -10)]:
		var warm := OmniLight3D.new()
		warm.position = at
		warm.light_color = Color("#ffb46a")
		warm.light_energy = 1.7
		warm.omni_range = 11.0
		warm.light_volumetric_fog_energy = 0.8
		Atmosphere.fade_light(warm, 40.0)
		add_child(warm)
	_feast(Vector3(-7.6, 0, 1.6), 0.0)
	_feast(Vector3(7.4, 0, 2.2), 0.4)
	_feast(Vector3(8.2, 0, -5), -0.3)
	# A fogueira grande, apagada até a última noite.
	_prop("vila/stone_fire_pit", Vector3(0, 0, 0), 0.4, 0.0, Vector3(1.6, 0.4, 1.6))
	for i in range(7):
		var angle := i * TAU / 7.0
		_rod(Vector3(cos(angle) * 0.75, 0.1, sin(angle) * 0.75), Vector3(cos(angle) * 0.08, 1.5, sin(angle) * 0.08), 0.06,
			_material(WOOD_DARK, "bark"))
	# Poço.
	var well := Vector3(9, 0, -11)
	_cylinder(well + Vector3.UP * 0.4, 0.8, 0.85, 0.8, Color("#8a8580"), 18, "stone")
	_cylinder(well + Vector3.UP * 0.81, 0.62, 0.62, 0.02, Color("#05070a"), 18)
	_wall_collision(well + Vector3.UP * 0.5, Vector3(1.5, 1.0, 1.5))
	for side: float in [-1.0, 1.0]:
		_box(well + Vector3(side * 0.72, 1.3, 0), Vector3(0.1, 1.9, 0.1), WOOD_DARK, false, "wood")
	_box(well + Vector3(0, 2.25, 0), Vector3(1.8, 0.09, 0.9), Color("#7a5a4c"), false, "vila_tiles")
	_prop("wooden_bucket_01", well + Vector3(-0.4, 0.82, 0), 0.32)
	# Quadros de avisos com o programa, o bingo e o primeiro retrato.
	for x: float in [-6.0, -9.0, 6.0]:
		for post: float in [-0.7, 0.7]:
			_box(Vector3(x + post, 0.95, -13.05), Vector3(0.09, 1.9, 0.09), WOOD_DARK, false, "wood")
		_box(Vector3(x, 1.5, -13.05), Vector3(1.6, 1.0, 0.06), WOOD_MID, false, "wood")
	_sign(Vector3(0, 3.0, 8.4), "FESTA DA COLHEITA", 0.0, PAPER, 0.006, Vector2(4.4, 0.75))
	for x: float in [-2.3, 2.3]:
		_box(Vector3(x, 1.7, 8.36), Vector3(0.14, 3.4, 0.14), WOOD_DARK, false, "wood")
		_wall_collision(Vector3(x, 1.0, 8.36), Vector3(0.16, 2.0, 0.16))
	# Coreto baixo, bancos, barris e cestos de espiga.
	_box(Vector3(7, 0.09, -13.4), Vector3(4.6, 0.18, 2.4), WOOD_MID, false, "wood")
	for bench: Array in [[Vector3(-11.5, 0, -4), PI * 0.5], [Vector3(11.5, 0, -1), -PI * 0.5], [Vector3(-3, 0, 6.8), PI]]:
		_prop("vila/painted_wooden_bench", bench[0], 0.85, bench[1], Vector3(1.6, 0.8, 0.5))
	for spot: Vector3 in [Vector3(-10.6, 0, 3.4), Vector3(-10.2, 0, -10), Vector3(10.4, 0, 4.4)]:
		_prop("wine_barrel_01", spot, 0.95, spot.x, Vector3(0.7, 0.9, 0.7))
		_prop("vila/wicker_basket_01", spot + Vector3(0.75, 0, 0.3), 0.36)
	for spot: Vector3 in [Vector3(-10, 0, -12.6), Vector3(10.6, 0, -12), Vector3(-6.2, 0, 7.2)]:
		for i in range(5):
			_hay(spot + Vector3((i % 3) * 0.75 - 0.6, 0.25 + 0.45 * (i / 3), (i % 2) * 0.25), 0.2 * i)
	# O sino do aviso e a placa do poste vazio.
	_sign(EMPTY_POST + Vector3(0, 0.55, 0.14), "O POSTE DELE", 0.0, PAPER, 0.0032, Vector2(1.0, 0.24))


func _hay(at: Vector3, yaw: float) -> void:
	var bale := _box(at, Vector3(0.7, 0.45, 0.45), Color("#c2a45c"), false, "vila_thatch")
	bale.rotation.y = yaw
	for x: float in [-0.18, 0.18]:
		var cord := _box(at, Vector3(0.025, 0.46, 0.46), Color("#5a4628"))
		cord.rotation.y = yaw
		cord.position += Vector3(x, 0, 0).rotated(Vector3.UP, yaw)


func _pension() -> void:
	_desk(Vector3(-22, 0, -4.4), Vector2(1.4, 2.0))
	_chair(Vector3(-20.8, 0, -4.4), PI * 0.5)
	_chair(Vector3(-22, 0, -6), 0.0, true)
	# Balcão.
	_box(Vector3(-18, 0.52, 1.3), Vector3(0.7, 1.04, 2.6), WOOD_DARK, true, "wood")
	_prop("vila/vintage_oil_lamp", Vector3(-18, 1.04, 0.0), 0.42)
	_prop("vila/vintage_grandfather_clock_01", Vector3(-24.4, 0, 2.4), 2.1, PI * 0.5, Vector3(0.6, 2.0, 0.6))
	_prop("vila/old_bed_frame", Vector3(-23.4, 0, -6.4), 0.9, PI * 0.5, Vector3(2.0, 0.6, 1.1))
	_bed(Vector3(-17, 0, -6.2), Vector2(1.1, 2.0), Color("#8a8478"))
	_prop("vila/vintage_suitcase", Vector3(-19, 0, -7.2), 0.45, 0.4)
	_sign(Vector3(-14.86, 2.75, -2), "PENSÃO", PI * 0.5, PAPER, 0.0055, Vector2(2.2, 0.55))
	_debris(Rect2(-24, -7, 8, 10), 0.04, 14, 11)


func _store() -> void:
	_shelves(Vector3(-24.6, 0, 11), 2.4, PI * 0.5, 21)
	_shelves(Vector3(-24.6, 0, 15), 2.4, PI * 0.5, 22)
	_box(Vector3(-19, 0.52, 13), Vector3(0.7, 1.04, 2.4), WOOD_DARK, true, "wood")
	for i in range(6):
		_prop("wooden_crate_02", Vector3(-23 + (i % 3) * 0.8, 0.5 * (i / 3), 17), 0.5, 0.2 * i)
	_sign(Vector3(-15.86, 2.75, 13), "ARMAZÉM", PI * 0.5, PAPER, 0.0055, Vector2(2.4, 0.55))
	_prop("vila/rusted_spade_01", Vector3(-15.75, 0, 10.4), 1.2, PI * 0.5)


func _parish() -> void:
	_bed(Vector3(-22, 0, -14), Vector2(1.1, 2.0), Color("#a7a294"))
	_desk(Vector3(-18, 0, -14.6), Vector2(1.0, 0.7))
	_prop("vila/vintage_oil_lamp", Vector3(-18, 0.85, -14.6), 0.4)
	_picture(Vector3(-23.86, 1.6, -12), PI * 0.5, Vector2(0.5, 0.7), 0.04)


func _church() -> void:
	# Altar, velas, bancos e a torre do sino.
	_box(Vector3(-23, 0.5, -24.5), Vector3(0.9, 1.0, 2.4), Color("#c8c0ac"), true, "vila_whitewash")
	_box(Vector3(-23, 1.02, -24.5), Vector3(1.0, 0.05, 2.5), Color("#8a3a30"))
	for z: float in [-25.5, -23.5]:
		_tube_part(Vector3(-23, 1.2, z), 0.035, 0.32, _flat(Color("#ddd3b8"), 0.6))
		_ball_part(Vector3(-23, 1.39, z), 0.025, _flat(Color("#ffc272"), 0.4, 0.0, 3.5))
	_box(Vector3(-24.7, 2.7, -24.5), Vector3(0.08, 1.9, 0.14), WOOD_DARK, false, "wood")
	_box(Vector3(-24.7, 3.15, -24.5), Vector3(0.08, 0.14, 1.1), WOOD_DARK, false, "wood")
	for row in range(3):
		for z: float in [-27.6, -21.4]:
			var x := -20.5 + row * 1.8
			_box(Vector3(x, 0.45, z), Vector3(0.45, 0.09, 3.0), WOOD_MID, true, "wood")
			_box(Vector3(x + 0.24, 0.8, z), Vector3(0.07, 0.6, 3.0), WOOD_DARK, false, "wood")
	var tower := Vector3(-15.6, 0, -32.4)
	_box(tower + Vector3.UP * 4.0, Vector3(2.6, 8.0, 2.6), Color("#cbc4b2"), true, "vila_whitewash")
	_box(tower + Vector3.UP * 8.6, Vector3(2.9, 0.2, 2.9), Color("#8a6e62"), false, "vila_tiles")
	for side: float in [-1.0, 1.0]:
		_box(tower + Vector3(side * 1.31, 6.9, 0), Vector3(0.02, 1.2, 0.9), Color("#05070a"))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.0
	cap.bottom_radius = 2.1
	cap.height = 2.4
	cap.radial_segments = 4
	_mesh(cap, tower + Vector3.UP * 9.9, Color("#7a5a4c"), "vila_tiles").rotation.y = PI * 0.25
	_box(tower + Vector3.UP * 11.5, Vector3(0.07, 0.9, 0.07), IRON)
	_box(tower + Vector3.UP * 11.65, Vector3(0.45, 0.07, 0.07), IRON)


func _tower() -> void:
	_desk(Vector3(-25, 0, -41.8), Vector2(2.0, 0.8))
	_prop("vila/vintage_radio_transceiver", Vector3(-25.6, 0.85, -41.9), 0.4)
	_chair(Vector3(-25, 0, -40.8), PI)
	_shelves(Vector3(-27.4, 0, -38), 1.8, PI * 0.5, 41)
	_prop("vila/wooden_ladder", Vector3(-20.6, 0, -43.4), 2.4, 0.3)
	# Mastro da antena, estaiado, que se vê de toda a vila.
	var mast := Vector3(-31, 0, -40)
	var steel := _flat(IRON, 0.45, 0.8)
	for leg: Vector3 in [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0, 0, 0.6)]:
		_rod(mast + leg, mast + Vector3.UP * 16.0 + leg * 0.2, 0.045, steel)
	for level in range(1, 9):
		var y := level * 1.9
		var spread := 0.5 - level * 0.035
		_rod(mast + Vector3(-spread, y, -spread), mast + Vector3(spread, y, -spread), 0.02, steel)
		_rod(mast + Vector3(spread, y, -spread), mast + Vector3(0, y, spread), 0.02, steel)
		_rod(mast + Vector3(0, y, spread), mast + Vector3(-spread, y, -spread), 0.02, steel)
	for guy: Vector3 in [Vector3(-7, 0, -5), Vector3(6, 0, -5), Vector3(0, 0, 8)]:
		_rod(mast + Vector3.UP * 13.0, mast + guy, 0.01, steel)
	_ball_part(mast + Vector3.UP * 16.2, 0.12, _flat(Color("#c0281c"), 0.4, 0.0, 3.0))
	_wall_collision(mast + Vector3.UP, Vector3(1.2, 2.0, 1.2))


func _cooperative() -> void:
	_desk(Vector3(19, 0, -10), Vector2(1.6, 0.9))
	_desk(Vector3(22, 0, -1), Vector2(1.6, 1.0))
	_desk(Vector3(24.5, 0, -12), Vector2(1.4, 0.9))
	_chair(Vector3(24.5, 0, -11), PI)
	_chair(Vector3(19, 0, -8.9), PI)
	for i in range(14):
		var at := Vector3(17.2 + (i % 4) * 0.75, 0.16 + 0.3 * (i / 8), 0.6 - (i / 4 % 2) * 0.7)
		var sack := _ball_part(at, 0.34, _material(Color("#a08a62"), "vila_burlap"))
		sack.scale = Vector3(1.0, 0.6, 0.85)
	_shelves(Vector3(24, 0, 1.5), 2.6, PI, 31, true)
	_prop("vila/standing_chalkboard_01", Vector3(16.6, 0, -12.6), 1.6, PI * 0.35)
	_sign(Vector3(14.86, 3.1, -6), "COOPERATIVA DE RESTOLHO", -PI * 0.5, PAPER, 0.0048, Vector2(5.0, 0.6))
	_picture(Vector3(26.86, 1.9, -9), -PI * 0.5, Vector2(0.55, 0.75))


func _post_office() -> void:
	_desk(Vector3(20, 0, 9), Vector2(1.0, 2.2))
	_shelves(Vector3(22.6, 0, 7), 2.0, -PI * 0.5, 51, true)
	_chair(Vector3(21, 0, 9), -PI * 0.5)
	_sign(Vector3(14.86, 2.75, 9), "CORREIO", -PI * 0.5, PAPER, 0.0055, Vector2(2.2, 0.55))


func _seamstress() -> void:
	_prop("vila/spinning_wheel_01", Vector3(22.2, 0, -28.2), 1.2, 0.6, Vector3(0.9, 1.0, 0.6))
	_desk(Vector3(20, 0, -27), Vector2(1.8, 0.9))
	_chair(Vector3(20, 0, -26), PI)
	# O cabide com o sexto casaco, já cortado.
	var rack := Vector3(22.8, 0, -23)
	_rod(rack + Vector3(0, 0, -1.6), rack + Vector3(0, 1.8, -1.6), 0.03, _flat(WOOD_DARK, 0.8))
	_rod(rack + Vector3(0, 0, 1.0), rack + Vector3(0, 1.8, 1.0), 0.03, _flat(WOOD_DARK, 0.8))
	_rod(rack + Vector3(0, 1.8, -1.6), rack + Vector3(0, 1.8, 1.0), 0.02, _flat(IRON, 0.5, 0.7))
	var coat := _material(Color("#4a4034"), "vila_burlap")
	_part(rack + Vector3(0, 1.25, -0.3), Vector3(0.12, 0.95, 0.55), coat)
	for side: float in [-0.36, 0.36]:
		_part(rack + Vector3(0, 1.38, -0.3 + side), Vector3(0.09, 0.62, 0.13), coat)
	_sign(Vector3(14.86, 2.75, -25.5), "COSTURAS", -PI * 0.5, PAPER, 0.005, Vector2(2.0, 0.5))


func _school() -> void:
	for row in range(3):
		for col in range(3):
			var at := Vector3(17.6 + row * 2.0, 0, -42.6 + col * 2.6)
			if _prop("vila/SchoolDesk_01", at, 0.75, -PI * 0.5, Vector3(0.6, 0.75, 0.9)) == null:
				_desk(at, Vector2(0.6, 0.9), 0.72)
	_prop("vila/standing_chalkboard_01", Vector3(24.6, 0, -43.4), 1.8, -PI * 0.4)
	_sign(Vector3(14.86, 2.8, -39.5), "ESCOLA RURAL", -PI * 0.5, PAPER, 0.0048, Vector2(2.8, 0.55))


## Um poste de espantalho: estaca, travessa e um fardo aos pés.
func _post(at: Vector3, yaw := 0.0) -> void:
	_box(at + Vector3(0, 1.2, 0.12), Vector3(0.13, 2.4, 0.13), WOOD_DARK, false, "wood")
	var bar := _box(at + Vector3(0, 1.82, 0.12), Vector3(1.6, 0.08, 0.08), WOOD_DARK, false, "wood")
	bar.rotation.y = yaw
	_wall_collision(at + Vector3(0, 1.0, 0.12), Vector3(0.16, 2.0, 0.16))


func _posts() -> void:
	_post(EMPTY_POST)
	for home in HOMES:
		_post(home)
		_hay(home + Vector3(0.6, 0.22, 0.3), 0.5)
	_post(ALLY_HOME)
	for at in BIND_POSTS:
		_post(at)
		for i in range(10):
			var angle := i * TAU / 10.0
			_ball_part(at + Vector3(cos(angle) * 0.9, 0.04, sin(angle) * 0.9), 0.09, _flat(Color("#6a645a"), 0.95))


## O pomar morto: fileiras de troncos secos e a figueira, a única viva.
func _orchard() -> void:
	var dead := _material(Color("#5a5048"), "vila_figbark")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for x in range(-24, 25, 6):
		for z in range(-95, -76, 6):
			var at := Vector3(x + rng.randf_range(-1.2, 1.2), 0, z + rng.randf_range(-1.0, 1.0))
			if absf(at.x) < 9.0 and at.z < -80.0:
				continue
			_limb(self, at, Vector3(rng.randf_range(-0.15, 0.15), 1, rng.randf_range(-0.15, 0.15)),
				rng.randf_range(1.2, 1.9), 0.17, 3, dead, rng)
			_wall_collision(at + Vector3.UP, Vector3(0.3, 2.0, 0.3))
	# Portão e cerca de estacas.
	for x in range(-30, 31, 2):
		if absi(x) > 3:
			_box(Vector3(x, 0.55, -75.5), Vector3(0.12, 1.1, 0.12), WOOD_DARK, false, "wood")
			_box(Vector3(x + signi(x), 0.85, -75.5), Vector3(2.0, 0.08, 0.05), WOOD_DARK, false, "wood")
	for side: float in [-1.0, 1.0]:
		_wall_collision(Vector3(side * 17.5, 0.9, -75.5), Vector3(28, 1.8, 0.2))
	_sign(Vector3(4.4, 1.3, -75.3), "RESERVA DA PRESIDÊNCIA", 0.0, PAPER, 0.0032, Vector2(2.4, 0.4))
	fig = Node3D.new()
	fig.name = "Figueira"
	fig.position = FIG_AT
	add_child(fig)
	var bark := _material(Color("#776a5c"), "vila_figbark")
	# Vários troncos torcidos num só, como figueira velha.
	for i in range(7):
		var angle := i * TAU / 7.0
		var from := Vector3(cos(angle) * 1.1, 0, sin(angle) * 0.9)
		var waist := Vector3(cos(angle + 0.9) * 0.45, 2.0, sin(angle + 0.9) * 0.4)
		_segment(fig, from, waist, 0.42, 0.3, bark)
		_segment(fig, waist, Vector3(cos(angle + 1.8) * 0.8, 3.6, sin(angle + 1.8) * 0.7), 0.3, 0.2, bark)
		_limb(fig, Vector3(cos(angle + 1.8) * 0.8, 3.6, sin(angle + 1.8) * 0.7),
			Vector3(cos(angle + 1.8), 0.75, sin(angle + 1.8)).normalized(), 2.3, 0.2, 4, bark, rng)
	var trunk := CylinderShape3D.new()
	trunk.radius = 1.3
	trunk.height = 4.0
	_shape_collision(self, FIG_AT + Vector3.UP * 2.0, trunk)
	# Figos escuros, úmidos, onde não devia haver fruto nenhum.
	var fruit := _flat(Color("#3c0f18"), 0.22, 0.0, 0.0)
	for i in range(120):
		var angle := rng.randf() * TAU
		var reach := rng.randf_range(1.0, 4.4)
		var ball := SphereMesh.new()
		ball.radius = rng.randf_range(0.05, 0.1)
		ball.height = ball.radius * 2.6
		var node := MeshInstance3D.new()
		node.mesh = ball
		node.material_override = fruit
		node.position = Vector3(cos(angle) * reach, rng.randf_range(2.8, 5.2), sin(angle) * reach)
		fig.add_child(node)
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.05, 0.035, 0.02, 0.85)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.08
	wet.metallic = 0.3
	for i in range(ROOTS.size()):
		var at := ROOTS[i]
		var start := FIG_AT + (at - FIG_AT).limit_length(1.0) + Vector3.UP * 0.5
		var knee := start.lerp(at, 0.55) + Vector3.UP * 0.1
		_segment(self, start, knee, 0.3, 0.2, bark)
		_segment(self, knee, at + Vector3.UP * 0.06, 0.2, 0.09, bark)
		_prop("vila/single_root", at + Vector3(0, -0.02, 0), 0.42, atan2(at.x - FIG_AT.x, at.z - FIG_AT.z))
		var pool := CylinderMesh.new()
		pool.top_radius = 0.75
		pool.bottom_radius = 0.75
		pool.height = 0.012
		var puddle := MeshInstance3D.new()
		puddle.mesh = pool
		puddle.material_override = wet
		puddle.position = at + Vector3.UP * 0.02
		puddle.visible = false
		puddle.name = "Wet%d" % i
		add_child(puddle)
		root_wet.append(puddle)
		var flames := fire(1.0)
		flames.position = at
		flames.visible = false
		add_child(flames)
		root_fires.append(flames)
	tree_fire = fire(6.0)
	tree_fire.position = FIG_AT + Vector3.UP * 1.6
	tree_fire.visible = false
	add_child(tree_fire)
	var glow := OmniLight3D.new()
	glow.position = FIG_AT + Vector3(0, 2.6, 3.0)
	glow.light_color = Color("#8a3a48")
	glow.light_energy = 1.8
	glow.omni_range = 11.0
	add_child(glow)


## Chamas: brasas subindo, fumaça e uma luz que treme com elas.
func fire(size: float) -> Node3D:
	var root := Node3D.new()
	for layer: Array in [[Color(1.0, 0.5, 0.12, 0.85), 0.16, 0.9, 48, true], [Color(1.0, 0.85, 0.35, 0.9), 0.09, 0.6, 30, true],
			[Color(0.08, 0.07, 0.07, 0.35), 0.34, 2.4, 20, false]]:
		var particles := CPUParticles3D.new()
		particles.amount = layer[3]
		particles.lifetime = layer[2]
		particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		particles.emission_sphere_radius = 0.35 * size
		particles.direction = Vector3.UP
		particles.spread = 14.0
		particles.initial_velocity_min = 0.6 * size
		particles.initial_velocity_max = 1.4 * size
		particles.gravity = Vector3(0, 0.9, 0)
		particles.scale_amount_min = 0.5
		particles.scale_amount_max = 1.3
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.7))
		curve.add_point(Vector2(0.3, 1.0))
		curve.add_point(Vector2(1, 0.05))
		particles.scale_amount_curve = curve
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(layer[1]) * 2.0 * sqrt(size)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		if layer[4]:
			material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.albedo_color = layer[0]
		var dot := GradientTexture2D.new()
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(0.5, 0.0)
		var ramp := Gradient.new()
		ramp.set_color(0, Color.WHITE)
		ramp.set_color(1, Color(1, 1, 1, 0))
		dot.gradient = ramp
		material.albedo_texture = dot
		quad.material = material
		particles.mesh = quad
		root.add_child(particles)
	var light := OmniLight3D.new()
	light.position = Vector3.UP * 0.6 * size
	light.light_color = Color("#ff8a2c")
	light.light_energy = 2.4 * sqrt(size)
	light.omni_range = 5.0 * sqrt(size) + 2.0
	light.light_volumetric_fog_energy = 1.6
	root.add_child(light)
	return root


func _segment(parent: Node3D, from: Vector3, to: Vector3, base: float, tip: float, material: Material) -> void:
	var length := from.distance_to(to)
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = base
	cylinder.top_radius = tip
	cylinder.height = length * 1.06
	cylinder.radial_segments = 9
	cylinder.rings = 1
	var mesh := MeshInstance3D.new()
	mesh.mesh = cylinder
	mesh.material_override = material
	var up := (to - from) / length
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	mesh.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
	parent.add_child(mesh)


## Galho que se parte em dois, até `depth` vezes.
func _limb(parent: Node3D, from: Vector3, toward: Vector3, length: float, radius: float, depth: int, material: Material, rng: RandomNumberGenerator) -> void:
	var to := from + toward.normalized() * length
	_segment(parent, from, to, radius, radius * 0.6, material)
	if depth <= 1:
		return
	for i in range(2):
		var turned := (toward.normalized() + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.9, 0.9))).normalized()
		_limb(parent, to, turned, length * rng.randf_range(0.6, 0.8), radius * 0.6, depth - 1, material, rng)


## Papel (ou retrato) onde cada prova deve aparecer.
func _markers() -> void:
	clue_points = PROOF_SPOTS.duplicate()
	for index in range(PROOF_SPOTS.size()):
		var at := PROOF_SPOTS[index]
		var doc: Dictionary = Story.DOCUMENTS[index]
		var facing := _wall_yaw(at)
		if doc.has("photo"):
			_photo(at, facing, int(doc.photo))
		elif is_nan(facing):
			add_child(Evidence.ledger(at - Vector3.UP * 0.02, index % 2 == 0))
		else:
			var paper := _part(at, Vector3(0.26, 0.34, 0.008), _flat(PAPER.darkened(0.12), 0.95))
			paper.rotation = Vector3(0, facing, 0.06 * (index % 3 - 1))
			_ball_part(at + Vector3(sin(facing), 0, cos(facing)) * 0.008 + Vector3.UP * 0.14, 0.012, _flat(IRON, 0.4, 0.8))


## Para onde olha um papel pregado; NAN se ele está deitado numa mesa.
static func _wall_yaw(at: Vector3) -> float:
	if at.y < 1.15:
		return NAN
	if is_equal_approx(at.z, -12.9):
		return 0.0
	for x: float in [-13.82, -19.82, -15.82, -24.82]:
		if is_equal_approx(at.x, x):
			return PI * 0.5
	for x: float in [26.8, 25.82, 14.82]:
		if is_equal_approx(at.x, x):
			return -PI * 0.5
	return NAN


func _photo(at: Vector3, yaw: float, year: int) -> void:
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var frame := _part(at - forward * 0.015, Vector3(0.62, 0.46, 0.035), _material(WOOD_DARK, "wood"))
	frame.rotation.y = yaw
	var quad := QuadMesh.new()
	quad.size = Vector2(0.54, 0.38)
	var picture := MeshInstance3D.new()
	picture.mesh = quad
	var material := StandardMaterial3D.new()
	material.albedo_texture = _texture("res://assets/ui/vila_foto_%d.jpg" % year)
	material.albedo_color = Color.WHITE if material.albedo_texture != null else Color("#6b6255")
	material.roughness = 0.6
	picture.material_override = material
	picture.position = at + forward * 0.006
	picture.rotation.y = yaw
	picture.name = "Photo%d" % year
	add_child(picture)


func _figures() -> void:
	for id: String in NPC_SPOTS:
		var figure := Figures.build(id)
		figure.position = NPC_SPOTS[id][0]
		figure.rotation.y = NPC_SPOTS[id][1]
		add_child(figure)
		npcs[id] = figure


## Verdadeiro onde não deve nascer mato nem árvore.
func _occupied(x: float, z: float, margin: float) -> bool:
	var point := Vector2(x, z)
	if SQUARE.grow(margin + 0.5).has_point(point):
		return true
	for key: String in HOUSES:
		if (HOUSES[key][0] as Rect2).grow(margin + 1.2).has_point(point):
			return true
	if Rect2(-18, -35, 6, 6).grow(margin).has_point(point):
		return true
	if absf(x + 3.0) < 3.6 + margin and z > 6.0:
		return true
	# Trilhas.
	return (absf(x) < 2.0 + margin and z < -14.0 and z > -78.0) or (absf(z + 61.0) < 1.6 + margin and absf(x) < 34.0) \
		or (absf(x - 13.6) < 1.5 + margin and z < 6.0 and z > -48.0) or (absf(x + 14.0) < 1.3 + margin and z < -1.0 and z > -37.0) \
		or (absf(z + 40.0) < 1.4 + margin and x < 1.0 and x > -27.0)


func _tuft_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in range(14):
		var yaw := rng.randf() * TAU
		var side := Vector3(cos(yaw), 0, sin(yaw)) * 0.015
		var base := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
		var tip := base + Vector3(rng.randf_range(-0.14, 0.14), rng.randf_range(0.18, 0.42), rng.randf_range(-0.14, 0.14))
		for vertex: Vector3 in [base - side, base + side, tip]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	return surface.commit()


## Espalha `mesh` em blocos, para o que está longe não ser desenhado.
func _blocks(mesh: Mesh, poses: Array, material: Material, far: float, near := 0.0) -> void:
	var blocks := {}
	for pose: Transform3D in poses:
		var key := Vector2i(floori(pose.origin.x / 14.0), floori(pose.origin.z / 14.0))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(pose)
	for key: Vector2i in blocks:
		var center := Vector3((key.x + 0.5) * 14.0, 0, (key.y + 0.5) * 14.0)
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = blocks[key].size()
		for i in range(instances.instance_count):
			var pose: Transform3D = blocks[key][i]
			pose.origin -= center
			instances.set_instance_transform(i, pose)
		var node := MultiMeshInstance3D.new()
		node.multimesh = instances
		node.material_override = material
		node.position = center
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_begin = near
		node.visibility_range_end = far
		add_child(node)


func _vegetation() -> void:
	var blades := StandardMaterial3D.new()
	blades.albedo_color = Color("#57532f")
	blades.roughness = 0.95
	blades.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var poses: Array = []
	while poses.size() < 9000:
		var x := rng.randf_range(-42, 42)
		var z := rng.randf_range(-99, 70)
		if _occupied(x, z, 0.0):
			continue
		var scale := rng.randf_range(0.6, 1.5)
		poses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), Vector3(x, 0, z)))
	_blocks(_tuft_mesh(), poses, blades, 40.0)
	var planted := 0
	while planted < 130:
		var x := rng.randf_range(-38, 38)
		var z := rng.randf_range(-96, 36)
		if _occupied(x, z, 0.6) or z < -44.0 and z > -75.0:
			continue
		var asset: String = ["shrub_04", "weed_plant_02", "dry_branches_medium_01", "rock_09"][planted % 4]
		var height: float = [0.8, 0.5, 0.3, 0.4][planted % 4]
		var plant := _prop(asset, Vector3(x, 0, z), height * rng.randf_range(0.7, 1.4), rng.randf() * TAU)
		if plant != null:
			for mesh: MeshInstance3D in plant.find_children("*", "MeshInstance3D", true, false):
				mesh.visibility_range_end = 30.0
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		planted += 1


## Um pé de milho seco: colmo com nós, folhas em arco dobradas na nervura,
## espigas na palha e pendão. `detail` é o número de trechos por folha.
static func corn_mesh(seed_value: int, detail := 6) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tall := rng.randf_range(2.0, 2.4)
	var quad := func(points: Array, uvs: Array, color: Color) -> void:
		var normal: Vector3 = ((points[1] - points[0]) as Vector3).cross(points[2] - points[0]).normalized()
		for i: int in [0, 1, 2, 0, 2, 3]:
			surface.set_color(color)
			surface.set_normal(normal)
			surface.set_uv(uvs[i])
			surface.add_vertex(points[i])
	var plain := [Vector2(0.2, 0), Vector2(0.3, 0), Vector2(0.3, 1), Vector2(0.2, 1)]
	var sides := 5 if detail > 2 else 3
	var stem := Color("#8d8250")
	for k in range(sides):
		var a := Vector3(cos(k * TAU / sides), 0, sin(k * TAU / sides))
		var b := Vector3(cos((k + 1) * TAU / sides), 0, sin((k + 1) * TAU / sides))
		quad.call([a * 0.022, b * 0.022, b * 0.008 + Vector3.UP * tall, a * 0.008 + Vector3.UP * tall], plain, stem.darkened(0.08 * (k % 2)))
	var leaves := 10 if detail > 2 else 6
	for i in range(leaves):
		var base := Vector3.UP * (0.2 + i * (tall - 0.45) / leaves)
		var yaw := i * 2.4 + rng.randf_range(-0.4, 0.4)
		var out := Vector3(cos(yaw), 0, sin(yaw))
		var across := out.cross(Vector3.UP)
		var reach := rng.randf_range(0.45, 0.75)
		var rise := rng.randf_range(0.3, 0.55)
		var droop := rng.randf_range(0.45, 0.85)
		var twist := rng.randf_range(-0.7, 0.7)
		var width := rng.randf_range(0.045, 0.065) * (1.0 if detail > 2 else 1.3)
		var tone := Color("#77733e").lerp(Color("#a58c55"), rng.randf())
		# Meio, borda esquerda e borda direita de cada corte.
		var previous: Array = []
		for step in range(detail + 1):
			var t := float(step) / detail
			var spine := base + out * reach * t + Vector3.UP * (rise * t - droop * t * t)
			var half := width * sin(PI * clampf(t * 0.86 + 0.07, 0.0, 1.0))
			var side := across.rotated(out, twist * t) * half
			var lift := Vector3.UP * (half * 0.55 + sin(t * 17.0 + i) * 0.006)
			var cut := [spine, spine - side + lift, spine + side + lift]
			if step > 0:
				var from := float(step - 1) / detail
				for edge: int in [1, 2]:
					var u := 0.0 if edge == 1 else 1.0
					quad.call([previous[edge], previous[0], cut[0], cut[edge]],
						[Vector2(u, from), Vector2(0.5, from), Vector2(0.5, t), Vector2(u, t)], tone.darkened(0.14 * t))
			previous = cut
	for i in range(2):
		var at := Vector3.UP * (1.0 + i * 0.34)
		var lean := Vector3(cos(i * 3.0), 1.5, sin(i * 3.0)).normalized()
		var first := lean.cross(Vector3.BACK).normalized()
		var second := lean.cross(first).normalized()
		var rings := [[0.0, 0.012], [0.09, 0.045], [0.2, 0.036], [0.3, 0.004]] if detail > 2 else [[0.0, 0.02], [0.14, 0.045], [0.3, 0.004]]
		for r in range(rings.size() - 1):
			for k in range(sides):
				var points: Array = []
				for corner: Array in [[r, k], [r, k + 1], [r + 1, k + 1], [r + 1, k]]:
					var angle: float = corner[1] * TAU / sides
					var ring: Array = rings[corner[0]]
					points.append(at + lean * float(ring[0]) + (first * cos(angle) + second * sin(angle)) * float(ring[1]))
				quad.call(points, plain, Color("#b8a060").darkened(0.1 * (k % 2)))
	for i in range(6):
		var out := Vector3(cos(i * 1.05), 2.2, sin(i * 1.05)).normalized() * rng.randf_range(0.18, 0.32)
		var side := out.cross(Vector3.UP).normalized() * 0.006
		var top := Vector3.UP * tall
		quad.call([top - side, top + side, top + out + side * 0.3, top + out - side * 0.3], plain, Color("#b59c68"))
	surface.generate_tangents()
	return surface.commit()


## Nervura central clara, nervuras paralelas e manchas de folha seca.
static func vein_texture() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 8
	noise.frequency = 0.05
	var image := Image.create(64, 256, false, Image.FORMAT_RGB8)
	for y in range(256):
		for x in range(64):
			var u := x / 63.0
			var value := 0.82 + 0.12 * sin(u * 58.0) + noise.get_noise_2d(x * 3.0, y * 0.7) * 0.35
			if absf(u - 0.5) < 0.035:
				value = 1.35
			var spot := noise.get_noise_2d(x * 4.0 + 300.0, y * 2.5)
			var tone := Color(value, value, value) * 0.7
			if spot > 0.28:
				tone = tone.lerp(Color(0.42, 0.27, 0.14), (spot - 0.28) * 2.4)
			image.set_pixel(x, y, tone.clamp())
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _corn() -> void:
	var shader := Shader.new()
	shader.code = CORN_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"veins", vein_texture())
	var rng := RandomNumberGenerator.new()
	rng.seed = 4111
	var batches: Array[Array] = [[], [], []]
	# Plantio em linhas, com falhas.
	var areas: Array[Rect2] = [
		Rect2(-40, -75, 80, 27), Rect2(-46, -47, 16, 90), Rect2(30, -47, 16, 90), Rect2(-30, 24, 23, 40), Rect2(2, 24, 28, 40),
	]
	var count := 0
	for area in areas:
		var x := area.position.x
		while x < area.end.x:
			var z := area.position.y
			while z < area.end.y:
				var at := Vector3(x + rng.randf_range(-0.14, 0.14), 0, z + rng.randf_range(-0.2, 0.2))
				z += 0.62
				if _occupied(at.x, at.z, 0.15) or rng.randf() < 0.07 or _cleared(at):
					continue
				var scale := rng.randf_range(0.82, 1.15)
				batches[count % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), at))
				count += 1
			x += 1.05
	# Perto, a folha inteira; longe, o mesmo pé com poucos cortes.
	for i in range(3):
		_blocks(corn_mesh(90 + i), batches[i], material, NEAR_CORN)
		_blocks(corn_mesh(90 + i, 2), batches[i], material, 46.0, NEAR_CORN)


## Clareiras em volta dos postes.
static func _cleared(at: Vector3) -> bool:
	for spot: Vector3 in HOMES + BIND_POSTS + [ALLY_HOME]:
		if Vector2(at.x - spot.x, at.z - spot.z).length() < 1.9:
			return true
	return false


func _forest() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 7070
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	var bark := _material(Color("#4f4540"), "bark")
	var meshes: Array[ArrayMesh] = []
	for kind in range(6):
		meshes.append(builder._tree(bark, needles, kind, true))
	builder.free()
	var batches := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 177
	var planted := 0
	while planted < 620:
		var x := rng.randf_range(-74, 74)
		var z := rng.randf_range(-130, 90)
		# Só em volta do milharal e da vila.
		if absf(x) < 47.0 and z > -101.0 and z < 66.0 or absf(x + 3.0) < 9.0 and z > 0.0:
			continue
		var key := Vector3i(planted % 6, floori(x / 40.0), floori(z / 40.0))
		if not batches.has(key):
			batches[key] = []
		var height := rng.randf_range(9.0, 16.0)
		batches[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * height), Vector3(x, 0, z)))
		planted += 1
	for key: Vector3i in batches:
		_scatter(meshes[key.x], batches[key], null)


func _ridges() -> void:
	var soil := _material(Color("#2a332e"), "forest_floor")
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	for i in range(60):
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(78, 90), 0, 100.0 - (i / 2) * 8.0)
		_mound(at, rng.randf_range(12, 18), rng.randf_range(10, 20), soil)
	for i in range(11):
		for z: float in [-145.0, 112.0]:
			_mound(Vector3(-75 + i * 15, 0, z), 15.0, rng.randf_range(10, 20), soil)


func _bounds() -> void:
	var center := LIMITS.get_center()
	for x: float in [LIMITS.position.x - 0.5, LIMITS.end.x + 0.5]:
		_wall_collision(Vector3(x, 3, center.y), Vector3(1, 8, LIMITS.size.y))
	for z: float in [LIMITS.position.y - 0.5, LIMITS.end.y + 0.5]:
		_wall_collision(Vector3(center.x, 3, z), Vector3(LIMITS.size.x, 8, 1))


## Junta as peças estáticas do mesmo material, por quadra: a mesma cena com uma
## fração das chamadas de desenho.
func _bake() -> void:
	const CELL := 10.0
	var groups := {}
	for child in get_children():
		var piece := child as MeshInstance3D
		if piece == null or piece.material_override == null or piece.mesh == null:
			continue
		var name_start := String(piece.name)
		if name_start.begins_with("Ground") or name_start.begins_with("Wet") or name_start.begins_with("Photo"):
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
			for body in piece.get_children():
				body.reparent(self)
			remove_child(piece)
			piece.free()
