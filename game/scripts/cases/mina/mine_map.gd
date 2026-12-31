## A Mina do Corvo: acampamento, mata alta e encosta. A origem é o centro do lugar no
## mapa da B1; `spot(x, y)` usa as medidas da planta aprovada (x para leste, y para o norte).
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const Forest := preload("res://scripts/world/forest.gd")
const Pines := preload("res://scripts/world/pines.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/cases/mina/miner_rig.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")

const MOUTH := Vector2(0, 38)
const PINES := [Vector2(-62, -8), Vector2(18, 6), Vector2(78, -20)]
## Onde o rastro no chão acaba, por pinheiro; longe da boca da mina.
const CLEARINGS := [Vector2(-54, 26), Vector2(-26, 24), Vector2(80, 16)]
const FIRE := Vector2(48, 6)
const BEAR := Vector2(-100, 14)
## Altura em que Lauro está pendurado e em que fica depois de baixado.
const HUNG := 6.0
const LOWERED := 1.15
## Prédio -> [x, y, tamanho, parede, gira de costas para o sul].
const BUILDINGS := {
	"refeitorio": [0.0, -94.0, Vector3(18, 3.2, 9), "m_board"], "alojamento": [-42.0, -84.0, Vector3(12, 3.0, 7), "m_board_gray"],
	"enfermaria": [-42.0, -112.0, Vector3(9, 3.0, 7), "m_board_gray"], "chefe": [46.0, -88.0, Vector3(8, 3.0, 6), "m_board"],
	"cabana": [-95.0, -62.0, Vector3(5, 2.7, 5), "m_board_gray"], "deposito": [82.0, -58.0, Vector3(4, 2.5, 4), "m_board"],
	"paiol": [98.0, -76.0, Vector3(4, 2.5, 4), "stone"],
}
## Morador -> [modelo, altura, prédio ou "", x, z, giro].
const PEOPLE := {
	"davi": ["davi", 1.78, "refeitorio", -3.2, -0.6, 0.0], "zulmira": ["zulmira", 1.58, "refeitorio", 2.2, -2.4, 0.4],
	"baltazar": ["baltazar", 1.76, "chefe", 1.0, -1.0, 0.1], "inacio": ["inacio", 1.74, "enfermaria", 1.6, -1.0, 0.2],
	"beto": ["beto", 1.68, "", 30.0, -69.0, 0.0],
}

var tunnels: Tunnels
## Prédio -> {pose, floor, size}.
var places: Dictionary = {}
var people: Dictionary = {}
var lauro: Node3D
var rope: MeshInstance3D
var steam: Node3D
var lids: Node3D
var pine_spot := 0
## Milésimos de segundo que o lugar levou para montar.
var built_in := 0
var lair := "engine"
var _trees: Array[Transform3D] = []
var _moving: Node3D
var _hoard: Node3D


func build() -> void:
	var began := Time.get_ticks_msec()
	_load_skins()
	for id: String in BUILDINGS:
		_building(id)
	_yard()
	tunnels = Tunnels.new()
	tunnels.name = "Tunnels"
	add_child(tunnels)
	tunnels.global_position = _mouth()
	tunnels.build()
	_wild()
	_plant()
	for id: String in PEOPLE:
		_person(id)
	lauro = _figure("lauro", 1.76)
	add_child(lauro)
	built_in = Time.get_ticks_msec() - began


static func _load_skins() -> void:
	Dressing.load_skins()


## Ponto da planta no mundo, na altura do chão.
func spot(x: float, y: float, lift := 0.0) -> Vector3:
	var p := Vector2(global_position.x + x, global_position.z - y)
	return Vector3(p.x, World.height_at(p.x, p.y) + lift, p.y)


func _mouth() -> Vector3:
	# O piso da rampa sai rente ao chão, 2 m antes da boca.
	var out := spot(MOUTH.x, MOUTH.y - 2.0)
	return Vector3(out.x, out.y, global_position.z - MOUTH.y)


func vent(id: String, lift := 0.0) -> Vector3:
	var off := tunnels.vent_offset(id)
	var p := tunnels.global_position + off
	return Vector3(p.x, World.height_at(p.x, p.z) + lift, p.z)


## Ponto de um prédio no mundo; +Z olha para o sul.
func at(building: String, x: float, lift: float, z: float) -> Vector3:
	return (places[building].pose as Transform3D) * Vector3(x, places[building].floor + lift, z)


func inside(point: Vector3) -> String:
	for id: String in places:
		var p: Vector3 = (places[id].pose as Transform3D).affine_inverse() * point
		var size: Vector3 = places[id].size
		if absf(p.x) < size.x * 0.5 and absf(p.z) < size.z * 0.5 and p.y > -1.0 and p.y < size.y:
			return id
	return ""


# --- acampamento ---

func _building(id: String) -> void:
	var entry: Array = BUILDINGS[id]
	var size: Vector3 = entry[2]
	var here := spot(entry[0], entry[1])
	var b := Builder.new(self, Transform3D(Basis.IDENTITY, here - global_position))
	b.reach = 420.0
	var window := func(x: float) -> Dictionary: return {"x": x, "w": 0.9, "y": 1.0, "h": 0.9, "kind": "lit"}
	var look := {"wall": entry[3], "roof": "m_zinc", "base": "m_base", "trim": "m_batten", "rise": size.z * 0.22, "floor": "floor"}
	match id:
		"refeitorio": look.front = [window.call(-6.0), {"x": -2.0, "w": 1.3, "y": 0.0, "h": 2.15, "kind": "open"}, window.call(2.0)]
		"alojamento": look.front = [window.call(-3.6), {"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.15, "kind": "open"}, window.call(3.6)]
		"enfermaria": look.back = [window.call(-2.6), {"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.15, "kind": "open"}]
		"chefe": look.front = [{"x": -1.6, "w": 1.2, "y": 0.0, "h": 2.15, "kind": "open"}, window.call(1.8)]
		"cabana", "deposito": look.front = [{"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.0, "kind": "open"}]
		"paiol": look.front = [{"x": 0.0, "w": 1.1, "y": 0.0, "h": 1.95, "kind": "door", "skin": "rust"}]
	b.house(size, Vector3.ZERO, look)
	var high := -INF
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		high = maxf(high, b.ground(corner.x * size.x * 0.5, corner.y * size.z * 0.5))
	var y := high + 0.09
	places[id] = {"pose": Transform3D(Basis.IDENTITY, here), "floor": y, "size": size, "door": INF, "way": 1.0 if look.has("front") else -1.0}
	for hole: Dictionary in (look.get("front", []) as Array) + (look.get("back", []) as Array):
		if hole.kind == "open":
			places[id].door = float(hole.x) * (1.0 if look.has("front") else -1.0)
			_step(b, float(hole.x) * (1.0 if look.has("front") else -1.0), size.z * 0.5, 1.0 if look.has("front") else -1.0, y)
	Dressing.outside(id, b, y, size, look)
	# Forro: fecha a fresta entre a parede e a empena.
	b.box(Vector3(size.x - 0.1, 0.06, size.z - 0.1), Vector3(0, y + size.y - 0.02, 0), "planks", false)
	_fill(id, b, y, size)
	Dressing.inside(id, b, y, size)
	b.finish()


func _step(b: Builder, x: float, z: float, way: float, floor_y: float) -> void:
	var foot := b.ground(x, way * (z + 1.7))
	var drop := maxf(floor_y - foot, 0.02)
	b.box(Vector3(1.6, 0.1, sqrt(1.7 * 1.7 + drop * drop)), Vector3(x, foot + drop * 0.5 - 0.05, way * (z + 0.85)), "planks", true, Vector3(way * atan2(drop, 1.7), 0, 0))


func _fill(id: String, b: Builder, y: float, size: Vector3) -> void:
	var back := -size.z * 0.5
	match id:
		"refeitorio":
			# A despensa é o canto leste, atrás de um tabique.
			b.wall(size.z - 0.2, size.y, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.4, y, 0)), "planks", [{"x": -1.6, "w": 1.2, "y": 0.0, "h": 2.1, "kind": "open"}])
			b.box(Vector3(4.6, 0.07, 1.1), Vector3(-5.2, y + 0.76, 0.8), "wood")
			for x: float in [-7.0, -3.4]:
				b.box(Vector3(0.12, 0.74, 0.9), Vector3(x, y + 0.37, 0.8), "wood_dark")
			for z: float in [-0.3, 1.9]:
				b.box(Vector3(4.2, 0.06, 0.32), Vector3(-5.2, y + 0.46, z), "m_board")
				for x: float in [-6.9, -3.5]:
					b.box(Vector3(0.09, 0.44, 0.28), Vector3(x, y + 0.22, z), "m_batten", false)
			b.box(Vector3(5.0, 0.12, 0.08), Vector3(-5.2, y + 1.62, back + 0.14), "wood_dark", false)
			for i in range(9):
				Dressing.tube(b, 0.05, 0.1, Vector3(-7.4 + i * 0.55, y + 1.48, back + 0.2), "white" if i < 5 else "paint_cream", false, Vector3.ZERO, -1.0, 9)
			b.prop("barrel_stove", Vector3(2.4, y, back + 1.0), 0.0, 1.1, Vector3(0.7, 1.1, 0.7))
			Dressing.stovepipe(b, Vector3(2.4, y + 1.0, back + 0.85), 4.2)
			b.box(Vector3(1.6, 0.9, 0.6), Vector3(3.4, y + 0.45, 0.4), "wood_dark")
			b.prop("vila/pot_enamel_01", Vector3(3.3, y + 0.9, 0.4), 0.4, 0.24)
			b.lamp(Vector3(-3.5, y + 2.5, 0.4), Color("#ffb566"), 3.9, 11.2)
			b.lamp(Vector3(6.6, y + 2.4, -0.4), Color("#ffb566"), 2.7, 7.0)
			# Prateleira baixa, com as marcas de pó de onde cada caixote ficava.
			b.box(Vector3(3.8, 0.07, 0.75), Vector3(6.6, y + 0.52, back + 0.5), "planks")
			b.box(Vector3(3.8, 0.07, 0.6), Vector3(6.6, y + 1.5, back + 0.4), "planks", false)
			for i in range(3):
				b.box(Vector3(0.62, 0.006, 0.5), Vector3(5.45 + i * 1.15, y + 0.56, back + 0.5), "wood_dark", false)
			# Nove rodelas sem lata.
			for i in range(9):
				Dressing.tube(b, 0.05, 0.006, Vector3(5.0 + (i % 5) * 0.16, y + 1.54, back + 0.28 + (i / 5) * 0.16), "wood_dark", false, Vector3.ZERO, -1.0, 12)
			for i in range(19):
				Dressing.tube(b, 0.05, 0.06, Vector3(6.4 + (i % 10) * 0.15, y + 1.57, back + 0.28 + (i / 10) * 0.16), "rust", false, Vector3.ZERO, -1.0, 9)
			for i in range(9):
				Dressing.tube(b, 0.05, 0.12, Vector3(5.0 + i * 0.12, y + 1.6, back + 0.62), "paint_yellow", false, Vector3.ZERO, -1.0, 9)
		"alojamento":
			for i in range(4):
				b.prop("vila/old_bed_frame", Vector3(-4.6 + i * 3.05, y, -2.2), 0.0, 2.0, Vector3(1.0, 0.6, 1.9))
				b.box(Vector3(0.9, 0.12, 1.8), Vector3(-4.6 + i * 3.05, y + 0.5, -2.2), "cloth", false)
			b.box(Vector3(0.5, 0.55, 0.4), Vector3(-3.5, y + 0.28, -2.8), "wood_dark")
			b.box(Vector3(0.44, 0.5, 0.3), Vector3(-5.5, y + 0.25, -1.0), "cloth")
			b.box(Vector3(1.2, 0.06, 0.8), Vector3(3.4, y + 0.74, 1.6), "wood")
			b.box(Vector3(0.7, 0.72, 0.5), Vector3(3.4, y + 0.36, 1.6), "wood_dark")
			b.box(Vector3(0.5, 1.1, 0.12), Vector3(-5.6, y + 0.6, 1.4), "wood", false, Vector3(0.2, PI * 0.5, 0))
			b.box(Vector3(0.13, 0.3, 0.3), Vector3(1.8, y + 0.15, -0.6), "tar", false)
			b.lamp(Vector3(0, y + 2.3, 0), Color("#ffb566"), 3.3, 9.8)
		"enfermaria":
			b.prop("vila/old_bed_frame", Vector3(-2.8, y, 1.8), 0.0, 2.0, Vector3(1.0, 0.6, 1.9))
			b.box(Vector3(1.5, 0.76, 0.7), Vector3(2.6, y + 0.38, 2.5), "wood_dark")
			b.box(Vector3(0.4, 0.12, 0.4), Vector3(3.9, y + 0.06, -0.6), "white")
			b.box(Vector3(0.1, 1.1, 0.1), Vector3(4.1, y + 0.55, -0.6), "chrome", false)
			b.lamp(Vector3(0, y + 2.3, 0), Color("#ffd9a0"), 3.3, 9.1)
		"chefe":
			b.box(Vector3(1.8, 0.76, 0.8), Vector3(1.0, y + 0.38, back + 0.9), "wood_dark")
			b.prop("vila/vintage_radio_transceiver", Vector3(1.6, y + 0.76, back + 0.8), PI, 0.35)
			b.prop("vila/old_bed_frame", Vector3(-3.1, y, -1.4), 0.0, 2.0, Vector3(1.0, 0.6, 1.9))
			b.box(Vector3(0.7, 0.02, 0.9), Vector3(3.2, y + 0.03, 1.6), "wood_dark", false)
			b.lamp(Vector3(0, y + 2.3, 0), Color("#ffb566"), 3.3, 8.4)
		"cabana":
			b.prop("barrel_stove", Vector3(1.4, y, -1.4), 0.0, 1.0, Vector3(0.6, 1.0, 0.6))
			b.lamp(Vector3(1.4, y + 0.8, -0.8), Color("#ff9a4a"), 1.4, 3.5)
			for i in range(6):
				b.box(Vector3(0.34, 0.14, 0.16), Vector3(-1.1 + (i % 3) * 0.02, y + 0.08 + (i / 2) * 0.15, size.z * 0.5 - 0.5 - (i % 2) * 0.2), "chrome", i == 0)
		"deposito":
			b.box(Vector3(1.1, 1.9, 0.07), Vector3(0.7, y + 0.1, 0.2), "wood_dark", false, Vector3(-PI * 0.5 + 0.1, 0.5, 0))
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(0.3, 0.12, 0.14), Vector3(side * 0.75, y + 0.06, size.z * 0.5 + 0.2), "chrome", false)


func _yard() -> void:
	var b := Builder.new(self)
	b.reach = 300.0
	var put := func(x: float, y: float, lift := 0.0) -> Vector3: return spot(x, y, lift) - global_position
	# Gerador, galões e a cobertura de zinco.
	b.box(Vector3(1.8, 1.1, 1.0), put.call(26, -72, 0.55), "paint_green")
	b.box(Vector3(3.4, 0.08, 2.8), put.call(26, -72, 2.3), "m_zinc_rust", false, Vector3(0.08, 0, 0))
	for x: float in [24.5, 27.5]:
		b.box(Vector3(0.12, 2.3, 0.12), put.call(x, -73.2, 1.15), "wood_dark")
	for i in range(4):
		b.prop("world/metal_jerrycan", put.call(23.0 + i * 0.42, -71.2), 0.3 * i, 0.45)
	# Valas de neve entre as portas.
	for path: Array in [[Vector2(-9.5, -99.5), Vector2(-34, -92)], [Vector2(-9.5, -101), Vector2(-36, -105)], [Vector2(9.5, -99.5), Vector2(41, -94)], [Vector2(9.5, -88), Vector2(22, -76)]]:
		Dressing.trench(b, path[0], path[1], put, int(absf(path[1].x) * 7.0))
	Dressing.yard(b, put)
	b.finish()


# --- mata e encosta ---

func _wild() -> void:
	var b := Builder.new(self)
	b.reach = 160.0
	var fire := spot(FIRE.x, FIRE.y) - global_position
	b.prop("vila/stone_fire_pit", fire, 0.0, 1.3)
	Dressing.tube(b, 0.5, 0.05, fire + Vector3(0, 0.05, 0), "black", false)
	var bear := spot(BEAR.x, BEAR.y) - global_position
	Dressing.bear(b, bear)
	# Em volta da fogueira: dois troncos e a lenha que sobrou.
	for i in range(2):
		Dressing.tube(b, 0.17, 1.5, fire + Vector3(1.6 - 3.2 * i, 0.14, 0.5 * i), "m_batten", true, Vector3(PI * 0.5, 0.35 - 0.6 * i, 0), -1.0, 10)
	for i in range(5):
		Dressing.tube(b, 0.035, 0.6, fire + Vector3(0.12 * sin(i * 2.3), 0.1, 0.12 * cos(i * 2.3)), "tar", false, Vector3(1.3, i * 1.2, 0), -1.0, 7)
	for id: String in Tunnels.LAIRS:
		var c := vent(id) - global_position
		for side: Vector3 in [Vector3(1.15, 0, 0), Vector3(-1.15, 0, 0), Vector3(0, 0, 1.15), Vector3(0, 0, -1.15)]:
			b.box(Vector3(0.3, 2.9, 2.6) if side.x != 0.0 else Vector3(2.6, 2.9, 0.3), c + side + Vector3(0, -0.9, 0), "m_base")
			b.box(Vector3(0.36, 0.1, 2.7) if side.x != 0.0 else Vector3(2.7, 0.1, 0.36), c + side + Vector3(0, 0.56, 0), "m_batten", false)
		for i in range(7):
			b.box(Vector3(0.05, 0.05, 2.2), c + Vector3(-0.9 + i * 0.3, 0.5, 0), "rust", i % 3 == 0)
		var n := Tunnels.LAIRS.find(id)
		Dressing.bank(b, Vector2(c.x - 2.2, c.z + 1.35), Vector2(c.x + 2.2, c.z + 1.35), 1.7, 0.6, 400 + n, true)
		Dressing.bank(b, Vector2(c.x + 1.35, c.z + 2.0), Vector2(c.x + 1.35, c.z - 2.0), 1.7, 0.7, 404 + n, true)
		Dressing.bank(b, Vector2(c.x - 1.35, c.z - 2.0), Vector2(c.x - 1.35, c.z + 2.0), 1.7, 0.65, 408 + n, true)
		Dressing.icicles(b, c + Vector3(-1.3, 0.5, 1.32), c + Vector3(1.3, 0.5, 1.32), 412 + n, 0.3)
		b.block(Vector3(2.2, 0.1, 2.2), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.46, 0)))
	b.finish()
	# De dia não se vê o fundo dos respiradouros; à noite a tampa sai.
	lids = Node3D.new()
	add_child(lids)
	var dark := Builder.new(lids)
	dark.reach = 60.0
	for id: String in Tunnels.LAIRS:
		dark.box(Vector3(2.0, 0.05, 2.0), vent(id) - global_position + Vector3(0, -1.7, 0), "black", false)
	dark.finish()


## Pinheiros altos da mata do caso, no formato da mata da B1.
func _plant() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4021
	var lots: Array[PackedFloat32Array] = []
	for kind in range(Pines.KINDS + 1):
		lots.append(PackedFloat32Array())
	var body := StaticBody3D.new()
	body.collision_mask = 0
	add_child(body)
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.3
	trunk.height = 7.0
	var grove := func(at: Vector2, tall: float, kind: int) -> void:
		var foot := spot(at.x, at.y, -0.2)
		var turn := dice.randf() * TAU
		# Altos e estreitos: a copa começa acima da cabeça, e ele anda por ela.
		var wide := tall * 0.72
		var c := cos(turn) * wide
		var s := sin(turn) * wide
		lots[kind].append_array([c, 0.0, s, foot.x, 0.0, tall, 0.0, foot.y, -s, 0.0, c, foot.z])
		var holder := CollisionShape3D.new()
		holder.shape = trunk
		holder.position = foot - global_position + Vector3.UP * 3.0
		body.add_child(holder)
		_trees.append(Transform3D(Basis.IDENTITY, foot))
	for pine: Vector2 in PINES:
		# Cheio como os outros: só se vê o corpo de perto, olhando para cima (escolha do Alex).
		grove.call(pine, 21.0, 1)
	for i in range(900):
		var p := Vector2(dice.randf_range(-138, 138), dice.randf_range(-52, 132))
		var dense := 0.85 if p.y < 24.0 else 0.3
		if p.length() > 139.0 or dice.randf() > dense or _reserved(p):
			continue
		if _trees.any(func(tree: Transform3D) -> bool: return Vector2(tree.origin.x - global_position.x, global_position.z - tree.origin.z).distance_to(p) < (4.6 if p.y < 24.0 else 7.0)):
			continue
		grove.call(p, dice.randf_range(20.0, 27.0), dice.randi() % Pines.KINDS)
	# Em lotes por quadrante, para a versão de longe entrar aos poucos.
	var forest := Forest.new()
	add_child(forest)
	forest.top_level = true
	forest.global_transform = Transform3D.IDENTITY
	forest.build()
	var cells := {}
	for kind in range(lots.size()):
		for i in range(0, lots[kind].size(), 12):
			var tree := lots[kind].slice(i, i + 12)
			var cell := Vector2i((Vector2(tree[3], tree[11]) / Forest.CELL).floor())
			if not cells.has(cell):
				var empty: Array[PackedFloat32Array] = []
				for k in range(Pines.KINDS + 1):
					empty.append(PackedFloat32Array())
				cells[cell] = empty
			var lot: PackedFloat32Array = cells[cell][kind]
			lot.append_array(tree)
			cells[cell][kind] = lot
	for cell: Vector2i in cells:
		forest._show(cell, cells[cell])


func _reserved(p: Vector2) -> bool:
	for entry: Array in [[Vector2(0, 38), 13.0], [Vector2(26, 34), 8.0], [CLEARINGS[0], 4.5], [CLEARINGS[1], 4.5], [CLEARINGS[2], 4.5], [FIRE, 6.0], [BEAR, 5.0], [Vector2(-95, -62), 9.0], [Vector2(82, -58), 8.0], [Vector2(98, -76), 7.0],
			[Vector2(-47, 121), 8.5], [Vector2(1, 137), 8.0], [Vector2(47, 121), 8.5]]:
		if p.distance_to(entry[0]) < entry[1]:
			return true
	for i in range(TRAIL.size() - 1):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, TRAIL[i], TRAIL[i + 1])) < 3.8:
			return true
	return false


const TRAIL := [Vector2(8, -66), Vector2(-8, -48), Vector2(-38, -30), Vector2(-22, -6), Vector2(34, -14), Vector2(38, 8), Vector2(12, 16), Vector2(0, 32)]


## Quantos pinheiros do caso; quem mede o custo usa.
func tree_count() -> int:
	return _trees.size()


## Onde o rastro no chão acaba.
func clearing() -> Vector2:
	return CLEARINGS[pine_spot]


# --- o que muda a cada campanha ---

func arrange(pine: int, chamber: String) -> void:
	pine_spot = pine
	lair = chamber
	if _moving != null:
		_moving.free()
	_moving = Node3D.new()
	add_child(_moving)
	_hang()
	_overhead()
	_warm_vent()


## Lauro de cabeça para baixo, preso pelo tornozelo.
func _hang() -> void:
	var foot := spot(PINES[pine_spot].x, PINES[pine_spot].y)
	lauro.global_transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, PI), foot + Vector3(0, HUNG + 1.76, 1.1))
	rope = MeshInstance3D.new()
	var line := CylinderMesh.new()
	line.top_radius = 0.018
	line.bottom_radius = 0.018
	line.height = 1.0
	rope.mesh = line
	rope.material_override = Art.skin("wood")
	_moving.add_child(rope)
	var b := Builder.new(_moving)
	b.reach = 120.0
	var here := foot - global_position
	Dressing.tube(b, 0.1, 2.2, here + Vector3(0, HUNG + 4.0, 0.7), "wood_dark", false, Vector3(PI * 0.5, 0, 0))
	# Quatro sulcos claros, de cima para baixo.
	for i in range(4):
		b.box(Vector3(0.035, 1.3, 0.05), here + Vector3(-0.2 + i * 0.13, HUNG, 0.27), "wood", false, Vector3(0, 0, 0.08))
	b.finish()
	hang_at(HUNG)


## Põe o corpo com a cabeça a `lift` metros do chão.
func hang_at(lift: float) -> void:
	var foot := spot(PINES[pine_spot].x, PINES[pine_spot].y)
	var ankle := lift + 1.6
	lauro.global_position = foot + Vector3(0, ankle, 1.1)
	var top := HUNG + 4.0
	rope.global_position = foot + Vector3(0, (ankle + top) * 0.5, 1.1)
	rope.scale.y = maxf(top - ankle, 0.1)


func body_at() -> Vector3:
	return spot(PINES[pine_spot].x, PINES[pine_spot].y, LOWERED + 0.6) + Vector3(0, 0, 1.1)


## Da clareira ao respiradouro, só pelo alto: galho partido, neve caída, casca riscada.
func _overhead() -> void:
	var b := Builder.new(_moving)
	b.reach = 110.0
	var from := clearing()
	var end := vent(lair)
	var to := Vector2(end.x - global_position.x, global_position.z - end.z)
	var steps := int(from.distance_to(to) / 11.0)
	for i in range(steps + 1):
		var p := from.lerp(to, float(i) / maxi(steps, 1))
		var best := p
		for tree in _trees:
			var t := Vector2(tree.origin.x - global_position.x, global_position.z - tree.origin.z)
			if best == p or t.distance_to(p) < best.distance_to(p):
				best = t
		if best == p or best.distance_to(p) > 9.0:
			continue
		var foot := spot(best.x, best.y) - global_position
		var turn := i * 1.7
		var out := Vector3(cos(turn), 0, sin(turn))
		Dressing.tube(b, 0.07, 0.9, foot + out * 0.6 + Vector3(0, 3.1, 0), "wood", false, Vector3(PI * 0.5, PI * 0.5 - turn, 0), 0.03)
		Dressing.tube(b, 0.05, 1.7, foot + out * 1.2 + Vector3(0, 0.12, 0), "wood_dark", false, Vector3(PI * 0.5, turn, 0), 0.02)
		b.rock(Vector3(1.2, 0.5, 1.0), foot + out * 1.5 + Vector3(0, 0.08, 0), 60 + i, "m_snow", false)
		for k in range(3):
			b.box(Vector3(0.03, 0.7, 0.04), foot + out * 0.31 + Vector3(0.09 * (k - 1), 2.6, 0), "wood", false, Vector3(0, -turn, 0.1))
	b.finish()


## Neve derretida, vapor e as latas ao lado da grade do covil.
func _warm_vent() -> void:
	var c := vent(lair) - global_position
	var b := Builder.new(_moving)
	b.reach = 120.0
	var up := World.normal_at(vent(lair).x, vent(lair).z)
	Dressing.tube(b, 2.6, 0.08, c, "dirt", false, Vector3(asin(up.z), 0, -asin(up.x)), 2.3, 20)
	for i in range(9):
		Dressing.tube(b, 0.05, 0.11, cans_at() - global_position + Vector3(0.16 * (i % 3), 0.06, 0.15 * (i / 3)), "paint_yellow", false, Vector3(0.0 if i % 2 == 0 else 1.5, i, 0), -1.0, 10)
	b.finish()
	# Prato de carne sem tocar e uma mão de luva, num ressalto: só a câmera pega.
	var ledge := Builder.new(_moving)
	ledge.reach = 40.0
	ledge.box(Vector3(1.0, 0.1, 0.8), c + Vector3(0.3, -1.3, 0), "stone", false)
	ledge.tube(0.16, 0.03, c + Vector3(0.1, -1.23, 0), "white", false)
	ledge.rock(Vector3(0.2, 0.08, 0.14), c + Vector3(0.1, -1.18, 0), 9, "paint_red", false)
	ledge.box(Vector3(0.1, 0.05, 0.15), c + Vector3(0.48, -1.22, 0.05), "cloth", false, Vector3(0, 0.4, 0))
	for i in range(4):
		ledge.box(Vector3(0.02, 0.03, 0.09), c + Vector3(0.44 + i * 0.026, -1.22, -0.06), "cloth", false, Vector3(0, 0.4, 0))
	set_layer(ledge.finish(), Folk.PHOTO_LAYER)
	steam = GPUParticles3D.new()
	var puff := ParticleProcessMaterial.new()
	puff.direction = Vector3.UP
	puff.spread = 10.0
	puff.initial_velocity_min = 0.5
	puff.initial_velocity_max = 0.9
	puff.gravity = Vector3(0.1, 0.15, 0)
	puff.scale_min = 0.6
	puff.scale_max = 1.4
	puff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(0.8, 0.1, 0.8)
	var card := QuadMesh.new()
	card.size = Vector2(0.9, 0.9)
	var haze := StandardMaterial3D.new()
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	haze.albedo_color = Color(0.85, 0.9, 0.95, 0.07)
	haze.albedo_texture = _soft()
	card.material = haze
	(steam as GPUParticles3D).process_material = puff
	(steam as GPUParticles3D).draw_pass_1 = card
	(steam as GPUParticles3D).amount = 14
	(steam as GPUParticles3D).lifetime = 3.0
	_moving.add_child(steam)
	steam.position = c + Vector3(0, 0.7, 0)


static func _soft() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	disc.width = 64
	disc.height = 64
	return disc


func cans_at() -> Vector3:
	return vent(lair) + Vector3(2.0, 0.05, 1.7)


func set_layer(root: Node, layer: int) -> void:
	for node: Node in root.find_children("*", "VisualInstance3D", true, false):
		(node as VisualInstance3D).layers = layer


## O que ele juntou na despensa: pratos, latas, corda. Só existe à noite.
func show_pantry(id: String, on: bool) -> void:
	if _hoard != null:
		_hoard.queue_free()
		_hoard = null
	if not on:
		return
	_hoard = Node3D.new()
	add_child(_hoard)
	var r: Array = Tunnels.ROOMS[id]
	var c := tunnels.at((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5 - 4.0) - global_position
	var b := Builder.new(_hoard)
	b.reach = 60.0
	# Couros e cobertores amassados, onde ele a pôs.
	Dressing.tarp(b, c + Vector3(-0.7, 0.13, 0.3), c + Vector3(1.9, 0.11, 0.35), c + Vector3(1.8, 0.05, 1.5), c + Vector3(-0.6, 0.06, 1.4), 0.03, "m_tarp_ochre", 501)
	Dressing.tarp(b, c + Vector3(0.2, 0.2, 0.2), c + Vector3(1.5, 0.17, 0.5), c + Vector3(1.3, 0.1, 1.2), c + Vector3(0.1, 0.12, 1.0), 0.02, "m_fur", 502)
	Dressing.tube(b, 0.14, 0.03, c + Vector3(-0.4, 0.02, 0.2), "white", false)
	b.rock(Vector3(0.2, 0.08, 0.14), c + Vector3(-0.4, 0.07, 0.2), 9, "paint_red", false)
	for i in range(12):
		Dressing.tube(b, 0.05, 0.11, c + Vector3(1.9 + 0.13 * (i % 4), 0.06, 0.6 - 0.14 * (i / 4)), "paint_yellow", false, Vector3(0.0 if i % 3 else 1.5, i, 0), -1.0, 10)
	for i in range(6):
		Dressing.tube(b, 0.03, 0.4, c + Vector3(-2.4 + i * 0.12, 0.05, 0.5), "paint_cream", false, Vector3(PI * 0.5, 0.4 * i, 0), -1.0, 8)
	Dressing.tube(b, 0.05, 1.4, c + Vector3(-1.6, 0.7, 0.45), "wood_dark")
	# O pouco de lua que desce pelo respiro: acorda-se ali sem lanterna.
	b.lamp(c + Vector3(0.3, 2.1, 0.8), Color("#8fa8cc"), 3.0, 7.0)
	b.finish()


# --- gente ---

func _figure(file: String, tall: float) -> Node3D:
	var figure := Node3D.new()
	var model := HeroModel.load_model("townsfolk/c2_" + file)
	if model != null and HeroModel.fit(model, PI, Vector3.AXIS_Y, tall, Vector3.ZERO):
		figure.add_child(model)
		var rig := Rig.new()
		rig.who = file.trim_suffix("_fim")
		if rig.bind(model, figure, hash(file) % 7):
			rig.animate(1.0, 0.0)
			figure.set_meta(&"rig", rig)
	elif model != null:
		model.free()
	return figure


func _person(id: String) -> void:
	var entry: Array = PEOPLE[id]
	var figure := _figure(entry[0], entry[1])
	add_child(figure)
	people[id] = figure
	send_home(id)


func home(id: String) -> Vector3:
	var entry: Array = PEOPLE[id]
	return spot(entry[3], entry[4]) if entry[2] == "" else at(entry[2], entry[3], 0.0, entry[4])


## A frente do modelo é -Z; quem está dentro olha para a porta.
func send_home(id: String) -> void:
	var figure: Node3D = people[id]
	figure.global_position = home(id)
	figure.global_rotation.y = float(PEOPLE[id][5]) + (0.0 if id == "inacio" else PI)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	# O interior some quando ninguém daqui o pode ver.
	var near := eye.global_position.distance_to(tunnels.global_position) < 45.0 or not tunnels.room_at(eye.global_position).is_empty()
	tunnels.visible = near
	for who: String in people:
		var person: Node3D = people[who]
		if person.has_meta(&"rig") and eye.global_position.distance_to(person.global_position) < 40.0:
			# Segue com o olhar quem chega de frente; cada um encara à sua maneira.
			var to := person.to_local(eye.global_position)
			person.get_meta(&"rig").glance = atan2(-to.x, -to.z) if Vector2(to.x, to.z).length() < 5.0 and to.z < 0.4 else 0.0
			person.get_meta(&"rig").animate(delta, 0.0)
