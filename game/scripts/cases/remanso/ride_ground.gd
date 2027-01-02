## PROVA DA ESTRADA (C5). O circuito de Remanso Fundo escrito por cima do mapa já lido,
## só na memória deste processo: o `alkor.json` e os arquivos gerados não mudam. Aprovada a
## prova, as mesmas medidas viram um pedido à B1 e este arquivo sai.
extends RefCounted

const World := preload("res://scripts/world/world_data.gd")

const PLACE := "case_05_mulher_de_branco"
const CENTER := Vector2(-1250, 1420)
## Metros a partir do centro; x para leste, y para o norte. Iguais aos de tools/remanso_planta.py.
const LOOP: Array[Vector2] = [Vector2(116, 82), Vector2(133, 42), Vector2(126, -5), Vector2(133, -52), Vector2(117, -95), Vector2(106, -132),
	Vector2(62, -150), Vector2(12, -138), Vector2(-38, -147), Vector2(-92, -124), Vector2(-128, -88), Vector2(-143, -46), Vector2(-140, 2),
	Vector2(-150, 44), Vector2(-128, 88), Vector2(-92, 116), Vector2(-48, 110), Vector2(-8, 126), Vector2(44, 118), Vector2(84, 110)]
## O dente em x 157 a 164 é a calha da roda d'água da serraria.
const COVE: Array[Vector2] = [Vector2(172, -96), Vector2(164, -97), Vector2(164, -87), Vector2(157, -87), Vector2(157, -98), Vector2(140, -100), Vector2(112, -104), Vector2(84, -98), Vector2(58, -96), Vector2(38, -106),
	Vector2(40, -122), Vector2(64, -130), Vector2(92, -127), Vector2(114, -126), Vector2(142, -124), Vector2(176, -126)]
const CURVE := Vector2(-128, 88)
const GATE := Vector2(-142, -20)
const TOWN := Vector2(130, 20)
const BRIDGE := Vector2(110, -116)
const MILL := Vector2(147, -73)
const HOUSE := Vector2(-173, -20)
const DECK := 3.4
## Por onde ela leva o carro à água, antes do parapeito da ponte: no sentido da planta e no
## contrário. Nada nasce nessas duas faixas.
const PLUNGE: Dictionary = {1.0: [Vector2(125, -72), Vector2(115, -82), Vector2(104, -93), Vector2(93, -104), Vector2(80, -113)],
	-1.0: [Vector2(58, -149), Vector2(70, -142), Vector2(79, -131), Vector2(84, -121), Vector2(86, -112)]}

## O traçado, a cada 4 m mais ou menos, no sentido da planta: cidade, ponte, casarão, curva.
static var path := PackedVector3Array()
static var length := 0.0
static var road := -1


static func world_point(at: Vector2) -> Vector2:
	return CENTER + Vector2(at.x, -at.y)


static func ready() -> bool:
	if not World.ready():
		return false
	if road >= 0:
		return true
	_trace()
	_flatten()
	_dig()
	_pave()
	return true


static func _trace() -> void:
	var fine := PackedVector2Array()
	for i in range(LOOP.size()):
		for k in range(24):
			fine.append(world_point(LOOP[i].cubic_interpolate(LOOP[(i + 1) % LOOP.size()], LOOP[i - 1], LOOP[(i + 2) % LOOP.size()], k / 24.0)))
	fine.append(fine[0])
	var flat := PackedVector2Array()
	length = 0.0
	for i in range(fine.size() - 1):
		length += fine[i].distance_to(fine[i + 1])
	var count := roundi(length / 4.0)
	var gap := length / count
	var left := 0.0
	for i in range(fine.size() - 1):
		var piece := fine[i].distance_to(fine[i + 1])
		while left < piece:
			flat.append(fine[i].lerp(fine[i + 1], left / piece))
			left += gap
		left -= piece
	if flat.size() > count:
		flat.resize(count)
	flat.append(flat[0])
	# A altura segue o chão de hoje, alisada.
	var rise := PackedFloat32Array()
	for p in flat:
		rise.append(maxf(DECK, World.height_at(p.x, p.y)))
	for turn in range(12):
		var old := rise.duplicate()
		for i in range(count):
			rise[i] = (old[(i - 1 + count) % count] + old[i] * 2.0 + old[(i + 1) % count]) / 4.0
		rise[count] = rise[0]
	path.clear()
	for i in range(flat.size()):
		path.append(Vector3(flat[i].x, rise[i], flat[i].y))


static func _cells(at: Vector2, reach: float, each: Callable) -> void:
	for z in range(ceili((at.y - reach + World.HALF) / World.STEP), floori((at.y + reach + World.HALF) / World.STEP) + 1):
		for x in range(ceili((at.x - reach + World.HALF) / World.STEP), floori((at.x + reach + World.HALF) / World.STEP) + 1):
			each.call(z * World.SIDE + x, Vector2(x, z) * World.STEP - Vector2(World.HALF, World.HALF))


static func _flatten() -> void:
	var near := {}
	for i in range(path.size() - 1):
		var a := Vector2(path[i].x, path[i].z)
		var b := Vector2(path[i + 1].x, path[i + 1].z)
		_cells((a + b) * 0.5, 30.0, func(cell: int, p: Vector2) -> void:
			var foot := Geometry2D.get_closest_point_to_segment(p, a, b)
			var far := foot.distance_to(p)
			if far < 26.0 and (not near.has(cell) or far < near[cell].x):
				near[cell] = Vector2(far, lerpf(path[i].y, path[i + 1].y, a.distance_to(foot) / maxf(0.01, a.distance_to(b)))))
	# Uma faixa de mata acompanha a pista; o resto fica limpo, que de noite não se vê.
	for z in range(-210, 211, 2):
		for x in range(-210, 211, 2):
			var cell := roundi((CENTER.y + z + World.HALF) / World.STEP) * World.SIDE + roundi((CENTER.x + x + World.HALF) / World.STEP)
			World.ground[cell * 4 + 3] = 0
	for cell: int in near:
		var far: float = near[cell].x
		World.heights[cell] = lerpf(near[cell].y, World.heights[cell], smoothstep(5.5, 17.0, far))
		if far * 10.0 < World.ground[cell * 4]:
			World.ground[cell * 4] = int(far * 10.0)
			World.ground[cell * 4 + 1] = 128
			World.ground[cell * 4 + 2] = 0
		var at := Vector2(float(cell % World.SIDE) * World.STEP - World.HALF - CENTER.x, CENTER.y - (float(cell / World.SIDE) * World.STEP - World.HALF))
		if far > 8.0 and at.distance_to(Vector2(20, 20)) > 62.0 and at.distance_to(HOUSE) > 24.0 and at.distance_to(MILL) > 22.0:
			World.ground[cell * 4 + 3] = 120


## O braço de água parada, ligado ao rio.
static func _dig() -> void:
	var shape := PackedVector2Array()
	for p in COVE:
		shape.append(world_point(p))
	var area := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		area = area.expand(p)
	var level := 0.0
	var nearest := INF
	for p in World.river:
		var far := Vector2(p.x, p.z).distance_to(shape[0])
		if far < nearest:
			nearest = far
			level = p.y - 0.15
	_cells(area.get_center(), area.size.length() * 0.5 + 8.0, func(cell: int, p: Vector2) -> void:
		var inside := Geometry2D.is_point_in_polygon(p, shape)
		var far := INF
		for i in range(shape.size()):
			far = minf(far, Geometry2D.get_closest_point_to_segment(p, shape[i], shape[(i + 1) % shape.size()]).distance_to(p))
		if inside:
			World.heights[cell] = minf(World.heights[cell], lerpf(level + 0.4, level - 2.4, clampf(far / 5.0, 0.0, 1.0)))
			World.ground[cell * 4 + 3] = 0
		elif far < 5.0:
			World.heights[cell] = minf(World.heights[cell], lerpf(level + 0.5, World.heights[cell], far / 5.0)))
	for way: float in PLUNGE:
		for p: Vector2 in PLUNGE[way]:
			_cells(world_point(p), 11.0, func(cell: int, _p: Vector2) -> void: World.ground[cell * 4 + 3] = 0)
	World.ponds["remanso"] = {"shape": shape, "area": area, "level": level, "tide": false}
	var listed: Array = World.layout.get("ponds", [])
	listed.append({"id": "remanso", "level": level})
	World.layout["ponds"] = listed


static func _pave() -> void:
	var over := ""
	var kinds := ""
	for p in path:
		kinds += "d"
		over += "1" if World.height_at(p.x, p.z) < p.y - 0.7 else "0"
	road = World.roads.size()
	World.roads.append({"from": PLACE, "to": PLACE, "seconds": 109, "points": path, "surface": kinds, "bridge": over})
	for place: Dictionary in World.layout.places:
		if place.id == PLACE:
			# A mata do circuito cresce; só a cidade fica limpa.
			place.radius = 60.0


## Metros desde o começo do traçado, e a distância até ele: Vector2(metros, distância).
static func along(at: Vector3) -> Vector2:
	var best := Vector2(0, INF)
	var step := length / (path.size() - 1)
	var p := Vector2(at.x, at.z)
	for i in range(path.size() - 1):
		var a := Vector2(path[i].x, path[i].z)
		var foot := Geometry2D.get_closest_point_to_segment(p, a, Vector2(path[i + 1].x, path[i + 1].z))
		var far := foot.distance_to(p)
		if far < best.y:
			best = Vector2(i * step + a.distance_to(foot), far)
	return best


## Um ponto do circuito, a `metres` do começo, com -Z no sentido da planta.
static func pose(metres: float) -> Transform3D:
	var step := length / (path.size() - 1)
	var t := fposmod(metres, length) / step
	var i := mini(int(t), path.size() - 2)
	return Transform3D(Basis.looking_at(((path[i + 1] - path[i]) * Vector3(1, 0, 1)).normalized()), path[i].lerp(path[i + 1], t - i))


static func mark(at: Vector2) -> float:
	var p := world_point(at)
	return along(Vector3(p.x, 0, p.y)).x


static func ground_at(at: Vector2, lift := 0.0) -> Vector3:
	var p := world_point(at)
	return Vector3(p.x, World.height_at(p.x, p.y) + lift, p.y)
