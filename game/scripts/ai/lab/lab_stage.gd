## Casa, celeiro e pátio da área de teste, só em dados. A casa tem quatro cômodos em
## volta de um cruzamento de paredes: de qualquer um há duas saídas.
extends "res://scripts/ai/stage_props.gd"

enum Room { SALA, COZINHA, QUARTO, ESCRITORIO, CELEIRO }

const YARD := Rect2(-14, -14, 42, 30)


func _init() -> void:
	_room("sala", Rect2(-6, 0, 6, 5))
	_room("cozinha", Rect2(0, 0, 6, 5))
	_room("quarto", Rect2(-6, -5, 6, 5))
	_room("escritório", Rect2(0, -5, 6, 5))
	_room("celeiro", Rect2(12, -6, 10, 10))
	add_wall(Vector2(-6, 5), Vector2(6, 5), [3.0])
	add_wall(Vector2(-6, -5), Vector2(6, -5))
	add_wall(Vector2(-6, -5), Vector2(-6, 5))
	add_wall(Vector2(6, -5), Vector2(6, 5), [7.5])
	add_wall(Vector2(0, -5), Vector2(0, 5), [2.5, 7.5])
	add_wall(Vector2(-6, 0), Vector2(6, 0), [3.0, 9.0])
	add_wall(Vector2(12, -6), Vector2(12, 4), [5.0])
	add_wall(Vector2(12, 4), Vector2(22, 4))
	add_wall(Vector2(12, -6), Vector2(22, -6), [5.0])
	add_wall(Vector2(22, -6), Vector2(22, 4))
	add_door("da frente", Vector3(-3, 0, 5), Vector2.RIGHT, true)
	add_door("dos fundos", Vector3(6, 0, 2.5), Vector2.DOWN)
	add_door("sala-cozinha", Vector3(0, 0, 2.5), Vector2.DOWN, true)
	add_door("quarto-escritório", Vector3(0, 0, -2.5), Vector2.DOWN, true)
	add_door("sala-quarto", Vector3(-3, 0, 0), Vector2.RIGHT, true)
	add_door("cozinha-escritório", Vector3(3, 0, 0), Vector2.RIGHT, true)
	add_door("do celeiro", Vector3(12, 0, -1), Vector2.DOWN, true)
	add_door("dos fundos do celeiro", Vector3(17, 0, -6), Vector2.RIGHT)
	for at: Vector3 in [Vector3(-3, 2.2, 2.5), Vector3(3, 2.2, 2.5), Vector3(-3, 2.2, -2.5), Vector3(3, 2.2, -2.5),
			Vector3(17, 2.6, -1), Vector3(7, 2.2, 6)]:
		lights.append({"at": at, "on": true})
	for at: Vector3 in [Vector3(-5.4, 0, 1.2), Vector3(5.3, 0, 4.2), Vector3(-5.2, 0, -4.2), Vector3(5.2, 0, -4.0),
			Vector3(0.8, 0, -4.3), Vector3(13.4, 0, 2.8), Vector3(20.6, 0, 2.6)]:
		furniture.append({"at": at, "home": at})
	chairs = [
		{"at": Vector3(-1.2, 0, 4.0), "face": Vector3(-0.7, 0, -0.7)},
		{"at": Vector3(1.6, 0, 1.0), "face": Vector3(0.7, 0, 0.7)},
		{"at": Vector3(4.6, 0, -1.6), "face": Vector3(-1, 0, 0)},
	]
	windows = [
		{"inside": Vector3(-5.6, 0, 3.4), "outside": Vector3(-6.9, 0, 3.4)},
		{"inside": Vector3(3.4, 0, 4.6), "outside": Vector3(3.4, 0, 5.9)},
		{"inside": Vector3(-3, 0, -4.6), "outside": Vector3(-3, 0, -5.9)},
		{"inside": Vector3(5.6, 0, -3), "outside": Vector3(6.9, 0, -3)},
	]
	hides = [
		{"at": Vector3(-0.6, 0, -4.4), "front": Vector3(-1.3, 0, -3.6)},
		{"at": Vector3(0.6, 0, 4.4), "front": Vector3(1.3, 0, 3.7)},
		{"at": Vector3(21.4, 0, -5.4), "front": Vector3(20.5, 0, -4.7)},
	]
	for at: Vector3 in [Vector3(-4.4, 0, -4.4), Vector3(4.6, 0, -4.5), Vector3(20, 0, 0.5)]:
		own.append({"at": at, "home": at, "holder": 0})
	loose = [
		{"at": Vector3(7.4, 0, 7.2), "item": "sal", "essential": false, "stolen": false},
		{"at": Vector3(1.0, 0, 6.6), "item": "sal", "essential": false, "stolen": false},
		{"at": Vector3(-8, 0, 8.6), "item": "gasolina", "essential": true, "stolen": false},
	]
	echoes = [
		{"at": Vector3(-3, 0, -3.4), "clip": &"take", "face": Vector3(0, 0, -1)},
		{"at": Vector3(9, 0, -1), "clip": &"creep", "face": Vector3(1, 0, 0)},
		{"at": Vector3(18.5, 0, -2.5), "clip": &"strike_over", "face": Vector3(0.6, 0, -0.8)},
	]
	guarded = [Room.QUARTO]
	lair = Vector3(19.5, 0, -4.2)
	# Encostado na parede, longe de móvel, armário e porta.
	body_spots = [Vector3(-5.3, 0, -1.0), Vector3(5.3, 0, 1.0), Vector3(-5.3, 0, 4.3), Vector3(12.8, 0, -4.9),
		Vector3(17, 0, 3.3), Vector3(21.2, 0, -2.4)]
	var points: Array[Vector3] = []
	for room in rooms:
		var center: Vector2 = (room.rect as Rect2).get_center()
		points.append(Vector3(center.x, 0, center.y))
	for at: Vector3 in [Vector3(-8, 0, 7), Vector3(-3, 0, 8.5), Vector3(4, 0, 8), Vector3(9, 0, 7), Vector3(9, 0, 2), Vector3(9, 0, -3),
			Vector3(9, 0, -8), Vector3(2, 0, -8), Vector3(-4, 0, -8), Vector3(-8.5, 0, -7), Vector3(-9, 0, 0), Vector3(17, 0, -9), Vector3(24, 0, -8),
			Vector3(24.5, 0, 1), Vector3(17, 0, 7), Vector3(14, 0, 1), Vector3(19, 0, 2)]:
		points.append(at)
	link(points)


func _room(name: String, rect: Rect2) -> void:
	var corners: Array[Vector3] = []
	for x: float in [rect.position.x + 0.7, rect.end.x - 0.7]:
		for z: float in [rect.position.y + 0.7, rect.end.y - 0.7]:
			corners.append(Vector3(x, 0, z))
	rooms.append({"name": name, "rect": rect, "corners": corners})
