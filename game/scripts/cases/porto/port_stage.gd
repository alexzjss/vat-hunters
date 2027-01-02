## Porto Amaro como a criatura e os moradores armados a conhecem (stage_props.gd, da B4): paredes,
## portas e pontos de passagem, no plano da planta (x leste, z sul, a partir do centro do caso).
## O canal separa as duas metades; a ligação é a passarela. Fora daqui as posições são do mundo.
extends "res://scripts/ai/stage_props.gd"

const Map := preload("res://scripts/cases/porto/port_map.gd")
const World := preload("res://scripts/world/world_data.gd")

const GRID := 11.0
const LINK := 13.0
const BRIDGE := -56.0

var map: Map
var lair_id := ""
## Onde cada preso fica sentado, na sala do fundo.
var seats: Array[Vector3] = []
var jail := Vector3.ZERO
var jail_out := Vector3.ZERO


func build(of: Map, chamber: String) -> void:
	map = of
	lair_id = chamber
	for id: String in Map.BUILDINGS:
		_house(id)
	_partitions()
	var size: Vector3 = Map.BUILDINGS[chamber][3]
	var back := -size.z * 0.5
	lair = inside(chamber, 0.0, back + 4.6)
	for i in range(5):
		seats.append(inside(chamber, -1.9 + i * 1.0, back + 7.4))
	body_spots = [inside(chamber, 3.0, back + 3.2)]
	memory_start = body_spots[0]
	jail = inside("delegacia", -4.4, -3.6)
	# Pela janela do banheiro, nos fundos.
	jail_out = inside("delegacia", -4.4, -7.4)
	hides = [
		{"at": inside("lanchonete", 3.2, -4.9), "front": inside("lanchonete", 3.2, -2.5)}, {"at": inside("jonas", -5.6, 4.0), "front": inside("jonas", -4.3, 3.4)},
		{"at": inside("galpao", 4.6, 5.8), "front": inside("galpao", 3.4, 5.0)}, {"at": inside("icehouse", -7.9, 11.6), "front": inside("icehouse", -6.6, 10.8)},
		{"at": inside("cinema", 7.4, 10.8), "front": inside("cinema", 5.4, 10.4)},
	]
	guarded = []
	_points()


func flat3(world: Vector3) -> Vector3:
	var p := world - map.global_position
	return Vector3(p.x, 0, p.z)


func inside(id: String, x: float, z: float) -> Vector3:
	return flat3(map.at(id, x, 0, z))


func to_stage(world: Vector3) -> Vector3:
	return flat3(world)


## A altura é a do piso, da passarela ou do chão.
func to_world(at: Vector3) -> Vector3:
	var g := map.global_position
	var spot := Vector3(g.x + at.x, 0, g.z + at.z)
	spot.y = World.height_at(spot.x, spot.z)
	# O calçamento das duas ruas fica um palmo acima da terra (port_dressing.gd).
	for street: Array in [[-50.0, -78.0, 66.0, 3.5], [62.5, -88.0, 44.0, 3.0]]:
		var off: float = absf(at.x - float(street[0])) / float(street[3])
		if off < 1.0 and at.z > float(street[1]) and at.z < float(street[2]):
			spot.y += 0.045 + 0.04 * (1.0 - off * off)
	var half := map.channel(at.z)
	if absf(at.z - BRIDGE) < 1.2 and absf(at.x - half) < 13.0:
		spot.y = map.bridge_height(at.x)
		return spot
	for id: String in map.places:
		if (_rects[id] as Rect2).has_point(Vector2(at.x, at.z)):
			spot.y = map.at(id, 0, 0.02, 0).y
	return spot


var _rects: Dictionary = {}


## De que lado do canal: 0 praça, 1 porto.
func bank(at: Vector3) -> int:
	return 1 if at.x > map.channel(at.z) else 0


func room_name(at: Vector3) -> String:
	var room := room_of(at)
	return rooms[room].name if room >= 0 else ""


## Está na sala do fundo do covil.
func in_lair(at: Vector3) -> bool:
	var p: Vector3 = (map.places[lair_id].pose as Transform3D).affine_inverse() * (at + map.global_position)
	var size: Vector3 = map.places[lair_id].real
	return absf(p.x) < size.x * 0.5 and p.z < -size.z * 0.5 + Map.BACK and p.z > -size.z * 0.5


func _segment(id: String, from: Vector2, to: Vector2, gaps: Array[float] = []) -> void:
	var a := inside(id, from.x, from.y)
	var b := inside(id, to.x, to.y)
	# Os vãos vêm no molde, contados de `from`.
	var real: Array[float] = []
	for gap in gaps:
		var p := from + (to - from).normalized() * gap
		real.append(a.distance_to(inside(id, p.x, p.y)))
	add_wall(Vector2(a.x, a.z), Vector2(b.x, b.z), real)


func _house(id: String) -> void:
	var entry: Array = Map.BUILDINGS[id]
	var size: Vector3 = entry[3]
	var w := size.x * 0.5
	var d := size.z * 0.5
	var a := inside(id, -w, -d)
	var b := inside(id, w, d)
	var rect := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z))
	_rects[id] = rect
	if entry[5]:
		var corners: Array[Vector3] = []
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			corners.append(inside(id, corner.x * (w - 1.2), corner.y * (d - 1.2)))
		rooms.append({"name": id, "rect": rect, "corners": corners})
		for side: float in [-1.0, 1.0]:
			windows.append({"inside": inside(id, side * size.x * 0.3, d - 0.75), "outside": inside(id, side * size.x * 0.3, d + 0.9)})
	var gap: Array[float] = []
	if entry[5]:
		gap.append(w)
	_segment(id, Vector2(-w, d), Vector2(w, d), gap)
	_segment(id, Vector2(-w, -d), Vector2(w, -d))
	_segment(id, Vector2(-w, -d), Vector2(-w, d))
	_segment(id, Vector2(w, -d), Vector2(w, d))


func _partitions() -> void:
	for id: String in Map.LAIRS:
		var size: Vector3 = Map.BUILDINGS[id][3]
		var z := -size.z * 0.5 + Map.BACK
		_segment(id, Vector2(-size.x * 0.5, z), Vector2(size.x * 0.5, z), [size.x * 0.78] as Array[float])
	_segment("cinema", Vector2(-8.5, 7.0), Vector2(8.5, 7.0), [4.9] as Array[float])
	_segment("nico", Vector2(-1.0, -4.5), Vector2(-1.0, 4.5), [5.9] as Array[float])
	_segment("delegacia", Vector2(-2.6, -5.5), Vector2(-2.6, -1.5))
	_segment("delegacia", Vector2(-6.5, -1.5), Vector2(-2.6, -1.5))
	_segment("studio", Vector2(-2.0, 0.1), Vector2(-2.0, 5.1), [1.3] as Array[float])


func _points() -> void:
	var points: Array[Vector3] = []
	for id: String in Map.BUILDINGS:
		var size: Vector3 = Map.BUILDINGS[id][3]
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			points.append(inside(id, corner.x * (size.x * 0.5 + 1.6), corner.y * (size.z * 0.5 + 1.6)))
		points.append(inside(id, 0, size.z * 0.5 + 1.8))
		if Map.BUILDINGS[id][5]:
			points.append(inside(id, 0, size.z * 0.5 - 1.3))
			points.append(inside(id, 0, size.z * 0.18))
	for id: String in Map.LAIRS:
		var size: Vector3 = Map.BUILDINGS[id][3]
		var z := -size.z * 0.5 + Map.BACK
		points.append_array([inside(id, size.x * 0.28, z + 1.2), inside(id, size.x * 0.28, z - 1.2), inside(id, 0, z - 4.0)] as Array[Vector3])
	points.append_array([inside("cinema", -3.6, 8.4), inside("cinema", -3.6, 6.3), inside("cinema", -0.6, 6.3), inside("cinema", -0.6, -1.9), inside("cinema", 4.76, -1.9),
		inside("nico", 0.2, 1.4), inside("nico", -2.2, 1.4), inside("nico", -3.6, -2.6), inside("lanchonete", 4.0, -1.5), inside("lanchonete", 2.0, -3.6),
		inside("farmacia", 4.4, -0.8), inside("farmacia", 2.0, -2.6), inside("delegacia", 3.0, -2.6)] as Array[Vector3])
	# A passarela é o único caminho entre as margens.
	for x: float in [6.0, 14.0, 20.0, 27.0, 34.0, 39.0]:
		points.append(Vector3(x, 0, BRIDGE))
	var z := -100.0
	while z < 92.0:
		var x := -96.0
		while x < 102.0:
			var spot := Vector3(x, 0, z)
			var off := absf(x - map.channel(z))
			if off > 11.5 and not _rects.values().any(func(rect: Rect2) -> bool: return rect.grow(1.2).has_point(Vector2(x, z))):
				points.append(spot)
			x += GRID
		z += GRID
	link(points, LINK)


## Como na base, mas sem atravessar a água, a não ser pela passarela.
func link(points: Array[Vector3], reach := 13.0) -> void:
	for i in range(points.size()):
		graph.add_point(i, points[i])
		for j in range(i):
			if points[i].distance_to(points[j]) < reach and (bank(points[i]) == bank(points[j]) or _on_bridge(points[i]) and _on_bridge(points[j])) \
					and clear(points[i], points[j], true):
				graph.connect_points(i, j)


func _on_bridge(at: Vector3) -> bool:
	return absf(at.z - BRIDGE) < 0.6


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if bank(from) != bank(to) and not (_on_bridge(from) and _on_bridge(to)):
		var first := _nearest(from)
		var last := _nearest(to)
		if first < 0 or last < 0:
			return PackedVector3Array([from])
		var steps := graph.get_point_path(first, last)
		steps.append(to)
		return steps
	return super(from, to)


func _nearest(at: Vector3) -> int:
	var best := -1
	var gap := INF
	for id in graph.get_point_ids():
		var spot := graph.get_point_position(id)
		var distance := spot.distance_to(at)
		if distance < gap and bank(spot) == bank(at) and clear(at, spot, true):
			best = id
			gap = distance
	return best


## Ponto de passagem que satisfaz `test`, sorteado; INF se nenhum.
func spot_where(rng: RandomNumberGenerator, test: Callable) -> Vector3:
	var fits: Array[Vector3] = []
	for id in graph.get_point_ids():
		var spot := graph.get_point_position(id)
		if test.call(spot):
			fits.append(spot)
	return Vector3.INF if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]
