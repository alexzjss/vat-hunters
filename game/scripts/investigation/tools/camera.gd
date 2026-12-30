## Câmera instantânea. Qualquer ponto com `photo: prova` dentro do quadro vira
## prova; `photo_uv: true` só sai com ultravioleta em cima. Sem alvo, a foto
## gasta filme e é descartada. O retrato é desenhado em cada computador a partir
## de `shots`, então vale também para quem reconecta.
extends RefCounted

const REACH := 9.0
## Cosseno do meio ângulo do quadro.
const FRAME := 0.93
const FOV := 34.0

var key := "camera"
var case: Node
## Prova -> [olho, direção].
var shots: Dictionary = {}


func framed(origin: Vector3, direction: Vector3) -> String:
	var best := ""
	var best_facing := FRAME
	for id: String in case.points:
		var point: Dictionary = case.points[id]
		if not point.has("photo") or not case.enabled(id):
			continue
		if point.get("photo_uv", false) and not case.ultraviolet.reveals(id):
			continue
		var offset: Vector3 = case.spot(id) - origin
		if offset.length() > REACH:
			continue
		var facing := direction.dot(offset.normalized())
		if facing > best_facing and case.sees(origin, direction, case.spot(id), REACH, INF):
			best_facing = facing
			best = id
	return best


func shoot(peer: int) -> void:
	if int(case.film[peer]) <= 0:
		case.tell(peer, "Acabou o filme.")
		return
	case.film[peer] -= 1
	var origin: Vector3 = case.eye(peer)
	var direction: Vector3 = case.aim(peer)
	var id := framed(origin, direction)
	var evidence := String(case.points[id].photo) if not id.is_empty() else ""
	if not evidence.is_empty() and not shots.has(evidence):
		shots[evidence] = [origin, direction]
	case.push()
	case.cast(&"flash", {"peer": peer, "at": origin, "direction": direction, "evidence": evidence})
	if not evidence.is_empty():
		case.discover(evidence, peer)


func save() -> Dictionary:
	return {"shots": shots.duplicate(true)}


func restore(state: Dictionary) -> void:
	shots = state.get("shots", {}).duplicate(true)
