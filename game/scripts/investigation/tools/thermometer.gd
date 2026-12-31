## Termômetro de ponteiro: mede o que está na mira, até 6 m. Lê pontos "heat"
## {at, radius, celsius}. À noite não avisa da criatura.
extends RefCounted

const REACH := 6.0
## Segundos parado na mira até o ponteiro firmar.
const SETTLE := 1.0
const DAY := 9.0
const NIGHT := 2.0

var key := "thermometer"
var case: Node


func target(origin: Vector3, direction: Vector3) -> float:
	var id: String = case.aimed(origin, direction, ["heat"], REACH)
	if not id.is_empty():
		return case.points[id].celsius
	return NIGHT if case.night else DAY


## O ponteiro firmou no que `peer` mira: se for prova, fica anotada.
func settle(peer: int) -> void:
	var id: String = case.aimed(case.eye(peer), case.aim(peer), ["heat"], REACH)
	if not id.is_empty() and case.points[id].has("evidence"):
		case.discover(case.points[id].evidence, peer)


func save() -> Dictionary:
	return {}


func restore(_state: Dictionary) -> void:
	pass
