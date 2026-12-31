## Armadilhas de vigília: farinha, sino e fio, duas de cada. Só trabalham à
## noite; as que dispararam ficam e podem ser examinadas de manhã.
extends RefCounted

const KINDS := ["flour", "bell", "thread"]
const NAMES := {"flour": "farinha", "bell": "sino", "thread": "fio"}
const EACH := 2
const REACH := {"flour": 0.9, "bell": 1.2, "thread": 1.2}
const PLACE_REACH := 2.4

var key := "vigil"
var case: Node
## {kind, at, yaw, tripped}
var traps: Array = []
## Prova que cada tipo dá depois de disparar, dita pelo caso.
var evidence: Dictionary = {}


func remaining(kind: String) -> int:
	return EACH - traps.filter(func(trap: Dictionary) -> bool: return trap.kind == kind).size()


func place(peer: int, kind: String) -> void:
	if not kind in KINDS or remaining(kind) <= 0:
		return
	var hunter: Node3D = case.hunters[peer]
	var direction: Vector3 = case.aim(peer)
	var distance := 1.2
	if direction.y < -0.05:
		distance = clampf(case.eye(peer).y - hunter.position.y, 0.5, 2.0) / -direction.y * Vector2(direction.x, direction.z).length()
	var flat := (direction * Vector3(1, 0, 1)).normalized()
	traps.append({"kind": kind, "at": hunter.position + flat * clampf(distance, 0.6, PLACE_REACH), "yaw": hunter.rotation.y, "tripped": false})
	case.push()


func aimed(origin: Vector3, direction: Vector3) -> int:
	for i in range(traps.size()):
		if case.sees(origin, direction, traps[i].at + Vector3.UP * 0.15, 2.8, 0.6):
			return i
	return -1


## Disparada, vira prova; armada, volta para o kit de quem o leva.
func examine(peer: int) -> void:
	var i := aimed(case.eye(peer), case.aim(peer))
	if i < 0:
		return
	if traps[i].tripped:
		if not case.night and evidence.has(traps[i].kind):
			case.discover(evidence[traps[i].kind], peer)
	elif case.bags[peer].has("vigil"):
		traps.remove_at(i)
		case.push()


func tick() -> void:
	if not case.night or not case.creature_at.is_finite():
		return
	for trap: Dictionary in traps:
		var offset: Vector3 = case.creature_at - trap.at
		if not trap.tripped and absf(offset.y) < 2.5 and Vector2(offset.x, offset.z).length() < REACH[trap.kind]:
			trap.tripped = true
			case.push()
			case.cast(&"vigil", {"kind": trap.kind, "at": trap.at})


func save() -> Dictionary:
	return {"traps": traps.duplicate(true)}


func restore(state: Dictionary) -> void:
	traps = state.get("traps", []).duplicate(true)
