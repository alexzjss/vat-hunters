## São Brás do Vau em blocos: rua única que desce da estrada até a capela, nove prédios,
## seis em que se entra. A origem é o centro da vila no mapa da B1.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const FarmMap := preload("res://scripts/cases/fazenda/farm_map.gd")
const Rig := preload("res://scripts/creatures/townsfolk_rig.gd")

## Prédio -> [distância ao longo da rua, lado, tamanho, parede, entra-se].
const BUILDINGS := {
	"venda": [22.0, -1.0, Vector3(11, 3.3, 8), "siding", true], "oficina": [30.0, 1.0, Vector3(12, 3.6, 9), "planks", true],
	"olivia": [50.0, -1.0, Vector3(10, 3.1, 8), "plaster", true], "norberto": [58.0, 1.0, Vector3(9, 3.0, 7), "planks", true],
	"fechada_1": [78.0, -1.0, Vector3(9, 3.0, 7), "siding_pale", false], "escola": [86.0, 1.0, Vector3(13, 3.4, 8), "whitewash", false],
	"simao": [106.0, -1.0, Vector3(8, 2.9, 7), "plaster_green", true], "fechada_2": [113.0, 1.0, Vector3(9, 3.0, 7), "siding", false],
	"capela": [146.0, 0.0, Vector3(8, 4.6, 14), "whitewash", true],
}
## Rosto provisório de cada um (modelos CC0 já creditados): arquivo e altura.
const FACES := {"cida": ["cida", 1.62], "olivia": ["lurdes", 1.66], "teresa": ["nora", 1.68], "caio": ["nico", 1.76], "norberto": ["sales", 1.74], "simao": ["amaro", 1.7]}
## Morador -> [prédio, x, z, giro]. +Z do prédio olha para a rua.
const HOMES := {"cida": ["venda", -1.6, -1.6, 0.0], "olivia": ["olivia", 2.3, 0.6, 0.5], "teresa": ["olivia", -2.8, -2.0, -0.4],
	"caio": ["oficina", 2.6, -1.4, 0.5], "norberto": ["norberto", -1.4, -1.0, 0.2], "simao": ["capela", 1.9, -1.6, -0.6]}

## Prédio -> {pose: Transform3D no mundo, floor}.
var places: Dictionary = {}
var people: Dictionary = {}
var buyer: Node3D
var _rigs: Array = []


func _ready() -> void:
	var road := _road()
	for id: String in BUILDINGS:
		_building(id, road)
	for id: String in HOMES:
		_person(id)
	_buyer()


## A rua da B1: começo e fim, no espaço da vila.
func _road() -> Array[Vector2]:
	for lane: Dictionary in World.layout.lanes:
		if lane.id == "rua_sao_bras":
			var line: Array[Vector2] = []
			for p: Array in lane.path:
				line.append(Vector2(p[0] - global_position.x, p[1] - global_position.z))
			return line
	return [Vector2(14, -74), Vector2(-2, 82)]


func _along(line: Array[Vector2], far: float) -> Array:
	for i in range(line.size() - 1):
		var length := line[i].distance_to(line[i + 1])
		if far <= length or i == line.size() - 2:
			var way := (line[i + 1] - line[i]).normalized()
			return [line[i] + way * far, way]
		far -= length
	return []


func _building(id: String, line: Array[Vector2]) -> void:
	var entry: Array = BUILDINGS[id]
	var size: Vector3 = entry[2]
	var here := _along(line, entry[0])
	var way: Vector2 = here[1]
	var across := Vector2(-way.y, way.x)
	# O lado -1 fica a oeste de quem desce a rua.
	var spot: Vector2 = here[0] + across * -float(entry[1]) * (size.z * 0.5 + 6.5)
	var face: Vector2 = across * float(entry[1])
	if entry[1] == 0.0:
		spot = here[0] + way * 2.0
		face = -way
	var yaw := atan2(face.x, face.y)
	var y := World.height_at(global_position.x + spot.x, global_position.z + spot.y) - global_position.y
	var pose := Transform3D(Basis(Vector3.UP, yaw), Vector3(spot.x, y, spot.y))
	var b := Builder.new(self, pose)
	b.reach = 520.0
	var enter: bool = entry[4]
	var kind := "window" if enter else "board"
	var gap := size.x * 0.3
	var way_in := {"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.15, "kind": "open" if enter else "door"}
	var look := {"wall": entry[3], "chimney": not enter,
		"front": [{"x": -gap, "w": 1.1, "y": 0.9, "h": 1.15, "kind": kind}, way_in, {"x": gap, "w": 1.1, "y": 0.9, "h": 1.15, "kind": kind}]}
	if id == "oficina":
		look.front = [{"x": -1.6, "w": 4.2, "y": 0.0, "h": 2.7, "kind": "open"}, {"x": 3.8, "w": 1.2, "y": 0.9, "h": 1.1, "kind": "window"}]
		look.roof = "iron"
	elif id == "capela":
		look.front = [{"x": 0.0, "w": 1.8, "y": 0.0, "h": 2.8, "kind": "open"}]
		look.rise = 4.2
		look.left = [{"x": -3.0, "w": 0.8, "y": 1.4, "h": 1.8, "kind": "window"}, {"x": 3.0, "w": 0.8, "y": 1.4, "h": 1.8, "kind": "window"}]
		look.right = look.left
	b.house(size, Vector3.ZERO, look)
	var high := -INF
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		high = maxf(high, b.ground(corner.x * size.x * 0.5, corner.y * size.z * 0.5))
	var floor_y := high + 0.09
	places[id] = {"pose": global_transform * pose, "floor": floor_y, "size": size}
	_step(b, size, floor_y, 4.4 if id == "oficina" else 2.0, -1.6 if id == "oficina" else 0.0)
	if enter:
		_fill(id, b, floor_y, size)
	b.finish()


func _step(b: Builder, size: Vector3, floor_y: float, wide: float, x: float) -> void:
	var foot := b.ground(x, size.z * 0.5 + 1.7)
	var drop := maxf(floor_y - foot, 0.02)
	b.box(Vector3(wide, 0.1, sqrt(1.7 * 1.7 + drop * drop)), Vector3(x, foot + drop * 0.5 - 0.05, size.z * 0.5 + 0.85), "stone", true, Vector3(atan2(drop, 1.7), 0, 0))


func _fill(id: String, b: Builder, y: float, size: Vector3) -> void:
	match id:
		"venda":
			b.box(Vector3(5.0, 1.0, 0.6), Vector3(-1.6, y + 0.5, -0.7), "wood")
			b.box(Vector3(5.2, 0.05, 0.75), Vector3(-1.6, y + 1.02, -0.7), "wood_dark", false)
			for h: float in [0.6, 1.2, 1.8]:
				b.box(Vector3(8.0, 0.05, 0.4), Vector3(0, y + h, -size.z * 0.5 + 0.35), "planks", h == 1.2)
				for i in range(11):
					b.tube(0.07, 0.2, Vector3(-3.6 + i * 0.7, y + h + 0.125, -size.z * 0.5 + 0.35), ["white", "rust", "paint_green", "paint_cream"][i % 4], false, Vector3.ZERO, -1.0, 9)
			b.prop("world/russian_food_cans_01", Vector3(-3.4, y + 1.05, -0.7), 0.4, 0.16)
			b.box(Vector3(1.3, 0.95, 0.03), Vector3(3.6, y + 1.5, -size.z * 0.5 + 0.12), "planks", false)
			b.text("VENDA", Vector3(0, y + 2.85, size.z * 0.5 + 0.16), 0.0, 120, Color("#3a2a1c"))
			b.lamp(Vector3(0, y + 2.5, 0), Color("#ffb566"), 1.4, 7.0)
		"oficina":
			b.box(Vector3(3.2, 0.9, 0.8), Vector3(3.6, y + 0.45, -3.4), "wood_dark")
			b.prop("world/old_tyre", Vector3(-4.6, y, -3.2), 0.0, 0.62)
			b.prop("world/old_tyre", Vector3(-4.6, y + 0.24, -3.2), 0.6, 0.62)
			b.prop("world/barrel_03", Vector3(5.0, y, 2.8), 0.0, 0.95, Vector3(0.6, 0.95, 0.6))
			b.prop("world/covered_car", Vector3(-2.2, y, -1.0), 0.0, 1.45, Vector3(1.9, 1.3, 4.2))
			b.text("OFICINA", Vector3(0, y + 3.2, size.z * 0.5 + 0.16), 0.0, 110, Color("#2c2a26"))
			b.lamp(Vector3(2.5, y + 2.9, 0), Color("#ffb566"), 1.4, 7.0)
		"olivia":
			b.box(Vector3(1.6, 0.06, 1.0), Vector3(-2.6, y + 0.76, -1.2), "wood")
			b.box(Vector3(0.3, 0.74, 0.6), Vector3(-2.6, y + 0.37, -1.2), "wood_dark")
			FarmMap.worn(b.prop("painted_wooden_chair_01", Vector3(-3.6, y, -1.2), PI * 0.5, 0.95))
			b.prop("rockingchair_01", Vector3(3.4, y, -1.2), -0.7, 1.05, Vector3(0.6, 0.9, 0.7))
			b.prop("barrel_stove", Vector3(0.4, y, -3.2), 0.0, 1.0, Vector3(0.6, 1.0, 0.6))
			b.prop("GothicCabinet_01", Vector3(4.3, y, -3.0), -PI * 0.5, 1.9, Vector3(0.9, 1.9, 0.5))
			b.lamp(Vector3(0, y + 2.4, -0.6), Color("#ffb566"), 1.4, 7.0)
		"norberto":
			b.box(Vector3(1.2, 0.06, 0.8), Vector3(2.4, y + 0.76, -2.2), "wood")
			b.box(Vector3(0.9, 0.74, 0.5), Vector3(2.4, y + 0.37, -2.2), "wood_dark")
			b.prop("vila/old_bed_frame", Vector3(-3.3, y, -2.1), 0.0, 1.0, Vector3(1.1, 0.6, 1.9))
			b.box(Vector3(0.42, 0.34, 0.34), Vector3(3.4, y + 0.17, 1.8), "cloth", true)
			for x: float in [-0.1, 0.1]:
				b.box(Vector3(0.1, 0.28, 0.28), Vector3(3.0 + x, y + 0.14, 2.4), "tar", false)
			b.lamp(Vector3(0, y + 2.3, 0), Color("#ffb566"), 1.0, 6.0)
		"simao":
			b.prop("vila/old_bed_frame", Vector3(-2.6, y, -2.2), 0.0, 1.0, Vector3(1.1, 0.6, 1.9))
			b.prop("vila/rusted_spade_01", Vector3(3.2, y, -2.9), 0.4, 1.3)
		"capela":
			for i in range(4):
				for side: float in [-1.0, 1.0]:
					b.prop("vila/painted_wooden_bench", Vector3(side * 2.1, y, 5.0 - i * 1.5), PI, 0.85, Vector3(1.6, 0.5, 0.5))
			b.box(Vector3(2.2, 0.85, 0.8), Vector3(0, y + 0.42, -2.6), "stone")
			b.box(Vector3(1.6, 1.0, 0.6), Vector3(-2.6, y + 0.5, -5.6), "wood_dark")
			b.box(Vector3(0.12, 2.2, 0.1), Vector3(0, y + 2.5, -6.8), "wood_dark", false)
			b.box(Vector3(1.2, 0.12, 0.1), Vector3(0, y + 2.9, -6.8), "wood_dark", false)
			b.box(Vector3(0.14, 2.4, 0.14), Vector3(0, y + 9.2, 6.6), "wood_dark", false)
			b.box(Vector3(1.2, 0.14, 0.14), Vector3(0, y + 9.6, 6.6), "wood_dark", false)
			b.lamp(Vector3(0, y + 3.2, -2.0), Color("#ffb566"), 1.2, 8.0)


## Ponto de um prédio no mundo.
func at(building: String, x: float, lift: float, z: float) -> Vector3:
	return (places[building].pose as Transform3D) * Vector3(x, places[building].floor + lift, z)


func inside(point: Vector3) -> String:
	for id: String in places:
		var p: Vector3 = (places[id].pose as Transform3D).affine_inverse() * point
		var size: Vector3 = places[id].size
		if absf(p.x) < size.x * 0.5 and absf(p.z) < size.z * 0.5 and p.y > -1.0 and p.y < size.y:
			return id
	return ""


func _figure(file: String, tall: float) -> Node3D:
	var figure := Node3D.new()
	var model := HeroModel.load_model("townsfolk/" + file)
	if model != null and HeroModel.fit(model, PI, Vector3.AXIS_Y, tall, Vector3.ZERO):
		figure.add_child(model)
		var rig := Rig.new()
		if rig.bind(model, figure, hash(file) % 7):
			rig.animate(1.0, 0.0)
			figure.set_meta(&"rig", rig)
	return figure


func _person(id: String) -> void:
	var home: Array = HOMES[id]
	var figure := _figure(FACES[id][0], FACES[id][1])
	add_child(figure)
	figure.global_position = at(home[0], home[1], 0.0, home[2])
	# A frente do modelo é -Z; o prédio olha para a rua em +Z.
	figure.global_rotation.y = (places[home[0]].pose as Transform3D).basis.get_euler().y + PI + float(home[3])
	people[id] = figure
	if figure.has_meta(&"rig"):
		_rigs.append(figure.get_meta(&"rig"))


## O comprador, sobre a pedra da capela, coberto até o peito.
func _buyer() -> void:
	buyer = Node3D.new()
	add_child(buyer)
	buyer.global_transform = (places.capela.pose as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, places.capela.floor + 0.98, -2.6))
	var body := _figure("bento", 1.76)
	# Deitado de costas, cabeça para a esquerda de quem entra.
	body.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.88, 0, 0))
	buyer.add_child(body)
	var cloth := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.72, 0.3, 0.72)
	cloth.mesh = mesh
	cloth.position = Vector3(0.58, 0.02, 0)
	cloth.material_override = Art.skin("white")
	buyer.add_child(cloth)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(global_position) > 160.0:
		return
	for rig: Object in _rigs:
		rig.call(&"animate", delta, 0.0)
