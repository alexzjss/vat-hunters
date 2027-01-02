## As contas do circuito de Remanso Fundo. O chão, a água e a ponte são da B1 (docs/secoes/B1_MUNDO_E_MAVERICK.md);
## aqui só se lê. O centro das medidas é o da planta aprovada, e não o do círculo do lugar.
extends RefCounted

const World := preload("res://scripts/world/world_data.gd")

const PLACE := "case_05_mulher_de_branco"
const CENTER := Vector2(-1250, 1420)
## Metros a partir do centro; x para leste, y para o norte. Iguais aos de tools/remanso_planta.py.
const CURVE := Vector2(-128, 88)
const GATE := Vector2(-142, -20)
const TOWN := Vector2(130, 20)
const BRIDGE := Vector2(110, -116)
const MILL := Vector2(147, -73)
const HOUSE := Vector2(-173, -20)
## Por onde ela leva o carro à água, antes do parapeito da ponte: no sentido da planta e no
## contrário. Nada nasce nessas duas faixas.
const PLUNGE: Dictionary = {1.0: [Vector2(125, -72), Vector2(115, -82), Vector2(104, -93), Vector2(93, -104), Vector2(80, -113)],
	-1.0: [Vector2(58, -149), Vector2(70, -142), Vector2(79, -131), Vector2(84, -121), Vector2(86, -112)]}

## O traçado, a cada 4 m, no sentido da planta: cidade, ponte, casarão, curva.
static var path := PackedVector3Array()
static var length := 0.0


static func world_point(at: Vector2) -> Vector2:
	return CENTER + Vector2(at.x, -at.y)


static func ready() -> bool:
	if not World.ready():
		return false
	if path.is_empty():
		for road: Dictionary in World.roads:
			if road.loop and road.from == PLACE:
				path = road.points
		for i in range(path.size() - 1):
			length += path[i].distance_to(path[i + 1])
	return not path.is_empty()


static func _cells(at: Vector2, reach: float, each: Callable) -> void:
	for z in range(ceili((at.y - reach + World.HALF) / World.STEP), floori((at.y + reach + World.HALF) / World.STEP) + 1):
		for x in range(ceili((at.x - reach + World.HALF) / World.STEP), floori((at.x + reach + World.HALF) / World.STEP) + 1):
			each.call(z * World.SIDE + x, Vector2(x, z) * World.STEP - Vector2(World.HALF, World.HALF))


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
