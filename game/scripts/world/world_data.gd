## O relevo, o piso e as estradas do Vale de Alkor, lidos uma vez e iguais para
## malha, colisão, mata, placas e regras do carro. Gerado por tools/build_world.py.
extends RefCounted

enum Surface { ASPHALT, DIRT, SNOW, GRASS, FOREST, WATER, MUD, DRIFT }

const DIR := "res://assets/world/"
const HALF := 2000.0
const STEP := 2.0
const SIDE := 2001
const ROAD_HALF := 3.3
## Raio dos trechos de lama funda e neve alta.
const TRAP_RADIUS := 8.0
const SEA_LEVEL := 0.0
## O mar agora: sobe com a maré de um canal (`tide` em `ponds`).
static var sea_level := SEA_LEVEL

static var layout: Dictionary
static var roads: Array
static var river: PackedVector3Array
static var lake: Dictionary
static var heights: PackedFloat32Array
static var ground: PackedByteArray
## {at: Vector3, kind: Surface, along: Vector3, road: int}
static var traps: Array[Dictionary] = []


static func ready() -> bool:
	if not heights.is_empty():
		return true
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "alkor.json"))
	var baked: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "alkor_baked.json"))
	if not plan is Dictionary or not baked is Dictionary:
		push_error("Mapa do Vale de Alkor ausente. Rode tools/build_world.py.")
		return false
	layout = plan
	lake = baked.lake
	river = _points(baked.river)
	roads = []
	for entry: Dictionary in baked.roads:
		roads.append({"from": entry.from, "to": entry.to, "seconds": entry.seconds,
			"points": _points(entry.points), "surface": entry.surface, "bridge": entry.bridge, "loop": entry.from == entry.to})
	_floors.clear()
	ponds.clear()
	for entry: Dictionary in layout.get("ponds", []):
		var shape := PackedVector2Array()
		var area := Rect2(entry.shape[0][0], entry.shape[0][1], 0, 0)
		for p: Array in entry.shape:
			shape.append(Vector2(p[0], p[1]))
			area = area.expand(Vector2(p[0], p[1]))
		# `surface`: a água desenhada, quando ela termina antes do contorno, na água de um rio.
		var surface := PackedVector2Array()
		for p: Array in entry.get("surface", entry.shape):
			surface.append(Vector2(p[0], p[1]))
		ponds[entry.id] = {"shape": shape, "surface": surface, "area": area, "level": float(entry.level), "tide": entry.get("tide", false)}
	ground = _unpack("alkor_ground.bin", SIDE * SIDE * 4)
	heights = _unpack("alkor_height.bin", SIDE * SIDE * 4).to_float32_array()
	traps.clear()
	for entry: Dictionary in layout.traps:
		var points: PackedVector3Array = roads[int(entry.road)].points
		var i := int(entry.t * (points.size() - 1))
		traps.append({"at": points[i], "along": (points[i + 1] - points[i - 1]).normalized(),
			"kind": Surface.MUD if entry.kind == "mud" else Surface.DRIFT, "road": int(entry.road)})
	return heights.size() == SIDE * SIDE and ground.size() == SIDE * SIDE * 4


static func _points(raw: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Array in raw:
		out.append(Vector3(p[0], p[1], p[2]))
	return out


static func _unpack(file: String, size: int) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(DIR + file).decompress(size, FileAccess.COMPRESSION_DEFLATE)


static func _index(x: float, z: float) -> int:
	return clampi(roundi((z + HALF) / STEP), 0, SIDE - 1) * SIDE + clampi(roundi((x + HALF) / STEP), 0, SIDE - 1)


## Altura do chão, na mesma divisão em triângulos da malha e da colisão.
static func height_at(x: float, z: float) -> float:
	var gx := clampf((x + HALF) / STEP, 0.0, SIDE - 1.001)
	var gz := clampf((z + HALF) / STEP, 0.0, SIDE - 1.001)
	var i := int(gz) * SIDE + int(gx)
	var u := gx - floorf(gx)
	var v := gz - floorf(gz)
	var b := heights[i + 1]
	var c := heights[i + SIDE]
	if u + v <= 1.0:
		var a := heights[i]
		return a + (b - a) * u + (c - a) * v
	var d := heights[i + SIDE + 1]
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


## Aberturas no chão já liberadas, em metros (x, z). Cada caso abre as suas ao montar o
## lugar; até lá o terreno fica inteiro. As medidas são pares: o chão tem 2 m por ponto.
static var holes: Array[Rect2] = []


static func in_hole(x: float, z: float) -> bool:
	for hole in holes:
		if hole.has_point(Vector2(x, z)):
			return true
	return false


static func normal_at(x: float, z: float) -> Vector3:
	return Vector3(height_at(x - 1.0, z) - height_at(x + 1.0, z), 2.0, height_at(x, z - 1.0) - height_at(x, z + 1.0)).normalized()


## Distância ao meio da estrada mais próxima, até 25 m.
static func road_distance(x: float, z: float) -> float:
	return ground[_index(x, z) * 4] * 0.1


static func forest_at(x: float, z: float) -> float:
	return ground[_index(x, z) * 4 + 3] / 255.0


static func snow_at(x: float, z: float) -> float:
	return ground[_index(x, z) * 4 + 2] / 255.0


static func surface_at(x: float, z: float) -> Surface:
	for trap: Dictionary in traps:
		if Vector2(x - trap.at.x, z - trap.at.z).length_squared() < TRAP_RADIUS * TRAP_RADIUS and road_distance(x, z) < ROAD_HALF + 1.0:
			return trap.kind
	var i := _index(x, z) * 4
	if ground[i] < ROAD_HALF * 10.0:
		if ground[i + 2] > 150:
			return Surface.SNOW
		return Surface.ASPHALT if ground[i + 1] < 64 else Surface.DIRT
	if water_level_at(x, z) > height_at(x, z) + 0.1:
		return Surface.WATER
	if ground[i + 2] > 128:
		return Surface.SNOW
	return Surface.FOREST if ground[i + 3] > 110 else Surface.GRASS


## Pisos construídos, por célula de 16 m: [inversa da pose, meia medida em x e z].
static var _floors: Dictionary = {}


static func add_floor(pose: Transform3D, half: Vector2) -> void:
	var reach := half.length()
	var at := pose.origin
	for z in range(floori((at.z - reach) / 16.0), floori((at.z + reach) / 16.0) + 1):
		for x in range(floori((at.x - reach) / 16.0), floori((at.x + reach) / 16.0) + 1):
			var cell := Vector2i(x, z)
			if not _floors.has(cell):
				_floors[cell] = []
			_floors[cell].append([pose.affine_inverse(), half])


static func on_floor(x: float, z: float) -> bool:
	for entry: Array in _floors.get(Vector2i(floori(x / 16.0), floori(z / 16.0)), []):
		var local: Vector3 = entry[0] * Vector3(x, 0, z)
		if absf(local.x) < entry[1].x and absf(local.z) < entry[1].y:
			return true
	return false


## Área dos lugares, onde nada nasce sozinho.
static func cleared(x: float, z: float) -> bool:
	for place: Dictionary in layout.places + layout.reserved:
		if Vector2(x - place.center[0], z - place.center[1]).length() < float(place.radius) * 0.8:
			return true
	for spot: Dictionary in layout.poi:
		if Vector2(x - spot.at[0], z - spot.at[1]).length() < 26.0:
			return true
	return false


## Bacias alagadas: id -> {shape, area, level}. O nível muda por open_world.set_pond.
static var ponds: Dictionary = {}


static func pond_level_at(x: float, z: float) -> float:
	var at := Vector2(x, z)
	for pond: Dictionary in ponds.values():
		if pond.area.has_point(at) and Geometry2D.is_point_in_polygon(at, pond.shape):
			return pond.level
	return -INF


## Nível da água naquele ponto, ou -INF longe de rio, lago e mar.
static func water_level_at(x: float, z: float) -> float:
	var level := maxf(sea_level if x > 900.0 else -INF, pond_level_at(x, z))
	var nearest := 1e9
	var at := -1
	for i in range(0, river.size(), 4):
		var d := Vector2(river[i].x - x, river[i].z - z).length_squared()
		if d < nearest:
			nearest = d
			at = i
	if at >= int(lake.first) and at <= int(lake.last) and nearest < 70.0 * 70.0:
		return maxf(level, lake.level)
	if nearest < 15.0 * 15.0:
		return maxf(level, river[at].y)
	return level


## "vale", "serra", "baixada" ou "litoral" (o clima da B2 lê daqui).
static func region_at(x: float, z: float) -> String:
	if ground[_index(x, z) * 4 + 2] > 100:
		return "serra"
	if x > 1050.0 and z > -300.0:
		return "litoral"
	if z > 1050.0 or (x > 500.0 and z < 0.0):
		return "baixada"
	return "vale"


## O ponto de estrada mais próximo: {at, along, road, index, bridge}.
static func nearest_road(point: Vector3) -> Dictionary:
	var best := {}
	var nearest := INF
	for r in range(roads.size()):
		var points: PackedVector3Array = roads[r].points
		for i in range(0, points.size(), 2):
			var d := Vector2(points[i].x - point.x, points[i].z - point.z).length_squared()
			if d < nearest:
				nearest = d
				best = {"road": r, "index": i}
	var line: PackedVector3Array = roads[best.road].points
	best.at = line[best.index]
	best.along = (line[mini(best.index + 1, line.size() - 1)] - line[maxi(best.index - 1, 0)]).normalized()
	best.bridge = (roads[best.road].bridge as String)[best.index] == "1"
	best.distance = sqrt(nearest)
	return best
