## Remanso Fundo de dia, em blocos: a rua, a capela, o casarão de dois andares com um quarto a
## menos, a serraria e os três covis. As medidas são as da planta aprovada (docs/secoes/C5_planta.jpg),
## em metros a partir do centro, x para leste e y para o norte. Dentro de um prédio, a frente é +Z.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Paths := preload("res://scripts/cases/remanso/fundo_ground.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")

const PLACE := "case_05_mulher_de_branco"
const TALL := 2.9
## Prédio -> [lado oeste, fachada, largura, fundo, olha para (1 sul, -1 norte), parede, entra-se, letreiro].
const TOWN := {
	"school": [-60.0, 25.5, 13.0, 8.0, 1.0, "siding_pale", true, "ESCOLA"], "clinic": [-41.0, 25.5, 10.0, 7.5, 1.0, "plaster", true, "CONSULTÓRIO"],
	"shut_1": [-26.0, 25.5, 9.0, 7.5, 1.0, "siding", false, ""], "store": [-10.0, 25.5, 10.4, 8.5, 1.0, "siding", true, "ARMAZÉM"],
	"garage": [16.0, 25.5, 9.0, 8.0, 1.0, "iron", false, "OFICINA"],
	"genesio": [-60.0, 14.5, 9.8, 7.5, -1.0, "planks", true, ""], "shut_2": [-44.0, 14.5, 9.0, 7.5, -1.0, "plaster", false, ""],
	"shut_3": [-30.0, 14.5, 9.0, 7.5, -1.0, "siding", false, ""], "station": [-14.0, 14.5, 10.0, 8.0, -1.0, "brick", true, "DELEGACIA"],
}
const YARD := Rect2(4, -5.5, 18, 15)
const CARS: Array[Vector2] = [Vector2(7.6, 0.8), Vector2(13.0, 0.8), Vector2(18.4, 0.8)]
const BUST := Vector2(8, 23.2)
const CHAPEL := Vector2(-62, 58.5)
const STONES: Array[Vector2] = [Vector2(-71, 58), Vector2(-72.6, 58)]
const SHRINE := Vector2(-55, 52)
const TOMB := Vector2(-52, 62)
const MILL := Vector2(147.5, -73)
const BODY := Vector2(37.9, -112.6)
## Covil -> [água fria, estaca com a linha, água de sempre]
const LAIRS := {"bridge": [Vector2(120.5, -106.6), Vector2(124.4, -101.6), Vector2(124, -108.5)], "wheel": [Vector2(165.5, -90), Vector2(161.5, -93.2), Vector2(166, -95)],
	"boat": [Vector2(48.5, -105.5), Vector2(46.3, -100), Vector2(53, -105)]}
## Morador -> [modelo emprestado de Porto Amaro, prédio, x, z, giro].
const HOMES := {
	"zefa": ["rosalia", "", 0.0, 0.0, 0.0], "queiroz": ["donato", "station", 0.8, -1.7, 0.0], "sales": ["otavio", "clinic", 1.0, -1.5, 0.0],
	"odete": ["lurdes", "store", -0.6, -2.0, 0.0], "genesio": ["evaristo", "genesio", 1.6, -1.0, -0.3], "marina": ["irene", "school", -1.4, -2.0, 0.0],
}
## Paredes do casarão em que se pode riscar: [x, altura, z, giro]. As três primeiras dão para o quarto que falta.
const WALLS := {"corridor": [0.5, 1.45, -1.8, 0.0], "music": [-1.4, 1.45, -4.0, -PI * 0.5], "office": [2.4, 1.45, -4.0, PI * 0.5],
	"dining": [-5.3, 1.45, -0.2, 0.0], "hall": [-0.8, 1.45, 4.9, PI * 0.5], "above": [-5.4, 4.5, 0.1, PI]}

## Prédio -> {pose no mundo, floor, size}.
var places: Dictionary = {}
var people: Dictionary = {}
var lair := ""
var built_in := 0
var valter: Node3D
## Parede falsa -> [inteira, derrubada].
var plugs: Dictionary = {}
## O carro de Valter e a luz da serraria, que mudam com as voltas da noite.
var valter_car_node: Node3D
var mill_glow: Array[Node3D] = []
var _lady: Node3D
var _watcher: Node3D
var _chalk: Node3D
var _chalked := ""


func build() -> void:
	var start := Time.get_ticks_msec()
	position = Vector3(Ground.CENTER.x, 0, Ground.CENTER.y)
	for id: String in TOWN:
		_building(id)
	_yard()
	_square()
	_chapel()
	_manor()
	_gate()
	_sawmill()
	_lairs()
	_trail()
	_road_marks()
	for who: String in HOMES:
		_person(who)
	_dead_man()
	_curve()
	built_in = Time.get_ticks_msec() - start


# --- contas de lugar ---

func spot(at: Vector2, lift := 0.0) -> Vector3:
	return Ground.ground_at(at, lift)


func at(building: String, x: float, lift: float, z: float) -> Vector3:
	return (places[building].pose as Transform3D) * Vector3(x, places[building].floor + lift, z)


func turn(building: String) -> float:
	return (places[building].pose as Transform3D).basis.get_euler().y


func inside(point: Vector3) -> String:
	for id: String in places:
		var p: Vector3 = (places[id].pose as Transform3D).affine_inverse() * point
		var size: Vector3 = places[id].size
		if absf(p.x) < size.x * 0.5 and absf(p.z) < size.z * 0.5 and p.y > places[id].floor - 1.0 and p.y < places[id].floor + size.y:
			return id
	return ""


## Ponto no espaço do casarão, com a altura a partir do piso.
func in_manor(point: Vector3) -> Vector3:
	return (places.manor.pose as Transform3D).affine_inverse() * point - Vector3(0, places.manor.floor, 0)


func _builder(at_spot: Vector2, yaw := 0.0, lift := 0.0) -> Builder:
	var b := Builder.new(self, Transform3D(Basis(Vector3.UP, yaw), spot(at_spot, lift) - global_position))
	b.reach = 420.0
	return b


func _enter(id: String, b: Builder, size: Vector3) -> float:
	var high := -INF
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		high = maxf(high, b.ground(corner.x * size.x * 0.5, corner.y * size.z * 0.5))
	places[id] = {"pose": b.root.global_transform, "floor": high + 0.09, "size": size}
	return high + 0.09


## A rampa da soleira até o chão.
func _step(b: Builder, x: float, z: float, y: float, wide: float) -> void:
	var foot := b.ground(x, z + 1.6)
	var drop := maxf(y - foot, 0.02)
	b.box(Vector3(wide + 0.5, 0.1, sqrt(2.56 + drop * drop)), Vector3(x, foot + drop * 0.5 - 0.05, z + 0.8), "concrete", true, Vector3(atan2(drop, 1.6), 0, 0))


# --- a rua ---

func _building(id: String) -> void:
	var entry: Array = TOWN[id]
	var size := Vector3(entry[2], TALL, entry[3])
	var south: bool = entry[4] > 0.0
	var b := _builder(Vector2(entry[0] + size.x * 0.5, entry[1] + size.z * 0.5 * (1.0 if south else -1.0)), 0.0 if south else PI)
	var open: bool = entry[6]
	var kind := "open" if open else ("board" if id == "shut_2" else "window")
	var gap := size.x * 0.31
	b.house(size, Vector3.ZERO, {"wall": entry[5], "chimney": id in ["genesio", "shut_3"], "roof": "iron" if id == "garage" else "shingles",
		"front": [{"x": -gap, "w": 1.3, "y": 0.9, "h": 1.2, "kind": kind}, {"x": 0.0, "w": 1.25, "y": 0.0, "h": 2.15, "kind": "open" if open else "door"}, {"x": gap, "w": 1.3, "y": 0.9, "h": 1.2, "kind": kind}]})
	var y := _enter(id, b, size)
	_step(b, 0.0, size.z * 0.5, y, 1.25)
	if entry[7] != "":
		b.box(Vector3(entry[7].length() * 0.36 + 0.8, 0.6, 0.08), Vector3(0, y + 2.55, size.z * 0.5 + 0.16), "wood_dark", false)
		b.text(entry[7], Vector3(0, y + 2.55, size.z * 0.5 + 0.22), 0.0, 80, Color("#d8c9a4"), 0.0045)
	if open:
		b.box(Vector3(size.x - 0.1, 0.06, size.z - 0.1), Vector3(0, y + size.y - 0.05, 0), "planks", false)
		call("_fill_" + id, b, y, size)
		b.lamp(Vector3(0, y + 2.5, 0.4), Color("#ffb566"), 3.4, 10.0)
	b.finish()


func _table(b: Builder, at_spot: Vector3, size: Vector2, skin := "wood", tall := 0.78) -> void:
	b.box(Vector3(size.x, 0.05, size.y), at_spot + Vector3(0, tall, 0), skin)
	for x: float in [-1.0, 1.0]:
		b.box(Vector3(0.08, tall, size.y - 0.1), at_spot + Vector3(x * (size.x * 0.5 - 0.1), tall * 0.5, 0), "wood_dark")


func _bed(b: Builder, at_spot: Vector3, size: Vector2, skin := "cloth") -> void:
	b.box(Vector3(size.x, 0.34, size.y), at_spot + Vector3(0, 0.17, 0), "wood_dark")
	b.box(Vector3(size.x - 0.06, 0.18, size.y - 0.06), at_spot + Vector3(0, 0.42, 0), skin, false)
	b.box(Vector3(size.x, 1.0, 0.08), at_spot + Vector3(0, 0.5, -size.y * 0.5), "wood_dark")
	b.box(Vector3(size.x * 0.7, 0.1, 0.34), at_spot + Vector3(0, 0.55, -size.y * 0.5 + 0.3), "white", false)


func _fill_school(b: Builder, y: float, _size: Vector3) -> void:
	_table(b, Vector3(-1.4, y, -1.1), Vector2(1.7, 0.7), "wood_dark")
	b.box(Vector3(4.4, 1.3, 0.06), Vector3(-1.4, y + 1.55, -3.86), "tar", false)
	b.box(Vector3(4.6, 0.06, 0.12), Vector3(-1.4, y + 0.87, -3.84), "wood", false)
	for row in range(2):
		for i in range(4):
			var x := -4.6 + i * 2.6 + (0.9 if i > 1 else 0.0)
			_table(b, Vector3(x, y, 0.9 + row * 1.5), Vector2(0.9, 0.5), "wood", 0.66)
			b.box(Vector3(0.8, 0.36, 0.3), Vector3(x, y + 0.18, 1.45 + row * 1.5), "wood", false)
	b.box(Vector3(0.04, 1.1, 1.5), Vector3(6.38, y + 1.5, -1.0), "paper", false)
	b.box(Vector3(1.4, 1.7, 0.4), Vector3(4.6, y + 0.85, -3.6), "wood_dark")


func _fill_clinic(b: Builder, y: float, _size: Vector3) -> void:
	_table(b, Vector3(1.0, y, -0.7), Vector2(1.7, 0.8), "wood_dark")
	_bed(b, Vector3(-3.9, y, -2.3), Vector2(0.85, 1.9), "white")
	b.box(Vector3(1.5, 1.8, 0.4), Vector3(3.6, y + 0.9, -3.4), "white")
	_table(b, Vector3(-2.0, y, -3.1), Vector2(0.9, 0.5), "metal", 0.85)
	for i in range(3):
		b.box(Vector3(0.5, 0.45, 0.5), Vector3(-4.4, y + 0.22, 0.6 + i * 0.8), "wood_dark")


func _fill_store(b: Builder, y: float, size: Vector3) -> void:
	b.box(Vector3(6.4, 1.0, 0.6), Vector3(-0.6, y + 0.5, -1.0), "wood_dark")
	for h: float in [0.6, 1.2, 1.8]:
		b.box(Vector3(size.x - 1.0, 0.05, 0.36), Vector3(0, y + h, -3.9), "wood", h == 1.2)
		for i in range(14):
			b.box(Vector3(0.26, 0.2 + 0.05 * (i % 3), 0.22), Vector3(-4.2 + i * 0.64, y + h + 0.14, -3.9), ["paint_red", "paint_cream", "paint_green", "rust", "paint_blue"][(i + int(h * 5)) % 5], false)
	b.box(Vector3(0.44, 0.3, 0.36), Vector3(1.4, y + 1.15, -1.0), "metal", false)
	for i in range(3):
		b.prop("world/barrel_03", Vector3(-4.2, y, 1.0 + i * 0.9), i, 0.95, Vector3(0.6, 0.95, 0.6))
	_table(b, Vector3(3.7, y, 0.8), Vector2(1.5, 1.0))
	# O molde de noiva, de papel, no manequim.
	b.tube(0.03, 0.9, Vector3(4.4, y + 0.45, -2.2), "wood_dark")
	b.tube(0.2, 0.55, Vector3(4.4, y + 1.2, -2.2), "paper", false, Vector3.ZERO, 0.17, 14)
	b.tube(0.42, 0.7, Vector3(4.4, y + 0.6, -2.2), "paper", false, Vector3.ZERO, 0.2, 14)


func _fill_genesio(b: Builder, y: float, _size: Vector3) -> void:
	_table(b, Vector3(-2.0, y, 0.3), Vector2(1.3, 0.9))
	_bed(b, Vector3(-4.0, y, -2.5), Vector2(1.0, 1.9))
	b.prop("barrel_stove", Vector3(4.0, y, -2.9), 0.0, 1.0, Vector3(0.6, 1.0, 0.6))
	b.box(Vector3(2.0, 0.9, 0.6), Vector3(1.6, y + 0.45, -3.3), "planks")
	# As tábuas em que ele faz conta, e a marreta.
	b.box(Vector3(1.5, 0.3, 0.04), Vector3(1.6, y + 1.5, -3.64), "wood", false)
	b.tube(0.02, 0.9, Vector3(4.6, y + 0.45, 1.6), "wood", false, Vector3(0, 0, 0.16))
	b.box(Vector3(0.12, 0.12, 0.26), Vector3(4.68, y + 0.92, 1.6), "metal", false)


func _fill_station(b: Builder, y: float, _size: Vector3) -> void:
	_table(b, Vector3(0.8, y, -0.9), Vector2(1.9, 0.9), "wood_dark")
	for i in range(12):
		b.tube(0.018, 2.7, Vector3(-2.4, y + 1.35, -3.7 + i * 0.24), "metal", false, Vector3.ZERO, -1.0, 7)
	b.block(Vector3(0.08, 2.7, 2.9), Transform3D(Basis.IDENTITY, Vector3(-2.4, y + 1.35, -2.4)))
	b.box(Vector3(1.9, 0.42, 0.7), Vector3(-3.8, y + 0.21, -3.4), "concrete")
	for i in range(3):
		b.box(Vector3(0.5, 1.3, 0.55), Vector3(2.6 + i * 0.54, y + 0.65, -3.55), "metal")


func _yard() -> void:
	var b := _builder(Vector2.ZERO)
	var post := func(at_spot: Vector2) -> Vector3: return spot(at_spot) - b.root.global_position
	var corners: Array[Vector2] = [YARD.position, YARD.position + Vector2(YARD.size.x, 0), YARD.end, YARD.position + Vector2(0, YARD.size.y)]
	for i in range(4):
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var count := int(from.distance_to(to) / 1.5)
		for k in range(count):
			var p := from.lerp(to, float(k) / count)
			var q := from.lerp(to, float(k + 1) / count)
			# O portão do pátio, para a rua.
			if i == 2 and absf(p.lerp(q, 0.5).x - 13.0) < 1.6:
				continue
			var low: Vector3 = post.call(p)
			b.box(Vector3(0.1, 1.9, 0.1), low + Vector3(0, 0.75, 0), "wood_dark", false)
			var flat := Vector3(absf(q.x - p.x) + 0.04, 1.3, absf(q.y - p.y) + 0.04)
			for h: float in [0.35, 0.85, 1.35]:
				b.box(Vector3(flat.x, 0.12, flat.z), low + Vector3((q.x - p.x) * 0.5, h, -(q.y - p.y) * 0.5), "planks", false)
			b.block(flat + Vector3(0, 0.6, 0), Transform3D(Basis.IDENTITY, low + Vector3((q.x - p.x) * 0.5, 0.8, -(q.y - p.y) * 0.5)))
	b.finish()
	for i in range(3):
		_car(car_pose(i), ["paint_green", "paint_cream", "paint_blue"][i])


func car_pose(index: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, [0.05, -0.08, 0.03][index]), spot(CARS[index]))


## O carro de Valter, diante do portão.
func valter_car() -> Transform3D:
	var road := Ground.pose(Ground.mark(Ground.GATE) + 9.0)
	var side := road.origin - road.basis.x * 4.9
	return Transform3D(road.basis, Vector3(side.x, World.height_at(side.x, side.z), side.z))


## Um sedã em blocos, com a frente em -Z; aberto em cima para se olhar dentro. O carona fica em +X.
func _car(pose: Transform3D, paint: String) -> Node3D:
	var b := Builder.new(self, Transform3D(pose.basis, pose.origin - global_position))
	b.box(Vector3(1.7, 0.3, 4.3), Vector3(0, 0.45, 0), paint)
	b.box(Vector3(1.6, 0.34, 1.25), Vector3(0, 0.77, -1.5), paint)
	b.box(Vector3(1.6, 0.34, 0.95), Vector3(0, 0.77, 1.65), paint)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.08, 0.38, 2.1), Vector3(side * 0.81, 0.77, 0.15), paint)
		# Seco, de porta fechada.
		b.box(Vector3(0.05, 0.03, 0.15), Vector3(side * 0.87, 0.84, 0.2), "chrome", false)
		for z: Array in [[-0.72, 0.42, -0.5], [1.05, -0.42, 0.3]]:
			b.box(Vector3(0.05, 0.62, 0.05), Vector3(side * 0.7, 1.22, z[0]), paint, false, Vector3(z[2], 0, side * 0.16))
		b.box(Vector3(0.56, 0.2, 0.52), Vector3(side * 0.39, 0.7, 0.05), "cloth", false)
		b.box(Vector3(0.56, 0.6, 0.12), Vector3(side * 0.39, 1.02, 0.34), "cloth", false, Vector3(0.14, 0, 0))
		for z: float in [-1.4, 1.35]:
			b.tube(0.33, 0.2, Vector3(side * 0.77, 0.33, z), "black", false, Vector3(0, 0, PI * 0.5))
		b.box(Vector3(0.3, 0.14, 0.05), Vector3(side * 0.55, 0.76, -2.15), "chrome", false)
	b.box(Vector3(1.5, 0.26, 0.24), Vector3(0, 0.98, -0.74), "tar", false)
	b.box(Vector3(1.34, 0.05, 1.3), Vector3(0, 1.5, 0.28), paint, false)
	b.tube(0.18, 0.03, Vector3(-0.39, 1.06, -0.5), "black", false, Vector3(1.15, 0, 0), -1.0, 16)
	# O rádio, a chave, e o espelho virado para quem ia ao lado.
	b.box(Vector3(0.24, 0.08, 0.02), Vector3(0.02, 1.0, -0.61), "chrome", false)
	b.box(Vector3(0.03, 0.05, 0.05), Vector3(-0.2, 0.98, -0.6), "chrome", false)
	b.box(Vector3(0.24, 0.07, 0.03), Vector3(0, 1.38, -0.42), "chrome", false, Vector3(0, 0.75, 0))
	return b.finish()


func _square() -> void:
	var b := _builder(BUST)
	b.box(Vector3(0.9, 0.3, 0.9), Vector3(0, 0.1, 0), "stone")
	b.box(Vector3(0.62, 1.2, 0.56), Vector3(0, 0.8, 0), "stone")
	b.box(Vector3(0.6, 0.38, 0.32), Vector3(0, 1.58, 0), "iron", false)
	b.rock(Vector3(0.34, 0.42, 0.36), Vector3(0, 1.96, 0), 5, "iron", false)
	b.box(Vector3(0.46, 0.24, 0.02), Vector3(0, 0.95, 0.29), "chrome", false)
	b.text("AUGUSTO VIDAL", Vector3(0, 1.0, 0.31), 0.0, 24, Color("#241d14"), 0.002)
	b.text("Com jeito, tudo se ajeita.", Vector3(0, 0.91, 0.31), 0.0, 20, Color("#241d14"), 0.002)
	b.finish()
	# A bomba da entrada e a placa que já diz o nome da cidade.
	var pump := _builder(Vector2(66, 27.5))
	pump.box(Vector3(4.0, 0.16, 1.6), Vector3(0, 0.05, 0), "concrete")
	pump.box(Vector3(0.6, 1.6, 0.42), Vector3(0, 0.9, 0), "paint_red")
	for x: float in [-1.7, 1.7]:
		pump.tube(0.07, 3.0, Vector3(x, 1.5, 0), "metal", true)
	pump.box(Vector3(4.6, 0.14, 2.6), Vector3(0, 3.05, 0), "iron", false)
	pump.finish()
	var plate := _builder(Vector2(118, 26), PI * 0.5)
	for x: float in [-1.1, 1.1]:
		plate.tube(0.06, 2.4, Vector3(x, 1.1, 0), "wood_dark", true)
	plate.box(Vector3(2.7, 0.7, 0.07), Vector3(0, 1.95, 0), "planks", false)
	plate.text("REMANSO FUNDO", Vector3(0, 1.95, 0.06), 0.0, 58)
	plate.finish()
	for x: float in [-50.0, -20.0, 12.0, 50.0, 90.0]:
		var post := _builder(Vector2(x, 15.9))
		post.tube(0.09, 5.4, Vector3(0, 2.5, 0), "wood_dark", true)
		post.box(Vector3(1.2, 0.1, 0.1), Vector3(0, 4.8, 0), "wood_dark", false)
		post.finish()


func _chapel() -> void:
	# A cumeeira corre no comprimento: a empena com a porta olha para a cidade.
	var b := _builder(CHAPEL, -PI * 0.5)
	var size := Vector3(13, 4.2, 8)
	var panes := [{"x": -3.0, "w": 0.8, "y": 1.5, "h": 1.7, "kind": "window"}, {"x": 3.0, "w": 0.8, "y": 1.5, "h": 1.7, "kind": "window"}]
	b.house(size, Vector3.ZERO, {"wall": "whitewash", "rise": 3.0, "front": panes, "back": panes, "right": [{"x": 0.0, "w": 1.5, "y": 0.0, "h": 2.5, "kind": "door"}]})
	var y := _enter("chapel", b, size)
	b.box(Vector3(1.1, 0.16, 3.0), Vector3(size.x * 0.5 + 0.6, y - 0.05, 0), "stone")
	b.box(Vector3(0.12, 1.4, 0.12), Vector3(size.x * 0.5 - 0.1, y + 7.7, 0), "wood_dark", false)
	b.box(Vector3(0.12, 0.12, 0.8), Vector3(size.x * 0.5 - 0.1, y + 7.95, 0), "wood_dark", false)
	b.finish()
	# Duas pedras pequenas; a menor é a da direita.
	for i in range(2):
		var stone := _builder(STONES[i])
		var tall := 0.46 - i * 0.1
		# Alguém tira o mato.
		stone.paved(Vector2(1.9, 3.0), Vector3(0, 0, 0.5))
		stone.box(Vector3(0.42 - i * 0.06, tall, 0.13), Vector3(0, tall * 0.5 - 0.04, 0), "concrete", true, Vector3(0.05, 0.1 * i, 0.03))
		stone.box(Vector3(0.6, 0.02, 1.0 - i * 0.2), Vector3(0, 0.01, 0.62 - i * 0.1), "dirt", false)
		stone.finish()
	# O oratório: o santo na caixa de vidro, e o que Zefa guardou atrás dele.
	var saint := _builder(SHRINE, PI * 0.5)
	saint.box(Vector3(0.5, 1.0, 0.5), Vector3(0, 0.45, 0), "stone")
	for side: float in [-1.0, 1.0]:
		saint.box(Vector3(0.05, 0.7, 0.5), Vector3(side * 0.28, 1.3, 0), "wood_dark", false)
	saint.box(Vector3(0.74, 0.06, 0.6), Vector3(0, 1.68, 0), "wood_dark", false)
	saint.tube(0.07, 0.42, Vector3(0, 1.16, -0.02), "paint_blue", false, Vector3.ZERO, 0.04)
	saint.rock(Vector3(0.1, 0.12, 0.1), Vector3(0, 1.41, -0.02), 3, "candle", false)
	saint.finish()
	# O jazigo de Augusto: uma fresta na porta, e um caixão em cima de dois cavaletes.
	var tomb := _builder(TOMB, PI * 0.5)
	var skin := "stone"
	tomb.box(Vector3(2.7, 0.3, 3.1), Vector3(0, 0.05, 0), skin)
	tomb.wall(2.5, 2.3, Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 1.4)), skin, [{"x": 0.0, "w": 0.55, "y": 1.1, "h": 0.5, "kind": "open", "trim": "iron"}])
	tomb.wall(2.5, 2.3, Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -1.4)), skin)
	for side: float in [-1.0, 1.0]:
		tomb.wall(2.8, 2.3, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side * 1.2, 0.2, 0)), skin)
	tomb.box(Vector3(2.9, 0.18, 3.2), Vector3(0, 2.58, 0), skin)
	tomb.text("AUGUSTO VIDAL", Vector3(0, 2.15, 1.5), 0.0, 40, Color("#2a2620"), 0.004)
	for z: float in [-0.9, 0.3]:
		tomb.box(Vector3(0.9, 0.5, 0.1), Vector3(0, 0.45, z), "wood_dark", false)
	tomb.box(Vector3(0.72, 0.4, 1.9), Vector3(0, 0.92, -0.3), "wood_dark", false)
	# A tampa correu para o lado: dentro, pinho serrado.
	tomb.box(Vector3(0.74, 0.05, 1.9), Vector3(0.38, 1.13, -0.34), "wood_dark", false, Vector3(0, 0.06, 0.2))
	for i in range(4):
		tomb.box(Vector3(0.13, 0.04, 1.7), Vector3(-0.28 + i * 0.15, 1.14 + 0.02 * (i % 2), -0.3), "wood", false, Vector3(0, 0.02 * (i - 1), 0))
	var glow := tomb.lamp(Vector3(0, 1.9, 0.5), Color("#aeb9c4"), 0.5, 2.6)
	glow.shadow_enabled = false
	tomb.finish()


# --- o casarão ---

func _manor() -> void:
	var b := _builder(Ground.HOUSE, PI * 0.5)
	var size := Vector3(13, 6.0, 12)
	b.paved(Vector2(13, 12), Vector3.ZERO)
	var y := _enter("manor", b, size)
	var up := y + 3.05
	b.box(Vector3(13.2, 1.6, 12.2), Vector3(0, y - 0.83, 0), "rubble")
	b.box(Vector3(12.9, 0.03, 11.9), Vector3(0, y - 0.01, 0), "floor", false)
	var skin := "siding"
	var inner := "plaster"
	# Paredes ao longo de X e de Z, com os vãos ditos em metros da casa.
	var along_x := func(x0: float, x1: float, z: float, low: float, tall: float, wall: String, holes: Array = [], back := false) -> void:
		var middle := (x0 + x1) * 0.5
		var cuts := holes.map(func(h: Dictionary) -> Dictionary: return h.merged({"x": (float(h.x) - middle) * (-1.0 if back else 1.0)}, true))
		b.wall(x1 - x0, tall, Transform3D(Basis(Vector3.UP, PI if back else 0.0), Vector3(middle, low, z)), wall, cuts)
	var along_z := func(z0: float, z1: float, x: float, low: float, tall: float, wall: String, holes: Array = []) -> void:
		var middle := (z0 + z1) * 0.5
		var cuts := holes.map(func(h: Dictionary) -> Dictionary: return h.merged({"x": middle - float(h.x)}, true))
		b.wall(z1 - z0, tall, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, low, middle)), wall, cuts)
	var pane := func(x: float) -> Dictionary: return {"x": x, "w": 1.1, "y": 0.9, "h": 1.5, "kind": "window"}
	var gap := func(x: float, wide := 1.15) -> Dictionary: return {"x": x, "w": wide, "y": 0.0, "h": 2.2, "kind": "open"}
	# Por fora: quatro janelas nos fundos do térreo, e nenhuma em cima.
	along_x.call(-6.5, 6.5, 6.0, y, 3.05, skin, [pane.call(-4.0), gap.call(0.8, 1.4), pane.call(4.4)])
	along_x.call(-6.5, 6.5, 6.0, up, 2.95, skin, [pane.call(-4.0), pane.call(0.8), pane.call(4.4)])
	along_x.call(-6.5, 6.5, -6.0, y, 3.05, skin, [pane.call(-4.35), pane.call(-2.35), pane.call(0.55), pane.call(4.45)], true)
	along_x.call(-6.5, 6.5, -6.0, up, 2.95, skin, [], true)
	for x: float in [-6.5, 6.5]:
		along_z.call(-6.0, 6.0, x, y, 3.05, skin, [pane.call(3.0)] if x < 0.0 else [])
		along_z.call(-6.0, 6.0, x, up, 2.95, skin, [pane.call(-3.8)])
	for x: float in [-6.5, 6.5]:
		for z: float in [-6.0, 6.0]:
			b.box(Vector3(0.24, 6.0, 0.24), Vector3(x, y + 3.0, z), "wood_dark", false)
	# Térreo: os fundos têm três cômodos, e só dois têm porta.
	along_x.call(-6.5, -0.2, -1.9, y, 3.0, inner, [gap.call(-2.05)])
	along_x.call(1.2, 6.5, -1.9, y, 3.0, inner, [gap.call(3.45)])
	for x: float in [-1.3, 2.3]:
		along_z.call(-6.0, -4.7, x, y, 3.0, inner)
		along_z.call(-3.3, -1.9, x, y, 3.0, inner)
	# Os três trechos que escondem o quarto: de noite, a marreta os derruba.
	for plug: Array in [["corridor", Vector3(0.5, y, -1.9), 0.0], ["music", Vector3(-1.3, y, -4.0), PI * 0.5], ["office", Vector3(2.3, y, -4.0), PI * 0.5]]:
		_plug(b, plug[0], plug[1], plug[2], inner)
	along_x.call(-6.5, 6.5, -0.3, y, 3.0, inner, [gap.call(-3.9), gap.call(1.3), gap.call(4.5)])
	along_z.call(-0.3, 6.0, -0.9, y, 3.0, inner, [gap.call(3.15, 1.3)])
	along_z.call(-0.3, 6.0, 2.5, y, 3.0, inner, [gap.call(3.15, 1.3)])
	# O rodapé do corredor: no meio, a madeira é outra.
	for part: Array in [[-6.4, -2.65, "wood_dark"], [-1.45, -0.2, "planks"], [1.2, 2.3, "planks"], [2.3, 2.85, "wood_dark"], [4.05, 6.4, "wood_dark"]]:
		b.box(Vector3(part[1] - part[0], 0.16, 0.03), Vector3((part[0] + part[1]) * 0.5, y + 0.1, -1.8), part[2], false)
	# O andar de cima, com o vão da escada.
	for slab: Array in [[-6.5, 5.2, -6.0, 6.0], [5.2, 6.5, -6.0, 0.2], [5.2, 6.5, 3.9, 6.0]]:
		b.box(Vector3(slab[1] - slab[0], 0.14, slab[3] - slab[2]), Vector3((slab[0] + slab[1]) * 0.5, up - 0.07, (slab[2] + slab[3]) * 0.5), "floor")
	_stairs(b, y, up)
	b.box(Vector3(0.06, 1.0, 3.7), Vector3(5.2, up + 0.5, 2.05), "wood_dark")
	b.box(Vector3(1.3, 1.0, 0.06), Vector3(5.85, up + 0.5, 3.9), "wood_dark")
	along_x.call(-6.5, 6.5, -1.5, up, 2.9, inner, [gap.call(-3.6), gap.call(0.8), gap.call(4.0)])
	along_z.call(-6.0, -1.5, -1.0, up, 2.9, inner)
	along_z.call(-6.0, -1.5, 2.5, up, 2.9, inner)
	along_x.call(-6.5, 2.5, 0.2, up, 2.9, inner, [{"x": -2.6, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "door"}])
	along_z.call(0.2, 6.0, 2.5, up, 2.9, inner)
	b.box(Vector3(12.8, 0.08, 11.8), Vector3(0, up + 2.9, 0), "planks", false)
	b.roof(Vector2(13, 12), 3.0, Vector3(0, up + 2.95, 0), "shingles", skin)
	# A torre, na quina da frente.
	b.box(Vector3(3.0, 4.6, 3.0), Vector3(-4.9, up + 4.6, 4.4), skin, false)
	b.box(Vector3(3.3, 0.16, 3.3), Vector3(-4.9, up + 6.95, 4.4), "shingles", false)
	for h: float in [0.5, 1.0]:
		b.box(Vector3(2.4 - h * 1.5, 0.7, 2.4 - h * 1.5), Vector3(-4.9, up + 6.8 + h, 4.4), "shingles", false)
	_step(b, 0.8, 6.0, y, 1.4)
	_furnish(b, y, up)
	b.finish()


func _plug(b: Builder, id: String, at_spot: Vector3, yaw: float, skin: String) -> void:
	var root := Node3D.new()
	b.root.add_child(root)
	root.transform = Transform3D(Basis(Vector3.UP, yaw), at_spot)
	var whole := Builder.new(root)
	whole.wall(1.4, 3.0, Transform3D.IDENTITY, skin)
	if id == "corridor":
		whole.box(Vector3(1.4, 0.16, 0.03), Vector3(0, 0.1, 0.1), "planks", false)
	whole.finish()
	var broken := Builder.new(root)
	for side: float in [-1.0, 1.0]:
		broken.wall(0.1, 3.0, Transform3D(Basis.IDENTITY, Vector3(side * 0.65, 0, 0)), skin)
	broken.box(Vector3(1.2, 0.5, 0.16), Vector3(0, 2.75, 0), skin, false, Vector3(0, 0, 0.08))
	for i in range(9):
		broken.box(Vector3(0.2 + 0.05 * (i % 3), 0.12, 0.18), Vector3(-0.5 + i * 0.13, 0.06, 0.35 * sin(i * 2.3)), "brick", false, Vector3(0.3 * i, i * 0.8, 0))
	broken.finish()
	plugs[id] = [whole.root, broken.root]
	open_wall(id, false)


func open_wall(id: String, on: bool) -> void:
	for i in range(2):
		var piece: Node3D = plugs[id][i]
		var up := (i == 1) == on
		piece.visible = up
		for shape: Node in piece.find_children("*", "CollisionShape3D", true, false):
			(shape as CollisionShape3D).disabled = not up
	if _chalk != null and _chalked == id:
		_chalk.visible = not on


func _stairs(b: Builder, y: float, up: float) -> void:
	var x0 := 5.28
	var x1 := 6.4
	var z0 := 4.6
	var z1 := 0.2
	var steps := 15
	for i in range(steps):
		var z := lerpf(z0, z1, (i + 0.5) / steps)
		var top := lerpf(y, up, (i + 1.0) / steps)
		b.box(Vector3(x1 - x0, 0.06, (z0 - z1) / steps + 0.03), Vector3((x0 + x1) * 0.5, top - 0.03, z), "wood_dark", false)
		b.box(Vector3(x1 - x0, 0.2, 0.03), Vector3((x0 + x1) * 0.5, top - 0.12, z + (z0 - z1) / steps * 0.5), "wood", false)
	var a := Vector3(x0, y, z0)
	var c := Vector3(x1, y, z0)
	var d := Vector3(x1, up, z1)
	var e := Vector3(x0, up, z1)
	b.mesh_solid(PackedVector3Array([a, c, d, a, d, e]))
	b.block(Vector3(0.06, 2.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(x0 - 0.02, y + 1.6, 1.9)))


func _furnish(b: Builder, y: float, up: float) -> void:
	# Jantar e cozinha.
	_table(b, Vector3(-3.8, y, 2.2), Vector2(2.2, 1.1), "wood_dark")
	b.box(Vector3(0.6, 0.9, 2.6), Vector3(-6.1, y + 0.45, 3.6), "paint_cream")
	# Música: o piano fechado.
	b.box(Vector3(1.5, 1.2, 0.6), Vector3(-4.9, y + 0.6, -2.4), "wood_dark")
	b.box(Vector3(0.14, 0.24, 0.14), Vector3(-4.6, y + 1.32, -2.35), "wood", false, Vector3.ZERO)
	# Escritório.
	_table(b, Vector3(4.6, y, -4.4), Vector2(1.7, 0.85), "wood_dark")
	b.box(Vector3(1.4, 2.0, 0.36), Vector3(5.6, y + 1.0, -2.2), "wood_dark")
	# Em cima, o quarto montado: tudo novo, e com etiqueta.
	_bed(b, Vector3(-5.2, up, -4.6), Vector2(0.9, 1.8), "white")
	b.box(Vector3(1.1, 0.5, 0.5), Vector3(-2.2, up + 0.25, -5.5), "paint_cream")
	for i in range(4):
		var at_spot := Vector3(-2.6 + i * 0.28, up + 0.62 + 0.03 * (i % 2), -5.5)
		b.box(Vector3(0.16, 0.2, 0.16), at_spot, ["paint_red", "paint_blue", "paint_yellow", "paint_green"][i], false)
		b.box(Vector3(0.05, 0.07, 0.004), at_spot + Vector3(0.03, -0.02, 0.085), "paper", false)
	b.text("Sofia", Vector3(-3.6, up + 2.0, -1.62), PI, 64, Color("#d9a7a0"), 0.004)
	# O banheiro: quatro marcas de ferro no ladrilho.
	b.box(Vector3(3.3, 0.02, 4.3), Vector3(0.75, up + 0.01, -3.75), "tile_floor", false)
	for x: float in [-0.35, 0.35]:
		for z: float in [-0.65, 0.65]:
			b.tube(0.05, 0.006, Vector3(0.6 + x, up + 0.024, -4.6 + z), "rust", false)
	b.box(Vector3(0.5, 0.16, 0.4), Vector3(2.15, up + 0.8, -3.0), "white")
	# O quarto do casal: cinto atrás da porta, e a tranca do lado de fora.
	_bed(b, Vector3(4.9, up, -4.5), Vector2(1.5, 2.0))
	b.box(Vector3(0.05, 0.9, 0.02), Vector3(3.1, up + 1.35, -1.6), "wood_dark", false)
	b.box(Vector3(0.09, 0.08, 0.03), Vector3(3.1, up + 0.92, -1.6), "chrome", false)
	b.box(Vector3(0.3, 0.07, 0.06), Vector3(4.75, up + 1.2, -1.39), "iron", false)
	# O quarto de costura: duas camas feitas, a máquina com um vestido pela metade, e a altura das duas.
	for x: float in [-0.8, 1.8]:
		_bed(b, Vector3(x, y, -5.0), Vector2(0.75, 1.6), "white")
	_table(b, Vector3(0.5, y, -5.5), Vector2(1.0, 0.5), "wood_dark", 0.74)
	b.box(Vector3(0.36, 0.24, 0.14), Vector3(0.35, y + 0.9, -5.5), "tar", false)
	b.box(Vector3(0.5, 0.03, 0.4), Vector3(0.65, y + 0.79, -5.45), "white", false)
	b.box(Vector3(0.4, 0.7, 0.02), Vector3(0.7, y + 0.42, -5.22), "white", false)
	b.box(Vector3(0.5, 0.3, 0.4), Vector3(1.9, y + 0.15, -2.6), "paint_yellow", false)
	for h: float in [1.06, 1.22]:
		b.box(Vector3(0.012, 0.008, 0.12), Vector3(2.2, y + h, -2.4), "tar", false)
	# As três alturas, no batente da cozinha.
	for h: float in [1.06, 1.22, 1.27]:
		b.box(Vector3(0.012, 0.008, 0.12), Vector3(-0.99, y + h, 2.42), "tar", false)
	b.lamp(Vector3(0.8, y + 2.6, 2.6), Color("#c9cfd4"), 1.6, 8.0)
	b.lamp(Vector3(-4.0, y + 2.6, -4.0), Color("#c9cfd4"), 1.4, 7.0)
	b.lamp(Vector3(4.4, y + 2.6, -4.0), Color("#c9cfd4"), 1.4, 7.0)
	b.lamp(Vector3(-4.0, y + 2.6, 3.0), Color("#c9cfd4"), 1.4, 7.0)
	b.lamp(Vector3(0.5, y + 2.7, -1.1), Color("#c9cfd4"), 0.9, 6.0)
	b.lamp(Vector3(-3.6, up + 2.5, -3.6), Color("#c9cfd4"), 1.4, 7.0)
	b.lamp(Vector3(3.2, up + 2.5, -3.6), Color("#c9cfd4"), 1.5, 7.5)


func _gate() -> void:
	var b := _builder(Ground.GATE + Vector2(-9, 0), PI * 0.5)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.7, 2.9, 0.7), Vector3(side * 2.6, 1.3, 0), "stone")
		# Uma folha encostada: nunca foi aberto para ninguém passar de carro.
		for i in range(7):
			b.box(Vector3(0.05, 1.9, 0.05), Vector3(side * (0.55 + i * 0.3), 1.1, 0.25 if side > 0.0 else 0.0), "iron", false)
		b.box(Vector3(2.0, 0.07, 0.07), Vector3(side * 1.4, 1.95, 0.25 if side > 0.0 else 0.0), "iron", false)
		for i in range(7):
			b.box(Vector3(0.05, 1.7, 0.05), Vector3(side * (3.3 + i * 0.8), 0.8, 0), "iron", false)
		b.box(Vector3(5.6, 0.07, 0.07), Vector3(side * 5.9, 1.5, 0), "iron", false)
	b.finish()
	valter_car_node = _car(valter_car(), "paint_red")


# --- a serraria e a água ---

func _sawmill() -> void:
	var b := _builder(MILL, -PI * 0.5)
	var size := Vector3(22, 4.6, 13)
	b.house(size, Vector3.ZERO, {"wall": "planks", "floor": "planks", "roof": "iron", "rise": 2.6,
		"front": [{"x": -6.5, "w": 1.6, "y": 1.2, "h": 1.2, "kind": "board"}, {"x": 0.0, "w": 3.2, "y": 0.0, "h": 3.2, "kind": "open"}, {"x": 6.5, "w": 1.6, "y": 1.2, "h": 1.2, "kind": "board"}]})
	var y := _enter("mill", b, size)
	_step(b, 0.0, 6.5, y, 3.2)
	# A serra parada, a esteira e as toras.
	b.box(Vector3(7.0, 0.8, 1.0), Vector3(-3.5, y + 0.4, 0.0), "wood_dark")
	b.tube(0.55, 0.03, Vector3(-3.5, y + 0.95, 0.0), "rust", false, Vector3(PI * 0.5, 0, 0), -1.0, 24)
	for i in range(5):
		b.tube(0.24, 5.0, Vector3(-7.0 + (i % 3) * 0.5, y + 0.24 + 0.42 * (i / 3), -4.0), "wood", true, Vector3(0, 0, PI * 0.5))
	# O quartinho: cama usada, sal na soleira.
	b.wall(4.6, 2.9, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(5.6, y, -4.1)), "planks")
	b.wall(5.3, 2.9, Transform3D(Basis.IDENTITY, Vector3(8.3, y, -1.8)), "planks", [{"x": -1.2, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "open"}])
	b.box(Vector3(5.3, 0.08, 4.7), Vector3(8.3, y + 2.9, -4.1), "planks", false)
	_bed(b, Vector3(9.9, y, -4.9), Vector2(0.95, 1.9))
	_table(b, Vector3(6.6, y, -5.7), Vector2(1.0, 0.6))
	b.tube(0.05, 0.1, Vector3(6.5, y + 0.86, -5.7), "white", false)
	b.box(Vector3(0.24, 0.1, 0.14), Vector3(6.85, y + 0.86, -5.7), "wood", false)
	b.box(Vector3(1.1, 0.02, 0.12), Vector3(7.1, y + 0.03, -1.55), "white", false)
	b.box(Vector3(0.5, 0.35, 0.3), Vector3(6.2, y + 1.0, -2.1), "metal", false)
	b.lamp(Vector3(7.6, y + 2.4, -4.0), Color("#ffb566"), 1.8, 6.5)
	mill_glow.append(b.lamp(Vector3(0, y + 3.2, 8.2), Color("#ffb060"), 3.2, 17.0))
	var inside_glow := Builder.new(b.root)
	for x: float in [-9.0, -6.5, 6.5, 9.0]:
		inside_glow.box(Vector3(1.3, 0.9, 0.05), Vector3(x, y + 2.9, 6.6), "glow:#d98f3f", false)
	inside_glow.finish()
	mill_glow.append(inside_glow.root)
	set_mill(false)
	b.lamp(Vector3(-1.5, y + 3.6, 1.0), Color("#c9cfd4"), 3.6, 14.0)
	b.finish()


func _lairs() -> void:
	var level: float = World.ponds.remanso.level
	# As estacas em que um fio pode ficar preso, e a passagem até a água.
	for id: String in LAIRS:
		var b := _builder(LAIRS[id][1])
		b.box(Vector3(0.14, 1.5, 0.14), Vector3(0, 0.55, 0), "wood_dark", true)
		b.box(Vector3(0.9, 0.1, 0.06), Vector3(0.35, 0.95, 0), "planks", false)
		b.finish()
	# A roda: eixo sobre o rio, quebrada de um lado.
	var hub := Ground.world_point(LAIRS.wheel[0] + Vector2(0, 0))
	var wheel := Builder.new(self, Transform3D(Basis.IDENTITY, Vector3(hub.x, level + 1.5, hub.y) - global_position))
	for side: float in [-0.5, 0.5]:
		for i in range(12):
			if i in [3, 4]:
				continue
			var a := TAU * i / 12.0
			wheel.box(Vector3(0.1, 1.6, 0.14), Vector3(side, sin(a) * 2.8, cos(a) * 2.8), "wood_dark", false, Vector3(-a, 0, 0))
			if i % 2 == 0:
				wheel.box(Vector3(0.08, 2.8, 0.1), Vector3(side, sin(a) * 1.4, cos(a) * 1.4), "wood_dark", false, Vector3(PI * 0.5 - a, 0, 0))
	for i in range(12):
		if not i in [3, 4]:
			var a := TAU * i / 12.0
			wheel.box(Vector3(1.0, 0.05, 0.6), Vector3(0, sin(a) * 2.6, cos(a) * 2.6), "planks", false, Vector3(PI * 0.5 - a + 1.2, 0, 0))
	wheel.tube(0.14, 7.0, Vector3(-1.6, 0, 0), "rust", false, Vector3(0, 0, PI * 0.5))
	wheel.finish()
	# O barco virado, com o casco azul para cima.
	var keel := Ground.world_point(LAIRS.boat[0])
	var boat := Builder.new(self, Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 0.12), Vector3(keel.x, level + 0.1, keel.y) - global_position))
	for i in range(9):
		var z := -2.0 + i * 0.5
		var wide := 1.5 * sqrt(maxf(0.05, 1.0 - pow(absf(z) / 2.35, 2.0)))
		boat.box(Vector3(wide, 0.34, 0.52), Vector3(0, 0.05, z), "paint_blue", false)
		boat.box(Vector3(wide * 0.55, 0.2, 0.52), Vector3(0, 0.3, z), "paint_blue", false)
	boat.box(Vector3(0.08, 0.12, 4.3), Vector3(0, 0.43, 0), "wood_dark", false)
	boat.finish()


# --- o rastro ---

## Um par descalço e um de sapato, lado a lado; o passo do sapato encurta até a água.
func _trail() -> void:
	var walk := PackedVector2Array()
	for i in range(Paths.TRAIL.size() - 1):
		var a: Vector2 = Paths.TRAIL[maxi(i - 1, 0)]
		var d: Vector2 = Paths.TRAIL[mini(i + 2, Paths.TRAIL.size() - 1)]
		for k in range(40):
			walk.append(Paths.TRAIL[i].cubic_interpolate(Paths.TRAIL[i + 1], a, d, k / 40.0))
	walk.append(Paths.TRAIL[-1])
	var length := 0.0
	for i in range(walk.size() - 1):
		length += walk[i].distance_to(walk[i + 1])
	# O mato pisado ao longo do caminho.
	for i in range(0, walk.size() - 4, 4):
		var a := spot(walk[i])
		var c := spot(walk[i + 4])
		World.add_floor(Transform3D(Basis.looking_at(((c - a) * Vector3(1, 0, 1)).normalized()), (a + c) * 0.5), Vector2(0.75, a.distance_to(c) * 0.5 + 0.2))
	for shoe: bool in [false, true]:
		var poses: Array[Transform3D] = []
		var gone := 0.0
		var left := true
		var i := 0
		var base := 0.0
		while gone < length:
			while i < walk.size() - 2 and base + walk[i].distance_to(walk[i + 1]) < gone:
				base += walk[i].distance_to(walk[i + 1])
				i += 1
			var way := (walk[i + 1] - walk[i]).normalized()
			var right := Vector2(way.y, -way.x)
			var p := walk[i] + way * (gone - base) + right * ((0.34 if shoe else -0.34) + (-0.1 if left else 0.1))
			poses.append(_print_pose(p, way, left))
			gone += lerpf(0.78, 0.34, pow(gone / length, 1.6)) if shoe else 0.64
			left = not left
		_prints(poses, shoe)


func _print_pose(p: Vector2, way: Vector2, left: bool) -> Transform3D:
	var here := spot(p)
	var ahead := spot(p + way * 0.3) - here
	var side := spot(p + Vector2(way.y, -way.x) * 0.3) - here
	var up := side.cross(ahead).normalized()
	var turned := Basis(ahead.cross(up).normalized(), up, -ahead.normalized())
	return Transform3D(turned * Basis.from_scale(Vector3(-1 if left else 1, 1, 1)), here + up * 0.03 - global_position)


func _prints(poses: Array[Transform3D], shoe: bool) -> void:
	# O sapato tem salto; o pé descalço, arco e dedos.
	var shapes := [[Vector2(-0.032, -0.13), Vector2(0.032, -0.13), Vector2(0.034, -0.05), Vector2(-0.032, -0.05)], [Vector2(-0.034, -0.03), Vector2(0.032, -0.03), Vector2(0.05, 0.06), Vector2(0.042, 0.13), Vector2(0.0, 0.16), Vector2(-0.038, 0.12), Vector2(-0.046, 0.05)]] if shoe \
		else [[Vector2(-0.03, -0.12), Vector2(0.03, -0.12), Vector2(0.03, 0.0), Vector2(0.046, 0.07), Vector2(-0.046, 0.085), Vector2(-0.012, 0.0), Vector2(-0.03, -0.07)]]
	if not shoe:
		for i in range(5):
			var middle := Vector2(-0.036 + i * 0.019, 0.115 - i * 0.007)
			var big := 0.014 - i * 0.0018
			shapes.append([middle + Vector2(-big, 0), middle + Vector2(0, -big), middle + Vector2(big, 0), middle + Vector2(0, big * 1.3)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for outline: Array in shapes:
		var line := PackedVector2Array(outline)
		for i: int in Geometry2D.triangulate_polygon(line):
			tool.add_vertex(Vector3(line[i].x, 0, -line[i].y) * (1.2 if shoe else 1.05))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tool.commit()
	many.instance_count = poses.size()
	for i in range(poses.size()):
		many.set_instance_transform(i, poses[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var wet := StandardMaterial3D.new()
	# Escuras e úmidas, sem espelhar o céu: de dia o brilho as apagava.
	wet.albedo_color = Color(0.02, 0.022, 0.024)
	wet.roughness = 0.5
	wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = wet
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Os três pontos da última viagem: [metros do circuito, lado].
static func trip(step: int) -> Transform3D:
	var curve := Ground.mark(Ground.CURVE)
	var gate := Ground.mark(Ground.GATE)
	var way := signf(gate - curve)
	return Ground.pose([curve, Ground.mark(Vector2(-148, 40)), gate - way * 7.0][step])


func _road_marks() -> void:
	var b := Builder.new(self)
	b.reach = 90.0
	for step in range(3):
		var pose := trip(step)
		for side: float in [-0.7, 0.7]:
			var off := side - (1.9 if step == 1 else 0.0)
			var long: int = [14, 3, 5][step]
			for i in range(long):
				var p := pose * Vector3(off + (0.02 * i if step == 0 else 0.0), 0, (i - long * 0.5) * 0.7)
				p.y = maxf(pose.origin.y, World.height_at(p.x, p.z)) + 0.03
				b.box(Vector3(0.2, 0.012, 0.72), p - global_position, "tar", false, pose.basis.get_euler())
		if step == 1:
			# Óleo pingado: ficou ligado, parado, muito tempo.
			var oil := pose * Vector3(-1.9, 0, -1.2)
			b.tube(0.24, 0.014, Vector3(oil.x, maxf(pose.origin.y, World.height_at(oil.x, oil.z)) + 0.05, oil.z) - global_position, "black", false)
	b.finish()


# --- gente ---

func _person(who: String) -> void:
	var home: Array = HOMES[who]
	var figure := Folk.figure(home[0])
	add_child(figure)
	people[who] = figure
	_home(who)


## Todos de volta ao lugar de sempre.
func send_home() -> void:
	for who: String in people:
		(people[who] as Node3D).show()
		_home(who)


func _home(who: String) -> void:
	var home: Array = HOMES[who]
	var figure: Node3D = people[who]
	if who == "zefa":
		figure.global_position = spot(Vector2(-60.4, 50.2))
		figure.rotation.y = PI - 0.25
		return
	figure.global_position = at(home[1], home[2], 0.02, home[3])
	figure.rotation.y = turn(home[1]) + PI + float(home[4])


## Valter, na beira, de braços abertos.
func _dead_man() -> void:
	valter = Folk.figure("jonas")
	add_child(valter)
	var level: float = World.ponds.remanso.level
	var here := spot(BODY)
	here.y = maxf(here.y + 0.12, level + 0.02)
	# De costas, ao longo da margem, acompanhando o barranco.
	var along := (spot(BODY + Vector2(0, 0.8)) - spot(BODY - Vector2(0, 0.8))).normalized()
	var up := (spot(BODY + Vector2(0.5, 0)) - spot(BODY - Vector2(0.5, 0))).cross(along).normalized()
	if up.y < 0.0:
		up = -up
	valter.global_transform = Transform3D(Basis(along.cross(-up), along, -up), here - along * 0.85)
	if valter.has_meta(&"rig"):
		_open_arms(valter.get_meta(&"rig"))


func _open_arms(rig: RefCounted) -> void:
	var skeleton: Skeleton3D = rig.skeleton
	for side: Array in [["LeftArm", 1.0], ["RightArm", -1.0]]:
		for bone in range(skeleton.get_bone_count()):
			if skeleton.get_bone_name(bone).ends_with(side[0]):
				skeleton.reset_bone_pose(bone)


## Quem só a foto mostra, na curva.
func _curve() -> void:
	_lady = _white(Townsfolk.PHOTO_LAYER)
	var pose := Ground.pose(Ground.mark(Ground.CURVE))
	var side := pose.origin - pose.basis.x * 4.4
	_lady.global_transform = Transform3D(Basis.looking_at(pose.basis.x), Vector3(side.x, World.height_at(side.x, side.z), side.z))
	# E o vulto da janela que não existe por dentro: só no susto raro.
	_watcher = _white(1)
	_watcher.global_transform = Transform3D(Basis(Vector3.UP, turn("manor")), at("manor", 0.55, 0.35, -6.16))
	_watcher.hide()


func _white(layer: int) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	if layer == 1:
		# Chapada no vidro: um contorno claro, sem rosto.
		var b := Builder.new(holder)
		b.tube(0.2, 0.9, Vector3(0, 0.95, 0), "paint_cream", false, Vector3.ZERO, 0.13)
		b.rock(Vector3(0.2, 0.27, 0.2), Vector3(0, 1.56, 0), 4, "paint_cream", false)
		b.finish().scale = Vector3(1, 1, 0.1)
		return holder
	var body := HeroModel.load_model("characters/remanso_mulher")
	if body != null and HeroModel.fit(body, 0.0, Vector3.AXIS_Y, 1.66, Vector3.ZERO):
		holder.add_child(body)
		for piece: Node in body.find_children("*", "MeshInstance3D", true, false):
			var skin := (piece as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			if skin != null:
				# O clarão da câmera estoura o branco.
				skin = skin.duplicate()
				skin.albedo_color = Color(0.5, 0.52, 0.55)
				skin.metallic = 0.0
				skin.roughness = 1.0
				skin.metallic_specular = 0.1
				(piece as MeshInstance3D).material_override = skin
		for piece: Node in body.find_children("*", "GeometryInstance3D", true, false):
			(piece as GeometryInstance3D).layers = layer
			(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder


func set_mill(on: bool) -> void:
	for light in mill_glow:
		light.visible = on


func lady_at() -> Vector3:
	return _lady.global_position


## A camada das fotos é também a do retrovisor: sentado, ela só aparece no susto.
func show_lady(on: bool) -> void:
	_lady.visible = on


func show_watcher(on: bool) -> void:
	_watcher.visible = on


## O risco de giz, na parede que a dupla escolheu.
func set_chalk(id: String) -> void:
	if _chalk != null:
		_chalk.queue_free()
		_chalk = null
	if not WALLS.has(id):
		return
	var wall: Array = WALLS[id]
	_chalked = id
	_chalk = Node3D.new()
	add_child(_chalk)
	_chalk.global_transform = Transform3D(Basis(Vector3.UP, turn("manor") + float(wall[3])), at("manor", wall[0], wall[1], wall[2]))
	var b := Builder.new(_chalk)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.035, 0.7, 0.008), Vector3(0, 0, 0.012), "white", false, Vector3(0, 0, side * 0.7))
	b.finish()


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(global_position) > 260.0:
		return
	for who: String in people:
		var person: Node3D = people[who]
		var far := eye.global_position.distance_to(person.global_position)
		if far > 45.0 or not person.has_meta(&"rig"):
			continue
		var rig: RefCounted = person.get_meta(&"rig")
		var to := person.to_local(eye.global_position)
		rig.glance = atan2(-to.x, -to.z) if far < 5.0 and to.z < 0.4 else 0.0
		rig.animate(delta, 0.0)
