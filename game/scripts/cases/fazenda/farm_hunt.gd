## O diretor da B4 com as regras desta noite: o covil salgado, as batidas na porta, o
## corpo erguido e o fim diante do fogo.
extends "res://scripts/ai/hunt_director.gd"

const FarmStage := preload("res://scripts/cases/fazenda/farm_stage.gd")
const FarmGhost := preload("res://scripts/cases/fazenda/farm_ghost.gd")
const FarmActs := preload("res://scripts/cases/fazenda/farm_acts.gd")
const FarmCaptivity := preload("res://scripts/cases/fazenda/farm_captivity.gd")

const FIRST_KNOCK := Vector2(35, 60)
const NEXT_KNOCK := Vector2(80, 130)
const KNOCK_REACH := 11.0
## Onde ele se senta, ao lado do próprio corpo.
const SEAT := Vector3(1.75, 0, -6.1)

## O sal do covil cedeu ou alguém abriu.
signal unsealed()

## Segundos que o sal ainda o segura no covil.
var sealed := 0.0
## Quem está no carro não é alvo.
var seated: Dictionary = {}
var _pound := 14.0
var _knock_wait := 0.0


func _init() -> void:
	brain = FarmGhost.new()
	captivity = FarmCaptivity.new()
	acts = FarmActs.new()
	brain.ending = [[&"sit_fire", 9.0], [&"banish_dissolve", 6.0]]
	steps = {&"lair_found": 2, &"fire_lit": 2, &"corpse_lifted": 3}


func begin(which: int, conclusions: Dictionary = {}, evidence: Array = []) -> void:
	var here := stage as FarmStage
	super(which, conclusions, evidence.map(func(proof: Dictionary) -> Dictionary:
		return proof.merged({"place": here.to_stage(proof.place)}, true) if proof.get("place") is Vector3 else proof))
	_knock_wait = rng.randf_range(FIRST_KNOCK.x, FIRST_KNOCK.y)


func report(what: StringName, peer := 0, at := Vector3.ZERO) -> void:
	if what == &"rite_done" and not over:
		brain.at = SEAT
		brain._face(Vector3(3.0, 0, -7.4) - SEAT)
	super(what, peer, at)
	# Com o corpo nos braços da dupla, o confronto não espera.
	if what == &"corpse_lifted" and not over and act < 3:
		release()
		_advance(3)


## O fantasma sai do covil.
func release() -> void:
	if sealed > 0.0:
		sealed = 0.0
		unsealed.emit()


func _free() -> Array[Dictionary]:
	return super().filter(func(prey: Dictionary) -> bool: return not seated.has(prey.id))


func tick(delta: float) -> void:
	if sealed > 0.0 and not over:
		clock += delta
		stage.tick(delta)
		_pound -= delta
		if _pound <= 0.0:
			_pound = rng.randf_range(16.0, 26.0)
			cue.emit(&"knock" if rng.randf() < 0.6 else &"hand", brain.at)
		if sealed <= delta:
			release()
		else:
			sealed -= delta
		return
	super(delta)
	if over or act == 3 or truce:
		return
	_knock_wait -= delta
	if _knock_wait <= 0.0:
		_knock_wait = rng.randf_range(NEXT_KNOCK.x, NEXT_KNOCK.y) if _knock_somewhere() else 4.0


## Três, pausa e uma: na porta da frente se há alguém dentro; senão, na mais próxima.
func _knock_somewhere() -> bool:
	if brain.busy() or scares.quiet() or brain.mood() == Profile.Mood.AFRAID:
		return false
	var here := stage as FarmStage
	var best := -1
	var gap := KNOCK_REACH
	for prey in _free():
		var inside := stage.room_of(prey.at) >= 0
		for i in range(stage.doors.size()):
			var far: float = (stage.doors[i].at as Vector3).distance_to(prey.at) - (4.0 if inside and here.names[i] == "front" else 0.0)
			if far < gap and not stage.doors[i].open:
				gap = far
				best = i
	return best >= 0 and knock(best)
