## A captura da mina: ele arrasta pelo tornozelo até a despensa, e quem foi pego acorda amarrado
## ao lado de Nora. Prazos, resgate e fim da noite são os da B4.
extends "res://scripts/ai/captivity.gd"

const DRAG_SECONDS := 7.5
## No solo: Nora afrouxa a corda; sem ela, corta-se num osso, com demora e ruído.
const LOOSE_NORA := 8.0
const LOOSE_BONE := 16.0

## A corda cedeu; `quiet` é falso quando foi no osso.
signal loosened(peer: int, quiet: bool)

var nora_here := true
var _doomed := 0.0
var _free_in: Dictionary = {}


func begin(alone: bool) -> void:
	super(alone)
	_doomed = 0.0
	_free_in.clear()


func _hide_body(_prey: Dictionary, _hunters: Array[Dictionary]) -> Vector3:
	return stage.memory_start


## Nada ronda o preso: quem o vigia é ele mesmo, na mina.
func _haunt(_one: Dictionary, _prey: Dictionary, _delta: float) -> void:
	pass


## A captura que perde a noite também se vê: o fim só vem depois do arrasto.
func take(prey: Dictionary, hunters: Array[Dictionary]) -> void:
	var real := [solo, limit]
	solo = true
	limit = 1000
	super(prey, hunters)
	solo = real[0]
	limit = real[1]
	held[prey.id].left = DRAG_SECONDS
	_free_in[prey.id] = LOOSE_NORA if nora_here else LOOSE_BONE
	if count >= limit or not solo and hunters.all(func(other: Dictionary) -> bool: return not other.free):
		_doomed = DRAG_SECONDS


func doomed() -> bool:
	return _doomed > 0.0


func tick(delta: float, hunters: Array[Dictionary]) -> void:
	if _doomed > 0.0:
		_doomed -= delta
		for one: Dictionary in held.values():
			one.left = maxf(0.05, one.left - delta)
		if _doomed <= 0.0:
			lost.emit()
		return
	super(delta, hunters)
	if not solo:
		return
	for prey in hunters:
		if not held.has(prey.id) or held[prey.id].phase != Phase.MEMORY:
			continue
		# O prazo do solo é a corda, não o relógio da lembrança.
		held[prey.id].left = 99.0
		_free_in[prey.id] = float(_free_in.get(prey.id, LOOSE_BONE)) - delta
		if _free_in[prey.id] <= 0.0:
			var quiet := nora_here
			_release(prey, stage.memory_start, SOLO_HEALTH, false)
			loosened.emit(prey.id, quiet)


## Largou a presa no caminho: fogo ou sal em cima dele durante o arrasto.
func drop(prey: Dictionary, at: Vector3) -> void:
	if held.has(prey.id) and held[prey.id].phase == Phase.GRAB and not doomed():
		_release(prey, at, maxi(int(prey.health), 40), true)
