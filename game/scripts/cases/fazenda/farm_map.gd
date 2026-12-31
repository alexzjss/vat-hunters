## A Fazenda Vale Frio em blocos, pela planta aprovada (docs/secoes/C1_planta.jpg). A
## origem é o centro do lugar no mapa da B1; X vai para leste, e a varanda olha para lá.
## Aqui só há cenário e posições: quem decide o que cada coisa faz é farm_case.gd.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const Trail := preload("res://scripts/investigation/trail.gd")

## Piso do térreo e do andar de cima, acima do terreno.
const FLOOR := 0.55
const UPPER := 3.55
const TALL := 2.85
const DOOR := Vector2(1.1, 2.1)
## Cômodo -> [x, z, largura, fundura, andar de cima]
const ROOMS := {
	"office": [-7.0, -8.0, 6.0, 6.5, false], "sala": [-1.0, -8.0, 8.0, 6.5, false], "hall": [-7.0, -1.5, 14.0, 3.0, false],
	"kitchen": [-7.0, 1.5, 6.0, 6.5, false], "dining": [-1.0, 1.5, 8.0, 6.5, false],
	"bedroom": [-1.0, -8.0, 8.0, 6.5, true], "corridor": [-7.0, -1.5, 14.0, 3.0, true], "girl": [-1.0, 1.5, 8.0, 6.5, true],
}
const LAIRS := ["bedroom", "office", "dining"]
## id -> [x, z, ao longo de X?, aberta de início, andar de cima]
const DOORS := {
	"front": [7.0, 0.0, false, false, false], "kitchen_out": [-7.0, 5.2, false, true, false],
	"office_hall": [-1.6, -1.5, true, false, false], "sala_hall": [1.4, -1.5, true, true, false],
	"kitchen_hall": [-1.6, 1.5, true, true, false], "dining_hall": [1.4, 1.5, true, false, false],
	"office_sala": [-1.0, -4.7, false, false, false], "kitchen_dining": [-1.0, 4.7, false, false, false],
	"bedroom_door": [2.0, -1.5, true, false, true], "girl_door": [2.0, 1.5, true, true, true],
	"barn": [0.0, -50.0, true, false, false],
}
## id -> [x, z, para fora em X, andar de cima, largura]
const WINDOWS := {
	"sala_1": [7.0, -6.0, 1.0, false, 1.0], "sala_2": [7.0, -3.6, 1.0, false, 1.0], "dining": [7.0, 4.7, 1.0, false, 1.0],
	"office": [-7.0, -4.7, -1.0, false, 1.0], "bedroom": [7.0, -4.7, 1.0, true, 1.0], "girl": [7.0, 4.7, 1.0, true, 1.0],
}
## Onde o corpo pode estar, sob a varanda.
const GRAVES: Array[float] = [-5.3, 0.0, 5.3]
const PORCH := Vector2(7.1, 10.2)
const BOARDS := 62
const BARN := Rect2(-9, -74, 18, 24)
const LODGE := Vector3(38, 0, 60)
const CEMETERY := Vector3(-90, 0, 6)
const BUYER_CAR := Vector3(94, 0, 45)
## A fuga do comprador, da varanda ao carro.
const FLIGHT: Array[Vector2] = [Vector2(11.5, 0.4), Vector2(20, -3), Vector2(30, -5), Vector2(41, 0), Vector2(52, 7), Vector2(61, 14), Vector2(70, 22), Vector2(80, 31), Vector2(89, 39)]
const KEY_SPOTS: Array[Vector3] = [Vector3(52.6, 0, 5.2), Vector3(75.5, 0, 28.4), Vector3(95.1, 0, 43.9)]

var doors: Dictionary = {}
var panes: Dictionary = {}
var frost: Dictionary = {}
## Móveis soltos, que a criatura arrasta.
var movers: Array[Node3D] = []
var trail: Trail
var key: Node3D
var suitcase: Node3D
var buyer_car: Node3D
## Só a câmera instantânea os vê.
var figures: Array[Node3D] = []
var remains: Node3D
var eye: Node3D
var embers: Array[Node3D] = []


func _ready() -> void:
	_house()
	_porch()
	_furnish()
	_movers()
	_barn()
	_lodge()
	_cemetery()
	_yard()
	_flight()


## Do espaço da fazenda para o mundo; `lift` acima do chão ou do piso.
func at(x: float, z: float, lift := 0.0, floor_y := NAN) -> Vector3:
	var y := floor_y if not is_nan(floor_y) else ground(x, z)
	return global_position + Vector3(x, y + lift, z)


func ground(x: float, z: float) -> float:
	return World.height_at(global_position.x + x, global_position.z + z) - global_position.y


func floor_of(room: String) -> float:
	return UPPER if ROOMS[room][4] else FLOOR


func middle(room: String, lift := 0.0) -> Vector3:
	var r: Array = ROOMS[room]
	return at(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5, lift, floor_of(room))


## Cômodo em que o ponto do mundo está, ou "".
func room_at(point: Vector3) -> String:
	var p := point - global_position
	var up := p.y > UPPER - 0.7
	for room: String in ROOMS:
		var r: Array = ROOMS[room]
		if r[4] == up and Rect2(r[0], r[1], r[2], r[3]).has_point(Vector2(p.x, p.z)):
			return room
	return ""


## 0 ao ar livre, 1 dentro.
func indoors(point: Vector3) -> bool:
	var p := point - global_position
	var flat := Vector2(p.x, p.z)
	return Rect2(-7, -8, 14, 16).has_point(flat) or BARN.has_point(flat) or Rect2(LODGE.x - 10, LODGE.z - 4, 20, 8).has_point(flat)


# --- casarão ---

func _seg(b: Builder, from: Vector2, to: Vector2, y: float, tall: float, skin: String, holes: Array = [], thick := 0.16) -> void:
	var mid := (from + to) * 0.5
	var way := to - from
	var pose := Transform3D(Basis(Vector3.UP, atan2(-way.y, way.x)), Vector3(mid.x, y, mid.y))
	var cuts: Array = holes.map(func(hole: Array) -> Dictionary:
		# [distância do começo, largura, peitoril, altura]
		return {"x": float(hole[0]) - way.length() * 0.5, "w": hole[1], "y": hole[2], "h": hole[3], "kind": "open"})
	b.wall(way.length(), tall, pose, skin, cuts, thick)


func _house() -> void:
	var b := Builder.new(self)
	b.reach = 620.0
	var out := "siding_pale"
	var inner := "plaster"
	var door := func(along: float) -> Array: return [along, DOOR.x, 0.0, DOOR.y]
	var window := func(along: float) -> Array: return [along, 1.0, 0.9, 1.3]
	b.paved(Vector2(17.6, 16.4), Vector3(1.6, 0, 0))
	b.box(Vector3(14.2, FLOOR + 0.5, 16.2), Vector3(0, (FLOOR - 0.5) * 0.5, 0), "rubble")
	b.box(Vector3(13.8, 0.02, 15.8), Vector3(0, FLOOR + 0.004, 0), "floor", false)
	# Térreo.
	_seg(b, Vector2(-7, -8), Vector2(7, -8), FLOOR, TALL, out)
	_seg(b, Vector2(-7, 8), Vector2(7, 8), FLOOR, TALL, out)
	_seg(b, Vector2(-7, -8), Vector2(-7, 8), FLOOR, TALL, out, [window.call(3.3), door.call(13.2)])
	_seg(b, Vector2(7, -8), Vector2(7, 8), FLOOR, TALL, out, [window.call(2.0), window.call(4.4), door.call(8.0), [9.35, 0.45, 0.5, 1.6], window.call(12.7)])
	for z: float in [-1.5, 1.5]:
		_seg(b, Vector2(-7, z), Vector2(7, z), FLOOR, TALL, inner, [door.call(5.4), door.call(8.4)], 0.12)
	_seg(b, Vector2(-1, -8), Vector2(-1, -1.5), FLOOR, TALL, inner, [door.call(3.3)], 0.12)
	_seg(b, Vector2(-1, 1.5), Vector2(-1, 8), FLOOR, TALL, inner, [door.call(3.2)], 0.12)
	# Laje entre os andares, com o vão da escada.
	var slab := UPPER - 0.08
	for part: Array in [[-1.0, -8.0, 8.0, 16.0], [-7.0, -1.5, 6.0, 1.65], [-7.0, 0.15, 0.8, 1.35], [-2.6, 0.15, 1.6, 1.35], [-7.0, -8.0, 6.0, 6.5], [-7.0, 1.5, 6.0, 6.5]]:
		b.box(Vector3(part[2], 0.16, part[3]), Vector3(part[0] + part[2] * 0.5, slab, part[1] + part[3] * 0.5), "floor")
	# Escada: sobe para oeste.
	var rise := UPPER - FLOOR
	var steps := 15
	for i in range(steps):
		var top := rise * i / steps
		if top > 0.0:
			b.box(Vector3(3.8 / steps, top, 1.2), Vector3(-2.4 - 3.8 * (i + 0.5) / steps, FLOOR + top * 0.5, 0.82), "wood", i > 4)
	var slope := atan2(rise, 3.8)
	b.block(Vector3(sqrt(rise * rise + 3.8 * 3.8), 0.1, 1.25), Transform3D(Basis(Vector3.BACK, -slope), Vector3(-4.3, (FLOOR + UPPER) * 0.5 - 0.05, 0.82)))
	b.box(Vector3(3.6, 0.95, 0.07), Vector3(-4.4, UPPER + 0.47, 0.12), "wood_dark")
	b.box(Vector3(0.07, 0.95, 1.4), Vector3(-2.58, UPPER + 0.47, 0.82), "wood_dark")
	# Andar de cima.
	var up := 2.6
	_seg(b, Vector2(-1, -8), Vector2(7, -8), UPPER, up, out)
	_seg(b, Vector2(-1, 8), Vector2(7, 8), UPPER, up, out)
	_seg(b, Vector2(7, -8), Vector2(7, 8), UPPER, up, out, [window.call(3.3), window.call(12.7)])
	_seg(b, Vector2(-7, -1.5), Vector2(-7, 1.5), UPPER, up, out)
	_seg(b, Vector2(-1, -8), Vector2(-1, -1.5), UPPER, up, out)
	_seg(b, Vector2(-1, 1.5), Vector2(-1, 8), UPPER, up, out)
	for z: float in [-1.5, 1.5]:
		_seg(b, Vector2(-7, z), Vector2(7, z), UPPER, up, inner, [door.call(9.0)], 0.12)
	b.box(Vector3(8.2, 0.1, 16.2), Vector3(3, UPPER + up + 0.05, 0), "wood_dark")
	b.box(Vector3(6.3, 0.14, 3.5), Vector3(-4.1, UPPER + up + 0.07, 0), "shingles")
	# Os dois cômodos baixos do oeste têm telhado de uma água.
	for z: float in [-4.75, 4.75]:
		b.box(Vector3(6.9, 0.1, 7.2), Vector3(-4.25, UPPER + 0.42, z), "shingles", true, Vector3(0, 0, 0.13))
	b.box(Vector3(1.5, 7.0, 0.7), Vector3(3, 3.6, -8.5), "brick")
	b.finish()
	var top := Builder.new(self, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3, UPPER + up + 0.1, 0)))
	top.reach = 620.0
	top.roof(Vector2(16, 8), 2.3, Vector3.ZERO, "shingles", "siding_pale")
	top.finish()
	for id: String in DOORS:
		if id != "barn":
			_door(id, DOOR, "wood_dark" if id in ["front", "kitchen_out"] else "wood")
	for id: String in WINDOWS:
		_pane(id)
	_glass(Vector3(7, FLOOR + 1.3, 1.35), Vector3(0.03, 1.6, 0.45))


func _paint(color: Color, clear := false, rough := 0.7) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = rough
	if clear:
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return skin


func _box(parent: Node3D, size: Vector3, where: Vector3, skin: Material, solid := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = skin
	node.position = where
	if solid:
		var body := StaticBody3D.new()
		var holder := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		holder.shape = shape
		body.add_child(holder)
		node.add_child(body)
	parent.add_child(node)
	return node


func _glass(where: Vector3, size: Vector3) -> void:
	_box(self, size, where, _paint(Color(0.35, 0.45, 0.5, 0.18), true, 0.1), true)


## Folha com dobradiça: fechada no vão, aberta a uns 100 graus para dentro.
func _door(id: String, size: Vector2, skin: String) -> void:
	var entry: Array = DOORS[id]
	var hinge := Node3D.new()
	var along := Vector3.RIGHT if entry[2] else Vector3.BACK
	var y: float = ground(entry[0], entry[1]) if id == "barn" else (UPPER if entry[4] else FLOOR)
	hinge.position = Vector3(entry[0], y, entry[1]) - along * size.x * 0.5
	hinge.rotation.y = atan2(-along.z, along.x)
	add_child(hinge)
	var leaf := _box(hinge, Vector3(size.x - 0.04, size.y - 0.03, 0.055), Vector3(size.x * 0.5, size.y * 0.5, 0), Art.skin(skin), true)
	for h: float in [-0.25, 0.22]:
		_box(leaf, Vector3(size.x * 0.66, size.y * 0.32, 0.075), Vector3(0, size.y * h, 0), Art.skin(skin))
	_box(leaf, Vector3(0.05, 0.05, 0.17), Vector3(size.x * 0.4, -0.05, 0), Art.skin("chrome"))
	# Nenhuma abre para o corredor: taparia a escada.
	var swing := -1.75 if entry[2] and entry[1] > 0.0 else 1.75
	doors[id] = {"hinge": hinge, "shut": hinge.rotation.y, "swing": swing, "open": entry[3], "at": global_position + Vector3(entry[0], y, entry[1])}
	hinge.rotation.y += swing if entry[3] else 0.0


func set_door(id: String, open: bool, quick := false) -> void:
	var door: Dictionary = doors[id]
	if door.open == open:
		return
	door.open = open
	var goal: float = door.shut + (door.swing if open else 0.0)
	create_tween().tween_property(door.hinge, "rotation:y", goal, 0.12 if quick else 0.45)


## Janela de abrir; `frost` é a geada por dentro, só na do covil.
func _pane(id: String) -> void:
	var w: Array = WINDOWS[id]
	var y: float = (UPPER if w[3] else FLOOR) + 0.9
	var hinge := Node3D.new()
	hinge.position = Vector3(w[0], y, w[1] - 0.5)
	add_child(hinge)
	_box(hinge, Vector3(0.03, 1.28, 0.98), Vector3(0, 0.65, 0.5), _paint(Color(0.35, 0.45, 0.5, 0.18), true, 0.1), true)
	for bar: Array in [[Vector3(0.05, 0.05, 1.0), Vector3(0, 0.65, 0.5)], [Vector3(0.05, 1.3, 0.05), Vector3(0, 0.65, 0.5)]]:
		_box(hinge, bar[0], bar[1], Art.skin("wood_dark"))
	panes[id] = hinge
	if id in LAIRS:
		var ice := _box(self, Vector3(0.012, 1.26, 0.96), Vector3(w[0] - w[2] * 0.03, y + 0.65, w[1]), _paint(Color(0.9, 0.95, 1.0, 0.7), true, 0.45))
		ice.hide()
		frost[id] = ice


# --- varanda ---

func _porch() -> void:
	var b := Builder.new(self)
	b.reach = 420.0
	var wide := PORCH.y - PORCH.x
	var mid := (PORCH.x + PORCH.y) * 0.5
	var step := 16.0 / BOARDS
	for i in range(BOARDS):
		var z := -8.0 + (i + 0.5) * step
		# Junto de cada ponto há uma tábua mais nova e uma fresta mais larga.
		var fresh := GRAVES.any(func(g: float) -> bool: return absf(z - g - 0.45) < step * 0.5 or absf(z - g + 0.55) < step * 0.5)
		var gap := 0.075 if GRAVES.any(func(g: float) -> bool: return i == _board_at(g)) else 0.014
		b.box(Vector3(wide, 0.05, step - gap), Vector3(mid, FLOOR - 0.03, z), "planks" if fresh else "wood_dark", false)
	b.block(Vector3(wide, 0.05, 16), Transform3D(Basis.IDENTITY, Vector3(mid, FLOOR - 0.03, 0)))
	# Terra escura no vão, onde o sol nunca chega.
	b.box(Vector3(wide, 0.06, 16), Vector3(mid, ground(mid, 0) + 0.02, 0), "dirt", false)
	for z in range(-8, 9, 4):
		b.box(Vector3(0.16, 2.9 + FLOOR, 0.16), Vector3(PORCH.y - 0.12, (2.9 + FLOOR) * 0.5 - 0.1, z * 0.985), "wood_dark")
	b.box(Vector3(wide + 0.5, 0.1, 16.8), Vector3(mid + 0.1, FLOOR + 2.86, 0), "shingles", true, Vector3(0, 0, -0.07))
	for z: float in [-4.8, 4.8]:
		b.box(Vector3(0.05, 0.3, 6.3), Vector3(PORCH.y, FLOOR - 0.24, z), "wood_dark")
		b.box(Vector3(0.06, 0.07, 6.3), Vector3(PORCH.y - 0.12, FLOOR + 0.9, z), "wood_dark")
	b.finish()
	_ramp(Vector3(PORCH.y + 0.75, 0, 0), Vector2(1.6, 2.4), 1.0, FLOOR)
	_ramp(Vector3(-7.85, 0, 5.2), Vector2(1.6, 1.5), -1.0, FLOOR)
	remains = Node3D.new()
	add_child(remains)
	var coat := HeroModel.load_model("characters/vengeful_ghost")
	if coat != null and HeroModel.fit(coat, PI / 2.0, Vector3.AXIS_Y, 1.8, Vector3.ZERO):
		var lying := Node3D.new()
		lying.add_child(coat)
		# De lado a lado da varanda, de costas no chão.
		lying.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)
		lying.position = Vector3(0.9, 0.2, 0)
		remains.add_child(lying)
	eye = Node3D.new()
	add_child(eye)
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.028
	sphere.height = 0.056
	ball.mesh = sphere
	ball.material_override = _paint(Color("#e8ecee"), false, 0.15)
	eye.add_child(ball)
	var iris := ball.duplicate() as MeshInstance3D
	iris.scale = Vector3(0.5, 0.3, 0.5)
	iris.position.y = 0.024
	iris.material_override = _paint(Color("#0b0d10"), false, 0.1)
	eye.add_child(iris)
	eye.hide()


## Rampa em degraus: `side` é para onde desce em X.
func _ramp(where: Vector3, size: Vector2, side: float, high: float) -> void:
	var b := Builder.new(self)
	var foot := ground(where.x + side * size.x * 0.5, where.z)
	var drop := high - foot
	for i in range(3):
		var top := foot + drop * (3 - i) / 4.0
		b.box(Vector3(size.x / 3.0, 0.12, size.y), Vector3(where.x + side * size.x * ((i + 0.5) / 3.0 - 0.5), top - 0.06, where.z), "stone", false)
	b.block(Vector3(sqrt(size.x * size.x + drop * drop), 0.1, size.y),
		Transform3D(Basis(Vector3.BACK, -side * atan2(drop, size.x)), Vector3(where.x, foot + drop * 0.5 - 0.05, where.z)))
	b.finish()


func _board_at(z: float) -> int:
	return int((z + 8.0) / (16.0 / BOARDS))


## A fresta larga de cada trecho, junto da borda de uma tábua.
func crack(spot: int) -> float:
	return -8.0 + _board_at(GRAVES[spot]) * 16.0 / BOARDS + 0.016


## O corpo e o olho da fresta vão para o trecho sorteado.
func place_remains(spot: int) -> void:
	remains.position = Vector3((PORCH.x + PORCH.y) * 0.5, ground(8.6, GRAVES[spot]), GRAVES[spot])
	eye.position = Vector3(8.6, FLOOR - 0.062, crack(spot))


# --- móveis ---

func _furnish() -> void:
	var b := Builder.new(self)
	b.reach = 60.0
	# Sala: lareira, poltrona e o que há em volta.
	b.box(Vector3(2.0, 1.5, 0.5), Vector3(3, FLOOR + 0.75, -7.7), "brick")
	b.box(Vector3(1.1, 0.85, 0.12), Vector3(3, FLOOR + 0.45, -7.42), "black", false)
	b.box(Vector3(2.4, 0.1, 0.7), Vector3(3, FLOOR + 1.55, -7.62), "wood_dark")
	b.box(Vector3(1.2, 0.04, 0.5), Vector3(3, FLOOR + 0.03, -7.2), "stone", false)
	b.prop("vila/vintage_grandfather_clock_01", Vector3(6.4, FLOOR, -7.4), -PI * 0.25, 2.1, Vector3(0.6, 2.1, 0.5))
	worn(b.prop("wooden_bookshelf_worn", Vector3(-0.4, FLOOR, -6.9), PI * 0.5, 1.9, Vector3(0.9, 1.9, 0.4)))
	b.box(Vector3(2.6, 0.012, 2.0), Vector3(3, FLOOR + 0.016, -5.2), "cloth", false)
	# Poltrona do dono, de frente para o fogo.
	for part: Array in [[Vector3(0.85, 0.42, 0.8), Vector3(0, 0.21, 0)], [Vector3(0.85, 0.75, 0.18), Vector3(0, 0.7, 0.36)], [Vector3(0.16, 0.62, 0.8), Vector3(-0.42, 0.31, 0)], [Vector3(0.16, 0.62, 0.8), Vector3(0.42, 0.31, 0)]]:
		b.box(part[0], Vector3(3, FLOOR, -5.2) + part[1], "cloth")
	# Cozinha: fogão, mesa e três xícaras que ninguém guardou.
	b.prop("barrel_stove", Vector3(-4.6, FLOOR, 2.1), 0.0, 1.0, Vector3(0.7, 1.0, 0.6))
	b.box(Vector3(1.7, 0.06, 0.9), Vector3(-4.2, FLOOR + 0.76, 6.5), "wood")
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.36, 0.36]:
			b.box(Vector3(0.07, 0.74, 0.07), Vector3(-4.2 + x, FLOOR + 0.37, 6.5 + z), "wood_dark")
	for spot: Vector2 in [Vector2(-4.7, 6.3), Vector2(-4.2, 6.75), Vector2(-3.7, 6.3), Vector2(-4.1, 6.2)]:
		b.tube(0.04, 0.08, Vector3(spot.x, FLOOR + 0.83, spot.y), "white", false, Vector3.ZERO, 0.045, 10)
	b.box(Vector3(0.6, 0.5, 0.5), Vector3(-3.2, FLOOR + 0.25, 2.15), "planks")
	b.box(Vector3(1.8, 0.9, 0.55), Vector3(-5.6, FLOOR + 0.45, 7.6), "wood")
	b.prop("vila/vintage_radio_transceiver", Vector3(-5.3, FLOOR + 0.9, 7.6), PI, 0.3)
	worn(b.prop("painted_wooden_chair_01", Vector3(-4.2, FLOOR, 7.25), PI, 0.95))
	# As marcas do que saiu do lugar: quatro pés, um círculo, dois riscos até a porta.
	for spot: Vector2 in [Vector2(-5.5, 6.5), Vector2(-2.9, 6.5)]:
		for x: float in [-0.18, 0.18]:
			for z: float in [-0.18, 0.18]:
				b.tube(0.03, 0.006, Vector3(spot.x + x, FLOOR + 0.018, spot.y + z), "black", false, Vector3.ZERO, -1.0, 8)
	b.tube(0.055, 0.004, Vector3(-3.2, FLOOR + 0.502, 2.15), "black", false, Vector3.ZERO, -1.0, 12)
	for line: Array in [[Vector2(-2.4, 5.2), Vector2(-1.7, 1.6)], [Vector2(-1.6, 1.4), Vector2(-0.6, -0.5)], [Vector2(-0.6, -0.5), Vector2(6.0, -0.95)]]:
		var way: Vector2 = line[1] - line[0]
		var mid: Vector2 = (line[0] + line[1]) * 0.5
		for off: float in [-0.13, 0.13]:
			var side := Vector2(-way.y, way.x).normalized() * off
			b.box(Vector3(way.length(), 0.004, 0.022), Vector3(mid.x + side.x, FLOOR + 0.017, mid.y + side.y), "black", false, Vector3(0, atan2(-way.y, way.x), 0))
	# O gancho, alto demais.
	b.box(Vector3(0.3, 0.12, 0.03), Vector3(6.1, FLOOR + 2.3, -1.42), "wood_dark", false)
	b.tube(0.012, 0.12, Vector3(6.1, FLOOR + 2.26, -1.36), "chrome", false, Vector3(PI * 0.5, 0, 0))
	# Ferradura nova sobre a porta da cozinha, pelo lado de dentro.
	b.tube(0.09, 0.02, Vector3(-6.88, FLOOR + 2.32, 5.2), "metal", false, Vector3(0, 0, PI * 0.5), -1.0, 12)
	# Sal varrido e a vassoura.
	b.box(Vector3(0.1, 0.012, 1.0), Vector3(6.75, FLOOR + 0.02, 0.9), "white", false, Vector3(0, 0.25, 0))
	b.tube(0.014, 1.4, Vector3(6.7, FLOOR + 0.7, 1.3), "wood", false, Vector3(0.14, 0, -0.1))
	b.box(Vector3(0.3, 0.16, 0.08), Vector3(6.62, FLOOR + 0.09, 1.2), "planks", false)
	# Jantar, escritório e quartos.
	b.box(Vector3(2.6, 0.06, 1.1), Vector3(3.2, FLOOR + 0.77, 4.9), "wood_dark")
	b.box(Vector3(0.3, 0.75, 0.6), Vector3(3.2, FLOOR + 0.37, 4.9), "wood_dark")
	for spot: Array in [[2.4, 4.0, 0.0], [4.0, 4.0, 0.0], [2.4, 5.8, PI], [4.0, 5.8, PI], [5.0, 4.9, -PI * 0.5]]:
		worn(b.prop("painted_wooden_chair_01", Vector3(spot[0], FLOOR, spot[1]), spot[2], 0.95, Vector3(0.42, 0.9, 0.42)))
	b.prop("GothicCabinet_01", Vector3(-0.5, FLOOR, 7.2), PI * 0.5, 2.0, Vector3(1.0, 2.0, 0.5))
	b.box(Vector3(1.7, 0.06, 0.8), Vector3(-4.6, FLOOR + 0.77, -6.4), "wood_dark")
	b.box(Vector3(1.4, 0.74, 0.6), Vector3(-4.6, FLOOR + 0.37, -6.4), "wood")
	worn(b.prop("wooden_bookshelf_worn", Vector3(-6.6, FLOOR, -2.4), PI * 0.5, 1.9, Vector3(0.9, 1.9, 0.4)))
	worn(b.prop("painted_wooden_chair_01", Vector3(-4.6, FLOOR, -5.4), PI, 0.95))
	b.box(Vector3(1.2, 0.06, 0.08), Vector3(-2.6, FLOOR + 1.7, -7.86), "metal", false)
	b.prop("vila/old_bed_frame", Vector3(3.4, UPPER, -6.6), 0.0, 1.2, Vector3(1.6, 0.6, 2.0))
	b.prop("GothicCabinet_01", Vector3(-0.5, UPPER, -3.0), PI * 0.5, 2.0, Vector3(1.0, 2.0, 0.5))
	b.prop("vintage_day_bed", Vector3(5.9, UPPER, 6.6), 0.0, 0.8, Vector3(1.0, 0.5, 1.9))
	b.box(Vector3(1.0, 0.72, 0.5), Vector3(-0.4, UPPER + 0.36, 5.0), "wood")
	b.finish()


## Poucos e leves: cadeiras, um banco e um barril, fora do lote dos móveis fixos.
func _movers() -> void:
	for entry: Array in [["painted_wooden_chair_01", 0.95, -6.4, -4.0, 1.6, false], ["painted_wooden_chair_01", 0.95, 6.3, -2.2, -2.4, false],
			["vila/wooden_stool_01", 0.45, -6.5, 1.0, 0.4, false], ["painted_wooden_chair_01", 0.95, 6.4, 7.3, -0.8, false],
			["painted_wooden_chair_01", 0.95, 6.3, -7.3, -0.8, true], ["vila/wooden_stool_01", 0.45, 0.4, 2.2, 0.2, true], ["world/barrel_03", 0.95, 7.6, -56.0, 0.0, false]]:
		var piece := Art.prop(entry[0], entry[1])
		if entry[0] == "painted_wooden_chair_01":
			worn(piece)
		add_child(piece)
		var y: float = UPPER if entry[5] else (FLOOR if entry[3] > -20.0 else ground(entry[2], entry[3]) + 0.04)
		piece.position = Vector3(entry[2], y, entry[3])
		piece.rotation.y = entry[4]
		movers.append(piece)


## Madeira escura no lugar da pintura branca do modelo.
static func worn(model: Node3D) -> Node3D:
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = Art.skin("wood")
	return model


# --- entorno ---

func _barn() -> void:
	var b := Builder.new(self)
	b.reach = 620.0
	var mid := BARN.get_center()
	var y := ground(mid.x, mid.y)
	b.paved(BARN.size, Vector3(mid.x, 0, mid.y))
	b.box(Vector3(18, 0.4, 24), Vector3(mid.x, y - 0.16, mid.y), "dirt")
	_seg(b, Vector2(-9, -50), Vector2(9, -50), y, 4.6, "planks", [[9.0, 1.1, 0.0, 2.1]])
	_seg(b, Vector2(-9, -74), Vector2(9, -74), y, 4.6, "planks")
	_seg(b, Vector2(-9, -74), Vector2(-9, -50), y, 4.6, "planks")
	_seg(b, Vector2(9, -74), Vector2(9, -50), y, 4.6, "planks")
	b.finish()
	var top := Builder.new(self, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(mid.x, y + 4.6, mid.y)))
	top.reach = 620.0
	top.roof(Vector2(24, 18), 3.4, Vector3.ZERO, "iron", "planks")
	top.finish()
	_door("barn", DOOR, "planks")
	# O gelo que solda a porta de dia.
	frost["barn"] = _ice(Vector3(0, y + 1.0, -49.88), Vector3(1.5, 2.2, 0.08))


func _ice(where: Vector3, size: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = where
	add_child(root)
	var skin := _paint(Color(0.82, 0.92, 1.0, 0.72), true, 0.12)
	_box(root, size, Vector3.ZERO, skin)
	for i in range(9):
		var spike := _box(root, Vector3(0.05, 0.2 + 0.1 * (i % 3), 0.06), Vector3((i - 4) * size.x / 9.0, size.y * 0.5 - 0.1 * (i % 4), size.z * 0.3), skin)
		spike.rotation.z = sin(i * 2.1) * 0.2
	return root


func _lodge() -> void:
	var b := Builder.new(self)
	b.reach = 420.0
	b.house(Vector3(20, 3.0, 8), LODGE, {"wall": "planks", "roof": "iron", "rise": 1.8,
		"back": [{"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.2, "kind": "open"}, {"x": -5.0, "w": 1.0, "y": 0.9, "h": 1.0, "kind": "window"}, {"x": 5.0, "w": 1.0, "y": 0.9, "h": 1.0, "kind": "window"}]})
	var y := lodge_floor()
	for i in range(4):
		b.prop("vila/old_bed_frame", LODGE + Vector3(-7.5 + i * 2.2, y, 2.6), PI, 1.0, Vector3(1.1, 0.6, 1.9))
	b.box(Vector3(1.3, 0.06, 0.7), LODGE + Vector3(4.4, y + 0.76, 2.8), "wood")
	b.box(Vector3(1.0, 0.74, 0.5), LODGE + Vector3(4.4, y + 0.37, 2.8), "wood_dark")
	b.finish()
	_step(LODGE + Vector3(0, 0, -4.7), y)


## Rampa curta que desce para o norte.
func _step(where: Vector3, high: float) -> void:
	var b := Builder.new(self)
	var foot := ground(where.x, where.z - 0.8)
	var drop := maxf(high - foot, 0.02)
	b.box(Vector3(1.8, 0.1, sqrt(1.6 * 1.6 + drop * drop)), Vector3(where.x, foot + drop * 0.5 - 0.05, where.z), "stone", true, Vector3(-atan2(drop, 1.6), 0, 0))
	b.finish()


## Mesmo cálculo de Builder.house: o piso assenta no canto mais alto.
func lodge_floor() -> float:
	var high := -INF
	for corner: Vector2 in [Vector2(-10, -4), Vector2(10, -4), Vector2(-10, 4), Vector2(10, 4), Vector2.ZERO]:
		high = maxf(high, ground(LODGE.x + corner.x, LODGE.z + corner.y))
	return high + 0.09


func _cemetery() -> void:
	var b := Builder.new(self)
	b.reach = 260.0
	for i in range(28):
		var turn := TAU * i / 28.0
		if absf(angle_difference(turn, 0.0)) < 0.2:
			continue
		var x := CEMETERY.x + cos(turn) * 14.0
		var z := CEMETERY.z + sin(turn) * 11.5
		b.box(Vector3(0.09, 1.1, 0.09), Vector3(x, ground(x, z) + 0.5, z), "metal")
		b.box(Vector3(2.9, 0.05, 0.04), Vector3(x, ground(x, z) + 0.9, z), "metal", false, Vector3(0, -turn - PI * 0.5, 0))
	for i in range(7):
		var x := CEMETERY.x - 7.5 + (i % 4) * 4.6
		var z := CEMETERY.z - 4.0 + (i / 4) * 7.0
		var y := ground(x, z)
		b.box(Vector3(0.14, 0.95 + 0.12 * (i % 3), 0.62), Vector3(x, y + 0.4, z), "stone", true, Vector3(0, 0, 0.05 * sin(i * 2.0)))
	b.finish()
	var grave := grave_at()
	var stone := Builder.new(self)
	stone.box(Vector3(0.18, 1.25, 0.85), Vector3(grave.x, grave.y + 0.55, grave.z), "concrete")
	stone.finish()
	frost["grave"] = _ice(Vector3(grave.x + 1.2, grave.y + 0.05, grave.z), Vector3(1.9, 0.1, 0.95))


## A lápide do dono, de frente para leste.
func grave_at() -> Vector3:
	var x := CEMETERY.x + 2.0
	return Vector3(x, ground(x, CEMETERY.z + 0.2), CEMETERY.z + 0.2)


func name_grave(owner_name: String) -> void:
	var g := grave_at()
	var words := Label3D.new()
	words.text = owner_name.replace(" ", "\n")
	words.font_size = 40
	words.pixel_size = 0.0028
	words.outline_size = 0
	words.modulate = Color("#2a2a2a")
	words.shaded = true
	words.position = Vector3(g.x + 0.1, g.y + 0.75, g.z)
	words.rotation.y = PI * 0.5
	add_child(words)


func _yard() -> void:
	var b := Builder.new(self)
	b.reach = 300.0
	var well := Vector3(-24, ground(-24, 28), 28)
	b.tube(0.9, 0.9, well + Vector3(0, 0.4, 0), "rubble", true)
	b.tube(0.72, 0.02, well + Vector3(0, 0.86, 0), "black", false)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.12, 2.0, 0.12), well + Vector3(side * 0.95, 1.0, 0), "wood_dark")
	b.box(Vector3(2.4, 0.08, 1.4), well + Vector3(0, 2.05, 0), "shingles")
	for i in range(6):
		var z := 40.0 + i * 2.2
		b.box(Vector3(14, 0.16, 0.8), Vector3(-12, ground(-12, z) + 0.05, z), "dirt", false)
	# Cerca elétrica junto à porteira: engana o EMF até ser desligada.
	var box := Vector3(84, ground(84, 47), 47)
	b.box(Vector3(0.12, 1.4, 0.12), box + Vector3(0, 0.7, 0), "wood_dark")
	b.box(Vector3(0.34, 0.42, 0.2), box + Vector3(0, 1.2, 0), "paint_yellow")
	b.finish()
	_buyer_car()


func _buyer_car() -> void:
	var root := Node3D.new()
	root.position = Vector3(BUYER_CAR.x, ground(BUYER_CAR.x, BUYER_CAR.z), BUYER_CAR.z)
	root.rotation.y = -PI * 0.5 - 0.45
	add_child(root)
	buyer_car = root
	var paint := _paint(Color("#6d2a22"), false, 0.35)
	var ice := _paint(Color(0.88, 0.93, 0.97, 0.9), true, 0.4)
	_box(root, Vector3(1.7, 0.55, 4.2), Vector3(0, 0.62, 0), paint, true)
	_box(root, Vector3(1.5, 0.06, 1.9), Vector3(0, 1.42, 0.2), paint)
	_box(root, Vector3(1.44, 0.5, 1.84), Vector3(0, 1.14, 0.2), ice, true)
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.75, 1.15]:
			_box(root, Vector3(0.06, 0.54, 0.08), Vector3(x, 1.15, z), paint)
		for z: float in [-1.35, 1.35]:
			var tyre := Art.prop("world/old_tyre", 0.62)
			tyre.position = Vector3(x * 1.08, 0.31, z)
			tyre.rotation.z = PI * 0.5
			root.add_child(tyre)


## Rastro do comprador e do que o acompanhou.
func _flight() -> void:
	trail = Trail.new()
	add_child(trail)
	for i in range(FLIGHT.size() - 1):
		var from := FLIGHT[i]
		var way := FLIGHT[i + 1] - from
		var yaw := atan2(-way.x, -way.y)
		var side := Vector2(-way.y, way.x).normalized()
		# Terra batida: o capim não nasce em cima do rastro.
		var mid := (from + FLIGHT[i + 1]) * 0.5 + side * 0.6
		World.add_floor(global_transform * Transform3D(Basis(Vector3.UP, atan2(-way.y, way.x)), Vector3(mid.x, 0, mid.y)), Vector2(way.length() * 0.5, 1.5))
		for k in range(4):
			var p := from + way.normalized() * k * 1.3 + side * (0.14 if k % 2 == 0 else -0.14)
			trail.add("print", Vector3(p.x, ground(p.x, p.y) + 0.035, p.y), yaw)
			if k < 3:
				var q := p + side * 1.25
				trail.add("print", Vector3(q.x, ground(q.x, q.y) + 0.035, q.y), yaw)
	key = Node3D.new()
	add_child(key)
	var iron := _paint(Color("#4a4744"), false, 0.5)
	iron.metallic = 0.7
	_box(key, Vector3(0.012, 0.012, 0.13), Vector3(0, 0.02, 0.03), iron)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.018
	torus.outer_radius = 0.03
	ring.mesh = torus
	ring.material_override = iron
	ring.position = Vector3(0, 0.02, -0.06)
	key.add_child(ring)
	for z: float in [0.075, 0.09]:
		_box(key, Vector3(0.035, 0.01, 0.008), Vector3(0.018, 0.02, z), iron)
	suitcase = Art.prop("vila/vintage_suitcase", 0.45)
	add_child(suitcase)


func place_key(spot: int) -> void:
	var p := KEY_SPOTS[spot]
	key.position = Vector3(p.x, ground(p.x, p.z) + 0.03, p.z)


func place_suitcase(spot: int) -> void:
	var p: Vector2 = [Vector2(24, -6.5), Vector2(66, 20.5)][spot]
	suitcase.position = Vector3(p.x, ground(p.x, p.y), p.y)
	suitcase.rotation = Vector3(0, 0.7, PI * 0.5)


## Cinco vultos nas janelas do térreo, na camada que só a instantânea vê.
func add_figures() -> void:
	var skin := _paint(Color(0.02, 0.025, 0.03), false, 1.0)
	for spot: Array in [[6.5, -6.0, 1.74], [6.5, -3.6, 1.62], [6.5, 4.4, 1.7], [6.3, 5.0, 1.66], [6.5, 1.35, 1.46]]:
		var root := Node3D.new()
		root.position = Vector3(spot[0], FLOOR, spot[1])
		add_child(root)
		var tall: float = spot[2]
		for part: Array in [[0.115, tall - 0.12, Vector3(0.9, 1.15, 0.9)], [0.2, tall - 0.5, Vector3(0.75, 1.7, 1.05)], [0.19, tall - 0.95, Vector3(0.75, 2.6, 0.95)]]:
			var blob := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = part[0]
			ball.height = part[0] * 2.0
			blob.mesh = ball
			blob.scale = part[2]
			blob.position.y = part[1]
			blob.material_override = skin
			blob.layers = Folk.PHOTO_LAYER
			root.add_child(blob)
		figures.append(root)


func set_layer(root: Node, layer: int) -> void:
	for part: Node in root.find_children("*", "VisualInstance3D", true, false):
		(part as VisualInstance3D).layers = layer
