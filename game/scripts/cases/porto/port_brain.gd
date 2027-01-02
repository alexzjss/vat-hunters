## O Metamorfo: o cérebro da B4 com corpos emprestados. Quando repete alguém, quem manda na posição é
## a repetição (port_echo.gd); quando ataca, larga o rosto.
extends "res://scripts/ai/creature_brain.gd"

const PortStage := preload("res://scripts/cases/porto/port_stage.gd")
const Echo := preload("res://scripts/cases/porto/port_echo.gd")
const LEASH := 60.0

var echo: Echo
## "self", o nome de um morador ou "hunter"; neste caso `worn` diz quem.
var form := "self"
var worn := 0
## {pitch, lamp, sign} de quem ele repete.
var pose: Dictionary = {}
## No reencontro ele fica ao lado do parceiro de verdade.
var close := false
## Quem estava na cena no último quadro.
var _around: Array[Dictionary] = []


func _here() -> PortStage:
	return stage as PortStage


func hunt(peer: int, roar := false) -> void:
	form = "self"
	close = false
	echo.stop()
	super(peer, roar)
	# Investe para onde a presa está, mesmo que ela tenha apagado a lanterna.
	for prey in _around:
		if prey.id == peer:
			_last_seen = prey.at


func tick(delta: float, preys: Array[Dictionary]) -> void:
	_around = preys
	super(delta, preys)


func vanish(seconds := 0.0) -> void:
	super(seconds)
	close = false
	pose = {}
	echo.stop()


func chase_clip() -> StringName:
	return &"run"


## Quem está no abrigo, na balsa ou no carro não é presa.
func _prey(preys: Array[Dictionary]) -> Dictionary:
	var prey := super(preys)
	return {} if prey.get("safe", false) else prey


func sees(prey: Dictionary) -> bool:
	return not prey.get("safe", false) and _here().bank(at) == _here().bank(prey.at) and super(prey)


func _lurk(delta: float, preys: Array[Dictionary]) -> void:
	var free := preys.filter(func(prey: Dictionary) -> bool: return prey.free)
	if not free.is_empty() and mood() != Profile.Mood.AFRAID and free.all(func(prey: Dictionary) -> bool:
			return _here().bank(at) != _here().bank(prey.at) or at.distance_to(prey.at) > LEASH):
		# Sem ninguém olhando, ele já está do outro lado.
		at = _shadow(free[rng.randi_range(0, free.size() - 1)])
		_path.clear()
		_wander = 0.0
	super(delta, preys)


func _shadow(prey: Dictionary) -> Vector3:
	var spot := _here().spot_where(rng, func(one: Vector3) -> bool:
		var gap := one.distance_to(prey.at)
		return gap > 7.0 and gap < 18.0 and _here().bank(one) == _here().bank(prey.at) and not stage.clear(one, prey.at))
	return spot if spot.is_finite() else super(prey)


func _perform(delta: float, preys: Array[Dictionary]) -> void:
	if form != "hunter" or echo.now.is_empty() and pose.is_empty():
		super(delta, preys)
		return
	if not _witnessed:
		# Espera parado, com a lanterna acesa, até alguém olhar; só então começa a repetir.
		pose = {"pitch": 0.0, "lamp": true, "sign": -1}
		_patience -= delta
		_nudge -= delta
		if preys.any(seen_by):
			_witnessed = true
			if not echo.now.solo:
				echo.begin_partner(worn, at, yaw, float(echo.now.left), float(echo.now.delay))
			noticed.emit()
		elif _patience <= 0.0:
			vanish()
			show_over.emit(false)
		elif _nudge <= 0.0:
			_nudge = NUDGE
			sounded.emit(&"nudge", at)
		return
	var next := echo.tick(delta)
	if next.is_empty():
		vanish()
		show_over.emit(true)
		return
	pose = {"pitch": next.pitch, "lamp": next.lamp, "sign": next.sign}
	yaw = next.yaw
	var goal_now: Vector3 = next.at
	var crowded := not close and preys.any(func(prey: Dictionary) -> bool:
		return prey.free and prey.id != echo.now.get("peer", 0) and goal_now.distance_to(prey.at) < Echo.NEAR and goal_now.distance_to(prey.at) < at.distance_to(prey.at))
	if not crowded and (echo.now.get("solo", false) or stage.clear(at, goal_now, true) and _here().bank(at) == _here().bank(goal_now)):
		speed_now = at.distance_to(goal_now)
		at = goal_now
	# Chegar perto demais o faz ir embora, menos no reencontro.
	if not close and preys.any(func(prey: Dictionary) -> bool: return prey.free and not prey.get("safe", false) and at.distance_to(prey.at) < 3.4):
		vanish()
		show_over.emit(true)
