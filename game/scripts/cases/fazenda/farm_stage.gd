## A fazenda como a criatura a conhece (stage_props.gd, da B4). Aquele palco é plano: o
## andar de cima fica no mesmo plano, afastado UP metros em X, e a escada liga os dois.
## Fora daqui as posições são do mundo; to_stage() e to_world() traduzem.
extends "res://scripts/ai/stage_props.gd"

const Map := preload("res://scripts/cases/fazenda/farm_map.gd")

const UP := 400.0
const HOUSE := Rect2(-7.2, -8.2, 14.4, 16.4)
const STAIR := Rect2(-6.2, 0.1, 3.8, 1.45)
const STAIR_FOOT := Vector3(-2.0, 0, 0.82)
const STAIR_TOP := Vector3(-6.0, 0, 0.82)
const LANDING := Vector3(UP - 6.6, 0, 0.82)
const HEARTH := Vector3(3.0, 0, -6.3)
## Entradas do térreo que o vento abre, da mais usada à menos; o solo tem as quatro primeiras.
const ENTRIES: Array[String] = ["front", "kitchen_out", "sala_1", "sala_2", "dining", "office"]
const FIRE_REACH := 4.5
const LINK := 17.0

var map: Map
## Índice da porta -> id em farm_map.gd, e o contrário.
var names: Array[String] = []
var index: Dictionary = {}
## Portas por onde ele não passa agora: trancadas ou salgadas.
var shut: Dictionary = {}
var lair_id := ""
## A lareira acesa: perto dela ele para.
var fire := false
## Pontos ao ar livre, para a lembrança.
var yard: Array[Vector3] = []
var _through: Dictionary = {}


func build(of: Map, lair_room: String) -> void:
	map = of
	lair_id = lair_room
	for id: String in Map.ROOMS:
		var r: Array = Map.ROOMS[id]
		_room(id, Rect2(r[0] + (UP if r[4] else 0.0), r[1], r[2], r[3]))
	_room("barn", Map.BARN)
	_room("lodge", Rect2(Map.LODGE.x - 10, Map.LODGE.z - 4, 20, 8))
	_walls()
	for id: String in Map.DOORS:
		var entry: Array = Map.DOORS[id]
		index[id] = names.size()
		names.append(id)
		add_door(id, Vector3(entry[0] + (UP if entry[4] else 0.0), 0, entry[1]), Vector2.RIGHT if entry[2] else Vector2.DOWN, map.doors[id].open)
	for id: String in ["sala_1", "sala_2", "dining", "office"]:
		var w: Array = Map.WINDOWS[id]
		windows.append({"inside": Vector3(w[0] - w[2] * 0.7, 0, w[1]), "outside": Vector3(w[0] + w[2] * 0.8, 0, w[1])})
	for mover: Node3D in map.movers:
		var at := to_stage(mover.global_position)
		furniture.append({"at": at, "home": at})
	chairs = [
		{"at": Vector3(4.0, 0, 4.2), "face": Vector3(0, 0, 1)}, {"at": Vector3(2.4, 0, 5.6), "face": Vector3(0, 0, -1)},
		{"at": Vector3(3.0, 0, -5.3), "face": Vector3(0, 0, -1)}, {"at": Vector3(-4.6, 0, -5.5), "face": Vector3(0, 0, -1)},
	]
	# Armários da sala de jantar e do quarto, e uma baia do celeiro.
	hides = [
		{"at": Vector3(-0.2, 0, 7.2), "front": Vector3(0.7, 0, 6.9)},
		{"at": Vector3(UP - 0.2, 0, -3.0), "front": Vector3(UP + 0.7, 0, -3.0)},
		{"at": Vector3(-8.2, 0, -72.6), "front": Vector3(-6.9, 0, -71.6)},
	]
	own = [{"at": Vector3.ZERO, "home": Vector3.ZERO, "holder": 0}, {"at": Vector3.ZERO, "home": Vector3.ZERO, "holder": 0}]
	# Lampião da cozinha (Caio) e da varanda (Norberto), se eles ajudaram.
	lights = [{"at": Vector3(-4.2, 0, 5.4), "on": false}, {"at": Vector3(9.4, 0, -4.0), "on": false}]
	body_spots = [Vector3(-8.2, 0, -51.0), Vector3(8.2, 0, -73.2), Vector3(8.2, 0, -51.0), Vector3(46.8, 0, 62.8), Vector3(29.4, 0, 57.4),
		Vector3(-7.9, 0, -6.6), Vector3(0.6, 0, -8.8), Vector3(-25.4, 0, 28.6)]
	memory_start = Vector3(13.4, 0, 0.6)
	lair = _middle(lair_room)
	guarded = [_room_index(lair_room)]
	_link_points()


func _room(id: String, rect: Rect2) -> void:
	var corners: Array[Vector3] = []
	for x: float in [rect.position.x + 0.7, rect.end.x - 0.7]:
		for z: float in [rect.position.y + 0.7, rect.end.y - 0.7]:
			corners.append(Vector3(x, 0, z))
	rooms.append({"name": id, "rect": rect, "corners": corners})


func _room_index(id: String) -> int:
	for i in range(rooms.size()):
		if rooms[i].name == id:
			return i
	return -1


func room_name(at: Vector3) -> String:
	var room := room_of(at)
	return rooms[room].name if room >= 0 else ""


func _middle(id: String) -> Vector3:
	var c: Vector2 = (rooms[_room_index(id)].rect as Rect2).get_center()
	return Vector3(c.x, 0, c.y)


func _walls() -> void:
	var lines := [
		[Vector2(-7, -8), Vector2(7, -8), []], [Vector2(-7, 8), Vector2(7, 8), []],
		[Vector2(-7, -8), Vector2(-7, 8), [13.2]], [Vector2(7, -8), Vector2(7, 8), [8.0]],
		[Vector2(-7, -1.5), Vector2(7, -1.5), [5.4, 8.4]], [Vector2(-7, 1.5), Vector2(7, 1.5), [5.4, 8.4]],
		[Vector2(-1, -8), Vector2(-1, -1.5), [3.3]], [Vector2(-1, 1.5), Vector2(-1, 8), [3.2]],
		# A escada só se sobe pelo pé dela.
		[Vector2(-6.2, 0.18), Vector2(-2.4, 0.18), []], [Vector2(-6.2, 0.18), Vector2(-6.2, 1.5), []],
	]
	var o := Vector2(UP, 0)
	for line: Array in [[Vector2(-1, -8), Vector2(7, -8), []], [Vector2(-1, 8), Vector2(7, 8), []], [Vector2(7, -8), Vector2(7, 8), []],
			[Vector2(-7, -1.5), Vector2(-7, 1.5), []], [Vector2(-1, -8), Vector2(-1, -1.5), []], [Vector2(-1, 1.5), Vector2(-1, 8), []],
			[Vector2(-7, -1.5), Vector2(7, -1.5), [9.0]], [Vector2(-7, 1.5), Vector2(7, 1.5), [9.0]],
			[Vector2(-6.2, 0.12), Vector2(-2.6, 0.12), []], [Vector2(-2.6, 0.12), Vector2(-2.6, 1.5), []]]:
		lines.append([line[0] + o, line[1] + o, line[2]])
	var barn := Map.BARN
	lines.append_array([[Vector2(-9, -50), Vector2(9, -50), [9.0]], [Vector2(-9, -74), Vector2(9, -74), []],
		[Vector2(barn.position.x, -74), Vector2(barn.position.x, -50), []], [Vector2(barn.end.x, -74), Vector2(barn.end.x, -50), []],
		[Vector2(28, 56), Vector2(48, 56), [10.0]], [Vector2(28, 64), Vector2(48, 64), []],
		[Vector2(28, 56), Vector2(28, 64), []], [Vector2(48, 56), Vector2(48, 64), []]])
	for line: Array in lines:
		var gaps: Array[float] = []
		gaps.assign(line[2])
		add_wall(line[0], line[1], gaps)


func _link_points() -> void:
	var points: Array[Vector3] = [STAIR_FOOT, STAIR_TOP, LANDING, Vector3(-6.6, 0, -0.6), Vector3(-3.5, 0, -0.7), Vector3(0, 0, 0), Vector3(4.5, 0, 0)]
	for id: String in ["office", "sala", "kitchen", "bedroom", "girl"]:
		points.append(_middle(id))
	for at: Vector2 in [Vector2(-6.6, -0.7), Vector2(-1.4, -0.6), Vector2(2, 0), Vector2(5.8, 0)]:
		points.append(Vector3(UP + at.x, 0, at.y))
	for at: Vector2 in [Vector2(0.8, 3.0), Vector2(5.9, 3.0), Vector2(0.9, 6.9), Vector2(5.9, 6.9), Vector2(5.6, -3.0), Vector2(-5.6, 3.6), Vector2(-2.4, 3.6)]:
		points.append(Vector3(at.x, 0, at.y))
	for at: Vector2 in [Vector2(8.6, -6), Vector2(8.6, 0), Vector2(8.6, 6), Vector2(12.4, 0), Vector2(12.4, -9.5), Vector2(12.4, 9.5), Vector2(3, -11),
			Vector2(-6, -11), Vector2(-10.5, -7), Vector2(-10.5, 0), Vector2(-10.5, 5.2), Vector2(-9.5, 11), Vector2(2, 11), Vector2(21, -5), Vector2(22, 8),
			Vector2(14, 19), Vector2(28, 18), Vector2(-20, 20), Vector2(-22, 6), Vector2(2, -21), Vector2(-3, -31), Vector2(3, -40), Vector2(0, -47),
			Vector2(12, -47), Vector2(-12, -47), Vector2(-12, -60), Vector2(-12, -76), Vector2(12, -60), Vector2(12, -76), Vector2(0, -77),
			Vector2(26, 32), Vector2(37, 42), Vector2(38, 52), Vector2(-36, 6), Vector2(-50, 6), Vector2(-64, 6), Vector2(-77, 6), Vector2(-88, 1), Vector2(-86, 12),
			Vector2(37, 4), Vector2(51, 12), Vector2(64, 21), Vector2(77, 31), Vector2(89, 41)]:
		points.append(Vector3(at.x, 0, at.y))
		if at.x > 11.0 and absf(at.y) < 22.0 and at.x < 30.0:
			yard.append(Vector3(at.x, 0, at.y))
	for at: Vector2 in [Vector2(0, -53), Vector2(-5, -57), Vector2(5, -57), Vector2(0, -62), Vector2(-5, -68), Vector2(5, -68), Vector2(38, 60)]:
		points.append(Vector3(at.x, 0, at.y))
	yard.append_array([Vector3(3, 0, -11), Vector3(2, 0, 11)] as Array[Vector3])
	link(points, LINK)


## Como a da B4, guardando que ligação passa por que porta: trancar uma a corta.
func link(points: Array[Vector3], reach := 13.0) -> void:
	for door in doors:
		var side := Vector3(-door.along.y, 0, door.along.x) * 0.8
		points.append(door.at + side)
		points.append(door.at - side)
	for i in range(points.size()):
		graph.add_point(i, points[i])
		for j in range(i):
			if points[i].distance_to(points[j]) < reach and clear(points[i], points[j], true):
				graph.connect_points(i, j)
				for d in range(doors.size()):
					if _crosses(doors[d], flat(points[i]), flat(points[j])):
						(_through.get_or_add(d, []) as Array).append(Vector2i(i, j))
	graph.connect_points(points.find(STAIR_TOP), points.find(LANDING))


func bar(door: int, on: bool) -> void:
	if shut.has(door) == on:
		return
	if on:
		shut[door] = true
	else:
		shut.erase(door)
	for pair: Vector2i in _through.get(door, []):
		if on:
			graph.disconnect_points(pair.x, pair.y)
		else:
			graph.connect_points(pair.x, pair.y)


static func upstairs(at: Vector3) -> bool:
	return at.x > UP * 0.5


func clear(from: Vector3, to: Vector3, through_doors := false, through_glass := false) -> bool:
	if upstairs(from) != upstairs(to):
		return false
	if through_doors:
		for door: int in shut:
			if _crosses(doors[door], flat(from), flat(to)):
				return false
	return super(from, to, through_doors, through_glass)


# --- mundo ---

func to_stage(world: Vector3) -> Vector3:
	var p := world - map.global_position
	var up := p.y > Map.UPPER - 0.7 and HOUSE.has_point(Vector2(p.x, p.z))
	return Vector3(p.x + (UP if up else 0.0), 0, p.z)


func to_world(at: Vector3) -> Vector3:
	var x := at.x - (UP if upstairs(at) else 0.0)
	return map.global_position + Vector3(x, height(at), at.z)


## Altura do chão, no espaço da fazenda.
func height(at: Vector3) -> float:
	if upstairs(at):
		return Map.UPPER
	var p := Vector2(at.x, at.z)
	if STAIR.has_point(p):
		return lerpf(Map.FLOOR, Map.UPPER, clampf((-2.4 - at.x) / 3.8, 0.0, 1.0))
	if HOUSE.has_point(p) or Rect2(7, -8, Map.PORCH.y - 7.0, 16).has_point(p):
		return Map.FLOOR
	var ground := map.ground(at.x, at.z)
	if absf(at.z) < 1.2 and at.x > 7.0 and at.x < Map.PORCH.y + 1.6:
		return lerpf(Map.FLOOR, ground, (at.x - Map.PORCH.y) / 1.6)
	if absf(at.z - 5.2) < 0.8 and at.x < -7.0 and at.x > -8.7:
		return lerpf(Map.FLOOR, ground, (-7.0 - at.x) / 1.7)
	if Rect2(Map.LODGE.x - 10, Map.LODGE.z - 4, 20, 8).has_point(p):
		return map.lodge_floor()
	return ground
