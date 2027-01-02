## A captura em Porto Amaro. Pego por ele, o preso acorda no covil entre os originais, e ele sai com o
## rosto do preso. Derrubado pelos moradores, acorda na cela da delegacia. Prazos, resgate e fim da
## noite são os da B4; não há uma forma dele rondando o preso.
extends "res://scripts/ai/captivity.gd"

const PortStage := preload("res://scripts/cases/porto/port_stage.gd")

## Quem está na cela, e não no covil.
var jailed: Dictionary = {}
var _to_jail := false
var _doomed := 0.0


func begin(alone: bool) -> void:
	super(alone)
	jailed.clear()
	_doomed = 0.0


func arrest(prey: Dictionary, hunters: Array[Dictionary]) -> void:
	_to_jail = true
	jailed[prey.id] = true
	take(prey, hunters)
	_to_jail = false


func _hide_body(_prey: Dictionary, _hunters: Array[Dictionary]) -> Vector3:
	var here := stage as PortStage
	return here.jail if _to_jail else here.body_spots[0]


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


func tick(delta: float, hunters: Array[Dictionary]) -> void:
	if _doomed > 0.0:
		_doomed -= delta
		if _doomed <= 0.0:
			lost.emit()
		return
	super(delta, hunters)


func _far_from(_at: Vector3) -> Vector3:
	return stage.lair


func _haunt(_one: Dictionary, _prey: Dictionary, _delta: float) -> void:
	pass


## Sozinho, sai-se pela porta do covil ou pela janela do banheiro; resgatado, ali mesmo.
func _release(prey: Dictionary, at: Vector3, health: int, rescued: bool) -> void:
	var here := stage as PortStage
	if not rescued:
		var size: Vector3 = PortStage.Map.BUILDINGS[here.lair_id][3]
		at = here.jail_out if jailed.has(prey.id) else here.inside(here.lair_id, 0.0, size.z * 0.5 + 2.4)
	jailed.erase(prey.id)
	super(prey, at, health, rescued)
