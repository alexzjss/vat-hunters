## A mina como a criatura a conhece (stage_props.gd, da B4). Aquele palco é plano, e a mina passa
## por baixo da encosta: por isso ela fica no mesmo plano, afastada UNDER metros em X, e as duas
## bocas ligam os lados. Fora daqui as posições são do mundo; to_stage() e to_world() traduzem.
extends "res://scripts/ai/stage_props.gd"

const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")
const World := preload("res://scripts/world/world_data.gd")

const UNDER := 400.0
const GRID := 17.0
const EDGE := 128.0
const LINK := 26.0
## Copa em que ele anda, acima do chão.
const CANOPY := 8.5
const FLAME_REACH := 4.5

var map: Map
var tunnels: Tunnels
## [lado de fora, lado de dentro] de cada passagem.
var gates: Array = []
## Pés dos pinheiros, no plano do palco.
var trees: Array[Vector3] = []
## Fogo aceso agora: {at, left, reach}.
var flames: Array[Dictionary] = []
var pantry := Vector3.ZERO
var nora_spot := Vector3.ZERO
var lair_id := ""


func build(of: Map, chamber: String) -> void:
	map = of
	tunnels = of.tunnels
	lair_id = chamber
	gates = [[mine(0, 4.4) - Vector3(UNDER, 0, 0), mine(0, 5.6)], [mine(26, 4.4) - Vector3(UNDER, 0, 0), mine(26, 5.6)]]
	for tree in map._trees:
		trees.append(_flat3(tree.origin))
	_buildings()
	_mine_walls()
	var r: Array = Tunnels.ROOMS[chamber]
	var x: float = (r[0] + r[1]) * 0.5
	var d: float = (r[2] + r[3]) * 0.5
	lair = mine(x, d)
	pantry = mine(x - 1.6, d - 4.0)
	nora_spot = mine(x + 0.4, d - 4.6)
	body_spots = [pantry]
	memory_start = pantry
	hides = [
		{"at": _inside("alojamento", 5.2, 2.7), "front": _inside("alojamento", 4.2, 2.0)}, {"at": _inside("chefe", -3.4, 2.3), "front": _inside("chefe", -2.4, 1.6)},
		{"at": mine(2.5, 44.0), "front": mine(1.2, 44.0)}, {"at": mine(-26.0, 84.5), "front": mine(-26.0, 83.2)},
	]
	guarded = []
	_points()


## Ponto da mina: x a partir da boca, d metros para dentro.
func mine(x: float, d: float) -> Vector3:
	return Vector3(UNDER + x, 0, -Map.MOUTH.y - d)


## Quantos metros para dentro da boca.
static func depth(at: Vector3) -> float:
	return -at.z - Map.MOUTH.y


static func below(at: Vector3) -> bool:
	return at.x > UNDER * 0.5


## Está na galeria da armadilha, entre a rampa e a câmara.
static func in_gallery(at: Vector3) -> bool:
	return below(at) and absf(at.x - UNDER) < 3.2 and depth(at) > 16.0 and depth(at) < 57.0


func _flat3(world: Vector3) -> Vector3:
	var p := world - map.global_position
	return Vector3(p.x, 0, p.z)


func _inside(id: String, x: float, z: float) -> Vector3:
	return _flat3(map.at(id, x, 0, z))


func _buildings() -> void:
	for id: String in map.places:
		var place: Dictionary = map.places[id]
		var middle := _flat3((place.pose as Transform3D).origin)
		var half := Vector2(place.size.x, place.size.z) * 0.5
		rooms.append({"name": id, "rect": Rect2(middle.x - half.x, middle.z - half.y, half.x * 2.0, half.y * 2.0), "corners": []})
		var a := Vector2(middle.x - half.x, middle.z - half.y)
		var b := Vector2(middle.x + half.x, middle.z + half.y)
		# De noite o refeitório está trancado: para a criatura, é um bloco.
		var open: bool = is_finite(place.door) and id != "refeitorio"
		var gap: Array[float] = []
		if open:
			gap.append(float(place.door) + half.x)
		var none: Array[float] = []
		add_wall(a, Vector2(b.x, a.y), gap if place.way < 0.0 else none)
		add_wall(Vector2(a.x, b.y), b, gap if place.way > 0.0 else none)
		add_wall(a, Vector2(a.x, b.y))
		add_wall(Vector2(b.x, a.y), b)


func _mine_walls() -> void:
	var put := func(p: Vector2, q: Vector2) -> void:
		var one := mine(p.x, p.y)
		var two := mine(q.x, q.y)
		walls.append([Vector2(one.x, one.z), Vector2(two.x, two.z)])
	for edge: Array in tunnels.edges:
		put.call(edge[0], edge[1])
	for r: Array in Tunnels.RAMPS.values():
		for x: float in [r[0], r[1]]:
			put.call(Vector2(x, maxf(r[2], 4.0)), Vector2(x, r[3]))
	# O desabamento, com a fresta no meio.
	put.call(Vector2(-3, 55), Vector2(-0.95, 55))
	put.call(Vector2(0.95, 55), Vector2(3, 55))
	for id: String in Tunnels.ROOMS:
		var r: Array = Tunnels.ROOMS[id]
		var corner := mine(r[0], r[3])
		rooms.append({"name": id, "rect": Rect2(corner.x, corner.z, r[1] - r[0], r[3] - r[2]), "corners": []})


func _points() -> void:
	var points: Array[Vector3] = []
	for gate: Array in gates:
		points.append_array([gate[0], gate[1]] as Array[Vector3])
	for id: String in map.places:
		var place: Dictionary = map.places[id]
		if not is_finite(place.door):
			continue
		var half: float = place.size.z * 0.5
		points.append(_inside(id, place.door, place.way * (half + 1.6)))
		if id != "refeitorio":
			points.append(_inside(id, place.door, place.way * (half - 1.4)))
			points.append(_inside(id, 0.0, 0.0))
	for id: String in map.places:
		var place: Dictionary = map.places[id]
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			points.append(_inside(id, corner.x * (place.size.x * 0.5 + 1.8), corner.y * (place.size.z * 0.5 + 1.8)))
	var steps := int(EDGE / GRID)
	for z in range(-steps, steps + 1):
		for x in range(-steps, steps + 1):
			var spot := Vector3(x * GRID, 0, z * GRID)
			if spot.length() < EDGE and room_of(spot) < 0 and spot.distance_to(gates[0][0]) > 5.0 and spot.distance_to(gates[1][0]) > 5.0:
				points.append(spot)
	for at: Array in [[0, 12], [0, 20], [0, 28], [0, 36], [0, 39], [0, 47], [0, 53], [0, 55], [0, 57.4], [0, 61.5], [4.5, 60], [-4.5, 63], [0, 66], [0, 70], [0, 75], [0, 83],
			[-10, 83], [-20, 83], [-30, 83], [-38, 83], [-42.5, 83], [-47, 79], [-51.5, 83], [-44, 87.5], [10, 83], [20, 83], [30, 83], [38, 83], [42.5, 83], [47, 79], [51.5, 83], [47, 87.5],
			[0, 90], [0, 97], [-4.5, 98], [4.5, 98], [0, 102], [9, 39], [18, 39], [26, 39], [26, 30], [26, 20], [26, 12]]:
		points.append(mine(at[0], at[1]))
	link(points, LINK)
	# As duas bocas: um ponto de fora e um de dentro.
	graph.connect_points(0, 1)
	graph.connect_points(2, 3)


func clear(from: Vector3, to: Vector3, through_doors := false, through_glass := false) -> bool:
	return below(from) == below(to) and super(from, to, through_doors, through_glass)


func room_name(at: Vector3) -> String:
	var room := room_of(at)
	return rooms[room].name if room >= 0 else ""


## Um passo de `at` até `to`; quem chega a uma boca sai do outro lado.
func step(at: Vector3, to: Vector3, length: float) -> Vector3:
	if below(at) == below(to):
		return at.move_toward(to, length)
	var here := 1 if below(at) else 0
	var gate: Array = gates[0]
	if at.distance_to(gates[1][here]) < at.distance_to(gate[here]):
		gate = gates[1]
	if at.distance_to(gate[here]) < 0.6:
		return gate[1 - here]
	return at.move_toward(gate[here], length)


func tick(delta: float) -> void:
	super(delta)
	for flame in flames:
		flame.left -= delta
	flames = flames.filter(func(flame: Dictionary) -> bool: return flame.left > 0.0)


## Fogo que protege um ponto, ou {}.
func flame_at(at: Vector3) -> Dictionary:
	for flame in flames:
		if at.distance_to(flame.at) < float(flame.reach) and below(at) == below(flame.at):
			return flame
	return {}


## Pinheiro sorteado entre os que servem, ou INF.
func tree_where(rng: RandomNumberGenerator, test: Callable) -> Vector3:
	var fits := trees.filter(test)
	return Vector3.INF if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]


# --- mundo ---

func to_stage(world: Vector3) -> Vector3:
	var p := _flat3(world)
	return p + Vector3(UNDER, 0, 0) if not tunnels.room_at(world).is_empty() else p


func to_world(at: Vector3) -> Vector3:
	return map.global_position * Vector3(1, 0, 1) + Vector3(at.x - (UNDER if below(at) else 0.0), height(at), at.z)


## Altura do chão no mundo.
func height(at: Vector3) -> float:
	if below(at):
		var x := at.x - UNDER
		var d := depth(at)
		for r: Array in Tunnels.RAMPS.values():
			if x >= r[0] and x <= r[1] and d >= r[2] and d <= r[3]:
				return tunnels.global_position.y + lerpf(r[4], r[5], (d - r[2]) / (r[3] - r[2]))
		return tunnels.global_position.y - Tunnels.DEEP
	for id: String in map.places:
		var place: Dictionary = map.places[id]
		var local := (place.pose as Transform3D).affine_inverse() * (map.global_position * Vector3(1, 0, 1) + Vector3(at.x, 0, at.z))
		if absf(local.x) < place.size.x * 0.5 and absf(local.z) < place.size.z * 0.5:
			return (place.pose as Transform3D).origin.y + place.floor
	return World.height_at(map.global_position.x + at.x, map.global_position.z + at.z)
