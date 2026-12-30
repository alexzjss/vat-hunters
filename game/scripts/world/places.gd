## Volumes simples nos lugares: os 7 casos, o posto, os 8 de explorar, as bombas e os
## galões. A arte final e o conteúdo dos casos entram depois, no mesmo ponto.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const Blocks := preload("res://scripts/world/blocks.gd")
const WALL := Color("#6b655c")
const DARK := Color("#3c3732")
const ROOF := Color("#4a3228")

## Bombas: {at, full, name}. O posto enche e conserta.
var pumps: Array[Dictionary] = []
## Galões a pé: {at, node, taken}.
var cans: Array[Dictionary] = []


func build() -> void:
	for place: Dictionary in Locations.all():
		if place.id == Locations.STATION:
			_station(place)
		else:
			_case(place)
	for entry: Dictionary in World.layout.poi:
		_explore(entry)
	for entry: Dictionary in World.layout.pumps:
		var at := Locations.ground(entry.at[0], entry.at[1])
		var road := World.nearest_road(at)
		# Sempre na beira da pista mais próxima.
		var side: Vector3 = (at - road.at) * Vector3(1, 0, 1)
		at = road.at + (side.normalized() if side.length() > 0.5 else (road.along as Vector3).cross(Vector3.UP)) * 6.5
		at.y = World.height_at(at.x, at.z)
		var base := _base(at, road.at)
		Blocks.box(base, Vector3(0.7, 1.6, 0.5), Vector3(0, 0.8, 0), Color("#8a3a26"))
		Blocks.text(base, "GASOLINA", Vector3(0, 1.9, 0), 60, Color("#e8c987")).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		pumps.append({"at": at, "full": false, "name": entry.name})
	for entry: Array in World.layout.fuel_on_foot:
		var at := Locations.ground(entry[0] + 7.0, entry[1] + 5.0)
		var can := Blocks.box(self, Vector3(0.36, 0.46, 0.18), at + Vector3(0, 0.23, 0), Color("#a5341f"), false, 0.25)
		cans.append({"at": at, "node": can, "taken": false})


func _base(at: Vector3, toward: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	var way := (toward - at) * Vector3(1, 0, 1)
	if way.length() > 0.1:
		# A frente (+Z) olha para `toward`.
		node.basis = Basis.looking_at(-way.normalized())
	add_child(node)
	return node


func _house(parent: Node3D, size: Vector3, at: Vector3, color := WALL) -> void:
	var ground := parent.to_global(at)
	at.y = World.height_at(ground.x, ground.z) - parent.global_position.y
	Blocks.box(parent, size, at + Vector3(0, size.y * 0.5 - 0.3, 0), color)
	var roof := PrismMesh.new()
	roof.size = Vector3(size.x + 0.8, size.y * 0.45, size.z + 0.8)
	var node := MeshInstance3D.new()
	node.mesh = roof
	node.material_override = Blocks.skin(ROOF)
	node.position = at + Vector3(0, size.y - 0.3 + roof.size.y * 0.5, 0)
	node.visibility_range_end = 900.0
	parent.add_child(node)


func _case(place: Dictionary) -> void:
	var base := _base(place.center, place.parking.origin)
	var name_board := Blocks.text(base, (place.name as String).to_upper(), Vector3(0, 9, 0), 120, Color("#e8c987"), 0.02)
	name_board.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	name_board.visibility_range_end = 260.0
	match place.id:
		"case_01_peao_sem_nome":
			_house(base, Vector3(14, 6, 10), Vector3(0, 0, -8))
			_house(base, Vector3(16, 8, 11), Vector3(38, 0, -26), Color("#5b3428"))
			_house(base, Vector3(12, 4, 7), Vector3(-34, 0, -20))
		"case_02_galeria_fechada":
			_house(base, Vector3(18, 4, 8), Vector3(-22, 0, 10))
			_house(base, Vector3(12, 4, 8), Vector3(20, 0, 14))
			Blocks.box(base, Vector3(9, 8, 6), Vector3(0, 3, -60), DARK)
		"case_03_hospital_alagado":
			Blocks.box(base, Vector3(58, 13, 18), Vector3(0, 6.3, -20), Color("#77766e"))
			Blocks.box(base, Vector3(16, 11, 34), Vector3(-30, 5.3, -2), Color("#6f6e66"))
		"case_04_porto_amaro":
			for i in range(9):
				_house(base, Vector3(9 + i % 3, 5 + i % 2 * 2, 8), Vector3(-52 + (i % 5) * 26, 0, -18 + (i / 5) * 40))
		"case_05_mulher_de_branco":
			_house(base, Vector3(24, 10, 15), Vector3(0, 0, -46), Color("#78736a"))
			for i in range(5):
				_house(base, Vector3(8, 4, 7), Vector3(-44 + i * 22, 0, 12))
		"case_06_lobisomem":
			_house(base, Vector3(10, 11, 18), Vector3(0, 0, -30), Color("#7a746b"))
			for i in range(8):
				_house(base, Vector3(8, 4.5, 7), Vector3(-24 if i % 2 == 0 else 24, 0, -40 + i * 11))
		_:
			_house(base, Vector3(9, 12, 16), Vector3(0, 0, -34), Color("#7a746b"))
			for i in range(6):
				var angle := TAU * i / 6.0
				_house(base, Vector3(9, 5, 8), Vector3(cos(angle) * 34, 0, sin(angle) * 30))


func _station(place: Dictionary) -> void:
	var base := _base(place.center, place.parking.origin)
	Blocks.box(base, Vector3(16, 4.2, 8), Vector3(0, 2.0, -12), Color("#83796a"))
	Blocks.box(base, Vector3(6, 3.4, 0.2), Vector3(11.2, 1.7, -7.9), DARK, false)
	Blocks.box(base, Vector3(13, 0.35, 7), Vector3(0, 4.7, 0), Color("#8a3a26"), false)
	for x: float in [-5.5, 5.5]:
		Blocks.box(base, Vector3(0.3, 4.6, 0.3), Vector3(x, 2.3, 0), DARK)
	for x: float in [-2.2, 2.2]:
		Blocks.box(base, Vector3(0.7, 1.7, 0.5), Vector3(x, 0.85, 0), Color("#b0452b"))
	var light := OmniLight3D.new()
	light.light_color = Color("#ffbf73")
	light.light_energy = 3.0
	light.omni_range = 16.0
	light.position = Vector3(0, 4.2, 0)
	light.distance_fade_enabled = true
	light.distance_fade_begin = 200.0
	base.add_child(light)
	var totem := Blocks.box(base, Vector3(3.2, 1.8, 0.4), Vector3(-14, 6.6, 6), Color("#c8862e"), false, 0.7)
	Blocks.box(base, Vector3(0.3, 6, 0.3), Vector3(-14, 3, 6), DARK)
	Blocks.text(totem, "POSTO", Vector3(0, 0, 0.22), 160, Color("#1d1b18"))
	Blocks.text(totem, "POSTO", Vector3(0, 0, -0.22), 160, Color("#1d1b18")).rotation.y = PI
	pumps.append({"at": place.center, "full": true, "name": place.name})


func _explore(entry: Dictionary) -> void:
	var at := Locations.ground(entry.at[0], entry.at[1])
	var road := World.nearest_road(at)
	var base := _base(at, road.at)
	base.name = "poi_" + entry.id
	match entry.id:
		"motel":
			Blocks.box(base, Vector3(42, 3.6, 7), Vector3(0, 1.6, -6), Color("#7c7363"))
			Blocks.box(base, Vector3(0.4, 8, 0.4), Vector3(18, 4, 10), DARK)
			Blocks.box(base, Vector3(5, 2.2, 0.4), Vector3(18, 7.4, 10), Color("#37505c"), false)
		"onibus":
			Blocks.box(base, Vector3(10.5, 2.5, 2.6), Vector3(0, 1.0, 0), Color("#8a7a3a")).rotation = Vector3(1.35, 0.4, 0.05)
		"torre":
			for x: float in [-2.0, 2.0]:
				for z: float in [-2.0, 2.0]:
					Blocks.box(base, Vector3(0.35, 19, 0.35), Vector3(x, 9, z), DARK)
			Blocks.box(base, Vector3(6, 3, 6), Vector3(0, 19.5, 0), Color("#6b5b44"))
		"caverna":
			Blocks.box(base, Vector3(12, 7, 9), Vector3(0, 2, -5), Color("#57585a")).rotation.y = 0.3
			Blocks.box(base, Vector3(3.2, 2.6, 1), Vector3(0.4, 1.2, 0.2), Color("#0b0b0c"), false)
		"farol":
			Blocks.tube(base, 3.0, 24.0, Vector3(0, 12, 0), Color("#a8a297"), true, 1.9)
			Blocks.tube(base, 2.3, 3.0, Vector3(0, 25.5, 0), Color("#7a2f22"), false)
			_house(base, Vector3(7, 4, 6), Vector3(9, 0, 2))
		"represa":
			_house(base, Vector3(7, 4, 5), Vector3(-62, 0, 8))
		"capela":
			_house(base, Vector3(4.5, 5, 7), Vector3.ZERO, Color("#8b867b"))
			Blocks.box(base, Vector3(0.2, 2.2, 0.2), Vector3(0, 8, 3), DARK, false)
			Blocks.box(base, Vector3(1.2, 0.2, 0.2), Vector3(0, 8.3, 3), DARK, false)
		"colonia":
			for i in range(12):
				_house(base, Vector3(7, 3.6, 6), Vector3(-28 + (i % 6) * 11, 0, -9 + (i / 6) * 22))
	var label := Blocks.text(base, entry.name, Vector3(0, 4.5, 6), 90, Color("#cfe0cf"), 0.012)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
