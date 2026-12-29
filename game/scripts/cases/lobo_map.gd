## Barro Preto (Caso 6): estrada, rua de oito casas, igreja do cerco, curtume da
## caçada, cabana do Jonas, mata em volta e a lua que marca a hora.
## Roteiro em docs/casos/CASO_6_LOBISOMEM.md. Norte é -z; o piso é plano.
extends "res://scripts/cases/remanso_kit.gd"

const Figures := preload("res://scripts/creatures/curtume_figures.gd")
const Story := preload("res://scripts/cases/lobo_story.gd")

const LIMITS := Rect2(-82, -188, 164, 216)
## Trilhas na mata (x, z): à cabana do Jonas, ao toco do norte e à clareira do poente.
const TRAILS: Array = [
	[Vector2(8, -50), Vector2(21, -57), Vector2(28, -72), Vector2(34, -84), Vector2(42, -91), Vector2(44, -92)],
	[Vector2(9, -52), Vector2(12, -66), Vector2(11, -82), Vector2(4, -96), Vector2(3, -112), Vector2(10, -132), Vector2(8, -150), Vector2(-6, -164)],
	[Vector2(-30, -76), Vector2(-40, -88), Vector2(-52, -94), Vector2(-58, -110), Vector2(-46, -128), Vector2(-24, -146), Vector2(-6, -164)],
	[Vector2(28, -72), Vector2(20, -92), Vector2(3, -112)],
]
const TRAIL_HALF := 1.6
## Riacho que corta a mata (z) e onde as trilhas o cruzam (x).
const STREAM_Z := -104.0
const CROSSINGS: Array[float] = [3.2, -55.6]
const STREET_HALF := 4.0
## Casas dos oito: centro (x, z). A porta fica sempre virada para a rua.
const HOUSES := {
	"benta": Vector2(-10.5, -2), "davi": Vector2(-10.5, -15), "rosa": Vector2(-10.5, -28), "tiao": Vector2(-10.5, -41),
	"celia": Vector2(10.5, -2), "otto": Vector2(10.5, -15), "inacio": Vector2(10.5, -28), "nena": Vector2(10.5, -41),
}
const HOUSE_SIZE := Vector2(7, 8)
const HOUSE_TONES := {
	"benta": Color("#b8ae9c"), "davi": Color("#98a29c"), "rosa": Color("#c0ab8c"), "tiao": Color("#b0968a"),
	"celia": Color("#aeb2aa"), "otto": Color("#a08c76"), "inacio": Color("#c4beae"), "nena": Color("#9ca8a8"),
}
const CHURCH := Rect2(-7, -68, 14, 14)
## Aberturas do cerco (porta, janela oeste, janela leste): por onde a fera força,
## o lado de dentro, e o giro da parede.
const OPENINGS: Array = [
	{"name": "porta", "at": Vector3(0, 0, -54), "outside": Vector3(0, 0, -52.6), "yaw": 0.0},
	{"name": "janela do poente", "at": Vector3(-7, 0, -61), "outside": Vector3(-8.4, 0, -61), "yaw": -PI * 0.5},
	{"name": "janela do nascente", "at": Vector3(7, 0, -61), "outside": Vector3(8.4, 0, -61), "yaw": PI * 0.5},
]
## Cantos por onde a fera contorna a igreja.
const CORNERS: Array[Vector3] = [Vector3(-8.6, 0, -52.4), Vector3(8.6, 0, -52.4)]
const BELL_AT := Vector3(3.4, 1.5, -52.4)
## Pátio do curtume: onde a caçada acontece.
const YARD := Rect2(-32, -76, 21, 22)
const FORGE_AT := Vector3(-28.6, 1.05, -72.4)
const CABIN := Rect2(44, -96, 7, 8)

## Na ordem de Story.documents.
const PROOF_SPOTS: Array[Vector3] = [
	Vector3(0.9, 1.15, -66.4), Vector3(48.4, 0.87, -94.6), Vector3(-20, 1.1, -54.45),
	Vector3(-9.2, 1.15, -28.6), Vector3(10.6, 0.66, -132), Vector3(-5.2, 0.92, -66.2),
	# Pistas falsas e objetos sem relação.
	Vector3(49.6, 0.75, -89.6), Vector3(18.4, 0.55, -34.6), Vector3(50.75, 1.5, -93),
	Vector3(-12.4, 0.86, -4.2), Vector3(-13.82, 1.55, -15), Vector3(11.0, 0.86, -3.4),
	Vector3(6.2, 0.56, -6.4), Vector3(12.6, 0.86, -16.6), Vector3(15.6, 1.35, -43),
]
## Peças de prata: castiçal na igreja, colher na casa da parteira, medalha na cabana.
const SILVER_SPOTS: Array[Vector3] = [Vector3(-1.1, 1.22, -66.4), Vector3(-12.4, 0.9, -0.2), Vector3(49.9, 1.05, -94.9)]
const SILVER_NAMES := ["o castiçal de prata", "a colher de batismo", "a medalha do caçador"]
const NPC_SPOTS := {
	"benta": [Vector3(-12.0, 0.05, -2.6), -PI * 0.5], "davi": [Vector3(-12.0, 0.05, -15.6), -PI * 0.5],
	"rosa": [Vector3(-10.4, 0.05, -28.0), -PI * 0.5], "tiao": [Vector3(-12.0, 0.05, -41.0), -PI * 0.5],
	"celia": [Vector3(12.0, 0.05, -1.2), PI * 0.5], "otto": [Vector3(12.0, 0.05, -14.4), PI * 0.5],
	"inacio": [Vector3(12.0, 0.05, -28.0), PI * 0.5], "nena": [Vector3(12.0, 0.05, -41.0), PI * 0.5],
	"jonas": [Vector3(47.0, 0.05, -91.4), PI * 0.5],
	"zulmira": [Vector3(-4.2, 0.05, -58.4), PI * 1.15], "pedrinho": [Vector3(-3.0, 0.05, -59.4), PI],
	"cecilia": [Vector3(3.0, 0.05, -59.0), PI], "nicanor": [Vector3(4.8, 0.05, -56.6), PI * 0.8],
}
const REFUGEES: Array[String] = ["zulmira", "pedrinho", "cecilia", "nicanor"]

var npcs: Dictionary = {}
var silver_nodes: Array[Node3D] = []
## Manchas que só aparecem sob a lanterna UV: {node, at}.
var uv_traces: Array[Dictionary] = []
var _boards: Array = []
var _chalk: Array[Node3D] = []
var _moon: MeshInstance3D
var _mist: CPUParticles3D
var _moonlight: DirectionalLight3D


func _ready() -> void:
	_build_sky()
	_environment.ambient_light_color = Color("#6f819c")
	_environment.ambient_light_energy = 0.6
	_environment.fog_light_color = Color("#3d4856")
	_environment.fog_depth_begin = 7.0
	_environment.fog_depth_end = 56.0
	for child in get_children():
		if child is DirectionalLight3D:
			_moonlight = child
	_build_moon()
	_ground()
	_car()
	_road()
	for owner_id: String in HOUSES:
		_house(owner_id)
	_interiors()
	_church()
	_tannery()
	_hunter_cabin()
	_outskirts()
	_dressing()
	_stream()
	_landmarks()
	_markers()
	_silver()
	_traces()
	_figures()
	_vegetation()
	_forest()
	_ridges()
	_bounds()
	_wind()
	_night_sounds()
	_bake()
	Weather.mist(self, Rect2(-24, -68, 48, 110), 18, Weather.flat, Color("#44505e"), 91)


## A névoa rasteira anda com quem joga.
func follow(eye: Vector3) -> void:
	if _mist != null:
		_mist.position = Vector3(eye.x, 0.35, eye.z)


func _night_sounds() -> void:
	_mist = CPUParticles3D.new()
	_mist.name = "Mist"
	_mist.amount = 90
	_mist.lifetime = 14.0
	_mist.preprocess = 14.0
	_mist.local_coords = false
	_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_mist.emission_box_extents = Vector3(18, 0.15, 18)
	_mist.direction = Vector3(1, 0, 0.3)
	_mist.spread = 20.0
	_mist.gravity = Vector3.ZERO
	_mist.initial_velocity_min = 0.08
	_mist.initial_velocity_max = 0.25
	_mist.scale_amount_min = 0.7
	_mist.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_mist.color_ramp = fade
	_mist.mesh = Atmosphere._soft_card(Vector2(5.0, 1.1), Color("#8d9bab"), 0.1)
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)
	# Coruja na mata e madeira rangendo onde há coisa pendurada.
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	for entry: Array in [["owl", -9.0, 60.0, Vector3(20, 7, -80), 19.0], ["owl", -10.0, 60.0, Vector3(-40, 7, -120), 31.0],
			["creak", -8.0, 20.0, Vector3(7.5, 2.6, -88), 9.0], ["creak", -10.0, 18.0, Vector3(3.4, 2.3, -52.4), 23.0],
			["creak", -10.0, 18.0, Vector3(-45, 2.0, -96), 13.0]]:
		var voice := CaseAudio.spatial(self, CaseAudio.clip("res://assets/audio/%s.ogg" % entry[0]), entry[1], entry[2], entry[3], &"Ambience")
		var clock := Timer.new()
		clock.wait_time = entry[4] * rng.randf_range(0.8, 1.2)
		clock.autostart = true
		add_child(clock)
		if voice.stream != null:
			clock.timeout.connect(voice.play)


# --- céu ---

func _build_moon() -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 3.6
	sphere.height = 7.2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#e9e6d2")
	material.disable_fog = true
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.02
	var craters := NoiseTexture2D.new()
	craters.noise = noise
	craters.seamless = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#9a988c"))
	ramp.set_color(1, Color("#ffffff"))
	craters.color_ramp = ramp
	material.albedo_texture = craters
	_moon = MeshInstance3D.new()
	_moon.name = "Moon"
	_moon.mesh = sphere
	_moon.material_override = material
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_moon)
	set_moon(0.0, 0.0)


## `rise` de 0 (nascendo) a 1 (no alto); `fall` de 0 (no alto) a 1 (amanhecer).
func set_moon(rise: float, fall: float) -> void:
	var height := lerpf(deg_to_rad(9), deg_to_rad(44), rise) if fall <= 0.0 else lerpf(deg_to_rad(44), deg_to_rad(4), fall)
	var side := lerpf(deg_to_rad(55), 0.0, rise) if fall <= 0.0 else lerpf(0.0, deg_to_rad(-60), fall)
	_moon.position = Vector3(sin(side) * cos(height), sin(height), -cos(side) * cos(height)) * 110.0 + Vector3(0, 0, -20)
	# O céu clareia no terço final.
	var dawn := clampf((fall - 0.65) / 0.35, 0.0, 1.0)
	_environment.fog_light_color = Color("#3d4856").lerp(Color("#8a7a78"), dawn)
	_environment.ambient_light_energy = 0.6 + 0.5 * dawn
	if _moonlight != null:
		_moonlight.light_energy = 0.32 + 0.2 * rise


# --- terreno ---

func _ground() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(200, 1, 260)
	_shape_collision(self, Vector3(0, -0.5, -70), shape)
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 330)
	var ground := _mesh(plane, Vector3(0, 0, -70), Color("#8a8a7a"), "leaf_ground")
	ground.name = "Ground"
	_box(Vector3(0, 0.005, -21), Vector3(STREET_HALF * 2.0, 0.01, 62), Color("#8d8074"), false, "mud_leaves")
	_box(Vector3(0, 0.004, -52), Vector3(20, 0.008, 6), Color("#8d8074"), false, "mud_leaves")
	var yard := YARD.get_center()
	_box(Vector3(yard.x, 0.006, yard.y), Vector3(YARD.size.x, 0.012, YARD.size.y), Color("#6b5a4c"), false, "mud_road")
	_trails()


func _road() -> void:
	_box(Vector3(0, 0.008, 36), Vector3(6, 0.008, 52), Color("#6a665e"), false, "gravel")
	for x: float in [-1.1, 1.1]:
		_box(Vector3(x, 0.014, 36), Vector3(0.45, 0.006, 52), Color("#4e463c"), false, "mud_road")
	for x: float in [3.6, 5.2]:
		_box(Vector3(x, 0.9, 11.5), Vector3(0.1, 1.8, 0.1), WOOD_DARK, false, "wood")
	_sign(Vector3(4.4, 1.75, 11.5), "BARRO PRETO\nCurtume Werner", 0.0, PAPER, 0.004, Vector2(2.2, 0.85))
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in range(34):
		var puddle := _part(Vector3(rng.randf_range(-3.4, 3.4), 0.012 + 0.0002 * (i % 6), rng.randf_range(-50, 8)),
			Vector3(rng.randf_range(0.3, 1.5), 0.002, rng.randf_range(0.2, 1.0)), _flat(Color(0.06, 0.08, 0.1, 0.85), 0.06, 0.4))
		puddle.rotation.y = rng.randf() * TAU
	for z: float in [6.0, -21.0, -48.0]:
		_lamp_post(Vector3(4.6, 0, z))
	_lamp_post(Vector3(-4.6, 0, -8.5))
	_lamp_post(Vector3(-4.6, 0, -34.5))


# --- casas ---

func house_rect(owner_id: String) -> Rect2:
	return Rect2((HOUSES[owner_id] as Vector2) - HOUSE_SIZE * 0.5, HOUSE_SIZE)


func _house(owner_id: String) -> void:
	var rect := house_rect(owner_id)
	var tone: Color = HOUSE_TONES[owner_id]
	var west := rect.get_center().x < 0.0
	var front := rect.end.x if west else rect.position.x
	var back := rect.position.x if west else rect.end.x
	var out := 1.0 if west else -1.0
	var mid := rect.get_center().y
	_box(Vector3(rect.get_center().x, 0.02, mid), Vector3(rect.size.x, 0.04, rect.size.y), WOOD_MID, false, "wood_floor")
	_wall(Vector2(front, rect.position.y), Vector2(front, rect.end.y), 0.0, 3.0, tone, "old_planks", [
		[4.0, 1.5, 0.0, 2.4, "door"], [1.4, 1.3, 1.0, 2.2, "window"], [6.6, 1.3, 1.0, 2.2, "window"]])
	_wall(Vector2(back, rect.position.y), Vector2(back, rect.end.y), 0.0, 3.0, tone, "old_planks", [[4.0, 1.2, 1.1, 2.1, "boarded"]])
	for z: float in [rect.position.y, rect.end.y]:
		_wall(Vector2(rect.position.x, z), Vector2(rect.end.x, z), 0.0, 3.0, tone, "old_planks", [[3.5, 1.1, 1.1, 2.1, "window"]])
	_box(Vector3(rect.get_center().x, 3.06, mid), Vector3(rect.size.x, 0.12, rect.size.y), WOOD_DARK, true, "wood")
	_pitched_roof(rect, 3.1, 1.8, Color("#565a63") if west else Color("#6a5149"), tone, true)
	# Alpendre.
	var porch := _box(Vector3(front + out * 0.75, 2.62, mid), Vector3(1.5, 0.08, rect.size.y - 0.4), Color("#5a5e66"), false, "metal")
	porch.rotation.z = -out * 0.13
	for z: float in [rect.position.y + 0.4, rect.end.y - 0.4]:
		_box(Vector3(front + out * 1.4, 1.27, z), Vector3(0.12, 2.54, 0.12), WOOD_DARK, false, "wood")
	_box(Vector3(front + out * 0.8, 0.035, mid), Vector3(1.6, 0.07, rect.size.y), Color("#8a8580"), false, "stone")
	_box(Vector3(back - out * 0.3, 1.9, mid + 2.0), Vector3(0.6, 3.8, 0.6), Color("#8a6a5c"), false, "brick")
	var title: String = "VENDA DA ROSA" if owner_id == "rosa" else "CASA DE %s" % String(Story.PEOPLE[owner_id].name).to_upper()
	_sign(Vector3(front + out * 0.16, 2.78, mid), title, PI * 0.5 * out, Color("#e8d6a8"), 0.0042, Vector2(title.length() * 0.17 + 0.4, 0.4))
	_dim_light(Vector3(rect.get_center().x, 2.4, mid), Color("#ffab62"), 1.15, 6.0)


## Cada casa com as suas coisas.
func _interiors() -> void:
	for owner_id: String in HOUSES:
		var at: Vector2 = HOUSES[owner_id]
		var side := -1.0 if at.x < 0.0 else 1.0
		var back := at.x + side * 2.9
		_bed(Vector3(at.x + side * 2.4, 0.04, at.y - 2.7), Vector2(1.0, 1.9), Color("#7d776a").darkened(0.02 * absf(at.y)))
		_shelves(Vector3(back, 0.04, at.y + 2.6), 1.6, -PI * 0.5 * side, 90 + int(absf(at.y)) + int(side))
		if owner_id != "rosa":
			_desk(Vector3(at.x + side * 1.9, 0.04, at.y + 1.8 if side < 0.0 else at.y - 1.4), Vector2(0.8, 1.2), 0.76)
		_chair(Vector3(at.x + side * 0.8, 0.04, at.y + 1.8 if side < 0.0 else at.y - 1.4), PI * 0.5 * side)
	_herbs(Vector3(-12.4, 2.6, -1.0))
	_hooks(Vector3(-13.2, 2.5, -39.0), 5, true)
	_hides(Vector3(13.5, 1.6, -13.0), -PI * 0.5, 2)
	_cross(Vector3(13.82, 1.9, -28), 0.6)
	_tub(Vector3(12.8, 0, -39.2))
	_tub(Vector3(13.0, 0, -37.8))
	# Balcão da venda.
	_box(Vector3(-9.2, 0.55, -28.6), Vector3(0.7, 1.1, 2.6), WOOD_MID, true, "wood")
	_box(Vector3(-9.2, 1.12, -28.6), Vector3(0.85, 0.06, 2.8), WOOD_DARK, false, "wood")
	for i in range(3):
		_tube_part(Vector3(-9.2, 1.27, -29.5 + i * 0.22), 0.08, 0.22, _flat(Color.from_hsv(0.08 + i * 0.05, 0.5, 0.45), 0.2, 0.3))
	_shelves(Vector3(-13.6, 0.04, -28.0), 3.0, PI * 0.5, 120)
	_prop("wine_barrel_01", Vector3(-7.9, 0.04, -31.2), 0.9, 0.0, Vector3(0.7, 0.9, 0.7))
	_prop("wooden_crate_02", Vector3(-7.9, 0.04, -30.2), 0.55, 0.4, Vector3(0.6, 0.55, 0.6))
	# Desenhos das crianças na casa da professora.
	for i in range(5):
		_picture(Vector3(13.82, 1.5 + 0.22 * (i % 2), -4.6 + i * 0.6), -PI * 0.5, Vector2(0.4, 0.32), 0.06 * (i % 3 - 1))
	# Calendário do curtume.
	_part(Vector3(-13.85, 1.55, -15), Vector3(0.02, 0.6, 0.44), _flat(PAPER, 0.8))
	_bench(Vector3(6.2, 0, -6.4))


func _herbs(at: Vector3) -> void:
	_rod(at + Vector3(0, 0, -0.9), at + Vector3(0, 0, 0.9), 0.02, _flat(Color("#3a2c1e"), 0.9))
	var leaf := _flat(Color("#4c5a38"), 0.95)
	for i in range(9):
		var bunch := _ball_part(at + Vector3(0, -0.16 - 0.04 * (i % 3), -0.8 + i * 0.2), 0.07, leaf)
		bunch.scale = Vector3(0.8, 1.9, 0.8)


func _hooks(at: Vector3, count: int, meat: bool) -> void:
	var steel := _flat(IRON, 0.35, 0.85)
	_rod(at + Vector3(0, 0, -0.8), at + Vector3(0, 0, 0.8), 0.025, steel)
	for i in range(count):
		var hang := at + Vector3(0, -0.18, -0.64 + i * 0.32)
		_rod(hang + Vector3.UP * 0.18, hang, 0.008, steel)
		if meat and i % 2 == 0:
			_ball_part(hang + Vector3.DOWN * 0.22, 0.13, _flat(Color("#6e2e2a"), 0.55)).scale.y = 1.9


## Couros esticados em quadros de madeira.
func _hides(at: Vector3, yaw: float, count: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var skin := _flat(Color("#8a6a4a"), 0.85)
	var wood := _material(WOOD_DARK, "wood")
	for i in range(count):
		var centre := at + turn * Vector3((i - (count - 1) * 0.5) * 1.5, 0, 0)
		var hide := _part(centre, Vector3(0.9, 1.1, 0.02), skin)
		hide.rotation = Vector3(0, yaw, 0.05 * (i % 3 - 1))
		for side: float in [-0.62, 0.62]:
			var post := _part(centre + turn * Vector3(side, 0, 0), Vector3(0.08, 1.5, 0.08), wood)
			post.rotation.y = yaw
		for height: float in [-0.7, 0.7]:
			var rail := _part(centre + Vector3.UP * height, Vector3(1.34, 0.08, 0.08), wood)
			rail.rotation.y = yaw
		for corner: Vector2 in [Vector2(-0.45, 0.55), Vector2(0.45, 0.55), Vector2(-0.45, -0.55), Vector2(0.45, -0.55)]:
			_rod(centre + turn * Vector3(corner.x, corner.y, 0), centre + turn * Vector3(corner.x * 1.35, corner.y * 1.25, 0), 0.008,
				_flat(Color("#b0a488"), 0.9))


func _tub(at: Vector3) -> void:
	_tube_part(at + Vector3.UP * 0.3, 0.55, 0.6, _material(WOOD_MID, "wood"), 18)
	_tube_part(at + Vector3.UP * 0.62, 0.48, 0.02, _flat(Color(0.12, 0.16, 0.18, 0.9), 0.06, 0.3), 18)
	_wall_collision(at + Vector3.UP * 0.3, Vector3(1.0, 0.6, 1.0))


func _bench(at: Vector3) -> void:
	_box(at + Vector3.UP * 0.45, Vector3(0.5, 0.08, 1.5), WOOD_MID, true, "wood")
	for z: float in [-0.6, 0.6]:
		_box(at + Vector3(0, 0.21, z), Vector3(0.4, 0.42, 0.09), WOOD_DARK, false, "wood")


func _cross(at: Vector3, size: float) -> void:
	var wood := _material(WOOD_DARK, "wood")
	_part(at, Vector3(size * 0.12, size, size * 0.14), wood)
	_part(at + Vector3.UP * size * 0.18, Vector3(size * 0.12, size * 0.14, size * 0.6), wood)


# --- igreja ---

func _church() -> void:
	var rect := CHURCH
	var tone := Color("#c3bba6")
	var mid := rect.get_center()
	_box(Vector3(mid.x, 0.02, mid.y), Vector3(rect.size.x, 0.04, rect.size.y), Color("#8a8580"), false, "stone")
	_wall(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.end.y), 0.0, 4.4, tone, "plaster",
		[[7.0, 2.0, 0.0, 2.8, "door"], [2.5, 0.9, 1.4, 3.2, "window"], [11.5, 0.9, 1.4, 3.2, "window"]], 0.35)
	_wall(Vector2(rect.position.x, rect.position.y), Vector2(rect.end.x, rect.position.y), 0.0, 4.4, tone, "plaster", [], 0.35)
	for x: float in [rect.position.x, rect.end.x]:
		_wall(Vector2(x, rect.position.y), Vector2(x, rect.end.y), 0.0, 4.4, tone, "plaster",
			[[7.0, 1.4, 0.9, 2.7, "open"], [2.5, 0.8, 1.6, 3.4, "window"], [11.5, 0.8, 1.6, 3.4, "window"]], 0.35)
		# A abertura é uma janela baixa: não se atravessa.
		_wall_collision(Vector3(x, 1.8, -61), Vector3(0.3, 1.8, 1.4))
	_pitched_roof(rect, 4.4, 3.0, Color("#4e525a"), tone)
	# Torre com cruz sobre a porta.
	_box(Vector3(0, 7.6, -54.9), Vector3(2.4, 2.8, 2.0), tone, false, "plaster")
	var cap := PrismMesh.new()
	cap.size = Vector3(2.8, 1.8, 2.4)
	_mesh(cap, Vector3(0, 9.9, -54.9), Color("#4e525a"), "roof")
	_cross(Vector3(0, 11.4, -54.9), 1.0)
	for i in range(3):
		for x: float in [-3.6, 3.6]:
			var pew := Vector3(x, 0, -57.6 - i * 2.2)
			_box(pew + Vector3.UP * 0.45, Vector3(3.0, 0.08, 0.5), WOOD_MID, true, "wood")
			_box(pew + Vector3(0, 0.75, 0.24), Vector3(3.0, 0.55, 0.06), WOOD_DARK, false, "wood")
	# Altar, livro, velas.
	_box(Vector3(0, 0.53, -66.5), Vector3(3.2, 1.06, 0.9), Color("#8a8580"), true, "stone")
	_part(Vector3(0, 1.07, -66.5), Vector3(3.3, 0.02, 0.95), _flat(Color("#d8d2c0"), 0.9))
	_cross(Vector3(0, 2.6, -67.7), 1.4)
	for x: float in [-1.45, 1.45]:
		_tube_part(Vector3(x, 1.22, -66.6), 0.035, 0.28, _flat(Color("#d8d0b4"), 0.7), 8)
		_ball_part(Vector3(x, 1.4, -66.6), 0.03, _flat(Color("#ffb45a"), 0.5, 0.0, 3.0))
	_dim_light(Vector3(0, 2.4, -65.6), Color("#ffaa58"), 2.0, 9.0)
	_dim_light(Vector3(0, 3.0, -58.0), Color("#ffb066"), 1.4, 9.0)
	_desk(Vector3(-5.2, 0.04, -66.2), Vector2(1.1, 0.7), 0.84)
	# Sino no poste, do lado de fora.
	for x: float in [2.9, 3.9]:
		_box(Vector3(x, 1.2, -52.4), Vector3(0.12, 2.4, 0.12), WOOD_DARK, false, "wood")
	_box(Vector3(3.4, 2.38, -52.4), Vector3(1.2, 0.12, 0.14), WOOD_DARK, false, "wood")
	var bronze := _flat(Color("#8a6a34"), 0.35, 0.85)
	var bell := CylinderMesh.new()
	bell.top_radius = 0.12
	bell.bottom_radius = 0.27
	bell.height = 0.4
	_mesh(bell, Vector3(3.4, 2.02, -52.4), Color.WHITE).material_override = bronze
	_rod(Vector3(3.4, 1.85, -52.4), BELL_AT + Vector3.DOWN * 0.5, 0.012, _flat(Color("#b0a488"), 0.9))
	_wall_collision(Vector3(3.4, 1.0, -52.4), Vector3(1.2, 2.0, 0.2))
	_openings()


## Tábuas de cada abertura (somem conforme cede) e o risco de giz.
func _openings() -> void:
	var plank := _material(WOOD_MID, "wood")
	var white := _flat(Color("#e8e6dc"), 1.0, 0.0, 0.7)
	for i in range(OPENINGS.size()):
		var entry: Dictionary = OPENINGS[i]
		var turn := Basis(Vector3.UP, entry.yaw)
		var at: Vector3 = entry.at
		var boards: Array[Node3D] = []
		var width := 2.0 if i == 0 else 1.5
		for k in range(4):
			var y := (0.35 if i == 0 else 1.05) + k * (0.62 if i == 0 else 0.44)
			var board := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(width, 0.2, 0.08)
			board.mesh = mesh
			board.material_override = plank
			board.position = at + Vector3.UP * y
			board.rotation = Vector3(0, entry.yaw, 0.07 * (k % 3 - 1))
			add_child(board)
			# Fica fora da junção de malhas: aparece e some durante o cerco.
			board.visibility_range_end = 200.0
			boards.append(board)
		_boards.append(boards)
		if i == 0:
			var shape := BoxShape3D.new()
			shape.size = Vector3(2.0, 2.6, 0.2)
			var door := _shape_collision(self, at + Vector3.UP * 1.3, shape)
			door.name = "ChurchDoor"
		var seal := Node3D.new()
		seal.position = at - turn * Vector3(0, 0, 0.55) + Vector3.UP * 0.052
		seal.rotation.y = entry.yaw
		add_child(seal)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.42
		ring.outer_radius = 0.47
		var circle := MeshInstance3D.new()
		circle.mesh = ring
		circle.material_override = white
		circle.scale.y = 0.1
		seal.add_child(circle)
		for k in range(5):
			var stroke := MeshInstance3D.new()
			var line := BoxMesh.new()
			line.size = Vector3(0.82, 0.004, 0.03)
			stroke.mesh = line
			stroke.material_override = white
			stroke.rotation.y = k * PI / 5.0
			seal.add_child(stroke)
		seal.hide()
		_chalk.append(seal)


## `integrity` de 0 a 100: as tábuas que restam.
func set_opening(index: int, integrity: float, sealed: bool) -> void:
	var left := ceili(clampf(integrity, 0.0, 100.0) / 25.0)
	for k in range((_boards[index] as Array).size()):
		(_boards[index][k] as Node3D).visible = k < left
	_chalk[index].visible = sealed


## A porta só é sólida durante o cerco.
func set_church_locked(locked: bool) -> void:
	var door := get_node_or_null("ChurchDoor")
	if door != null:
		for shape: CollisionShape3D in door.find_children("*", "CollisionShape3D", true, false):
			shape.set_deferred(&"disabled", not locked)


# --- curtume ---

func _tannery() -> void:
	var wood := _material(WOOD_DARK, "wood")
	# Cerca: aberta a leste, num portão largo.
	var runs: Array = [
		[Vector2(YARD.position.x, YARD.position.y), Vector2(YARD.end.x, YARD.position.y)],
		[Vector2(YARD.position.x, YARD.position.y), Vector2(YARD.position.x, YARD.end.y)],
		[Vector2(YARD.position.x, YARD.end.y), Vector2(YARD.end.x, YARD.end.y)],
		[Vector2(YARD.end.x, YARD.position.y), Vector2(YARD.end.x, -66)],
		[Vector2(YARD.end.x, -61), Vector2(YARD.end.x, YARD.end.y)],
	]
	for run: Array in runs:
		var from := Vector3(run[0].x, 0, run[0].y)
		var to := Vector3(run[1].x, 0, run[1].y)
		var length := from.distance_to(to)
		var along := (to - from) / length
		for i in range(int(length / 0.34) + 1):
			var post := from + along * minf(i * 0.34, length)
			_part(post + Vector3.UP * (0.8 + 0.06 * (i % 3)), Vector3(0.12, 1.6 + 0.12 * (i % 3), 0.12), wood)
		for y: float in [0.45, 1.25]:
			_rod(from + Vector3.UP * y, to + Vector3.UP * y, 0.05, wood)
		var size := Vector3(absf(to.x - from.x) + 0.2, 2.0, absf(to.z - from.z) + 0.2)
		_wall_collision((from + to) * 0.5 + Vector3.UP, size)
	_sign(Vector3(-10.8, 2.3, -66.2), "CURTUME WERNER", PI * 0.5, Color("#e8d6a8"), 0.006, Vector2(3.0, 0.6))
	# Tanques de curtimento.
	var liquids := [Color(0.19, 0.1, 0.06, 0.92), Color(0.12, 0.13, 0.08, 0.92), Color(0.22, 0.14, 0.07, 0.92)]
	var spots: Array = [Vector2(-27, -59), Vector2(-23, -59), Vector2(-27, -63.5), Vector2(-23, -63.5), Vector2(-17, -71)]
	for i in range(spots.size()):
		var at := Vector3(spots[i].x, 0, spots[i].y)
		for side: float in [-1.0, 1.0]:
			_box(at + Vector3(side * 1.05, 0.3, 0), Vector3(0.2, 0.6, 2.3), Color("#8a8a80"), false, "mossy_stone")
			_box(at + Vector3(0, 0.3, side * 1.05), Vector3(1.9, 0.6, 0.2), Color("#8a8a80"), false, "mossy_stone")
		_part(at + Vector3.UP * 0.42, Vector3(1.9, 0.02, 1.9), _flat(liquids[i % 3], 0.08, 0.2))
		_wall_collision(at + Vector3.UP * 0.5, Vector3(2.3, 1.0, 2.3))
	_hides(Vector3(-16, 1.2, -57.5), 0.0, 3)
	_hides(Vector3(-30.6, 1.2, -63), PI * 0.5, 3)
	_hooks(Vector3(-13.5, 2.3, -73), 5, false)
	for z: float in [-73.8, -72.2]:
		_box(Vector3(-13.5, 1.2, z), Vector3(0.14, 2.4, 0.14), WOOD_DARK, false, "wood")
	# Forja: pedra, brasa, chaminé, bigorna.
	var forge := Vector3(FORGE_AT.x, 0, FORGE_AT.z)
	_box(forge + Vector3.UP * 0.45, Vector3(1.4, 0.9, 1.0), Color("#9a7566"), true, "brick")
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	for i in range(22):
		_ball_part(forge + Vector3(rng.randf_range(-0.4, 0.4), 0.94, rng.randf_range(-0.28, 0.28)), rng.randf_range(0.04, 0.08),
			_flat(Color("#ff7020") if i % 3 == 0 else Color("#2a1a14"), 0.8, 0.0, 2.6 if i % 3 == 0 else 0.0))
	_box(forge + Vector3(0, 2.6, -0.35), Vector3(0.8, 2.4, 0.5), Color("#8a6a5c"), false, "brick")
	_dim_light(forge + Vector3(0, 1.5, 0.6), Color("#ff8434"), 2.2, 7.0)
	var anvil := forge + Vector3(1.6, 0, 0.4)
	_box(anvil + Vector3.UP * 0.35, Vector3(0.35, 0.7, 0.35), WOOD_DARK, true, "wood")
	_box(anvil + Vector3.UP * 0.8, Vector3(0.7, 0.2, 0.24), IRON, false, "metal")
	# Telheiro da forja.
	var roof := _box(Vector3(-28, 3.9, -72.4), Vector3(6.5, 0.12, 4.6), Color("#4c4f57"), false, "roof")
	roof.rotation.x = 0.1
	for x: float in [-31.0, -25.0]:
		for z: float in [-74.5, -70.3]:
			_box(Vector3(x, 1.9, z), Vector3(0.18, 3.8, 0.18), WOOD_DARK, false, "wood")
	for at: Vector3 in [Vector3(-20, 0, -68), Vector3(-19.2, 0, -68.6), Vector3(-30, 0, -56)]:
		_prop("wine_barrel_01", at, 0.95, 0.0, Vector3(0.7, 0.9, 0.7))
	_dim_light(Vector3(-20, 3.2, -64), Color("#7f93b4"), 0.9, 14.0)
	_lamp_post(Vector3(-9.6, 0, -58))


# --- cabana e arredores ---

func _hunter_cabin() -> void:
	var rect := CABIN
	var tone := Color("#a08870")
	_box(Vector3(rect.get_center().x, 0.02, rect.get_center().y), Vector3(rect.size.x, 0.04, rect.size.y), WOOD_MID, false, "wood_floor")
	_wall(Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x, rect.end.y), 0.0, 3.0, tone, "old_planks", [[4.0, 1.4, 0.0, 2.3, "door"]])
	_wall(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.end.y), 0.0, 3.0, tone, "old_planks")
	for z: float in [rect.position.y, rect.end.y]:
		_wall(Vector2(rect.position.x, z), Vector2(rect.end.x, z), 0.0, 3.0, tone, "old_planks", [[3.5, 1.0, 1.1, 2.0, "boarded"]])
	_box(Vector3(rect.get_center().x, 3.06, rect.get_center().y), Vector3(rect.size.x, 0.12, rect.size.y), WOOD_DARK, true, "wood")
	_pitched_roof(rect, 3.1, 1.7, Color("#4c4f57"), tone, true)
	_desk(Vector3(48.4, 0.04, -94.6), Vector2(1.4, 0.8), 0.78)
	_chair(Vector3(48.4, 0.04, -93.6), PI)
	_bed(Vector3(49.6, 0.04, -89.6), Vector2(1.1, 1.9), Color("#5a564a"))
	_shelves(Vector3(50.4, 0.04, -91.6), 1.4, -PI * 0.5, 140)
	_shelves(Vector3(45.8, 0.04, -95.7), 1.6, 0.0, 141)
	# Corrente presa a uma argola no chão.
	var steel := _flat(IRON, 0.4, 0.85)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.07
	ring.outer_radius = 0.11
	for i in range(16):
		var link := _mesh(ring, Vector3(46.0 + i * 0.13, 0.06, -89.4 - 0.25 * sin(i * 0.6)), Color.WHITE)
		link.material_override = steel
		link.rotation.x = PI * 0.5 if i % 2 == 0 else 0.0
	_part(Vector3(49.9, 0.63, -90.0), Vector3(0.7, 0.05, 0.5), _flat(Color("#4a2620"), 0.9))
	_prop("wooden_lantern_01", Vector3(47.9, 0.83, -94.8), 0.34)
	_dim_light(Vector3(47.4, 2.3, -92.0), Color("#ffab62"), 1.5, 6.5)


func _outskirts() -> void:
	# Galinheiro.
	var coop := Vector3(19.4, 0, -35.4)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(coop + Vector3(side * 1.2, 0.6, z * 0.9), Vector3(0.1, 1.2, 0.1), WOOD_DARK, false, "wood")
	_box(coop + Vector3(0, 1.3, 0), Vector3(2.7, 0.08, 2.1), Color("#5a5e66"), false, "metal")
	for i in range(8):
		_rod(coop + Vector3(-1.2 + i * 0.34, 0.1, 0.9), coop + Vector3(-1.2 + i * 0.34, 1.2, 0.9), 0.008, _flat(IRON, 0.4, 0.8))
	_box(coop + Vector3(0, 0.25, -0.4), Vector3(2.2, 0.5, 0.8), WOOD_MID, true, "wood")
	# Toco do bilhete.
	_tube_part(Vector3(10.6, 0.3, -132), 0.34, 0.6, _material(Color("#5a4a3c"), "bark"), 12)
	_wall_collision(Vector3(10.6, 0.3, -132), Vector3(0.6, 0.6, 0.6))
	# Varal atrás da casa da lavadeira.
	for x: float in [15.0, 18.4]:
		_box(Vector3(x, 0.9, -43), Vector3(0.1, 1.8, 0.1), WOOD_DARK, false, "wood")
	_rod(Vector3(15.0, 1.72, -43), Vector3(18.4, 1.72, -43), 0.008, _flat(Color("#b0a488"), 0.9))
	for i in range(4):
		var cloth := _part(Vector3(15.7 + i * 0.75, 1.32, -43), Vector3(0.6, 0.76, 0.015),
			_flat([Color("#9a9a92"), Color("#6a3a34"), Color("#8a8478"), Color("#4a5058")][i], 0.95))
		cloth.rotation.y = 0.12 * sin(i * 2.0)
	# Cemitério atrás da igreja.
	var rng := RandomNumberGenerator.new()
	rng.seed = 74
	for row in range(2):
		for i in range(7):
			var at := Vector3(-6.0 + i * 2.0 + rng.randf_range(-0.2, 0.2), 0, -72.0 - row * 3.2)
			_mound(at, 0.55, 0.09, _material(Color("#4a443a"), "ground"), 1.8)
			if i % 3 == 0:
				_box(at + Vector3(0, 0.4, -0.8), Vector3(0.5, 0.8, 0.12), Color("#8a8580"), false, "stone")
			else:
				_cross(at + Vector3(0, 0.45, -0.8), 0.9)


# --- provas, prata e rastros ---

func _markers() -> void:
	clue_points = PROOF_SPOTS.duplicate()
	for index in range(PROOF_SPOTS.size()):
		var at: Vector3 = PROOF_SPOTS[index]
		if index in [Story.PARISH, Story.JONAS_BOOK, Story.STORE, Story.AID_BOOK]:
			add_child(Evidence.ledger(at - Vector3.UP * 0.02, index % 2 == 0))
		elif index in [Story.FENCE, 6]:
			continue
		else:
			var paper := _part(at - Vector3.UP * 0.01, Vector3(0.24, 0.006, 0.32), _flat(PAPER, 0.9, 0.0, 0.06))
			paper.rotation.y = 0.4 * sin(index * 2.3)
			if index in [8, 10]:
				paper.rotation = Vector3(0.0, 0.0, PI * 0.5)
			elif index == 14:
				paper.rotation = Vector3(PI * 0.5, 0.0, 0.08)
	_box(Vector3(-20, 1.1, -54.12), Vector3(0.9, 0.34, 0.08), Color("#8a7260"), false, "wood")


func _silver() -> void:
	var silver := _flat(Color("#d5d8dc"), 0.18, 1.0, 0.04)
	for i in range(SILVER_SPOTS.size()):
		var holder := Node3D.new()
		holder.position = SILVER_SPOTS[i]
		add_child(holder)
		var parts: Array = [
			# [raio de cima, raio de baixo, altura, y]
			[[0.022, 0.022, 0.24, 0.0], [0.035, 0.085, 0.04, -0.13], [0.05, 0.03, 0.04, 0.13]],
			[[0.012, 0.012, 0.17, 0.0], [0.035, 0.02, 0.012, 0.09]],
			[[0.06, 0.06, 0.012, 0.0], [0.012, 0.012, 0.05, 0.07]],
		][i]
		for part: Array in parts:
			var mesh := CylinderMesh.new()
			mesh.top_radius = part[0]
			mesh.bottom_radius = part[1]
			mesh.height = part[2]
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = silver
			node.position.y = part[3]
			if i > 0:
				node.rotation.x = PI * 0.5
				node.position = Vector3(0, -0.02 + (0.001 if part[3] > 0.0 else 0.0), part[3])
			holder.add_child(node)
		silver_nodes.append(holder)


## Sangue lavado: só a lanterna UV mostra.
func _traces() -> void:
	var glow := _flat(Color("#9fdcff"), 0.6, 0.0, 2.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 408
	# A dentada na cerca, os rastros até o curtume e respingos que não levam a nada.
	var bite := Node3D.new()
	add_child(bite)
	bite.position = PROOF_SPOTS[Story.FENCE] + Vector3(0, 0, 0.27)
	for i in range(14):
		var angle := i * TAU / 14.0
		var tooth := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.022 if i % 3 == 0 else 0.014
		mesh.height = mesh.radius * 2.0
		tooth.mesh = mesh
		tooth.material_override = glow
		tooth.position = Vector3(cos(angle) * 0.26, sin(angle) * 0.13, -0.035)
		bite.add_child(tooth)
	uv_traces.append({"node": bite, "at": PROOF_SPOTS[Story.FENCE]})
	var trails: Array = [[Vector3(-3, 0, -48), Vector3(-11.6, 0, -63)], [Vector3(2, 0, -20), Vector3(6.4, 0, -24)],
		[Vector3(34, 0, -84), Vector3(21, 0, -57)]]
	for trail: Array in trails:
		var steps := int(trail[0].distance_to(trail[1]) / 0.8)
		for i in range(steps):
			var at: Vector3 = (trail[0] as Vector3).lerp(trail[1], float(i) / steps) + Vector3(rng.randf_range(-0.15, 0.15), 0.03, 0)
			var node := Node3D.new()
			node.position = at
			add_child(node)
			for k in range(4):
				var drop := MeshInstance3D.new()
				var mesh := CylinderMesh.new()
				mesh.top_radius = rng.randf_range(0.02, 0.06) if k > 0 else 0.09
				mesh.bottom_radius = mesh.top_radius
				mesh.height = 0.006
				drop.mesh = mesh
				drop.material_override = glow
				drop.position = Vector3(rng.randf_range(-0.12, 0.12) if k > 0 else 0.0, 0, -0.12 if k > 0 else 0.0)
				drop.position.x += (k - 2) * 0.06
				node.add_child(drop)
			uv_traces.append({"node": node, "at": at})
	for entry: Dictionary in uv_traces:
		(entry.node as Node3D).hide()


func _figures() -> void:
	for id: String in NPC_SPOTS:
		var figure := Figures.build(id)
		figure.position = NPC_SPOTS[id][0]
		figure.rotation.y = NPC_SPOTS[id][1]
		add_child(figure)
		npcs[id] = figure


# --- mata ---

static func trail_distance(point: Vector2) -> float:
	var best := INF
	for trail: Array in TRAILS:
		for i in range(trail.size() - 1):
			best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, trail[i], trail[i + 1])))
	return best


func _trails() -> void:
	var dirt := _material(Color("#8d8074"), "mud_leaves")
	for trail: Array in TRAILS:
		for i in range(trail.size() - 1):
			var from: Vector2 = trail[i]
			var to: Vector2 = trail[i + 1]
			var length := from.distance_to(to) + TRAIL_HALF
			var mid := (from + to) * 0.5
			var piece := _box(Vector3(mid.x, 0.006 + 0.0003 * (i % 5), mid.y), Vector3(TRAIL_HALF * 2.0, 0.008, length), Color.WHITE)
			piece.material_override = dirt
			piece.rotation.y = atan2(to.x - from.x, to.y - from.y)


func _stream() -> void:
	var water := _flat(Color(0.02, 0.05, 0.06, 0.94), 0.05, 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	var x := LIMITS.position.x
	while x < LIMITS.end.x:
		var z := STREAM_Z + 1.3 * sin(x * 0.11)
		var piece := _part(Vector3(x + 2.0, 0.014, z), Vector3(4.6, 0.004, 3.0), water)
		piece.rotation.y = -atan(0.14 * cos(x * 0.11))
		for side: float in [-1.0, 1.0]:
			_instance_prop("rock_09", Vector3(x + rng.randf_range(0, 4), 0, z + side * 1.7), rng.randf_range(0.25, 0.7), rng.randf() * TAU)
		x += 4.0
	# Pinguelas nas trilhas.
	for cross: float in CROSSINGS:
		var z := STREAM_Z + 1.3 * sin(cross * 0.11)
		for i in range(9):
			_box(Vector3(cross, 0.07, z - 1.9 + i * 0.47), Vector3(2.4, 0.08, 0.4), WOOD_DARK.darkened(0.05 * (i % 3)), false, "wood")
		for side: float in [-1.25, 1.25]:
			_rod(Vector3(cross + side, 0.9, z - 2.0), Vector3(cross + side, 0.85, z + 2.0), 0.05, _material(WOOD_DARK, "wood"))
			for end: float in [-1.9, 1.9]:
				_box(Vector3(cross + side, 0.5, z + end), Vector3(0.12, 1.0, 0.12), WOOD_DARK, false, "wood")


func _capsule_part(at: Vector3, radius: float, height: float, material: Material) -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	var mesh := MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)


## Objetos com modelo, espalhados onde alguém os largou.
func _dressing() -> void:
	# Brasas apagadas no círculo de pedras, na cabana e no posto de caça.
	for at: Vector3 in [Vector3(-6, 0, -164.4), Vector3(42.6, 0, -90.4), Vector3(26, 0, -69.5)]:
		var pit := _prop("stone_fire_pit", at, 0.3)
		if pit != null:
			# A pedra clara do modelo estoura sob a lanterna.
			for mesh: MeshInstance3D in pit.find_children("*", "MeshInstance3D", true, false):
				mesh.material_override = _material(Color("#4a4640"), "stone")
	# Machado esquecido ao lado do toco do bilhete.
	_prop("wooden_axe", Vector3(11.15, 0, -131.7), 0.75, 0.6)
	_prop("wooden_picnic_table", Vector3(-17.5, 0, -44), 0.8, 0.3, Vector3(1.6, 0.8, 1.6))
	_prop("barrel_stove", Vector3(45.0, 0.04, -89.0), 0.95, PI * 0.5, Vector3(0.7, 0.9, 0.7))
	for at: Vector3 in [Vector3(-24.6, 0, -71), Vector3(-15, 0, -60.5), Vector3(14.2, 0, -42)]:
		_prop("wooden_bucket_02", at, 0.45)
	# Ratos no lixo do açougue e do curtume.
	var rat := 0.3
	for at: Vector3 in [Vector3(-12.6, 0.04, -43.6), Vector3(-25.4, 0, -61.2), Vector3(-16.4, 0, -73.6), Vector3(-9.4, 0.04, -26.4)]:
		rat += 1.9
		_prop("street_rat", at, 0.14, rat)
	# Armários e um divã nas casas.
	for owner_id: String in ["benta", "celia", "inacio", "otto"]:
		var at: Vector2 = HOUSES[owner_id]
		var west := at.x < 0.0
		_prop("GothicCabinet_01", Vector3(at.x + (-1.0 if west else 1.0), 0.04, at.y + 3.55), 1.9, PI, Vector3(1.0, 1.8, 0.5))
	_prop("vintage_day_bed", Vector3(-9.6, 0.04, -12.0), 0.8, 0.0, Vector3(1.8, 0.7, 0.8))
	for x: float in [-0.55, 0.55]:
		_prop("brass_candleholders", Vector3(x, 1.08, -66.75), 0.34)


## O que se encontra andando pela mata. Nada disto é prova.
func _landmarks() -> void:
	var wood := _material(WOOD_DARK, "wood")
	# Posto de caça sobre pernas.
	var stand := Vector3(24, 0, -68)
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]:
			_rod(stand + Vector3(x * 1.5, 0, z * 1.5), stand + Vector3(x, 3.4, z), 0.09, wood)
	_box(stand + Vector3.UP * 3.45, Vector3(2.0, 0.12, 2.0), WOOD_MID, false, "wood")
	for side: float in [-1.0, 1.0]:
		_box(stand + Vector3(side, 3.95, 0), Vector3(0.08, 0.9, 2.0), WOOD_DARK, false, "wood")
	for i in range(9):
		_box(stand + Vector3(0, 0.3 + i * 0.36, 1.25 - i * 0.04), Vector3(0.6, 0.05, 0.08), WOOD_MID, false, "wood")
	_wall_collision(stand + Vector3.UP, Vector3(2.4, 2.0, 2.4))
	# Carcaças penduradas num galho atravessado.
	var hang := Vector3(7.5, 0, -88)
	_rod(hang + Vector3(-1.8, 2.6, 0), hang + Vector3(1.8, 2.75, 0), 0.09, wood)
	for side: float in [-1.8, 1.8]:
		_rod(hang + Vector3(side, 0, 0), hang + Vector3(side, 2.8, 0), 0.11, wood)
		_wall_collision(hang + Vector3(side, 1.2, 0), Vector3(0.25, 2.4, 0.25))
	var flesh := _flat(Color("#240d0b"), 0.4)
	var fur := _flat(Color("#1f1914"), 0.97)
	for i in range(3):
		var at := hang + Vector3(-0.9 + i * 0.9, 1.75 - 0.1 * (i % 2), 0)
		_rod(at + Vector3.UP * 0.55, hang + Vector3(-0.9 + i * 0.9, 2.66, 0), 0.008, _flat(Color("#b0a488"), 0.9))
		# Animal pendurado pelas patas de trás: tronco, pescoço, cabeça e membros.
		var hide: Material = fur if i != 1 else flesh
		_capsule_part(at, 0.19, 0.82, hide)
		_capsule_part(at + Vector3.DOWN * 0.52, 0.07, 0.34, hide)
		var head := _ball_part(at + Vector3(0, -0.74, 0.03), 0.1, hide)
		head.scale = Vector3(0.8, 1.15, 1.2)
		for x: float in [-0.12, 0.12]:
			_rod(at + Vector3(x * 0.8, 0.28, 0), at + Vector3(x * 0.4, 0.57, 0), 0.04, hide)
			_rod(at + Vector3(x, -0.22, 0.1), at + Vector3(x * 1.7, -0.68, 0.16), 0.032, hide)
		_capsule_part(at + Vector3(0, 0.02, 0.165), 0.035, 0.5, flesh)
	_box(hang + Vector3(0, 0.008, 0), Vector3(2.4, 0.004, 1.0), Color("#24100e"))
	# Poço velho.
	var well := Vector3(-45, 0, -96)
	for i in range(14):
		var angle := i * TAU / 14.0
		var stone := _box(well + Vector3(cos(angle), 0.4, sin(angle)) * Vector3(0.85, 1, 0.85), Vector3(0.42, 0.8, 0.26), Color("#8a8580"), false, "stone")
		stone.rotation.y = -angle + PI * 0.5
	_tube_part(well + Vector3.UP * 0.05, 0.75, 0.02, _flat(Color("#050607"), 0.2))
	for x: float in [-0.95, 0.95]:
		_box(well + Vector3(x, 1.1, 0), Vector3(0.14, 2.2, 0.14), WOOD_DARK, false, "wood")
	_box(well + Vector3(0, 2.2, 0), Vector3(2.2, 0.14, 0.18), WOOD_DARK, false, "wood")
	_wall_collision(well + Vector3.UP * 0.5, Vector3(1.9, 1.0, 1.9))
	# Carroça tombada na trilha do norte.
	var cart := Vector3(8.6, 0, -146)
	var bed := _box(cart + Vector3.UP * 0.6, Vector3(1.4, 0.12, 2.6), WOOD_MID, false, "wood")
	bed.rotation.z = 0.45
	for side: float in [-0.9, 0.9]:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.45
		torus.outer_radius = 0.58
		var wheel := _mesh(torus, cart + Vector3(1.0, 0.58 if side > 0.0 else 0.14, side), Color.WHITE)
		wheel.material_override = wood
		wheel.rotation.z = PI * 0.5 if side > 0.0 else 0.15
	_wall_collision(cart + Vector3.UP * 0.6, Vector3(1.8, 1.2, 2.6))
	# Pedras em roda, com velas apagadas: onde a vila deixava as ofertas.
	var circle := Vector3(-6, 0, -167)
	for i in range(9):
		var angle := i * TAU / 9.0
		var at := circle + Vector3(cos(angle), 0, sin(angle)) * 4.2
		var stone := _box(at + Vector3.UP * (0.7 + 0.2 * (i % 3)), Vector3(0.6, 1.4 + 0.4 * (i % 3), 0.35), Color("#7a7872"), false, "granite")
		stone.rotation = Vector3(0.06 * (i % 3 - 1), -angle + PI * 0.5, 0.08 * (i % 2))
		_wall_collision(at + Vector3.UP, Vector3(0.6, 2.0, 0.6))
		_tube_part(circle + Vector3(cos(angle), 0, sin(angle)) * 1.4 + Vector3.UP * 0.1, 0.04, 0.2, _flat(Color("#c8c0a4"), 0.7), 8)
	_box(circle + Vector3.UP * 0.25, Vector3(1.6, 0.5, 0.9), Color("#6a665e"), true, "stone")
	_box(circle + Vector3.UP * 0.505, Vector3(0.7, 0.004, 0.4), Color("#2a0f0c"))
	_dim_light(circle + Vector3.UP * 2.0, Color("#6f86b8"), 0.8, 9.0)
	# Cruzes de beira de trilha e marcas de garra nos troncos.
	for at: Vector3 in [Vector3(13.6, 0, -74), Vector3(-50, 0, -108), Vector3(1.0, 0, -122), Vector3(36, 0, -82)]:
		_cross(at + Vector3.UP * 0.5, 1.0)
	for at: Vector3 in [Vector3(23.4, 0, -62), Vector3(5.6, 0, -102), Vector3(-42, 0, -90), Vector3(13, 0, -126)]:
		var trunk := _tube_part(at + Vector3.UP * 2.6, 0.34, 5.2, _material(Color("#4a4038"), "bark"), 12)
		_wall_collision(at + Vector3.UP, Vector3(0.6, 2.0, 0.6))
		for i in range(4):
			var mark := _part(at + Vector3(-0.34, 1.7 + 0.02 * i, -0.15 + i * 0.1), Vector3(0.02, 0.8, 0.028), _flat(Color("#c9ab85"), 0.8))
			mark.rotation.x = 0.3


# --- natureza e limites ---

## Verdadeiro onde não deve nascer mato nem árvore.
func _occupied(x: float, z: float, margin: float) -> bool:
	if absf(x) < STREET_HALF + margin and z < 62.0 and z > -54.0:
		return true
	var point := Vector2(x, z)
	if trail_distance(point) < TRAIL_HALF + margin * 0.6:
		return true
	if absf(z - STREAM_Z - 1.3 * sin(x * 0.11)) < 1.9 + margin * 0.3:
		return true
	for owner_id: String in HOUSES:
		if house_rect(owner_id).grow(margin + 1.8).has_point(point):
			return true
	for area: Rect2 in [CHURCH.grow(3.0), YARD.grow(1.0), CABIN.grow(2.5), Rect2(-8, -78, 16, 9),
			Rect2(-7, 8, 9, 14), Rect2(15, -45, 6, 12), Rect2(8.5, -134, 4, 4), Rect2(22, -70, 4, 4),
			Rect2(5, -90, 5, 4), Rect2(-47, -98, 4, 4), Rect2(-12, -173, 12, 12)]:
		if area.grow(margin).has_point(point):
			return true
	return false


## Cópia barata de um modelo: uma MultiMesh por malha e por quadra, feita no fim.
var _batches: Dictionary = {}


func _instance_prop(asset: String, at: Vector3, height: float, yaw: float, reach := 40.0) -> void:
	if not _prototypes.has(asset):
		var source := HeroModel.load_model(asset)
		if source != null and not HeroModel.fit(source, 0.0, Vector3.AXIS_Y, 1.0, Vector3.ZERO):
			source.free()
			source = null
		_prototypes[asset] = source
	if _prototypes[asset] == null:
		return
	var key := [asset, floori(at.x / 16.0), floori(at.z / 16.0), reach]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * height), at))


func _flush_props() -> void:
	for key: Array in _batches:
		var source := _prototypes[key[0]] as Node3D
		var center := Vector3((key[1] + 0.5) * 16.0, 0, (key[2] + 0.5) * 16.0)
		var meshes: Array = source.find_children("*", "MeshInstance3D", true, false)
		if source is MeshInstance3D:
			meshes.append(source)
		for mesh: MeshInstance3D in meshes:
			var local := Transform3D.IDENTITY
			var node: Node = mesh
			while node != null and node is Node3D:
				local = (node as Node3D).transform * local
				if node == source:
					break
				node = node.get_parent()
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = mesh.mesh
			instances.instance_count = _batches[key].size()
			for i in range(instances.instance_count):
				var pose: Transform3D = _batches[key][i] * local
				pose.origin -= center
				instances.set_instance_transform(i, pose)
			var holder := MultiMeshInstance3D.new()
			holder.multimesh = instances
			holder.material_override = mesh.material_override
			holder.position = center
			holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.visibility_range_end = key[3]
			add_child(holder)
	_batches.clear()


func _vegetation() -> void:
	var blades := StandardMaterial3D.new()
	blades.albedo_color = Color("#4f5842")
	blades.roughness = 0.95
	blades.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 6060
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(14):
		var yaw := rng.randf() * TAU
		var side := Vector3(cos(yaw), 0, sin(yaw)) * 0.016
		var base := Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
		var tip := base + Vector3(rng.randf_range(-0.16, 0.16), rng.randf_range(0.2, 0.48), rng.randf_range(-0.16, 0.16))
		for vertex: Vector3 in [base - side, base + side, tip]:
			blade.set_normal(Vector3.UP)
			blade.add_vertex(vertex)
	var tuft := blade.commit()
	# Em blocos, para o que está longe não ser desenhado.
	var blocks := {}
	var planted := 0
	while planted < 20000:
		var x := rng.randf_range(LIMITS.position.x, LIMITS.end.x)
		var z := rng.randf_range(LIMITS.position.y, 46.0)
		if _occupied(x, z, 0.0):
			continue
		var key := Vector2i(floori(x / 24.0), floori(z / 24.0))
		if not blocks.has(key):
			blocks[key] = []
		blocks[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.6)), Vector3(x, 0, z)))
		planted += 1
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
		node.visibility_range_end = 40.0
		add_child(node)
	# Sub-bosque: samambaias, arbustos, galhos secos, pedras, tocos e troncos caídos.
	# [modelo, altura, quantos, alcance]: os de malha pesada são poucos e somem perto.
	var under: Array = [["fern_02", 0.75, 900, 30.0], ["weed_plant_02", 0.55, 900, 30.0], ["shrub_04", 1.2, 130, 24.0],
		["shrub_02", 1.0, 90, 24.0], ["dry_branches_medium_01", 0.35, 110, 24.0], ["rock_09", 0.5, 170, 30.0],
		["rock_moss_set_01", 0.6, 24, 26.0], ["tree_stump_01", 0.7, 36, 28.0], ["fir_sapling", 2.2, 70, 30.0],
		["dead_tree_trunk_02", 0.7, 30, 30.0],
		["rock_07", 0.55, 90, 30.0], ["tree_stump_02", 0.9, 30, 26.0], ["single_root", 0.5, 26, 24.0], ["dead_tree_trunk", 1.1, 16, 30.0]]
	for entry: Array in under:
		planted = 0
		while planted < int(entry[2]):
			var x := rng.randf_range(LIMITS.position.x, LIMITS.end.x)
			var z := rng.randf_range(LIMITS.position.y, 40.0)
			if _occupied(x, z, 0.5):
				continue
			_instance_prop(entry[0], Vector3(x, 0, z), float(entry[1]) * rng.randf_range(0.6, 1.4), rng.randf() * TAU, entry[3])
			planted += 1
	_flush_props()


## Mata fechada: pinheiros escuros e árvores mortas encostados nas trilhas.
func _forest() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 6161
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	var bark := _material(Color("#6a5c52"), "pine_bark")
	var meshes: Array[ArrayMesh] = []
	for kind in range(6):
		meshes.append(builder._tree(bark, needles, kind, true))
	builder.free()
	var batches := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 93
	# Grade com desvio: cobre sem clareiras por azar.
	const STEP := 4.0
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.26
	trunk.height = 3.0
	var bodies := StaticBody3D.new()
	bodies.name = "Trunks"
	add_child(bodies)
	var kind := 0
	var z := LIMITS.position.y - 14.0
	while z < 70.0:
		var x := LIMITS.position.x - 14.0
		while x < LIMITS.end.x + 14.0:
			var at := Vector3(x + rng.randf_range(-1.4, 1.4), 0, z + rng.randf_range(-1.4, 1.4))
			x += STEP
			if _occupied(at.x, at.z, 2.0):
				continue
			kind = (kind + 1) % 6
			var key := Vector3i(kind, floori(at.x / 20.0), floori(at.z / 20.0))
			if not batches.has(key):
				batches[key] = []
			batches[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(7.0, 15.0)), at))
			if LIMITS.has_point(Vector2(at.x, at.z)):
				var shape := CollisionShape3D.new()
				shape.shape = trunk
				shape.position = at + Vector3.UP * 1.5
				bodies.add_child(shape)
		z += STEP
	for key: Vector3i in batches:
		var center := Vector3((key.y + 0.5) * 20.0, 0, (key.z + 0.5) * 20.0)
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = meshes[key.x]
		instances.instance_count = batches[key].size()
		for i in range(instances.instance_count):
			var pose: Transform3D = batches[key][i]
			pose.origin -= center
			instances.set_instance_transform(i, pose)
		var node := MultiMeshInstance3D.new()
		node.multimesh = instances
		node.position = center
		node.visibility_range_end = 68.0
		add_child(node)
	# Árvores mortas, de galhos nus, na borda das trilhas.
	var dead := _material(Color("#3c352f"), "bark")
	for trail: Array in TRAILS:
		for i in range(trail.size() - 1):
			var from: Vector2 = trail[i]
			var to: Vector2 = trail[i + 1]
			var along := (to - from).normalized()
			var side := Vector2(-along.y, along.x)
			var step := 4.0
			while step < from.distance_to(to):
				var point := from + along * step + side * (2.5 if int(step) % 2 == 0 else -2.6)
				step += 13.0
				if _occupied(point.x, point.y, 0.3) or point.y > -54.0:
					continue
				var base := Vector3(point.x, 0, point.y)
				var height := rng.randf_range(3.2, 5.6)
				_rod(base, base + Vector3(rng.randf_range(-0.4, 0.4), height, rng.randf_range(-0.4, 0.4)), 0.13, dead)
				for k in range(5):
					var from_y := base + Vector3.UP * rng.randf_range(height * 0.45, height * 0.95)
					var reach := Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(0.2, 1.1), rng.randf_range(-1.6, 1.6))
					_rod(from_y, from_y + reach, 0.032, dead)
					_rod(from_y + reach * 0.6, from_y + reach * 0.6 + Vector3(rng.randf_range(-0.6, 0.6), 0.45, rng.randf_range(-0.6, 0.6)), 0.014, dead)
				_wall_collision(base + Vector3.UP, Vector3(0.25, 2.0, 0.25))


## Encostas fecham o vale.
func _ridges() -> void:
	var soil := _material(Color("#222a26"), "forest_floor")
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	for i in range(56):
		var side := -1.0 if i % 2 == 0 else 1.0
		_mound(Vector3(side * rng.randf_range(108, 120), 0, 76.0 - (i / 2) * 10.5), rng.randf_range(14, 21), rng.randf_range(10, 19), soil)
	for i in range(14):
		for z: float in [-222.0, 100.0]:
			_mound(Vector3(-105 + i * 16, 0, z), 18.0, rng.randf_range(11, 18), soil)


func _bounds() -> void:
	var center := LIMITS.get_center()
	for x: float in [LIMITS.position.x - 0.5, LIMITS.end.x + 0.5]:
		_wall_collision(Vector3(x, 3, center.y), Vector3(1, 8, LIMITS.size.y))
	for z: float in [LIMITS.position.y - 0.5, LIMITS.end.y + 0.5]:
		_wall_collision(Vector3(center.x, 3, z), Vector3(LIMITS.size.x, 8, 1))


## Junta as peças estáticas do mesmo material, por quadra (como no Caso 5).
func _bake() -> void:
	const CELL := 10.0
	var groups := {}
	for child in get_children():
		var piece := child as MeshInstance3D
		if piece == null or piece.material_override == null or piece.mesh == null or piece.name in [&"Ground", &"Moon"]:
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
