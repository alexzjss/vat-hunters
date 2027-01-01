## A captura do Cabeça-Crua: ele amarra a pessoa de pé, em pose, num dos canos do subsolo, e
## brinca de estátua com ela. Quando olha, não se mexe; quando vira, solta-se um nó. Prazos e fim
## da noite são os da B4.
extends "res://scripts/ai/captivity.gd"

const WardStage := preload("res://scripts/cases/hospital/ward_stage.gd")
const Map := preload("res://scripts/cases/hospital/ward_map.gd")

const KNOTS := 5
const KNOTS_SOLO := 3
const LOOK := Vector2(2.6, 4.2)
const TURNED := Vector2(2.8, 4.4)
## Aviso de que vai virar: a água para.
const NOTICE := 0.7
const SEEN_AFTER := 0.3
const SEEN_COSTS := 15.0
## Girar a cabeça mais depressa que isto (rad/s) é se mexer.
const TWITCH := 1.3
const RING := 2.4

signal roped(peer: int)
signal seen_moving(peer: int)

## peer -> {knots, looking, left, pipe, moved, turn, tug}
var ropes: Dictionary = {}
var _doomed := 0.0


func begin(alone: bool) -> void:
	super(alone)
	_doomed = 0.0
	ropes.clear()


func knots_needed() -> int:
	return KNOTS_SOLO if solo else KNOTS


## Um dos dois canos que não são o do quarto dele.
func _hide_body(_prey: Dictionary, _hunters: Array[Dictionary]) -> Vector3:
	var here := stage as WardStage
	var free := Map.LAIRS.filter(func(id: String) -> bool: return id != here.lair_id)
	var pipe: String = free[rng.randi_range(0, free.size() - 1)]
	var p: Vector2 = Map.PIPES[pipe]
	stage.memory_start = here.spot(0, p.x, p.y + (0.75 if p.y > 10.0 else -0.75))
	return stage.memory_start


func take(prey: Dictionary, hunters: Array[Dictionary]) -> void:
	# A captura que perde a noite também se vê: o fim só vem depois do agarrão.
	var real := [solo, limit]
	solo = true
	limit = 1000
	super(prey, hunters)
	solo = real[0]
	limit = real[1]
	if count >= limit or not solo and hunters.all(func(other: Dictionary) -> bool: return not other.free):
		_doomed = GRAB_SECONDS
	ropes[prey.id] = {"knots": knots_needed(), "looking": true, "left": 5.0, "moved": 0.0, "turn": 0.0, "tug": false, "warned": false}


## Para que lado o preso olha: para longe do cano.
func facing(spot: Vector3) -> Vector3:
	return Vector3(0, 0, -1) if WardStage.plan(spot).y > 10.0 else Vector3(0, 0, 1)


func tick(delta: float, hunters: Array[Dictionary]) -> void:
	if _doomed > 0.0:
		_doomed -= delta
		if _doomed <= 0.0:
			lost.emit()
		return
	for prey in hunters:
		if solo and held.has(prey.id) and held[prey.id].phase == Phase.MEMORY and not ropes.get(prey.id, {}).has("clock"):
			# No solo também valem os três minutos: depois deles, a água chegou à boca.
			held[prey.id].left = LIMIT
			ropes[prey.id]["clock"] = true
	for peer: int in held.keys():
		if solo and held[peer].phase == Phase.MEMORY and float(held[peer].left) - delta <= 0.0:
			lost.emit()
			return
	super(delta, hunters)


## Ele dá a volta no preso; de costas para ele, conta baixinho.
func _haunt(one: Dictionary, prey: Dictionary, delta: float) -> void:
	var rope: Dictionary = ropes.get(prey.id, {})
	if rope.is_empty():
		return
	var way := facing(prey.at)
	var side := way.cross(Vector3.UP)
	rope.left -= delta
	if not rope.warned and not rope.looking and rope.left < NOTICE:
		rope.warned = true
		sounded.emit(&"hush", one.shade)
	if rope.left <= 0.0:
		rope.looking = not rope.looking
		rope.warned = false
		rope.moved = 0.0
		var span: Vector2 = LOOK if rope.looking else TURNED
		rope.left = rng.randf_range(span.x, span.y)
		if not rope.looking:
			sounded.emit(&"tap", one.shade)
		roped.emit(prey.id)
	rope.turn += delta * (0.12 if rope.looking else 0.45)
	var goal: Vector3 = prey.at + way * RING * (0.75 + 0.25 * cos(rope.turn)) + side * 1.3 * sin(rope.turn)
	one.shade = (one.shade as Vector3).move_toward(goal, delta * 1.2) if (one.shade as Vector3).distance_to(goal) < 5.0 else goal
	var to: Vector3 = prey.at - one.shade
	var wanted := atan2(-to.x, -to.z) + (0.0 if rope.looking else PI)
	one.shade_yaw = lerp_angle(one.shade_yaw, wanted, minf(1.0, delta * 9.0))
	if rope.looking and (rope.tug or float(prey.get("turning", 0.0)) > TWITCH):
		rope.moved += delta
		if rope.moved > SEEN_AFTER:
			rope.moved = -1.2
			rope.knots = mini(int(rope.knots) + 1, knots_needed())
			one.left = maxf(1.0, one.left - SEEN_COSTS)
			sounded.emit(&"laugh", one.shade)
			seen_moving.emit(prey.id)
			roped.emit(prey.id)
	elif rope.moved > 0.0:
		rope.moved = maxf(0.0, rope.moved - delta)


func tug(peer: int, on: bool) -> void:
	if ropes.has(peer):
		ropes[peer].tug = on


## Um nó a menos, se ele não estava olhando. No último, a pessoa se solta sozinha, ferida.
func loosen(prey: Dictionary) -> bool:
	var rope: Dictionary = ropes.get(prey.id, {})
	if rope.is_empty() or phase_of(prey.id) != Phase.MEMORY or rope.looking:
		return false
	rope.knots -= 1
	roped.emit(prey.id)
	if rope.knots <= 0:
		_release(prey, held[prey.id].body, SOLO_HEALTH, false)
	return true


func _release(prey: Dictionary, at: Vector3, health: int, rescued: bool) -> void:
	ropes.erase(prey.id)
	super(prey, at, health, rescued)
