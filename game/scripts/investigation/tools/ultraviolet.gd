## Lanterna ultravioleta: mostra pontos "uv" {at, node, evidence} só de perto e
## no escuro. Largada acesa, continua iluminando para onde apontava.
extends RefCounted

const REACH := 4.2
const CONE := 0.86
const SEEN := 0.35

var key := "uv"
var case: Node
## Caçador -> lanterna acesa na mão.
var on: Dictionary = {}
## Largada acesa: [posição, direção], ou vazio.
var beam: Array = []
## Ponto -> quanto aparece agora (0 a 1), em cada computador.
var glow: Dictionary = {}


func toggle(peer: int) -> void:
	set_lamp(peer, not on.has(peer))


func set_lamp(peer: int, lit: bool) -> void:
	if on.has(peer) == lit:
		return
	if lit:
		on[peer] = true
	else:
		on.erase(peer)
	case.push()


func _sources() -> Array:
	var list := []
	for peer: int in on:
		if case.bags.get(peer, {}).has("uv"):
			list.append([case.eye(peer), case.aim(peer)])
	if case.dropped.has("uv") and not beam.is_empty():
		list.append(beam)
	return list


func strength(id: String) -> float:
	var best := 0.0
	var at: Vector3 = case.spot(id)
	for source: Array in _sources():
		var offset: Vector3 = at - source[0]
		var distance := offset.length()
		if distance > REACH or distance < 0.05:
			continue
		var facing: float = source[1].dot(offset / distance)
		if facing > CONE and case.sees(source[0], source[1], at, REACH, INF):
			best = maxf(best, smoothstep(CONE, 0.93, facing) * (1.0 - distance / REACH * 0.4))
	return best * (1.0 - case.light_at(at))


func reveals(id: String) -> bool:
	return strength(id) >= SEEN


func tick(delta: float) -> void:
	for peer: int in on.keys():
		if case.multiplayer.is_server() and not case.bags.get(peer, {}).has("uv"):
			if case.dropped.has("uv"):
				beam = [case.dropped["uv"] + Vector3.UP * 0.12, (case.aim(peer) * Vector3(1, 0, 1)).normalized()]
			on.erase(peer)
			case.push()
	if not beam.is_empty() and not case.dropped.has("uv"):
		beam = []
	for id: String in case.points:
		var point: Dictionary = case.points[id]
		if point.kind != "uv":
			continue
		var target := strength(id) if case.enabled(id) else 0.0
		glow[id] = move_toward(glow.get(id, 0.0), target, delta * 2.5)
		var node: GeometryInstance3D = point.get("node")
		if node != null:
			node.visible = glow[id] > 0.01
			node.transparency = 1.0 - glow[id]


func save() -> Dictionary:
	return {"on": on.duplicate(), "beam": beam.duplicate()}


func restore(state: Dictionary) -> void:
	on = state.get("on", {}).duplicate()
	beam = state.get("beam", []).duplicate()
