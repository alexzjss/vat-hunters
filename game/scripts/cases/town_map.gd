## Porto Amaro: uma rua com posto, lanchonete, delegacia, motel (e a ala antiga
## fechada) e a casa de bombas, numa noite de névoa. Sem chuva.
extends "res://scripts/cases/wendigo_map.gd"

const WALL_TONE := Color("#b7a48c")
const BRICK := Color("#9a6a55")
const MOTEL_TONE := Color("#9fa79a")
const ASPHALT := Color("#4a4a4e")
const DIRT := Color("#595347")
## Prédios: centro, tamanho, lado da porta (+1 leste, -1 oeste), cor e letreiro.
const HOUSES := [
	{"name": "posto", "at": Vector3(-12, 0, -2), "size": Vector2(9, 8), "door": 1.0, "tone": BRICK, "sign": "POSTO AMARO", "glow": Color("#e8b45a")},
	{"name": "lanchonete", "at": Vector3(12, 0, -8), "size": Vector2(9, 9), "door": -1.0, "tone": WALL_TONE, "sign": "LANCHES DA LURDES", "glow": Color("#e0503a")},
	{"name": "delegacia", "at": Vector3(-12, 0, -24), "size": Vector2(9, 9), "door": 1.0, "tone": WALL_TONE, "sign": "DELEGACIA", "glow": Color("#7fb0e0")},
	{"name": "motel", "at": Vector3(12, 0, -24), "size": Vector2(9, 9), "door": -1.0, "tone": MOTEL_TONE, "sign": "MOTEL CARAVELA", "glow": Color("#d8607a")},
	{"name": "bombas", "at": Vector3(-12, 0, -48), "size": Vector2(9, 10), "door": 1.0, "tone": BRICK, "sign": "CASA DE BOMBAS", "glow": Color("#c9c2a0")},
]
## Ala antiga do motel: um corredor com quatro quartos fechados.
const WING := Rect2(7, -58, 14, 22)
const WING_DOOR := Vector3(7, 0, -40)
const STATION_DOOR := Vector3(-7.5, 0, -24)
const TOWN_POINTS: Array[Vector3] = [
	Vector3(0, 0, 10), Vector3(0, 0, -2), Vector3(0, 0, -8), Vector3(0, 0, -24), Vector3(0, 0, -40), Vector3(0, 0, -48), # 0-5
	Vector3(-7.5, 0, -2), Vector3(-10.5, 0, -2), Vector3(7.5, 0, -8), Vector3(10.5, 0, -8), # 6-9
	Vector3(-7.5, 0, -24), Vector3(-10.5, 0, -24), Vector3(7.5, 0, -24), Vector3(10.5, 0, -24), # 10-13
	Vector3(-7.5, 0, -48), Vector3(-10.5, 0, -48), # 14-15
	Vector3(7, 0, -40), Vector3(10.5, 0, -40), Vector3(10.5, 0, -46), Vector3(10.5, 0, -52), Vector3(10.5, 0, -56), # 16-20
	Vector3(16, 0, -40), Vector3(16, 0, -52), # 21-22
]
const TOWN_LINKS := [
	[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [1, 6], [6, 7], [2, 8], [8, 9], [3, 10], [10, 11], [3, 12], [12, 13],
	[5, 14], [14, 15], [4, 16], [16, 17], [17, 18], [18, 19], [19, 20], [17, 21], [19, 22],
]

var town_doors: Array[Node3D] = []
var door_open := [false, false]
var alarm_shutters: Array[Node3D] = []


func _ready() -> void:
	_build_sky()
	_streets()
	for data: Dictionary in HOUSES:
		_house(data)
	_old_wing()
	_props()
	_street_lamps()
	_car()
	_town_pines()
	_ridges()
	_wall_collision(Vector3(0, 3, 29), Vector3(66, 8, 1))
	_wall_collision(Vector3(0, 3, -64), Vector3(66, 8, 1))
	for side: float in [-1.0, 1.0]:
		_wall_collision(Vector3(side * 25, 3, -18), Vector3(1, 8, 100))
	_wind()
	_environment.ambient_light_energy = 0.7
	_environment.fog_depth_end = 46.0
	Weather.mist(self, Rect2(-20, -58, 40, 76), 16, Weather.flat, Color("#4a5666"), 72)


## Morros de mata, sem a neve do Vale do Corvo.
func _ridges() -> void:
	var soil := _material(Color("#26302c"), "ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(56):
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * rng.randf_range(52, 60), 0, 45.0 - (i / 2) * 6.0)
		_mound(at, rng.randf_range(9, 15), rng.randf_range(6, 11), soil)
	for i in range(9):
		_mound(Vector3(-48 + i * 12, 0, -105), 12.0, 12.0, soil)


func follow(_eye: Vector3) -> void:
	pass


func _streets() -> void:
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(90, 1, 140)
	_shape_collision(self, Vector3(0, -0.5, -18), floor_shape)
	_box(Vector3(0, -0.06, -18), Vector3(90, 0.1, 140), DIRT, false, "ground")
	_box(Vector3(0, -0.005, -18), Vector3(8, 0.02, 100), ASPHALT, false, "stone")
	for i in range(30):
		_box(Vector3(0, 0.012, 24.0 - i * 3.0), Vector3(0.12, 0.004, 1.4), Color("#b79a45"))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 5.4, 0.02, -18), Vector3(2.6, 0.05, 88), Color("#77736c"), false, "stone")


func _solid_wall(at: Vector3, size: Vector3, tone: Color) -> void:
	_box(at, size, tone, true, "plaster")


func _house(data: Dictionary) -> void:
	var at: Vector3 = data.at
	var size: Vector2 = data.size
	var door: float = data.door
	var tone: Color = data.tone
	var half := size / 2.0
	_box(at + Vector3(0, 0.03, 0), Vector3(size.x, 0.05, size.y), Color("#8a7560"), false, "wood_floor")
	_solid_wall(at + Vector3(-door * half.x, 1.6, 0), Vector3(0.24, 3.2, size.y), tone)
	for side: float in [-1.0, 1.0]:
		_solid_wall(at + Vector3(0, 1.6, side * half.y), Vector3(size.x, 3.2, 0.24), tone)
		var segment := (size.y - 2.4) / 2.0
		_solid_wall(at + Vector3(door * half.x, 1.6, side * (1.2 + segment / 2.0)), Vector3(0.24, 3.2, segment), tone)
	_solid_wall(at + Vector3(door * half.x, 2.85, 0), Vector3(0.24, 0.7, 2.4), tone)
	_box(at + Vector3(0, 3.3, 0), Vector3(size.x + 0.5, 0.2, size.y + 0.5), Color("#3a3634"), true, "wood")
	_interior_light(at + Vector3(-door * (half.x - 1.0), 2.6, 0), 2.4, 8.0)
	for z: float in [-half.y + 1.2, half.y - 1.2]:
		var pane := _box(at + Vector3(door * (half.x + 0.13), 1.6, z), Vector3(0.04, 1.1, 1.2), Color("#c89a5c"))
		_glow(pane, Color("#d8a262"), 0.55)
	var sign := Label3D.new()
	sign.text = data.sign
	sign.font_size = 64
	sign.pixel_size = 0.007
	sign.modulate = data.glow
	sign.position = at + Vector3(door * (half.x + 0.2), 3.0, 0)
	sign.rotation.y = door * PI / 2.0
	add_child(sign)
	var neon := OmniLight3D.new()
	neon.position = at + Vector3(door * (half.x + 0.8), 2.8, 0)
	neon.light_color = data.glow
	neon.light_energy = 1.6
	neon.omni_range = 6.5
	add_child(neon)
	# Grade do alarme: desce quando a cidade se volta contra os caçadores.
	var shutter := Node3D.new()
	add_child(shutter)
	var slat_at := at + Vector3(door * half.x, 1.25, 0)
	for i in range(9):
		var slat := _box(slat_at + Vector3(0, -1.1 + i * 0.3, 0), Vector3(0.12, 0.22, 2.4), METAL, false, "metal")
		slat.reparent(shutter)
	var body := _shape_collision(shutter, slat_at, BoxShape3D.new())
	(body.get_child(0) as CollisionShape3D).shape.size = Vector3(0.3, 2.6, 2.4)
	_show_body(shutter, false)
	alarm_shutters.append(shutter)


func _show_body(node: Node3D, on: bool) -> void:
	node.visible = on
	for body: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
		body.set_deferred(&"disabled", not on)


func set_alarm(on: bool) -> void:
	for shutter in alarm_shutters:
		if shutter.visible != on:
			_show_body(shutter, on)


func _old_wing() -> void:
	var center := WING.get_center()
	_box(Vector3(center.x, 0.03, center.y), Vector3(WING.size.x, 0.05, WING.size.y), Color("#6b5a4c"), false, "wood_floor")
	_box(Vector3(center.x, 3.3, center.y), Vector3(WING.size.x + 0.5, 0.2, WING.size.y + 0.5), Color("#33302e"), true, "wood")
	var tone := MOTEL_TONE.darkened(0.2)
	_solid_wall(Vector3(21, 1.6, center.y), Vector3(0.24, 3.2, WING.size.y), tone)
	for z: float in [-58.0, -36.0]:
		_solid_wall(Vector3(center.x, 1.6, z), Vector3(WING.size.x, 3.2, 0.24), tone)
	_solid_wall(Vector3(7, 1.6, -37.4), Vector3(0.24, 3.2, 2.8), tone)
	_solid_wall(Vector3(7, 1.6, -49.6), Vector3(0.24, 3.2, 16.8), tone)
	_solid_wall(Vector3(7, 2.85, -40), Vector3(0.24, 0.7, 2.4), tone)
	# Divisórias dos quartos: corredor em x = 8..13, portas abertas.
	for z: float in [-44.0, -50.0]:
		_solid_wall(Vector3(17, 1.6, z), Vector3(8, 3.2, 0.2), tone)
	for spot: Array in [[-37.2, 2.0], [-42.6, 2.8], [-47.0, 3.4], [-53.0, 4.6], [-57.2, 1.4]]:
		_solid_wall(Vector3(13, 1.6, spot[0]), Vector3(0.2, 3.2, spot[1]), tone)
	for z: float in [-40.0, -52.0]:
		_interior_light(Vector3(9.0, 2.6, z), 1.7, 8.0)
	var sign := Label3D.new()
	sign.text = "ALA ANTIGA — INTERDITADA"
	sign.font_size = 44
	sign.pixel_size = 0.007
	sign.modulate = Color("#b84a3a")
	sign.position = Vector3(6.8, 2.8, -40)
	sign.rotation.y = -PI / 2.0
	add_child(sign)
	_town_door(WING_DOOR)


func _town_door(at: Vector3) -> void:
	var door := Node3D.new()
	add_child(door)
	for i in range(5):
		var plank := _box(at + Vector3(0, 0.35 + i * 0.48, 0), Vector3(0.18, 0.32, 2.45), LOG.darkened(0.08 * i), false, "wood")
		plank.reparent(door)
	var body := _shape_collision(door, at + Vector3.UP * 1.25, BoxShape3D.new())
	(body.get_child(0) as CollisionShape3D).shape.size = Vector3(0.35, 2.6, 2.45)
	town_doors.append(door)


func set_door(number: int, open: bool) -> void:
	var index := number - 1
	if door_open[index] != open:
		door_open[index] = open
		_show_body(town_doors[index], not open)


func _props() -> void:
	# Porta 1: delegacia.
	_town_door(Vector3(-7.5, 0, -24))
	town_doors.push_front(town_doors.pop_back())
	for z: float in [-5.0, 1.0]:
		_box(Vector3(-6.0, 0.7, z), Vector3(0.5, 1.4, 0.45), Color("#8a2f26"), true, "metal")
	var counter := Vector3(14, 0, -9.5)
	_box(counter + Vector3.UP * 0.55, Vector3(0.7, 1.1, 4.0), LOG, true, "wood")
	for z: float in [-5.5, -10.5]:
		_table(Vector3(9.6, 0, z))
	_table(Vector3(-13.5, 0, -0.5))
	_table(Vector3(-13.5, 0, -22))
	_box(Vector3(-16.3, 1.6, -26), Vector3(0.05, 1.0, 1.2), LOG, false, "wood")
	_box(Vector3(-16.26, 1.6, -26), Vector3(0.02, 0.8, 0.95), Color("#c7bb9a"), false, "plaster")
	for side: float in [-1.0, 1.0]:
		_box(Vector3(-16.24, 1.72, -26 + side * 0.16), Vector3(0.012, 0.07, 0.09), Color("#ffffff"))
	_table(Vector3(14, 0, -26))
	# Pele largada no beco atrás do posto.
	var skin := Vector3(-18.0, 0.06, -10.0)
	for i in range(7):
		var fold := _mound(skin + Vector3(0.3 * sin(i * 2.3), 0, 0.3 * cos(i * 1.7)), 0.3, 0.07, _material(Color("#b98e7c"), "plaster"), 1.6)
		# Pele é lisa: não usa o monte irregular de neve e pedra.
		var smooth := SphereMesh.new()
		smooth.radius = 1.0
		smooth.height = 2.0
		fold.mesh = smooth
		fold.rotation.y = i * 0.9
	for side: float in [-1.0, 1.0]:
		_cylinder(Vector3(-12 + side * 2.0, 0.7, -50.5), 0.55, 0.55, 1.4, Color("#5d6b60"), 18, "metal")
		_cylinder(Vector3(-12 + side * 2.0, 1.8, -50.5), 0.12, 0.12, 0.9, METAL, 10, "metal")
	_table(Vector3(-13.5, 0, -45.5))
	# Buraco na parede do porão da ala antiga.
	_box(Vector3(20.85, 0.6, -55), Vector3(0.05, 0.3, 0.5), Color("#050505"))
	_table(Vector3(18, 0, -47))
	_table(Vector3(18, 0, -41))
	clue_points = [
		Vector3(13.7, 1.15, -9.0), Vector3(9.6, 1.15, -5.5), Vector3(-13.5, 1.15, -0.5),
		Vector3(-13.5, 1.15, -22.0), Vector3(-16.2, 1.6, -26.0), Vector3(-18.0, 0.25, -10.0),
		Vector3(20.7, 0.65, -55.0), Vector3(18.0, 1.15, -47.0), Vector3(18.0, 1.15, -41.0),
	]
	for index: int in [0, 1, 2, 3, 7, 8]:
		add_child(Evidence.ledger(clue_points[index] - Vector3.UP * 0.02, index % 2 == 0))


func _street_lamps() -> void:
	for spot: Vector3 in [Vector3(-4.6, 0, 10), Vector3(4.6, 0, -16), Vector3(-4.6, 0, -34), Vector3(4.6, 0, -54)]:
		_cylinder(spot + Vector3.UP * 2.0, 0.07, 0.1, 4.0, METAL, 10, "metal")
		_wall_collision(spot + Vector3.UP, Vector3(0.25, 2.0, 0.25))
		_lantern(spot + Vector3(0, 4.1, 0), 3.2).omni_range = 11.0


func _town_pines() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 909
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	var bark := _material(Color("#4f4540"), "bark")
	var meshes: Array[ArrayMesh] = []
	for kind in range(4):
		meshes.append(builder._tree(bark, needles, kind, true))
	builder.free()
	var batches: Array[Array] = [[], [], [], []]
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var planted := 0
	while planted < 240:
		var at := Vector3(rng.randf_range(-46, 46), 0, rng.randf_range(-78, 42))
		if (absf(at.x) < 25.0 and at.z > -62.0 and at.z < 2.0) or (absf(at.x) < 14.0 and at.z < 30.0 and at.z > -66.0):
			continue
		var height := rng.randf_range(8.0, 14.0)
		batches[planted % 4].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(height, height, height)), at))
		planted += 1
	for kind in range(4):
		_scatter(meshes[kind], batches[kind], null)
