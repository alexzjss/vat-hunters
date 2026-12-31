## O susto raro de dia. No máximo um, só em metade dos dias, sempre por causa de algo
## que a dupla mexeu, e nunca fere. O caso chama found() a cada prova de dia.
extends RefCounted

const Stage := preload("res://scripts/ai/stage_props.gd")

signal cue(kind: StringName, at: Vector3)
## Vulto parado ao longe: lugar, para onde olha e por quanto tempo.
signal figure(at: Vector3, face: Vector3, seconds: float)

const CHANCE := 0.5
const NEAR := 6.0
const FAR := Vector2(9.0, 26.0)
const SECONDS := 1.4

var stage: Stage
var rng := RandomNumberGenerator.new()
var armed := false
## Qual achado do dia dispara, para não ser sempre o primeiro.
var wait := 0


func begin(place: Stage, seed_value: int) -> void:
	stage = place
	rng.seed = seed_value
	armed = rng.randf() < CHANCE
	wait = rng.randi_range(0, 2)


## Só conta o que importa para ela: um objeto dela, um cômodo que guarda ou o covil.
func matters(at: Vector3) -> bool:
	return stage.room_of(at) in stage.guarded or stage.lair.distance_to(at) < NEAR \
		or stage.own.any(func(thing: Dictionary) -> bool: return (thing.home as Vector3).distance_to(at) < NEAR)


func found(finder: Dictionary, at: Vector3) -> bool:
	if not armed or not matters(at):
		return false
	wait -= 1
	if wait >= 0:
		return false
	var spot := _lookout(finder)
	if spot.is_finite():
		armed = false
		var toward: Vector3 = finder.at - spot
		figure.emit(spot, Vector3(toward.x, 0, toward.z).normalized(), SECONDS)
		return true
	for i in range(stage.doors.size()):
		var door := stage.doors[i]
		var offset: Vector3 = door.at - finder.at
		if door.open and offset.length() < 9.0 and (finder.ahead as Vector3).dot(offset.normalized()) < 0.3:
			armed = false
			stage.set_door(i, false)
			cue.emit(&"slam", door.at)
			return true
	return false


## Um ponto distante à frente de quem achou, com linha livre.
func _lookout(finder: Dictionary) -> Vector3:
	var fits: Array[Vector3] = []
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var offset: Vector3 = spot - finder.at
		if offset.length() > FAR.x and offset.length() < FAR.y and (finder.ahead as Vector3).dot(offset.normalized()) > 0.5 \
				and stage.clear(finder.at, spot, false, true):
			fits.append(spot)
	return Vector3.INF if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]
