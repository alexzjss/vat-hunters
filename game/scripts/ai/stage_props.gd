## O que a criatura conhece e pode usar num lugar: paredes, portas, luzes, móveis,
## esconderijos e o que é dela. A cena registra; aqui só há dados e geometria, para
## a noite inteira poder ser simulada sem física. Quem desenha escuta "changed".
extends RefCounted

signal changed(kind: StringName, index: int)

const DOOR_WIDTH := 1.1
const WINDOW_WIDTH := 1.0

## {id, rect: Rect2, corners: [Vector3]}
var rooms: Array[Dictionary] = []
## Paredes já sem os vãos: [Vector2, Vector2]
var walls: Array = []
## {at, along: Vector2, open, held, name}
var doors: Array[Dictionary] = []
## {at, on}
var lights: Array[Dictionary] = []
## {at, home}
var furniture: Array[Dictionary] = []
## {at, face}
var chairs: Array[Dictionary] = []
## {inside, outside}
var windows: Array[Dictionary] = []
## {at, front}
var hides: Array[Dictionary] = []
## Objetos dela: {at, home, holder}. "holder" é o id de quem carrega, ou 0.
var own: Array[Dictionary] = []
## Coisas da dupla largadas por aí: {at, item, essential, stolen}
var loose: Array[Dictionary] = []
## Trechos do crime que só se veem na lembrança: {at, clip, face}
var echoes: Array[Dictionary] = []
var guarded: Array[int] = []
## Onde o corpo de quem foi capturado pode ficar; vazio, qualquer canto longe serve.
var body_spots: Array[Vector3] = []
## Onde o preso começa a lembrança; INF, onde foi pego.
var memory_start := Vector3.INF
var lair := Vector3.ZERO
var graph := AStar3D.new()


func add_wall(from: Vector2, to: Vector2, gaps: Array[float] = []) -> void:
	var way := (to - from).normalized()
	var at := from
	for gap in gaps:
		walls.append([at, from + way * (gap - DOOR_WIDTH / 2)])
		at = from + way * (gap + DOOR_WIDTH / 2)
	walls.append([at, to])


func add_door(name: String, at: Vector3, along: Vector2, open := false) -> int:
	doors.append({"at": at, "along": along, "open": open, "held": 0.0, "name": name})
	return doors.size() - 1


func tick(delta: float) -> void:
	for i in range(doors.size()):
		if doors[i].held > 0.0:
			doors[i].held -= delta
			if doors[i].held <= 0.0:
				changed.emit(&"door", i)


func set_door(index: int, open: bool, held := 0.0) -> void:
	doors[index].open = open
	doors[index].held = 0.0 if open else held
	changed.emit(&"door", index)


## Segurar uma porta só vale se quem está dentro tiver outra saída.
func may_hold(index: int, from: Vector3) -> bool:
	var room := room_of(from)
	if room < 0:
		return true
	var exits := 0
	for i in range(doors.size()):
		if i != index and doors[i].held <= 0.0 and _touches(room, i):
			exits += 1
	return exits > 0


func _touches(room: int, door: int) -> bool:
	return (rooms[room].rect as Rect2).grow(0.3).has_point(flat(doors[door].at))


func set_light(index: int, on: bool) -> void:
	lights[index].on = on
	changed.emit(&"light", index)


func room_of(at: Vector3) -> int:
	for i in range(rooms.size()):
		if (rooms[i].rect as Rect2).has_point(flat(at)):
			return i
	return -1


## Linha livre no plano, contando paredes e, se pedido, portas fechadas.
## "through_glass" vale para olhar por uma janela, nunca para passar ou golpear.
func clear(from: Vector3, to: Vector3, through_doors := false, through_glass := false) -> bool:
	var a := flat(from)
	var b := flat(to)
	for wall: Array in walls:
		var hit: Variant = Geometry2D.segment_intersects_segment(a, b, wall[0], wall[1])
		if hit != null and not (through_glass and _on_glass(hit)):
			return false
	if not through_doors:
		for door in doors:
			if not door.open and _crosses(door, a, b):
				return false
	return true


func _on_glass(at: Vector2) -> bool:
	return windows.any(func(window: Dictionary) -> bool:
		return at.distance_to(flat((window.inside + window.outside) / 2.0)) < WINDOW_WIDTH / 2 + 0.2)


func _crosses(door: Dictionary, a: Vector2, b: Vector2) -> bool:
	var half: Vector2 = door.along * DOOR_WIDTH / 2
	var at := flat(door.at)
	return Geometry2D.segment_intersects_segment(a, b, at - half, at + half) != null


## Porta que um passo atravessa, ou -1.
func door_between(from: Vector3, to: Vector3) -> int:
	for i in range(doors.size()):
		if _crosses(doors[i], flat(from), flat(to)):
			return i
	return -1


## Liga os pontos que se enxergam (portas fechadas não impedem: ela as abre).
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


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if clear(from, to, true) and from.distance_to(to) < 13.0:
		return PackedVector3Array([to])
	var first := _nearest(from)
	var last := _nearest(to)
	if first < 0 or last < 0:
		return PackedVector3Array([to])
	var steps := graph.get_point_path(first, last)
	# Corta os primeiros pontos já alcançáveis em linha reta.
	while steps.size() > 1 and clear(from, steps[1], true):
		steps.remove_at(0)
	steps.append(to)
	return steps


func _nearest(at: Vector3) -> int:
	var best := -1
	var gap := INF
	for id in graph.get_point_ids():
		var distance := graph.get_point_position(id).distance_to(at)
		if distance < gap and clear(at, graph.get_point_position(id), true):
			best = id
			gap = distance
	return best


static func flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
