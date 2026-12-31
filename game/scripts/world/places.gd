## Os lugares do mapa: posto, bombas, galões, o pátio dos 7 casos e os 8 de explorar,
## com interior e coisas para ler e levar. O conteúdo dos casos é das seções deles: o
## volume que está aqui sai com `hand_over(id)` quando a seção montar o seu.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const Stories := preload("res://scripts/world/place_stories.gd")

## Bombas: {at, full, name}. O posto enche e conserta.
var pumps: Array[Dictionary] = []
## Galões a pé: {at, node, taken}.
var cans: Array[Dictionary] = []
## Coisas para pegar ou ler: {kind, place, index, at, node, taken}. kind: paper,
## supply ou keepsake.
var finds: Array[Dictionary] = []
## Um caso assumiu o lugar: o terreno abre as aberturas dele.
signal handed_over(id: String)
## Pontos que os casos podem usar: nome -> Transform3D.
var marks: Dictionary = {}
var _cases: Dictionary = {}


func build() -> void:
	for place: Dictionary in Locations.all():
		if place.id == Locations.STATION:
			_station(place)
		else:
			_cases[place.id] = _case(place)
	for entry: Dictionary in World.layout.poi:
		_explore(entry)
	for entry: Dictionary in World.layout.pumps:
		_old_pump(entry)
	_farm_gate()
	for entry: Array in World.layout.fuel_on_foot:
		var at := Locations.ground(entry[0] + 9.0, entry[1] + 7.0)
		var can := Art.prop("world/metal_jerrycan", 0.47)
		can.position = at
		can.rotation = Vector3(0, entry[0], 0.04)
		add_child(can)
		cans.append({"at": at, "node": can, "taken": false})


## A porteira aberta da Fazenda, na entrada leste. Fica quando a C1 monta a fazenda.
func _farm_gate() -> void:
	var lane: Array = World.layout.lanes[0].path
	var at := Locations.ground(lane[1][0], lane[1][1])
	var b := Builder.new(self, _facing(at, Locations.ground(lane[0][0], lane[0][1])))
	b.reach = 260.0
	for side: float in [-1.0, 1.0]:
		var foot := b.ground(side * 2.7, 0)
		b.box(Vector3(0.24, 2.5, 0.24), Vector3(side * 2.7, foot + 0.95, 0), "wood_dark", true, Vector3(0, 0, side * 0.02))
		# A cerca segue para os dois lados e acompanha o chão.
		var last := Vector3(side * 2.7, foot, 0)
		for i in range(1, 8):
			var x := side * (2.7 + i * 2.6)
			var post := Vector3(x, b.ground(x, 0), 0.12 * sin(i * 2.3))
			b.tube(0.075, 1.6, post + Vector3(0, 0.5, 0), "wood_dark", true, Vector3(0.05 * sin(i * 3.1), 0, 0.06 * sin(i * 1.7)), 0.06, 6)
			for h: float in [0.42, 0.8, 1.16]:
				var from := last + Vector3(0, h, 0)
				var to := post + Vector3(0, h, 0)
				var mid := (from + to) * 0.5
				b.box(Vector3(from.distance_to(to), 0.09, 0.035), mid, "planks", h == 0.8, Vector3(0, 0, atan2(to.y - from.y, to.x - from.x) if to.x > from.x else atan2(from.y - to.y, from.x - to.x)))
			last = post
	# A folha, arriada e encostada para dentro.
	var hinge := Vector3(-2.55, b.ground(-2.7, -1.6), -0.1)
	var swing := 1.28
	var along := Vector3(cos(swing), 0, -sin(swing))
	for h: float in [0.3, 0.58, 0.86, 1.14]:
		b.box(Vector3(4.6, 0.11, 0.04), hinge + along * 2.35 + Vector3(0, h, 0), "planks", h == 0.58, Vector3(0, swing, -0.025))
	for t: float in [0.1, 2.35, 4.6]:
		b.box(Vector3(0.12, 1.15, 0.06), hinge + along * t + Vector3(0, 0.7, 0), "wood_dark", false, Vector3(0, swing, 0))
	b.box(Vector3(5.1, 0.07, 0.04), hinge + along * 2.35 + Vector3(0, 0.72, 0), "planks", false, Vector3(0, swing, 0.17))
	b.finish()


## Tira o volume provisório de um caso, para a seção dele montar o definitivo.
func hand_over(id: String) -> void:
	handed_over.emit(id)
	if _cases.has(id):
		(_cases[id] as Node).queue_free()
		_cases.erase(id)


func _facing(at: Vector3, toward: Vector3) -> Transform3D:
	var way := (toward - at) * Vector3(1, 0, 1)
	# A frente (+Z) olha para `toward`.
	return Transform3D(Basis.looking_at(-way.normalized()) if way.length() > 0.1 else Basis.IDENTITY, at)


func _find(kind: String, place: String, index: int, b: Builder, at: Vector3, node: Node3D, turn := 0.0) -> void:
	node.position = at
	node.rotation.y = turn
	b.root.add_child(node)
	finds.append({"kind": kind, "place": place, "index": index, "at": b.root.to_global(at), "node": node, "taken": false})


func _paper(place: String, index: int, b: Builder, at: Vector3, turn := 0.0, upright := false) -> void:
	var sheet := Node3D.new()
	var face := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.21, 0.29)
	face.mesh = quad
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = Art.texture("res://assets/ui/car/paper.png")
	skin.albedo_color = Color("#d9ccaa")
	skin.roughness = 0.95
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	face.material_override = skin
	if upright:
		face.rotation.x = PI * 0.5
	sheet.add_child(face)
	for i in range(7):
		var line := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.15 - 0.03 * (i % 3), 0.0006, 0.004)
		line.mesh = box
		line.material_override = Art.skin("tar")
		line.position = Vector3(-0.012 * (i % 3), 0.001, -0.1 + i * 0.03)
		face.add_child(line)
	_find("paper", place, index, b, at, sheet, turn)


func _supplies(place: String, b: Builder, spots: Array) -> void:
	var kinds: Array = Stories.SUPPLIES[place]
	for i in range(mini(kinds.size(), spots.size())):
		var pack := Node3D.new()
		var look: Array = {"sal": [Vector3(0.13, 0.2, 0.09), "paint_cream"], "cartuchos": [Vector3(0.15, 0.08, 0.11), "paint_red"],
			"filme": [Vector3(0.12, 0.05, 0.09), "paint_yellow"], "pilhas": [Vector3(0.1, 0.06, 0.07), "paint_blue"]}[kinds[i]]
		var box := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = look[0]
		box.mesh = mesh
		box.material_override = Art.skin(look[1])
		box.position.y = look[0].y * 0.5
		pack.add_child(box)
		var band := MeshInstance3D.new()
		var strip := BoxMesh.new()
		strip.size = look[0] * Vector3(1.01, 0.35, 1.01)
		band.mesh = strip
		band.material_override = Art.skin("paper")
		band.position.y = look[0].y * 0.5
		pack.add_child(band)
		_find("supply", place, i, b, spots[i], pack, i * 1.3 + 0.4)


func _keepsake(place: String, b: Builder, at: Vector3) -> void:
	_find("keepsake", place, 0, b, at, trinket(Stories.KEEPSAKES[place].look))


## A lembrança em 3D, a mesma no lugar e pendurada no carro.
static func trinket(look: String) -> Node3D:
	var node := Node3D.new()
	var piece := func(mesh: Mesh, at: Vector3, skin: String, turn := Vector3.ZERO) -> void:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = Art.skin(skin)
		part.position = at
		part.rotation = turn
		node.add_child(part)
	var box := func(size: Vector3) -> BoxMesh:
		var made := BoxMesh.new()
		made.size = size
		return made
	var tube := func(low: float, high: float, tall: float) -> CylinderMesh:
		var made := CylinderMesh.new()
		made.bottom_radius = low
		made.top_radius = high
		made.height = tall
		made.radial_segments = 14
		return made
	var ring := func(inner: float, outer: float) -> TorusMesh:
		var made := TorusMesh.new()
		made.inner_radius = inner
		made.outer_radius = outer
		made.rings = 16
		made.ring_segments = 8
		return made
	match look:
		"key":
			piece.call(ring.call(0.007, 0.01), Vector3(0, 0.05, 0), "chrome", Vector3(PI * 0.5, 0, 0))
			piece.call(box.call(Vector3(0.026, 0.044, 0.006)), Vector3(0, 0.018, 0), "paint_red")
			piece.call(box.call(Vector3(0.006, 0.035, 0.002)), Vector3(0.012, 0.024, 0.006), "chrome", Vector3(0, 0, 0.3))
		"tag":
			piece.call(box.call(Vector3(0.034, 0.055, 0.002)), Vector3(0, 0.028, 0), "paper")
			piece.call(box.call(Vector3(0.022, 0.003, 0.003)), Vector3(0, 0.03, 0), "tar")
			piece.call(box.call(Vector3(0.016, 0.003, 0.003)), Vector3(-0.003, 0.022, 0), "tar")
		"whistle":
			piece.call(tube.call(0.012, 0.012, 0.018), Vector3(0, 0.02, 0), "chrome", Vector3(0, 0, PI * 0.5))
			piece.call(box.call(Vector3(0.014, 0.01, 0.034)), Vector3(0, 0.026, 0.018), "chrome")
		"salt":
			piece.call(box.call(Vector3(0.022, 0.028, 0.019)), Vector3(0, 0.02, 0), "white", Vector3(0.3, 0.5, 0.2))
			piece.call(box.call(Vector3(0.014, 0.018, 0.015)), Vector3(0.008, 0.032, 0.003), "white", Vector3(0.8, 0.1, 0.5))
		"beacon":
			piece.call(tube.call(0.012, 0.007, 0.045), Vector3(0, 0.024, 0), "chrome")
			piece.call(tube.call(0.008, 0.008, 0.01), Vector3(0, 0.051, 0), "glow:#d98f3f")
			piece.call(tube.call(0.01, 0.001, 0.01), Vector3(0, 0.061, 0), "paint_red")
		"coin":
			piece.call(tube.call(0.017, 0.017, 0.003), Vector3(0, 0.02, 0), "chrome", Vector3(PI * 0.5, 0, 0))
			piece.call(ring.call(0.011, 0.013), Vector3(0, 0.02, 0.001), "rust", Vector3(PI * 0.5, 0, 0))
		"ribbon":
			for i in range(2):
				piece.call(box.call(Vector3(0.009, 0.1, 0.001)), Vector3(0.006 * (i * 2 - 1), 0.01, 0), "paint_red" if i == 0 else "paint_cream", Vector3(0, 0.3 * i, 0.09 * (i * 2 - 1)))
		"bow":
			for side: float in [-1.0, 1.0]:
				piece.call(box.call(Vector3(0.022, 0.014, 0.003)), Vector3(side * 0.013, 0.03, 0), "paint_blue", Vector3(0, side * 0.4, side * 0.35))
				piece.call(box.call(Vector3(0.007, 0.034, 0.002)), Vector3(side * 0.007, 0.01, 0), "paint_blue", Vector3(0, 0, side * 0.25))
	return node


# --- Posto e bombas -------------------------------------------------------------

func _station(place: Dictionary) -> void:
	var b := Builder.new(self, _facing(place.center, place.parking.origin))
	b.reach = 520.0
	# Piso manchado de óleo e a loja, com a oficina ao lado.
	b.paved(Vector2(21, 17), Vector3(1.6, 0, -2))
	b.box(Vector3(21, 0.4, 17), Vector3(1.6, b.ground(0, 0) - 0.13, -2), "concrete_dark", true)
	b.house(Vector3(13, 3.4, 7), Vector3(-3, 0, -13), {"wall": "siding_pale", "roof": "iron", "rise": 0.9, "base": "concrete", "floor": "tile_floor", "trim": "paint_red",
		"front": [{"x": -3.6, "w": 3.2, "y": 0.9, "h": 1.5, "kind": "lit"}, {"x": 0.0, "w": 1.0, "y": 0.0, "h": 2.2, "kind": "door", "skin": "paint_red"}, {"x": 3.6, "w": 3.2, "y": 0.9, "h": 1.5, "kind": "lit"}],
		"left": [{"x": 0.0, "w": 1.2, "y": 1.1, "h": 1.0, "kind": "window"}]})
	# Oficina aberta: bancada, pneus e tambores.
	b.house(Vector3(7, 3.8, 7), Vector3(8, 0, -13), {"wall": "red_iron", "roof": "iron", "rise": 0.8, "base": "concrete", "floor": "concrete_dark", "trim": "rust",
		"front": [{"x": 0.0, "w": 4.6, "y": 0.0, "h": 3.0, "kind": "open", "trim": "rust"}]})
	var g := b.ground(8, -13) + 0.2
	b.prop("hospital/metal_tool_chest", Vector3(10.4, g, -15.2), -0.6, 0.9, Vector3(0.8, 1, 0.5))
	b.box(Vector3(3.0, 0.08, 0.8), Vector3(7, g + 0.9, -16), "planks")
	for x: float in [5.7, 8.3]:
		b.box(Vector3(0.1, 0.9, 0.7), Vector3(x, g + 0.45, -16), "wood_dark", false)
	for i in range(4):
		b.prop("world/old_tyre", Vector3(4.95 + 0.04 * sin(i * 3.0), g + 0.08 + i * 0.17, -14.6), i, 0.62).rotation.x = PI * 0.5
	b.prop("world/Barrel_01", Vector3(10.9, g, -11.6), 0.4, 0.0, Vector3(0.6, 0.9, 0.6))
	b.lamp(Vector3(8, g + 3.1, -13), Color("#ffc98a"), 1.6, 8.0)
	# Cobertura e duas bombas numa ilha.
	var top := b.ground(0, 0) + 4.6
	b.box(Vector3(14, 0.5, 7), Vector3(0, top, 0), "paint_cream", false)
	b.box(Vector3(14.1, 0.22, 7.1), Vector3(0, top, 0), "paint_red", false)
	b.box(Vector3(13.6, 0.06, 6.6), Vector3(0, top - 0.28, 0), "iron", false)
	for x: float in [-5.6, 5.6]:
		b.tube(0.16, top, Vector3(x, top * 0.5, 0), "paint_cream", true)
	b.box(Vector3(6.2, 0.22, 1.1), Vector3(0, b.ground(0, 0) + 0.12, 0), "concrete", true)
	for x: float in [-1.7, 1.7]:
		_pump_body(b, Vector3(x, b.ground(0, 0) + 0.22, 0), "paint_red")
	for x: float in [-3.2, 3.2]:
		b.box(Vector3(1.4, 0.06, 0.3), Vector3(x, top - 0.34, 0), "glow:#ffcf96", false)
		b.lamp(Vector3(x, top - 0.7, 0), Color("#ffc07a"), 6.0, 15.0)
	# Totem de beira de estrada, telefone, cartazes.
	b.tube(0.14, 7.0, Vector3(15, 3.2, 6), "rust", true)
	b.box(Vector3(3.4, 1.7, 0.3), Vector3(15, 6.4, 6), "paint_red", false)
	b.box(Vector3(3.1, 1.4, 0.34), Vector3(15, 6.4, 6), "glow:#c98a3c", false)
	for side in range(2):
		b.text("POSTO\nCRUZAMENTO", Vector3(15, 6.4, 6 + (0.19 if side == 0 else -0.19)), PI * side, 78, Color("#2a1d10"))
	b.text("ABERTO", Vector3(-6.6, 2.5 + b.ground(-3, -13), -9.38), 0.0, 60, Color("#e8c987"))
	b.prop("hospital/metal_trash_can", Vector3(-9.4, b.ground(-9, -8.6), -8.6), 0.2, 0.9, Vector3(0.5, 0.9, 0.5))
	b.prop("world/street_lamp_01", Vector3(12.6, b.ground(12.6, -5), -5), PI * 0.5, 5.4)
	b.prop("world/barrel_03", Vector3(-10.4, b.ground(-10.4, -11), -11), 1.0, 0.0, Vector3(0.6, 0.9, 0.6))
	b.finish()
	pumps.append({"at": place.center, "full": true, "name": place.name})


func _pump_body(b: Builder, at: Vector3, skin: String) -> void:
	b.box(Vector3(0.72, 1.55, 0.46), at + Vector3(0, 0.78, 0), skin)
	b.box(Vector3(0.78, 0.12, 0.52), at + Vector3(0, 1.6, 0), "chrome", false)
	b.tube(0.24, 0.12, at + Vector3(0, 1.88, 0), "glow:#d9c79a", false, Vector3(PI * 0.5, 0, 0))
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.5, 0.34, 0.02), at + Vector3(0, 1.2, side * 0.235), "paint_cream", false)
		b.box(Vector3(0.4, 0.09, 0.024), at + Vector3(0, 1.26, side * 0.237), "black", false)
	b.box(Vector3(0.1, 0.26, 0.12), at + Vector3(0.42, 1.0, 0), "tar", false)
	# Mangueira em arco.
	for i in range(9):
		var t := i / 8.0
		b.box(Vector3(0.03, 0.15, 0.03), at + Vector3(0.42 + 0.14 * sin(t * PI), lerpf(1.05, 0.5, sin(t * PI)), lerpf(-0.12, 0.2, t)), "black", false, Vector3(lerpf(-0.3, 0.4, t), 0, cos(t * PI) * 0.9))


func _old_pump(entry: Dictionary) -> void:
	var at := Locations.ground(entry.at[0], entry.at[1])
	var road := World.nearest_road(at)
	# Sempre na beira da pista mais próxima.
	var side: Vector3 = (at - road.at) * Vector3(1, 0, 1)
	at = road.at + (side.normalized() if side.length() > 0.5 else (road.along as Vector3).cross(Vector3.UP)) * 6.5
	at.y = World.height_at(at.x, at.z)
	var b := Builder.new(self, _facing(at, road.at))
	b.box(Vector3(2.4, 0.5, 1.6), Vector3(0, -0.13, 0), "concrete_dark")
	_pump_body(b, Vector3(0, 0.12, 0), "rust")
	b.prop("world/Barrel_01", Vector3(1.7, b.ground(1.7, -0.3), -0.3), 0.7, 0.0, Vector3(0.6, 0.9, 0.6))
	b.box(Vector3(0.12, 2.8, 0.12), Vector3(-1.7, 1.2, -0.2), "wood_dark")
	b.box(Vector3(1.5, 0.5, 0.05), Vector3(-1.7, 2.4, -0.1), "paint_cream", false, Vector3(0, 0, 0.05))
	b.text("GASOLINA", Vector3(-1.7, 2.4, -0.06), 0.0, 58, Color("#5c1f14")).rotation.z = 0.05
	b.finish()
	pumps.append({"at": at, "full": false, "name": entry.name})


# --- Casos: só o lugar ------------------------------------------------------------

func _case(place: Dictionary) -> Node3D:
	var b := Builder.new(self, _facing(place.center, place.parking.origin))
	b.reach = 620.0
	var shut := {"x": 0.0, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "door"}
	var pair := func(kind: String, gap: float) -> Array:
		return [{"x": -gap, "w": 1.0, "y": 0.9, "h": 1.2, "kind": kind}, shut, {"x": gap, "w": 1.0, "y": 0.9, "h": 1.2, "kind": kind}]
	match place.id:
		"case_01_peao_sem_nome":
			b.house(Vector3(14, 5.6, 10), Vector3(0, 0, -8), {"wall": "siding_pale", "front": pair.call("window", 4.2), "left": pair.call("window", 3.0), "chimney": true})
			b.house(Vector3(16, 6.4, 11), Vector3(38, 0, -26), {"wall": "red_iron", "roof": "iron", "rise": 4.0, "front": [{"x": 0.0, "w": 4.0, "y": 0.0, "h": 4.2, "kind": "door", "skin": "planks"}]})
			b.house(Vector3(12, 3.4, 7), Vector3(-34, 0, -20), {"wall": "planks", "front": pair.call("board", 3.6)})
		"case_02_galeria_fechada":
			b.house(Vector3(18, 3.4, 8), Vector3(-26, 0, 6), {"wall": "planks", "front": pair.call("window", 5.0), "chimney": true})
			b.house(Vector3(12, 3.4, 8), Vector3(22, 0, 12), {"wall": "planks", "front": pair.call("board", 3.4)})
			b.box(Vector3(9, 8, 6), Vector3(0, b.ground(0, -66) + 3, -66), "rubble")
			b.box(Vector3(3.6, 3.4, 1), Vector3(0, b.ground(0, -62.8) + 1.6, -62.9), "black", false)
			for x: float in [-1.9, 1.9]:
				b.box(Vector3(0.4, 3.8, 0.5), Vector3(x, b.ground(0, -62.4) + 1.8, -62.4), "wood_dark")
			b.box(Vector3(4.6, 0.5, 0.6), Vector3(0, b.ground(0, -62.4) + 3.8, -62.4), "wood_dark")
		"case_03_hospital_alagado":
			for wing: Array in [[Vector3(52, 11, 15), Vector3(4, 0, -26)], [Vector3(15, 11, 32), Vector3(-30, 0, -8)]]:
				var holes: Array = []
				for floor in range(3):
					for i in range(int(wing[0].x / 4.4)):
						holes.append([(-wing[0].x * 0.5 + 2.6 + i * 4.4), 1.2 + floor * 3.4])
				b.house(wing[0], wing[1], {"wall": "whitewash", "roof": "shingles", "rise": 3.2, "base": "concrete", "front": [], "trim": "concrete"})
				for hole: Array in holes:
					var y: float = b.ground(wing[1].x, wing[1].z) + 0.5 + hole[1] + 0.8
					b.box(Vector3(1.5, 1.8, 0.1), wing[1] + Vector3(hole[0], y, wing[0].z * 0.5 + 0.06), "concrete", false)
					b.box(Vector3(1.24, 1.54, 0.12), wing[1] + Vector3(hole[0], y, wing[0].z * 0.5 + 0.08), "glass", false)
					b.box(Vector3(0.07, 1.54, 0.14), wing[1] + Vector3(hole[0], y, wing[0].z * 0.5 + 0.09), "concrete", false)
			b.box(Vector3(4, 3.2, 1.2), Vector3(4, b.ground(4, -18) + 1.6, -18.2), "concrete")
			b.box(Vector3(2.2, 2.5, 0.1), Vector3(4, b.ground(4, -17.5) + 1.3, -17.56), "wood_dark", false)
		"case_04_porto_amaro":
			for i in range(9):
				var at := Vector3(-52 + (i % 5) * 26, 0, -18 + (i / 5) * 42)
				b.house(Vector3(9 + i % 3, 3.2 + i % 2 * 2.6, 8), at, {"wall": ["siding_pale", "siding", "plaster_green", "plaster"][i % 4], "front": pair.call("lit" if i == 6 else "window", 2.9), "chimney": i % 3 == 0})
			for i in range(8):
				b.box(Vector3(3.2, 0.14, 1.9), Vector3(66 + 0.04 * sin(i), 1.6, 20 + i * 2.0), "planks")
		"case_05_mulher_de_branco":
			b.house(Vector3(22, 8.4, 13), Vector3(0, 0, -50), {"wall": "plaster", "rise": 4.6, "chimney": true, "front": pair.call("board", 6.0), "trim": "wood_dark"})
			for i in range(5):
				b.house(Vector3(8, 3.3, 7), Vector3(-48 + i * 24, 0, 8 + 5 * sin(i * 2.0)), {"wall": ["plaster", "siding"][i % 2], "front": pair.call("window", 2.6), "chimney": i % 2 == 0})
		"case_06_lobisomem":
			_church(b, Vector3(0, 0, -34), "whitewash")
			for i in range(8):
				b.house(Vector3(8, 3.4, 7), Vector3(-25 if i % 2 == 0 else 25, 0, -38 + i * 10.5), {"wall": ["planks", "siding", "plaster"][i % 3], "front": pair.call("window", 2.6), "chimney": i % 2 == 0})
		_:
			_church(b, Vector3(0, 0, -36), "siding_pale")
			for i in range(6):
				var angle := TAU * i / 6.0 + 0.4
				b.house(Vector3(9, 3.6, 8), Vector3(cos(angle) * 40, 0, 6 + sin(angle) * 30), {"wall": ["siding_pale", "plaster", "siding"][i % 3], "front": pair.call("window", 2.9), "chimney": i % 2 == 0})
	return b.finish()


func _church(b: Builder, at: Vector3, wall: String) -> void:
	b.house(Vector3(8.5, 5.4, 15), at, {"wall": wall, "roof": "", "front": [{"x": 0.0, "w": 1.6, "y": 0.0, "h": 2.7, "kind": "door"}],
		"left": [{"x": -4.0, "w": 0.9, "y": 1.6, "h": 2.2, "kind": "window"}, {"x": 0.0, "w": 0.9, "y": 1.6, "h": 2.2, "kind": "window"}, {"x": 4.0, "w": 0.9, "y": 1.6, "h": 2.2, "kind": "window"}],
		"right": [{"x": -4.0, "w": 0.9, "y": 1.6, "h": 2.2, "kind": "window"}, {"x": 0.0, "w": 0.9, "y": 1.6, "h": 2.2, "kind": "window"}, {"x": 4.0, "w": 0.9, "y": 1.6, "h": 2.2, "kind": "window"}]})
	var g := b.ground(at.x, at.z)
	# Telhado com a cumeeira no sentido do comprimento, feito em duas abas.
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(5.9, 0.12, 16), at + Vector3(side * 2.35, g + 7.6, 0), "shingles", false, Vector3(0, 0, -side * 0.74))
	for z: float in [-7.4, 7.4]:
		for i in range(9):
			var x := -3.9 + i * 0.975
			var tall := (4.25 - absf(x)) * 0.9
			b.box(Vector3(0.97, tall, 0.14), at + Vector3(x, g + 5.6 + tall * 0.5, z), wall, false)
	b.box(Vector3(2.8, 11.5, 2.8), at + Vector3(0, g + 5.6, 8.4), wall)
	b.box(Vector3(1.4, 1.8, 2.9), at + Vector3(0, g + 9.6, 8.4), "black", false)
	b.tube(2.1, 4.2, at + Vector3(0, g + 13.4, 8.4), "shingles", false, Vector3(0, PI * 0.25, 0), 0.05, 4)
	b.box(Vector3(0.1, 1.3, 0.1), at + Vector3(0, g + 16.0, 8.4), "rust", false)
	b.box(Vector3(0.7, 0.1, 0.1), at + Vector3(0, g + 16.2, 8.4), "rust", false)


# --- Os 8 lugares ------------------------------------------------------------------

func _explore(entry: Dictionary) -> void:
	var at := Locations.ground(entry.at[0], entry.at[1])
	var road := World.nearest_road(at)
	var b := Builder.new(self, _facing(at, road.at))
	b.root.name = "poi_" + entry.id
	b.reach = 460.0
	call("_poi_" + entry.id, b)
	b.finish()


func _table(b: Builder, at: Vector3, size: Vector3, skin := "wood") -> void:
	b.box(Vector3(size.x, 0.05, size.z), at + Vector3(0, size.y, 0), skin)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(Vector3(0.07, size.y, 0.07), at + Vector3(x * (size.x * 0.5 - 0.07), size.y * 0.5, z * (size.z * 0.5 - 0.07)), skin, false)


func _poi_motel(b: Builder) -> void:
	# Dois blocos em L; o quarto 6 está aberto.
	var y := b.ground(0, -8)
	for corner: float in [-20.0, 0.0, 20.0]:
		y = maxf(y, b.ground(corner, -8))
	y += 0.06
	b.paved(Vector2(43, 9.4), Vector3(0, 0, -7.2))
	b.box(Vector3(43, 3.0, 9.4), Vector3(0, y - 1.5, -7.2), "concrete_dark")
	var base := Transform3D(Basis.IDENTITY, Vector3(0, y, 0))
	var front: Array = []
	for i in range(8):
		var x := -18.4 + i * 5.25
		front.append({"x": x - 1.0, "w": 0.95, "y": 0.0, "h": 2.1, "kind": "open" if i == 5 else "door", "skin": "paint_green"})
		front.append({"x": x + 0.9, "w": 1.5, "y": 0.9, "h": 1.1, "kind": "board" if i % 3 == 1 else "window"})
		b.text(str(i + 1), Vector3(x - 1.0, y + 2.32, -4.88), 0.0, 60, Color("#d8b878"))
	b.wall(42, 2.8, base * Transform3D(Basis.IDENTITY, Vector3(0, 0, -5)), "plaster", front)
	b.wall(42, 2.8, base * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -11)), "plaster")
	for x: float in [-21.0, 21.0]:
		b.wall(6, 2.8, base * Transform3D(Basis(Vector3.UP, signf(x) * PI * 0.5), Vector3(x, 0, -8)), "plaster")
	# Paredes entre quartos em volta do 6.
	for x: float in [5.35, 10.6]:
		b.wall(6, 2.8, base * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, -8)), "plaster_green")
	b.box(Vector3(43.4, 0.24, 9.6), Vector3(0, y + 2.94, -7.2), "iron")
	b.box(Vector3(43.5, 0.3, 0.12), Vector3(0, y + 2.92, -2.36), "paint_red", false)
	for i in range(9):
		b.tube(0.06, 2.8, Vector3(-21 + i * 5.25, y + 1.4, -2.6), "rust", true)
	# Quarto 6: cama fora do lugar, televisão, livro na mesinha.
	b.prop("hospital/old_bed_frame", Vector3(8.6, y, -9.5), 0.12, 2.0, Vector3(0.9, 0.6, 2.0))
	b.box(Vector3(0.86, 0.18, 1.85), Vector3(8.6, y + 0.55, -9.5), "cloth", false, Vector3(0, 0.12, 0))
	_table(b, Vector3(6.2, y, -10.3), Vector3(0.9, 0.62, 0.5))
	b.prop("world/television_02", Vector3(6.2, y + 0.65, -10.3), 0.25, 0.42)
	_table(b, Vector3(9.9, y, -6.2), Vector3(0.8, 0.7, 0.5))
	_paper("motel", 0, b, Vector3(9.85, y + 0.735, -6.2), 0.4)
	_paper("motel", 1, b, Vector3(8.55, y + 1.05, -10.88), 0.0, true)
	b.box(Vector3(0.62, 0.9, 0.03), Vector3(5.46, y + 1.5, -7.6), "wood_dark", false, Vector3(0, PI * 0.5, 0))
	_supplies("motel", b, [Vector3(6.55, y + 0.66, -10.15), Vector3(10.1, y + 0.735, -6.35)])
	_keepsake("motel", b, Vector3(9.66, y + 0.73, -6.05))
	# Letreiro apagado na beira da pista.
	var g := b.ground(16, 14)
	for x: float in [14.4, 17.6]:
		b.tube(0.12, 7.4, Vector3(x, g + 3.5, 14), "rust", true)
	b.box(Vector3(5.2, 1.9, 0.35), Vector3(16, g + 6.2, 14), "paint_blue", false)
	b.box(Vector3(4.0, 0.7, 0.3), Vector3(16, g + 4.7, 14), "paint_cream", false, Vector3(0, 0, -0.05))
	for side in range(2):
		b.text("MOTEL\nESTRELA-D’ALVA", Vector3(16, g + 6.2, 14 + (0.2 if side == 0 else -0.2)), PI * side, 88, Color("#cbbf9c"))
		b.text("FECHADO", Vector3(16, g + 4.7, 14 + (0.17 if side == 0 else -0.17)), PI * side, 72, Color("#5c1f14"))
	b.prop("world/covered_car", Vector3(-12, b.ground(-12, 3), 3), 0.4, 4.4, Vector3(1.8, 1.3, 4.2))


func _poi_onibus(b: Builder) -> void:
	# Tombado de lado; dá para entrar pela traseira aberta.
	var y := b.ground(0, 0)
	var pose := Vector3(0.3, 0.4, 0)
	var body := Transform3D(Basis.from_euler(pose), Vector3(0, y + 1.22, 0))
	var part := func(size: Vector3, at: Vector3, skin: String, solid := true) -> void:
		b.add(b._board(size), body * Transform3D(Basis.IDENTITY, at), skin)
		if solid:
			b.block(size, body * Transform3D(Basis.IDENTITY, at))
	# Deitado: o lado direito é o chão, o teto olha para +Z.
	part.call(Vector3(10.4, 0.1, 2.3), Vector3(0, -1.15, -0.1), "paint_yellow")
	part.call(Vector3(10.4, 0.1, 2.3), Vector3(0, 1.2, -0.1), "paint_yellow")
	part.call(Vector3(10.4, 2.0, 0.1), Vector3(0, 0, 1.25), "paint_cream")
	part.call(Vector3(10.4, 2.35, 0.14), Vector3(0, 0, -1.25), "rust")
	part.call(Vector3(0.1, 2.35, 2.5), Vector3(-5.2, 0, 0), "paint_yellow")
	part.call(Vector3(10.42, 0.06, 0.34), Vector3(0, 1.23, -0.55), "paint_red", false)
	for i in range(7):
		part.call(Vector3(1.05, 0.14, 0.8), Vector3(-4.2 + i * 1.32, 1.2, 0.45), "glass" if i % 3 != 1 else "black", false)
		if i < 6:
			part.call(Vector3(0.14, 0.95, 0.85), Vector3(-3.6 + i * 1.32, -0.62, -0.75), "cloth", i % 2 == 0)
			part.call(Vector3(0.14, 0.95, 0.85), Vector3(-3.6 + i * 1.32, 0.72, -0.75), "cloth", false)
	# Teto: nervuras, duas escotilhas e as quinas abauladas.
	for i in range(8):
		part.call(Vector3(0.07, 2.2, 0.06), Vector3(-4.55 + i * 1.3, 0, 1.31), "rust", false)
	for x: float in [-2.6, 2.6]:
		part.call(Vector3(0.9, 0.8, 0.1), Vector3(x, 0, 1.35), "paint_yellow", false)
	for side: float in [-1.0, 1.0]:
		b.tube(0.2, 10.36, body * Vector3(0, side * 1.0 + 0.02, 1.09), "paint_yellow", false, pose + Vector3(0, 0, PI * 0.5), -1.0, 12)
	part.call(Vector3(0.2, 2.5, 0.24), Vector3(-5.3, 0, -1.15), "rust", false)
	for i in range(5):
		part.call(Vector3(0.6 + 0.3 * (i % 3), 0.35, 0.012), Vector3(-4.1 + i * 2.0, -0.8 + 0.5 * (i % 2), 1.306), "rust", false)
	for x: float in [-3.4, 3.2]:
		for h: float in [-0.75, 0.85]:
			b.tube(0.48, 0.3, body * Vector3(x, h, -1.42), "black", false, pose, -1.0, 18)
	# O lado que ficou para cima: caixilhos, frisos, porta, ferrugem e o nome da linha.
	for i in range(8):
		part.call(Vector3(0.1, 0.05, 0.92), Vector3(-4.86 + i * 1.32, 1.27, 0.45), "chrome", false)
	for z: float in [0.0, 0.9]:
		part.call(Vector3(9.4, 0.05, 0.06), Vector3(-0.24, 1.27, z), "chrome", false)
	part.call(Vector3(10.44, 0.06, 0.1), Vector3(0, 1.24, -0.12), "paint_cream", false)
	for x: float in [-3.4, 3.2]:
		part.call(Vector3(1.25, 0.05, 0.5), Vector3(x, 1.232, -1.02), "black", false)
	for i in range(9):
		part.call(Vector3(0.24 + 0.22 * (i % 3), 0.012, 0.16 + 0.13 * (i % 2)), Vector3(-4.5 + i * 1.12, 1.256, -0.95 + 0.16 * (i % 4)), "rust", false)
	var name_board := b.text("VIAÇÃO ALKOR   14", body * Vector3(-0.1, 1.275, -0.55), 0.0, 72, Color("#e6dcc2"))
	name_board.basis = body.basis * Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)
	# A frente: para-brisa partido em dois, grade, letreiro e faróis quebrados.
	for side: float in [-1.0, 1.0]:
		part.call(Vector3(0.05, 1.0, 0.78), Vector3(-5.275, side * 0.53, 0.42), "glass", false)
		b.tube(0.15, 0.08, body * Vector3(-5.27, side * 0.88, -0.62), "chrome", false, pose + Vector3(0, 0, PI * 0.5), -1.0, 16)
	part.call(Vector3(0.05, 2.2, 0.05), Vector3(-5.3, 0, 0.86), "chrome", false)
	part.call(Vector3(0.06, 0.07, 0.84), Vector3(-5.3, 0, 0.42), "chrome", false)
	part.call(Vector3(0.06, 1.3, 0.26), Vector3(-5.27, 0, 1.05), "black", false)
	for i in range(5):
		part.call(Vector3(0.05, 1.1, 0.035), Vector3(-5.27, 0, -0.35 - i * 0.09), "chrome", false)
	var line_board := b.text("14  REMANSO", body * Vector3(-5.315, 0, 1.05), 0.0, 46, Color("#d9b45c"))
	line_board.basis = body.basis * Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT)
	_paper("onibus", 0, b, body * Vector3(3.4, -1.07, 0.3), 1.2)
	_supplies("onibus", b, [body * Vector3(-3.9, -1.09, 0.5), body * Vector3(1.0, -1.09, 0.6)])
	# As dezessete malas em fila, da menor para a maior, mata adentro.
	for i in range(17):
		var x := 7.0 + i * 0.95
		var z := -4.0 - i * 0.35
		var size := lerpf(0.36, 0.78, i / 16.0)
		b.prop("world/vintage_suitcase", Vector3(x, b.ground(x, z), z), 0.35, size)
	_paper("onibus", 1, b, Vector3(22.2, b.ground(22.2, -9.0) + 0.03, -9.0), 0.3)
	_keepsake("onibus", b, Vector3(7.0, b.ground(7.0, -4.3) + 0.02, -4.45))


func _ramp(b: Builder, from: Vector3, to: Vector3, wide: float) -> void:
	var along := (to - from) * Vector3(1, 0, 1)
	var side := along.normalized().cross(Vector3.UP) * wide * 0.5
	var tilt := Basis.looking_at(to - from)
	b.block(Vector3(wide, 0.1, from.distance_to(to) + 0.06), Transform3D(tilt, from.lerp(to, 0.5) - tilt.y * 0.05))
	var count := int(absf(to.y - from.y) / 0.2)
	var turn := Basis.looking_at(along).get_euler()
	for i in range(count):
		b.box(Vector3(wide, 0.045, along.length() / count + 0.05), from.lerp(to, (i + 0.5) / count) + Vector3(0, -0.02, 0), "planks", false, turn)
	for s: float in [-1.0, 1.0]:
		var middle := from.lerp(to, 0.5) + side * s
		var pitch := Basis.looking_at(to - from).get_euler()
		b.box(Vector3(0.06, 0.26, from.distance_to(to)), middle - Vector3(0, 0.12, 0), "wood_dark", false, pitch)
		b.box(Vector3(0.06, 0.09, from.distance_to(to)), middle + Vector3(0, 0.95, 0), "wood_dark", false, pitch)
		# Mais curto que o lance: inclinado, taparia a virada no patamar.
		b.block(Vector3(0.06, 1.0, from.distance_to(to) - 1.9), Transform3D(Basis.from_euler(pitch), middle + Vector3(0, 0.5, 0)))


func _poi_torre(b: Builder) -> void:
	var y := b.ground(0, 0)
	var top := y + 17.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(Vector3(0.32, 19.4, 0.32), Vector3(x * 2.6, y + 8.3, z * 2.6), "wood_dark")
	for level in range(4):
		for side in range(4):
			var turn := side * PI * 0.5
			var brace := Basis(Vector3.UP, turn)
			b.box(Vector3(0.14, 6.6, 0.14), Vector3(0, y + 2.4 + level * 4.2, 0) + brace * Vector3(0, 0, 2.62), "wood_dark", false, Vector3(0, turn, 0.9 if (level + side) % 2 == 0 else -0.9))
			b.box(Vector3(5.2, 0.16, 0.16), Vector3(0, y + 4.25 * (level + 1), 0) + brace * Vector3(0, 0, 2.6), "wood_dark", false, Vector3(0, turn, 0))
	# Quatro lances por dentro da torre, com patamares.
	var corners: Array[Vector2] = [Vector2(-1.75, 1.85), Vector2(1.75, 1.85), Vector2(1.75, -1.85), Vector2(-1.75, -1.85)]
	var rise := 17.0 / 8.0
	for i in range(8):
		var a := corners[i % 4]
		var c := corners[(i + 1) % 4]
		var from := Vector3(a.x, y + i * rise, a.y)
		var to := Vector3(c.x, y + (i + 1) * rise, c.y)
		var way := (to - from) * Vector3(1, 0, 1)
		_ramp(b, from + way.normalized() * 0.42, to - way.normalized() * 0.5, 1.2)
		if i < 7:
			b.box(Vector3(0.98, 0.08, 0.98), to - Vector3(0, 0.05, 0), "planks")
			b.box(Vector3(1.3, 0.06, 1.3), to - Vector3(0, 0.12, 0), "wood_dark", false)
	# Cabine: piso com o vão da escada, meia parede e janelas em volta.
	for part: Array in [[Vector3(7.2, 0.14, 2.24), Vector3(0, 0, 2.48)], [Vector3(4.65, 0.14, 4.96), Vector3(1.275, 0, -1.12)],
			[Vector3(1.15, 0.14, 4.96), Vector3(-3.025, 0, -1.12)], [Vector3(1.4, 0.14, 0.6), Vector3(-1.75, 0, -3.3)]]:
		b.box(part[0], part[1] + Vector3(0, top - 0.08, 0), "planks")
	for side in range(4):
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		b.wall(7.2, 1.0, Transform3D(turn, Vector3(0, top, 0) + turn * Vector3(0, 0, 3.55)), "wood", [], 0.1)
		b.box(Vector3(7.3, 0.12, 0.16), Vector3(0, top + 2.35, 0) + turn * Vector3(0, 0, 3.55), "wood_dark", false, Vector3(0, side * PI * 0.5, 0))
		for x: float in [-3.5, -1.2, 1.2]:
			b.box(Vector3(0.12, 1.4, 0.12), Vector3(0, top + 1.7, 0) + turn * Vector3(x, 0, 3.55), "wood_dark", false)
	b.tube(6.0, 1.7, Vector3(0, top + 3.2, 0), "iron", false, Vector3(0, PI * 0.25, 0), 0.2, 4)
	_table(b, Vector3(2.3, top, 2.4), Vector3(1.6, 0.76, 0.8))
	b.prop("world/binoculars", Vector3(2.75, top + 0.79, 2.45), 0.7, 0.2)
	b.prop("world/vintage_oil_lamp", Vector3(1.7, top + 0.79, 2.6), 0.0, 0.32)
	_paper("torre", 0, b, Vector3(2.2, top + 0.795, 2.3), 0.2)
	_paper("torre", 1, b, Vector3(-3.0, top + 0.01, 2.6), 0.9)
	_supplies("torre", b, [Vector3(2.95, top + 0.795, 2.15), Vector3(-2.6, top, 2.9)])
	_keepsake("torre", b, Vector3(1.95, top + 0.795, 2.15))
	b.prop("world/SchoolChair_01", Vector3(2.2, top, 1.5), PI, 0.85)


func _poi_caverna(b: Builder) -> void:
	# Uma laje apoiada em rochas: entra-se agachado pela luz.
	var y := b.ground(0, 0)
	# [tamanho, centro, semente]: paredes, fundo, teto e blocos caídos na boca.
	for stone: Array in [[Vector3(5.5, 6.5, 8.0), Vector3(-7.0, 1.6, -4.2), 3], [Vector3(5.8, 7.0, 8.4), Vector3(7.0, 1.7, -4.6), 8],
			[Vector3(9.5, 7.5, 5.0), Vector3(0.3, 1.9, -11.4), 12], [Vector3(13.0, 3.4, 11.5), Vector3(0.2, 5.0, -5.4), 21],
			[Vector3(6.0, 3.6, 5.0), Vector3(-6.2, 4.8, -9.0), 27], [Vector3(6.4, 3.0, 5.4), Vector3(6.0, 5.2, -8.8), 31],
			[Vector3(2.8, 2.2, 2.4), Vector3(-4.3, 0.5, 1.2), 40], [Vector3(2.0, 1.5, 1.9), Vector3(4.6, 0.3, 1.7), 44], [Vector3(1.2, 0.8, 1.1), Vector3(-2.6, 0.15, 2.8), 48]]:
		b.rock(stone[0], stone[1] + Vector3(0, y, 0), stone[2])
	b.box(Vector3(6.2, 2.2, 0.5), Vector3(0, y + 1.5, -8.72), "cliff", true)
	b.paved(Vector2(8, 12), Vector3(0, 0, -5))
	b.prop("stone_fire_pit", Vector3(-0.4, y, -5.2), 0.3, 1.1)
	b.box(Vector3(0.85, 0.1, 1.9), Vector3(1.9, y + 0.07, -6.8), "cloth", false, Vector3(0, 0.2, 0))
	b.prop("world/pot_enamel_01", Vector3(-1.2, y, -4.6), 0.8, 0.26)
	b.prop("world/russian_food_cans_01", Vector3(-2.4, y, -6.4), 0.2, 0.3)
	# Quarenta riscos na parede do fundo.
	for i in range(40):
		var x := -1.6 + (i % 10) * 0.16 + (i % 10) / 5 * 0.14
		b.box(Vector3(0.018, 0.17 if i < 39 else 0.24, 0.02), Vector3(x, y + 1.75 - (i / 10) * 0.28, -8.49), "white", false, Vector3(0, 0, 0.1 * sin(i * 2.0)))
	_paper("caverna", 0, b, Vector3(0.5, y + 1.25, -8.47), 0.0, true)
	_supplies("caverna", b, [Vector3(-2.0, y, -7.3), Vector3(-1.6, y, -7.6)])
	_keepsake("caverna", b, Vector3(2.0, y + 0.13, -6.2))


func _poi_farol(b: Builder) -> void:
	var y := b.ground(0, 0) + 0.1
	var tall := 21.0
	b.paved(Vector2(7.6, 7.6), Vector3.ZERO)
	b.tube(4.2, 1.6, Vector3(0, y - 0.7, 0), "concrete", true, Vector3.ZERO, 3.9, 24)
	# Parede em anéis de blocos, com a porta em +Z; por dentro, uma rampa em espiral.
	var sides := 20
	var walls := PackedVector3Array()
	for i in range(sides):
		var a := TAU * (i - 0.5) / sides
		var c := TAU * (i + 0.5) / sides
		var door := i == 5
		for band in range(7):
			var low := band * tall / 7.0
			var high := (band + 1) * tall / 7.0
			var r0 := lerpf(3.3, 2.75, low / tall)
			var r1 := lerpf(3.3, 2.75, high / tall)
			if door and band == 0:
				low = 2.2
			var p := [Vector3(cos(a) * r0, y + low, sin(a) * r0), Vector3(cos(a) * r1, y + high, sin(a) * r1),
				Vector3(cos(c) * r1, y + high, sin(c) * r1), Vector3(cos(c) * r0, y + low, sin(c) * r0)]
			var skin := "paint_red" if band in [2, 5] else "white"
			b.quad(p[3], p[2], p[1], p[0], skin)
			var inner: Array = []
			for q: Vector3 in p:
				inner.append(Vector3(q.x * 0.93, q.y, q.z * 0.93))
			b.quad(inner[0], inner[1], inner[2], inner[3], "plaster")
			# Casca fechada: por fora gira para um lado, por dentro para o outro.
			for k: int in [3, 2, 1, 3, 1, 0]:
				walls.append(p[k])
			for k: int in [0, 1, 2, 0, 2, 3]:
				walls.append(inner[k])
	b.mesh_solid(walls, false)
	var turns := 4.0
	var count := 112
	for i in range(count):
		var t0 := float(i) / count
		var t1 := float(i + 1) / count
		var a0 := PI * 0.5 + 0.9 + TAU * turns * t0
		var a1 := PI * 0.5 + 0.9 + TAU * turns * t1
		var h0 := y + 0.05 + (tall - 0.05) * t0
		var h1 := y + 0.05 + (tall - 0.05) * t1
		var mid := (a0 + a1) * 0.5
		b.box(Vector3(1.9, 0.06, 0.44), Vector3(cos(mid) * 1.68, h1 - 0.02, sin(mid) * 1.68), "iron", false, Vector3(0, -mid, 0))
		var from := Vector3(cos(a0) * 1.68, h0, sin(a0) * 1.68)
		var to := Vector3(cos(a1) * 1.68, h1, sin(a1) * 1.68)
		var tilt := Basis.looking_at(to - from)
		b.block(Vector3(1.9, 0.1, from.distance_to(to) + 0.34), Transform3D(tilt, from.lerp(to, 0.5) - tilt.y * 0.05))
	b.tube(0.72, tall - 2.4, Vector3(0, y + tall * 0.5 - 1.2, 0), "concrete", true)
	# Sala da lanterna: piso com o vão da rampa, vidro e cúpula. Lente apagada.
	var top := y + tall
	for i in range(16):
		var angle := TAU * i / 16.0
		var last := PI * 0.5 + 0.9 + TAU * turns
		var gap := absf(angle_difference(angle, last - 1.25))
		if gap > 1.3:
			b.box(Vector3(3.0, 0.1, 1.35), Vector3(cos(angle) * 2.2, top - 0.05, sin(angle) * 2.2), "iron", true, Vector3(0, -angle, 0))
		b.box(Vector3(0.07, 2.3, 0.07), Vector3(cos(angle) * 2.5, top + 1.15, sin(angle) * 2.5), "rust", false)
		b.box(Vector3(0.05, 0.05, 1.45), Vector3(cos(angle) * 3.65, top + 1.0, sin(angle) * 3.65), "rust", false, Vector3(0, -angle, 0))
		b.box(Vector3(0.05, 1.0, 0.05), Vector3(cos(angle) * 3.65, top + 0.5, sin(angle) * 3.65), "rust", false)
		b.block(Vector3(0.1, 1.1, 1.5), Transform3D(Basis(Vector3.UP, -angle), Vector3(cos(angle) * 3.65, top + 0.55, sin(angle) * 3.65)))
	b.tube(0.7, 0.9, Vector3(0, top + 0.45, 0), "chrome", true)
	b.tube(0.62, 1.0, Vector3(0, top + 1.4, 0), "glass", false, Vector3.ZERO, 0.5)
	b.tube(2.8, 1.5, Vector3(0, top + 3.05, 0), "paint_red", false, Vector3.ZERO, 0.15, 16)
	_paper("farol", 0, b, Vector3(0.42, top + 0.91, 0.42), 0.8)
	_keepsake("farol", b, Vector3(-0.45, top + 0.91, 0.3))
	# Casa do faroleiro.
	b.house(Vector3(6.5, 3.0, 5.5), Vector3(9.5, 0, -1), {"wall": "whitewash", "front": [{"x": -1.2, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "open"}, {"x": 1.5, "w": 1.1, "y": 0.9, "h": 1.1, "kind": "window"}], "chimney": true})
	var h := b.ground(9.5, -1)
	for corner: Vector2 in [Vector2(6.25, -3.75), Vector2(12.75, -3.75), Vector2(6.25, 1.75), Vector2(12.75, 1.75)]:
		h = maxf(h, b.ground(corner.x, corner.y))
	h += 0.1
	_table(b, Vector3(11.4, h, -2.6), Vector3(1.4, 0.76, 0.8))
	_paper("farol", 1, b, Vector3(11.3, h + 0.795, -2.6), -0.3)
	_supplies("farol", b, [Vector3(11.85, h + 0.795, -2.7), Vector3(7.0, h, -3.2)])
	b.prop("world/lifebuoy", Vector3(12.55, h + 1.2, -0.2), PI * 0.5, 0.75)
	for i in range(4):
		b.prop("world/namaqualand_boulder_02", Vector3(-7 - i * 2.2, b.ground(-7 - i * 2.2, 5 - i * 3), 5 - i * 3), i * 1.7, 2.0 + i * 0.6, Vector3(1.6, 0.9, 1.4))


func _poi_represa(b: Builder) -> void:
	# O ponto fica no eixo da barragem; a casa do operador, na margem.
	var spot := Vector3(0, 0, 0)
	var best := -INF
	for angle in range(0, 360, 15):
		for r: float in [88.0, 96.0]:
			var p := Vector3(cos(deg_to_rad(angle)) * r, 0, sin(deg_to_rad(angle)) * r)
			var w := b.root.to_global(p)
			if World.water_level_at(w.x, w.z) > World.height_at(w.x, w.z) - 1.0:
				continue
			var score := World.normal_at(w.x, w.z).y * 10.0 - absf(World.height_at(w.x, w.z) - World.lake.level - 3.0) * 0.3
			if score > best:
				best = score
				spot = p
	b.house(Vector3(7, 3.0, 5.5), spot, {"wall": "concrete", "roof": "iron", "rise": 0.8, "front": [{"x": -1.4, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "open"}, {"x": 1.5, "w": 1.4, "y": 0.9, "h": 1.0, "kind": "window"}]})
	var y := -INF
	for corner: Vector2 in [Vector2(-3.5, -2.75), Vector2(3.5, -2.75), Vector2(-3.5, 2.75), Vector2(3.5, 2.75), Vector2.ZERO]:
		y = maxf(y, b.ground(spot.x + corner.x, spot.z + corner.y))
	y += 0.1
	b.prop("hospital/power_box_01", spot + Vector3(3.2, y + 0.9, -1.0), -PI * 0.5, 0.9)
	_table(b, spot + Vector3(1.4, y, -1.9), Vector3(1.6, 0.76, 0.8))
	_paper("represa", 0, b, spot + Vector3(1.2, y + 0.795, -1.9), 0.2)
	_paper("represa", 1, b, spot + Vector3(0.0, y + 1.5, -2.62), 0.0, true)
	marks["represa_livro"] = b.root.global_transform * Transform3D(Basis.IDENTITY, spot + Vector3(1.75, y + 0.79, -1.68))
	_supplies("represa", b, [spot + Vector3(1.9, y + 0.795, -2.0), spot + Vector3(-2.9, y, -2.2)])
	_keepsake("represa", b, spot + Vector3(0.85, y + 0.795, -1.7))
	# O poste que ainda acende, no meio do lago.
	var dam := World.river[int(World.lake.last)]
	var up := World.river[int(World.lake.last) - 9]
	var lit := b.root.to_local(Vector3(up.x + 9.0, World.lake.level, up.z))
	b.box(Vector3(0.16, 5.0, 0.16), lit + Vector3(0, -0.6, 0), "wood_dark", false, Vector3(0.05, 0, 0.07))
	b.box(Vector3(0.9, 0.08, 0.08), lit + Vector3(0.35, 1.8, 0), "rust", false)
	b.tube(0.09, 0.14, lit + Vector3(0.75, 1.68, 0), "glow:#ffcf86", false)
	b.lamp(lit + Vector3(0.75, 1.5, 0), Color("#ffc67e"), 1.8, 12.0)
	for i in range(4):
		var roof := b.root.to_local(Vector3(dam.x - 26.0 + i * 15.0, World.lake.level - 0.55, up.z + 10.0 + 5.0 * sin(i * 2.0)))
		b.roof(Vector2(6, 5), 1.0, roof, "tiles", "", 0.1)


func _poi_capela(b: Builder) -> void:
	b.house(Vector3(5.2, 3.6, 7.6), Vector3.ZERO, {"wall": "whitewash", "roof": "", "floor": "tile_floor",
		"front": [{"x": 0.0, "w": 1.4, "y": 0.0, "h": 2.4, "kind": "open"}],
		"left": [{"x": 0.0, "w": 0.8, "y": 1.3, "h": 1.4, "kind": "window"}], "right": [{"x": 0.0, "w": 0.8, "y": 1.3, "h": 1.4, "kind": "window"}]})
	var y := -INF
	for corner: Vector2 in [Vector2(-2.6, -3.8), Vector2(2.6, -3.8), Vector2(-2.6, 3.8), Vector2(2.6, 3.8), Vector2.ZERO]:
		y = maxf(y, b.ground(corner.x, corner.y))
	y += 0.1
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(3.6, 0.1, 8.6), Vector3(side * 1.42, y + 4.55, 0), "tiles", true, Vector3(0, 0, -side * 0.66))
	for z: float in [-3.75, 3.75]:
		for i in range(6):
			var x := -2.2 + i * 0.88
			var tall := (2.62 - absf(x)) * 0.77
			b.box(Vector3(0.88, tall, 0.14), Vector3(x, y + 3.5 + tall * 0.5, z), "whitewash", false)
	b.box(Vector3(0.1, 1.2, 0.1), Vector3(0, y + 6.0, 3.8), "rust", false)
	b.box(Vector3(0.62, 0.1, 0.1), Vector3(0, y + 6.2, 3.8), "rust", false)
	b.box(Vector3(2.0, 0.95, 0.7), Vector3(0, y + 0.47, -3.1), "stone")
	b.box(Vector3(2.2, 0.07, 0.8), Vector3(0, y + 0.98, -3.1), "wood_dark", false)
	for i in range(5):
		b.tube(0.03, 0.1 + 0.05 * (i % 3), Vector3(-0.7 + i * 0.34, y + 1.07 + 0.025 * (i % 3), -3.2), "candle", false)
	b.lamp(Vector3(0, y + 1.5, -2.9), Color("#ff9f4a"), 0.9, 5.0)
	for x: float in [-0.7, 0.32]:
		b.box(Vector3(0.012, 0.03, 0.012), Vector3(x, y + 1.19, -3.2), "glow:#ffc060", false)
	for z: float in [-0.9, 0.9]:
		for side: float in [-1.0, 1.0]:
			b.prop("farm/painted_wooden_bench", Vector3(side * 1.45, y, z), PI, 1.5, Vector3(1.4, 0.5, 0.5))
	# Vinte e três ex-votos; o último é o de baixo.
	for i in range(23):
		var x := 2.42
		var z := -2.5 + (i % 6) * 0.42 if i < 18 else -2.5 + (i - 18) * 0.42
		var h := y + 2.4 - (i / 6) * 0.34
		if absf(z) < 0.6 and h > y + 1.1:
			z += 1.6
		b.box(Vector3(0.02, 0.2, 0.28), Vector3(x, h, z), ["paint_cream", "wood", "paper", "paint_blue"][i % 4], false, Vector3(0.06 * sin(i * 2.0), 0, 0))
	_paper("capela", 0, b, Vector3(0.45, y + 1.02, -2.95), 0.3)
	_supplies("capela", b, [Vector3(-0.62, y + 1.02, -2.9), Vector3(-2.1, y, 2.9)])
	_keepsake("capela", b, Vector3(0.12, y + 1.02, -2.86))
	for i in range(9):
		var at := Vector3(-5.0 - (i % 3) * 1.3, 0, -2.5 + (i / 3) * 1.9)
		at.y = b.ground(at.x, at.z)
		b.box(Vector3(0.1, 1.0, 0.1), at + Vector3(0, 0.4, 0), "wood_dark", false, Vector3(0, 0, 0.1 * sin(i * 3.0)))
		b.box(Vector3(0.5, 0.1, 0.1), at + Vector3(0, 0.62, 0), "wood_dark", false, Vector3(0, 0, 0.1 * sin(i * 3.0)))


func _poi_colonia(b: Builder) -> void:
	# Doze casas em duas fileiras; duas abertas. A escola fecha a rua.
	for i in range(12):
		var at := Vector3(-30 + (i % 6) * 12, 0, -9 + (i / 6) * 22)
		var turned := i / 6 == 1
		var open := i in [2, 9]
		var door := {"x": -1.3, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "open" if open else "door", "skin": "planks"}
		var holes := [door, {"x": 1.4, "w": 1.0, "y": 0.9, "h": 1.1, "kind": "board" if i % 4 == 3 else "window"}]
		var look := {"wall": ["planks", "siding", "plaster"][i % 3], "chimney": i % 2 == 0, ("back" if turned else "front"): holes}
		b.house(Vector3(7, 3.0, 6), at, look)
		if open:
			var y := -INF
			for corner: Vector2 in [Vector2(-3.5, -3), Vector2(3.5, -3), Vector2(-3.5, 3), Vector2(3.5, 3), Vector2.ZERO]:
				y = maxf(y, b.ground(at.x + corner.x, at.z + corner.y))
			y += 0.1
			_table(b, at + Vector3(0.6, y, 0), Vector3(1.8, 0.76, 1.0))
			for k in range(5):
				var plate := at + Vector3(0.6 - 0.65 + (k % 3) * 0.6, y + 0.8, -0.3 if k < 3 else 0.3)
				b.tube(0.12, 0.018, plate, "white", false, Vector3.ZERO, 0.09 if k == 4 and i == 2 else 0.13)
			for k in range(3):
				b.prop("painted_wooden_chair_01", at + Vector3(-0.1 + k * 0.7, y, 0.95 if k != 2 else 1.35), PI + 0.2 * k, 0.95)
			if i == 9:
				_paper("colonia", 1, b, at + Vector3(1.15, y + 0.795, 0.1), 0.5)
				_supplies("colonia", b, [at + Vector3(-2.8, y, -1.6), at + Vector3(2.9, y, 2.2)])
	b.house(Vector3(11, 3.4, 8), Vector3(48, 0, 2), {"wall": "whitewash", "left": [{"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.2, "kind": "open"}],
		"front": [{"x": -3.0, "w": 1.4, "y": 1.0, "h": 1.4, "kind": "window"}, {"x": 0.0, "w": 1.4, "y": 1.0, "h": 1.4, "kind": "window"}, {"x": 3.0, "w": 1.4, "y": 1.0, "h": 1.4, "kind": "window"}]})
	var s := -INF
	for corner: Vector2 in [Vector2(-5.5, -4), Vector2(5.5, -4), Vector2(-5.5, 4), Vector2(5.5, 4), Vector2.ZERO]:
		s = maxf(s, b.ground(48 + corner.x, 2 + corner.y))
	s += 0.1
	for i in range(13):
		var at := Vector3(45.3 + (i % 4) * 1.75, s, -0.6 + (i / 4) * 1.75)
		if i == 12:
			# A décima terceira, sozinha no fundo.
			at = Vector3(44.0, s, 5.2)
		b.prop("world/SchoolDesk_01", at, -PI * 0.5, 0.95, Vector3(0.6, 0.7, 0.5))
		b.prop("world/SchoolChair_01", at + Vector3(-0.55, 0, 0), PI * 0.5, 0.85)
	b.box(Vector3(0.05, 1.2, 3.0), Vector3(53.35, s + 1.6, 2), "tar", false)
	b.box(Vector3(0.08, 1.34, 3.14), Vector3(53.38, s + 1.6, 2), "wood", false)
	_table(b, Vector3(52.2, s, 2), Vector3(0.7, 0.78, 1.4))
	_paper("colonia", 0, b, Vector3(52.15, s + 0.815, 1.9), 1.6)
	_keepsake("colonia", b, Vector3(44.05, s + 0.74, 5.15))
