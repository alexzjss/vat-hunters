## O diretor da B4 com as regras desta noite: rostos, repetições, crimes com a cara da dupla, o
## reencontro com dois iguais e as investidas durante a última fotografia.
extends "res://scripts/ai/hunt_director.gd"

const PortStage := preload("res://scripts/cases/porto/port_stage.gd")
const PortBrain := preload("res://scripts/cases/porto/port_brain.gd")
const PortActs := preload("res://scripts/cases/porto/port_acts.gd")
const PortCaptivity := preload("res://scripts/cases/porto/port_captivity.gd")
const Echo := preload("res://scripts/cases/porto/port_echo.gd")

## Alguém fez um estrago. `peer` é o caçador cujo rosto foi visto, ou 0.
signal crime(at: Vector3, peer: int)

const DOUBLE_SECONDS := 16.0
const REUNION_SECONDS := 75.0

var echo := Echo.new()
## A última fotografia começou: ele só ataca no escuro entre dois flashes.
var finale := false
var _current: Dictionary = {}


func _init() -> void:
	brain = PortBrain.new()
	(brain as PortBrain).echo = echo
	captivity = PortCaptivity.new()
	acts = PortActs.new()
	(acts as PortActs).echo = _plan_echo
	brain.ending = [[&"poses", 6.0], [&"last_flash", 2.6]]
	steps = {&"lair_entered": 2, &"magnesium": 2, &"reunited": 3}


func begin(which: int, conclusions: Dictionary = {}, evidence: Array = []) -> void:
	var here := stage as PortStage
	super(which, conclusions, evidence.map(func(proof: Dictionary) -> Dictionary:
		return proof.merged({"place": here.to_stage(proof.place)}, true) if proof.get("place") is Vector3 else proof))
	finale = false
	echo.stop()
	brain.show_over.connect(_after_show)


func solo() -> bool:
	return hunters.size() < 2


func _free() -> Array[Dictionary]:
	return super().filter(func(prey: Dictionary) -> bool: return not prey.get("safe", false))


func tick(delta: float) -> void:
	echo.record(delta, hunters)
	if finale and not over:
		clock += delta
		stage.tick(delta)
		captivity.tick(delta, hunters)
		if not over:
			brain.tick(delta, hunters)
		return
	super(delta)


func _on_arrived() -> void:
	var job := _pending
	super()
	if job.is_empty() or not job.has("plan"):
		return
	var mine := brain as PortBrain
	var plan: Dictionary = job.plan
	if plan.get("crime", false) and not brain.busy():
		crime.emit(brain.at, 0)
	if brain.state != Brain.State.SHOW:
		return
	mine.form = plan.get("form", "self")
	_current = plan
	if mine.form != "hunter":
		return
	mine.worn = plan.peer
	if plan.has("when"):
		echo.begin_past(plan.peer, plan.when, DOUBLE_SECONDS)
	elif not echo.begin_partner(plan.peer, brain.at, plan.yaw, DOUBLE_SECONDS):
		brain.vanish()


## Depois de se mostrar com o rosto de um caçador, ele quebra alguma coisa.
func _after_show(witnessed: bool) -> void:
	if witnessed and _current.get("form", "") == "hunter" and act >= 2:
		crime.emit(brain.at, int(_current.peer))
	_current = {}


## Repetir alguém é o que ele faz de melhor: quando a cena permite, passa na frente do resto.
func _try_scare() -> void:
	var prey := _favorite()
	if not prey.is_empty() and prey.hidden < 0 and scares.may_be_seen(act):
		for scare in profile.scares:
			if not scare.id in [&"double", &"double_again"] or scare.id in scares.used or not act in scare.acts:
				continue
			var plan := _plan_echo(prey)
			if not plan.is_empty():
				_pending = {"scare": scare, "prey": prey.id, "plan": plan}
				brain.go(plan.go)
				return
			break
	super()


## Em dupla, o parceiro; sozinho, o que o próprio jogador fez ali minutos antes.
func _plan_echo(prey: Dictionary) -> Dictionary:
	var here := stage as PortStage
	if stage.room_of(prey.at) >= 0:
		return {}
	if solo():
		var when := echo.find_past(prey.id, func(at: Vector3) -> bool:
			var gap := at.distance_to(prey.at)
			return gap > 10.0 and gap < 32.0 and here.bank(at) == here.bank(prey.at) and (acts as PortActs)._ahead(prey, at) > 0.35 and stage.clear(prey.at, at))
		if when < 0.0:
			return {}
		var past := echo.sample(prey.id, when)
		return {"go": past.at, "form": "hunter", "peer": prey.id, "when": when, "yaw": past.yaw, "show": _walk_show(past.yaw)}
	var other := {}
	for one in hunters:
		if one.id != prey.id and one.free:
			other = one
	if other.is_empty() or (other.at as Vector3).distance_to(prey.at) < 26.0 and here.bank(other.at) == here.bank(prey.at):
		return {}
	var spot := (acts as PortActs)._in_view(prey, 11.0, 24.0)
	if not spot.is_finite():
		return {}
	var toward: Vector3 = prey.at - spot
	var yaw := atan2(-toward.x, -toward.z) + rng.randf_range(0.6, 1.4) * (1.0 if rng.randf() < 0.5 else -1.0)
	return {"go": spot, "form": "hunter", "peer": other.id, "yaw": yaw, "show": _walk_show(yaw)}


func _walk_show(yaw: float) -> Dictionary:
	return {"clip": &"walk", "seconds": DOUBLE_SECONDS, "hold": 99.0, "face": Vector3(-sin(yaw), 0, -cos(yaw))}


## O reencontro: ele aparece ao lado de quem chega, fazendo o que a pessoa faz.
func start_reunion(copied: Dictionary) -> bool:
	if brain.hunting() or brain.state in [Brain.State.GRAB, Brain.State.BANISH] or captivity.someone_inside():
		return false
	var mine := brain as PortBrain
	var yaw := atan2(-copied.ahead.x, -copied.ahead.z)
	var side: Vector3 = (copied.ahead as Vector3).cross(Vector3.UP)
	for turn: float in [2.4, -2.4, 3.4, -3.4, 1.6, -1.6]:
		var spot: Vector3 = copied.at + side * turn
		if not stage.clear(copied.at, spot):
			continue
		_pending = {}
		_waiting = {}
		brain.vanish()
		brain.at = spot
		if not echo.begin_partner(copied.id, spot, yaw, REUNION_SECONDS, 1.1):
			return false
		mine.form = "hunter"
		mine.worn = copied.id
		_current = {}
		brain.show({"clip": &"walk", "seconds": REUNION_SECONDS, "hold": 99.0, "sure": true, "face": copied.ahead})
		mine.close = true
		mine.pose = {"pitch": 0.0, "lamp": true, "sign": -1}
		return true
	return false


## Alguém apontou a cópia com a mão, a prata ou o flash: ele larga o rosto.
func expose(by: Dictionary, item := &"silver") -> void:
	(brain as PortBrain).form = "self"
	echo.stop()
	if item == &"trust":
		# Abraçou o errado.
		brain.hunt(by.id)
		return
	brain.repel(item)
