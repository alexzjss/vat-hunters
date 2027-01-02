## PROVA DA ESTRADA (C5). Os marcos em volta do circuito, em blocos: servem para saber onde
## se está e para o que muda a cada volta. Não são o cenário do caso.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")

var _mill: Array[Node3D] = []
var _bust: Node3D
var _plates: Node3D
var _wet: Node3D
var _valter: Node3D
var _lap := -1


func build() -> void:
	_town()
	_house()
	_sawmill()
	_things()


func _at(spot: Vector2, toward: Vector2) -> Builder:
	var from := Ground.ground_at(spot)
	var way := (Ground.ground_at(toward) - from) * Vector3(1, 0, 1)
	return Builder.new(self, Transform3D(Basis.looking_at(-way.normalized()), from))


func _town() -> void:
	for entry: Array in [[Vector2(-53, 30), 13, 8], [Vector2(-36, 29), 10, 7.5], [Vector2(-5, 30), 10.4, 8.5], [Vector2(20, 30), 9, 8], [Vector2(-55, 10), 9.8, 7.5], [Vector2(-25, 10), 9, 7.5], [Vector2(-9, 10), 10, 8]]:
		var b := _at(entry[0], entry[0] + Vector2(0, -10 if entry[0].y > 20 else 10))
		b.house(Vector3(entry[1], 2.9, entry[2]), Vector3.ZERO, {"front": [{"x": -2.0, "y": 0.0, "w": 1.0, "h": 2.1, "kind": "door"}]})
		b.finish()
	var post := _at(Vector2(112, 26), Vector2(133, 26))
	post.tube(0.09, 5.0, Vector3(0, 2.3, 0), "wood_dark", true)
	post.lamp(Vector3(0, 4.7, 0.5), Color("#ffb566"), 2.6, 16.0)
	post.box(Vector3(0.3, 0.25, 0.5), Vector3(0, 4.75, 0.3), "rust", false)
	post.finish()


func _house() -> void:
	var b := _at(Ground.HOUSE, Ground.GATE)
	b.house(Vector3(13, 5.6, 12), Vector3.ZERO, {"wall": "wood_dark", "front": [{"x": 0.0, "y": 0.0, "w": 1.3, "h": 2.3, "kind": "door"}]})
	b.box(Vector3(3.0, 10.5, 3.0), Vector3(-5.2, 5.2, 4.6), "wood_dark")
	b.finish()
	var gate := _at(Ground.GATE + Vector2(-9, 0), Ground.GATE)
	for side: float in [-1.0, 1.0]:
		gate.box(Vector3(0.7, 2.9, 0.7), Vector3(side * 2.6, 1.3, 0), "stone")
		for i in range(7):
			gate.box(Vector3(0.05, 1.9, 0.05), Vector3(side * (0.3 + i * 0.33), 1.1, 0), "iron", false)
			gate.box(Vector3(0.05, 1.7, 0.05), Vector3(side * (3.3 + i * 0.8), 0.8, 0), "iron", false)
		gate.box(Vector3(2.2, 0.07, 0.07), Vector3(side * 1.3, 1.95, 0), "iron")
		gate.box(Vector3(5.6, 0.07, 0.07), Vector3(side * 5.9, 1.5, 0), "iron")
	gate.finish()
	# O carro de Valter, na beira, diante do portão.
	_valter = Node3D.new()
	add_child(_valter)
	var road := Ground.pose(Ground.mark(Ground.GATE) + 12.0)
	var spot := road.origin - road.basis.x * 4.6
	var car := Builder.new(_valter, Transform3D(road.basis, Vector3(spot.x, World.height_at(spot.x, spot.z), spot.z)))
	car.box(Vector3(1.66, 0.55, 4.3), Vector3(0, 0.62, 0), "paint_cream")
	car.box(Vector3(1.4, 0.5, 2.1), Vector3(0, 1.13, 0.2), "glass")
	for x: float in [-0.76, 0.76]:
		for z: float in [-1.35, 1.3]:
			car.tube(0.32, 0.2, Vector3(x, 0.32, z), "black", false, Vector3(0, 0, PI * 0.5))
	car.finish()


func _sawmill() -> void:
	var b := _at(Ground.MILL, Vector2(133, -60))
	b.house(Vector3(20, 4.6, 12), Vector3.ZERO, {"wall": "planks", "front": [{"x": 0.0, "y": 0.0, "w": 3.2, "h": 3.2, "kind": "board"}]})
	b.finish()
	_mill.append(b.lamp(Vector3(0, 3.6, 8.2), Color("#ffb060"), 3.2, 17.0))
	# Acesa por dentro: janelas que brilham sozinhas e se leem de longe.
	var inside := Node3D.new()
	add_child(inside)
	var glow := Builder.new(inside, b.root.transform)
	for x: float in [-7.4, -4.4, 4.4, 7.4]:
		glow.box(Vector3(1.5, 1.1, 0.06), Vector3(x, 2.6, 6.12), "glow:#d98f3f", false)
	glow.finish()
	_mill.append(inside)
	_mill.append(b.lamp(Vector3(6.0, 2.2, 6.9), Color("#ffb060"), 1.6, 9.0))


func _things() -> void:
	# O busto, de costas para a pista.
	_bust = Node3D.new()
	add_child(_bust)
	var road := Ground.pose(Ground.mark(Vector2(44, 118)))
	var spot := road.origin + road.basis.x * 5.0
	var b := Builder.new(_bust, Transform3D(Basis.looking_at(road.basis.x), Vector3(spot.x, World.height_at(spot.x, spot.z), spot.z)))
	b.box(Vector3(0.7, 1.3, 0.6), Vector3(0, 0.6, 0), "stone")
	b.box(Vector3(0.62, 0.4, 0.34), Vector3(0, 1.45, 0), "iron", false)
	b.rock(Vector3(0.34, 0.42, 0.36), Vector3(0, 1.84, 0), 5, "iron", false)
	b.finish()
	# A placa que diz o mesmo dos dois lados.
	_plates = Node3D.new()
	add_child(_plates)
	for mark: Vector2 in [Vector2(-38, -147), Vector2(133, -30)]:
		road = Ground.pose(Ground.mark(mark))
		spot = road.origin + road.basis.x * 5.2
		b = Builder.new(_plates, Transform3D(road.basis, Vector3(spot.x, World.height_at(spot.x, spot.z), spot.z)))
		for x: float in [-1.1, 1.1]:
			b.tube(0.06, 2.6, Vector3(x, 1.1, 0), "wood_dark")
		b.box(Vector3(2.9, 0.8, 0.07), Vector3(0, 2.0, 0), "planks", false)
		b.text("REMANSO FUNDO  2 km", Vector3(0, 2.0, 0.06), 0.0, 52)
		b.text("REMANSO FUNDO  2 km", Vector3(0, 2.0, -0.06), PI, 52)
		b.finish()
	# A ponte molhada: pegadas e poças que brilham no farol.
	_wet = Node3D.new()
	add_child(_wet)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.02, 0.03, 0.035, 0.85)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = 0.04
	skin.metallic = 0.3
	for i in range(11):
		var pool := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.35 + 0.3 * absf(sin(i * 2.3))
		disc.bottom_radius = disc.top_radius
		disc.height = 0.004
		pool.mesh = disc
		pool.material_override = skin
		road = Ground.pose(Ground.mark(Ground.BRIDGE) - 14.0 + i * 2.8)
		pool.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 1.6)), road.origin + road.basis.x * (1.3 * sin(i * 1.9)) + Vector3(0, 0.075, 0))
		_wet.add_child(pool)


## Cada volta muda uma coisa, e o que mudou fica.
func set_lap(lap: int) -> void:
	if lap == _lap:
		return
	_lap = lap
	_plates.visible = lap >= 1
	_wet.visible = lap >= 1
	_bust.visible = lap >= 2
	for light in _mill:
		light.visible = lap >= 2
	# Ninguém o viu sair.
	_valter.visible = lap < 3
	for body: Node in _valter.find_children("*", "CollisionShape3D", true, false):
		(body as CollisionShape3D).disabled = not _valter.visible
