## Cérebro do Rawhead (só no anfitrião). Três marcas: caça pelo som na água,
## não entra em sala acesa e passa de sala em sala pelos ralos.
extends RefCounted

const Map := preload("res://scripts/cases/hospital_map.gd")

enum State { PROWL, STUNNED }
enum Cue { NONE, GURGLE, EMERGE, SCARE }

const SENSE := 4.2
const SPEED_STALK := 2.2
const SPEED_HUNT := 3.5
const STUN_REST := 1.0
const STRIKE_RANGE := 1.6

var state := State.PROWL
var cue := Cue.NONE
var aggression := 0
var room := Map.HALL
var travel := 0.0
var destination := Map.HALL
var memory := 0.0
var target := Vector3.ZERO
var timer := 6.0
var stun_left := 0.0
var rng := RandomNumberGenerator.new()


## Solo e dificuldade: multiplica o passo.
var pace := 1.0


func setup(seed_value: int) -> void:
	rng.seed = seed_value + 11


## Dentro do cano ninguém o vê nem o acerta.
func hidden() -> bool:
	return travel > 0.0


func go(to: int, seconds := -1.0) -> void:
	if to < 0:
		return
	destination = to
	travel = seconds if seconds > 0.0 else rng.randf_range(1.4, 2.8)
	cue = Cue.GURGLE


func stun(seconds: float) -> void:
	state = State.STUNNED
	stun_left = seconds
	travel = 0.0


## Um barulho na água. Salas acesas abafam: ele não vai até lá.
func hear(from: Vector3, at: Vector3, loudness: float, lit: Array) -> void:
	var where := Map.room_of(at)
	if where < 0 or lit[where] or state == State.STUNNED:
		return
	var distance := from.distance_to(at) + (0.0 if where == room else 6.0)
	if distance <= loudness:
		target = at
		memory = 9.0


func dark_room(lit: Array, avoid := -1) -> int:
	var choices: Array[int] = []
	for i in range(Map.ROOMS.size()):
		if not lit[i] and i != avoid and i != Map.RAMP:
			choices.append(i)
	return Map.POOL if choices.is_empty() else choices[rng.randi_range(0, choices.size() - 1)]


## preys: [{"at": Vector3, "id": int}]
func advance(delta: float, at: Vector3, preys: Array[Dictionary], lit: Array) -> Vector3:
	cue = Cue.NONE
	memory = maxf(0.0, memory - delta)
	if travel > 0.0:
		travel -= delta
		if travel <= 0.0:
			room = destination
			cue = Cue.EMERGE
			return Map.DRAINS[room]
		return at
	if state == State.STUNNED:
		stun_left -= delta
		if stun_left <= 0.0:
			state = State.PROWL
			memory = 0.0
			timer = STUN_REST
			go(dark_room(lit, room))
		return at
	if lit[room]:
		go(dark_room(lit, room), 1.2)
		return at
	var nearest := {}
	var gap := SENSE
	for prey in preys:
		if Map.room_of(prey.at) == room and at.distance_to(prey.at) < gap:
			gap = at.distance_to(prey.at)
			nearest = prey
	if not nearest.is_empty():
		# Antes da primeira etapa, só o susto.
		if aggression == 0 and gap < 3.0:
			memory = 0.0
			timer = rng.randf_range(10.0, 16.0)
			go(dark_room(lit, room))
			cue = Cue.SCARE
			return at
		target = nearest.at
		memory = maxf(memory, 3.0)
	if memory > 0.0:
		var where := Map.room_of(target)
		if where != room:
			if where >= 0 and not lit[where]:
				go(where)
			else:
				memory = 0.0
			return at
		return _walk(at, target, (SPEED_HUNT if aggression >= 2 else SPEED_STALK) * delta)
	timer -= delta
	if timer <= 0.0:
		timer = rng.randf_range(7.0, 13.0)
		# Ronda: aparece onde há gente no escuro, ou num canto qualquer.
		var near: Array[int] = []
		for prey in preys:
			var where := Map.room_of(prey.at)
			if where >= 0 and not lit[where]:
				near.append(where)
		var next := near[rng.randi_range(0, near.size() - 1)] if not near.is_empty() and rng.randf() < 0.7 else dark_room(lit)
		if next != room:
			go(next)
		else:
			var rect := Map.ROOMS[room].grow(-1.5)
			target = Vector3(rng.randf_range(rect.position.x, rect.end.x), 0, rng.randf_range(rect.position.y, rect.end.y))
			memory = 4.0
	return at


func _walk(at: Vector3, to: Vector3, step: float) -> Vector3:
	step *= pace
	var rect := Map.ROOMS[room].grow(-0.45)
	var goal := Vector2(clampf(to.x, rect.position.x, rect.end.x), clampf(to.z, rect.position.y, rect.end.y))
	var moved := Vector2(at.x, at.z).move_toward(goal, step)
	var next := Vector3(moved.x, 0, moved.y)
	next.y = Map.floor_y(next)
	return next
