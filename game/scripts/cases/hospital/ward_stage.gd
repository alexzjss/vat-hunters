## O hospital como a criatura o conhece (stage_props.gd, da B4). Aquele palco é plano: cada andar
## fica nele afastado APART metros em X, e as escadas ligam um ao outro. No palco, x é o leste da
## planta e -z, o norte. to_stage() e to_world() traduzem.
extends "res://scripts/ai/stage_props.gd"

const Map := preload("res://scripts/cases/hospital/ward_map.gd")

const APART := 400.0
## Quem está fora do prédio fica aqui, sem ligação com nada.
const OUTSIDE := 3
const LINK := 15.0
## Degraus: a faixa plana de cima e o fim do lance (ward_map.gd, _stairs()).
const STRIP := 1.6
const RUN := 6.3

var map: Map
## Alas acesas, a mais antiga primeiro. Ele não entra nelas.
var lit: Array = []
var lair_id := ""
## [andar de baixo, andar de cima] de cada escada, por lance.
var gates: Array = []
## Ralos por andar, no palco.
var drains: Array[Vector3] = []
var low_water := false


func build(of: Map, room: String) -> void:
	map = of
	lair_id = room
	for id: String in Map.ROOMS:
		var r: Array = Map.ROOMS[id]
		var corner := spot(r[0], r[1], r[2] + r[4])
		rooms.append({"name": id, "rect": Rect2(corner.x, corner.z, r[3], r[4]), "corners": []})
	for level in range(3):
		_walls(level)
	for level in range(2):
		gates.append([spot(level, 31.6, 13.6), spot(level + 1, 31.6, 12.6)])
		gates.append([spot(level, -2.2, 11.7), spot(level + 1, -1.0, 11.7)])
	for id: String in Map.DRAINS:
		drains.append(spot(1, Map.DRAINS[id].x, Map.DRAINS[id].y))
		drains.append(spot(0, Map.DRAINS[id].x, Map.DRAINS[id].y))
	for one: Array in [[2, 6.0, 9.2], [2, 20.5, 3.4], [1, 38.0, 10.0], [1, 20.0, 10.0], [0, 20.0, 10.0], [0, 44.0, 10.0]]:
		drains.append(spot(one[0], one[1], one[2]))
	lair = in_room(room, 0.0, 1.0)
	_points()


## Ponto da planta no palco.
func spot(level: int, x: float, y: float) -> Vector3:
	return Vector3(level * APART + x, 0, -y)


func in_room(id: String, x: float, y: float) -> Vector3:
	var r: Array = Map.ROOMS[id]
	return spot(r[0], r[1] + r[3] * 0.5 + x, r[2] + r[4] * 0.5 + y)


static func level_of(at: Vector3) -> int:
	return clampi(roundi((at.x - 25.0) / APART), 0, OUTSIDE)


## Medidas da planta: x e y.
static func plan(at: Vector3) -> Vector2:
	return Vector2(at.x - level_of(at) * APART, -at.z)


func _wall(level: int, x0: float, y0: float, x1: float, y1: float) -> void:
	walls.append([Vector2(level * APART + x0, -y0), Vector2(level * APART + x1, -y1)])


func _walls(level: int) -> void:
	for id: String in Map.ROOMS:
		var r: Array = Map.ROOMS[id]
		if r[0] != level:
			continue
		var y := 11.5 if r[2] > 10.0 else 8.5
		var half := 0.65
		_wall(level, r[1], y, r[5] - half, y)
		_wall(level, r[5] + half, y, r[1] + r[3], y)
		for x: float in [r[1], r[1] + r[3]]:
			_wall(level, x, r[2], x, r[2] + r[4])
	# Escada do meio, aberta para o corredor: a boca tem 7,6 m.
	_wall(level, 24.0, 11.5, 25.2, 11.5)
	_wall(level, 32.8, 11.5, 34.0, 11.5)
	_wall(level, 24.0, 20.0, 34.0, 20.0)
	_wall(level, 29.0, 11.5 + STRIP, 29.0, 11.5 + RUN)
	_wall(level, 29.0 if level < 2 else 24.0, 11.5 + STRIP + 0.1, 34.0, 11.5 + STRIP + 0.1)
	# Torre oeste, com uma porta de 1,4 m no fim do corredor.
	_wall(level, 0.0, 8.5, 0.0, 9.3)
	_wall(level, 0.0, 10.7, 0.0, 11.5)
	_wall(level, -8.5, 6.5, 0.0, 6.5)
	_wall(level, -8.5, 13.5, 0.0, 13.5)
	_wall(level, -STRIP, 10.0, -RUN, 10.0)
	_wall(level, -STRIP - 0.1, 10.0 if level < 2 else 6.5, -STRIP - 0.1, 13.5)
	_wall(level, 58.0, 8.5, 58.0, 11.5)
	if level == 0:
		# As banheiras: rodeiam-se.
		for tub: Vector2 in Map.TUBS:
			_wall(0, tub.x - 1.7, tub.y, tub.x + 1.7, tub.y)
			_wall(0, tub.x, tub.y - 1.0, tub.x, tub.y + 1.0)
		_wall(0, 34.2, 6.5, 40.0, 6.5)
		_wall(0, 42.0, 6.5, 47.8, 6.5)


func _points() -> void:
	var points: Array[Vector3] = []
	for gate: Array in gates:
		points.append_array([gate[0], gate[1]] as Array[Vector3])
	for id: String in Map.ROOMS:
		var r: Array = Map.ROOMS[id]
		var inward := 1.0 if r[2] > 10.0 else -1.0
		var y := 11.5 if r[2] > 10.0 else 8.5
		points.append(spot(r[0], r[5], y - inward * 1.1))
		points.append(spot(r[0], r[5], y + inward * 1.1))
		if id == "baths":
			continue
		points.append(in_room(id, 0, 0))
		for side: float in [-1.0, 1.0]:
			points.append(in_room(id, side * (r[3] * 0.5 - 1.3), 0.0))
			points.append(in_room(id, side * (r[3] * 0.5 - 1.3), inward * 2.6))
	for level in range(3):
		for x: float in [1.4, 9.0, 13.5, 21.0, 25.0, 29.0, 33.0, 36.5, 43.5, 50.0, 56.6]:
			points.append(spot(level, x, 10.0))
		points.append(spot(level, 26.6, 12.3))
		points.append(spot(level, 31.4, 12.3))
		points.append(spot(level, -0.9, 8.3))
		points.append(spot(level, -0.9, 10.0))
		if level < 2:
			for p: Vector2 in [Vector2(26.6, 15.5), Vector2(26.6, 18.9), Vector2(31.6, 18.9), Vector2(-4.0, 8.2), Vector2(-7.4, 8.2), Vector2(-7.4, 11.7), Vector2(-4.0, 11.7)]:
				points.append(spot(level, p.x, p.y))
	# Entre as banheiras.
	for x: float in [35.4, 40.75, 46.25, 51.6, 55.5]:
		for y: float in [12.3, 15.65, 19.0]:
			points.append(spot(0, x, y))
	link(points, LINK)
	for i in range(gates.size()):
		graph.connect_points(i * 2, i * 2 + 1)


func clear(from: Vector3, to: Vector3, through_doors := false, through_glass := false) -> bool:
	return level_of(from) == level_of(to) and super(from, to, through_doors, through_glass)


func room_name(at: Vector3) -> String:
	var room := room_of(at)
	return rooms[room].name if room >= 0 else ""


## Um passo de `at` até `to`; quem chega ao fim da escada sai no outro andar.
func step(at: Vector3, to: Vector3, length: float) -> Vector3:
	if level_of(at) == level_of(to):
		return at.move_toward(to, length)
	for gate: Array in gates:
		for side in range(2):
			if (gate[side] as Vector3).distance_to(at) < 0.7 and level_of(gate[1 - side]) == level_of(to):
				return gate[1 - side]
	var best := to
	var near := INF
	for gate: Array in gates:
		for side in range(2):
			if level_of(gate[side]) == level_of(at) and level_of(gate[1 - side]) == level_of(to) and (gate[side] as Vector3).distance_to(at) < near:
				near = (gate[side] as Vector3).distance_to(at)
				best = gate[side]
	return at.move_toward(best, length) if best != to else to


# --- alas e luz ---

func ward_of(at: Vector3) -> String:
	var level := level_of(at)
	if level == OUTSIDE:
		return ""
	if level == 0:
		return "subsolo"
	var x := plan(at).x
	if x < 24.0:
		return "infantil" if level == 2 else "consultas"
	return "abrigo" if level == 2 else "servico"


## O quarto dele nunca acende: as lâmpadas de lá estão varridas num canto.
func lit_at(at: Vector3) -> bool:
	return not lit.is_empty() and ward_of(at) in lit and room_name(at) != lair_id


## Ponto escuro mais perto de `at` que passe no teste, ou INF.
func dark_point(at: Vector3, test := Callable()) -> Vector3:
	var best := Vector3.INF
	var gap := INF
	for id in graph.get_point_ids():
		var point := graph.get_point_position(id)
		var away := far(point, at)
		if away < gap and not lit_at(point) and (not test.is_valid() or test.call(point)):
			best = point
			gap = away
	return best


# --- mundo ---

## Distância de verdade, que atravessa os andares.
func far(one: Vector3, two: Vector3) -> float:
	return to_world(one).distance_to(to_world(two))


func to_stage(world: Vector3) -> Vector3:
	var level := map.level_at(world)
	if level < 0:
		return Vector3(OUTSIDE * APART + clampf(world.x - Map.CORNER.x, -90.0, 90.0), 0, world.z - Map.CORNER.y)
	return Vector3(level * APART + world.x - Map.CORNER.x, 0, world.z - Map.CORNER.y)


func to_world(at: Vector3) -> Vector3:
	var p := plan(at)
	return Vector3(Map.CORNER.x + p.x, height(at), Map.CORNER.y - p.y)


func height(at: Vector3) -> float:
	var level := level_of(at)
	var p := plan(at)
	if level == OUTSIDE:
		return maxf(Map.World.height_at(Map.CORNER.x + p.x, Map.CORNER.y - p.y), Map.DECK)
	var lift := 0.0
	if level < 2 and p.y > 11.5 and p.x > 24.0 and p.x < 34.0:
		lift = _climb(p.y - 11.5, p.x < 29.0)
	elif level < 2 and p.x < 0.0:
		lift = _climb(-p.x, p.y < 10.0)
	elif level == 1 and room_name(at) == "power" and p.y > 12.6:
		lift = 0.3 * clampf((p.y - 11.9) / 1.4, 0.0, 1.0)
	elif level == 0 and room_name(at) == "gallery":
		lift = 1.15 * clampf((8.4 - p.y) / 1.9, 0.0, 1.0)
	return Map.LEVELS[level] + lift


## Altura num lance: o primeiro sobe daqui, o segundo chega ao andar de cima.
static func _climb(deep: float, first: bool) -> float:
	if deep <= STRIP:
		return 0.0
	if deep >= RUN:
		return 2.0
	var t := (deep - STRIP) / (RUN - STRIP)
	return 2.0 * t if first else 4.0 - 2.0 * t


## Água de pé no ponto.
func depth(at: Vector3) -> float:
	var level := level_of(at)
	return maxf(0.0, Map.LEVELS[level] + map.levels[level] - height(at)) if level < 2 else 0.0
