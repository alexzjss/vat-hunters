## Reconstruir a cena: carregar móveis e objetos até onde as marcas indicam. O
## encaixe é físico e silencioso; o que muda é o mundo (pontos com
## `needs: {scene}` passam a existir).
##
## pieces: id -> {node, scene, home: Vector3, yaw, reach?, turn? (graus de folga)}
extends RefCounted

const GRAB_REACH := 2.4
const CARRY := Vector3(0, 0.0, -1.25)

var key := "scene"
var case: Node
var pieces: Dictionary = {}
## Peça -> [posição, giro].
var placed: Dictionary = {}
## Peça -> caçador.
var carried: Dictionary = {}


func reset() -> void:
	for id: String in pieces:
		var node: Node3D = pieces[id].node
		placed[id] = [node.position, node.rotation.y]


func aimed(origin: Vector3, direction: Vector3) -> String:
	for id: String in pieces:
		var node: Node3D = pieces[id].node
		if not carried.has(id) and case.sees(origin, direction, node.global_position + Vector3.UP * pieces[id].get("height", 0.45), GRAB_REACH, 0.55):
			return id
	return ""


func held(peer: int) -> String:
	for id: String in carried:
		if carried[id] == peer:
			return id
	return ""


func at_home(id: String) -> bool:
	return not carried.has(id) and placed.has(id) and (placed[id][0] as Vector3).is_equal_approx(pieces[id].home)


func is_solved(scene: String) -> bool:
	var any := false
	for id: String in pieces:
		if pieces[id].scene == scene:
			any = true
			if not at_home(id):
				return false
	return any


func handle(peer: int, data: Dictionary) -> void:
	var id := String(data.get("piece", ""))
	if not pieces.has(id):
		return
	match String(data.get("do", "")):
		"grab":
			if carried.has(id) or not held(peer).is_empty() or case.hunters[peer].position.distance_to(placed[id][0]) > GRAB_REACH + 0.8:
				return
			carried[id] = peer
		"place":
			if carried.get(id, 0) != peer:
				return
			var hunter: Node3D = case.hunters[peer]
			var yaw := float(data.get("yaw", 0.0))
			if not is_finite(yaw):
				return
			carried.erase(id)
			var home: Vector3 = pieces[id].home
			var spot := hunter.position + hunter.basis * CARRY
			spot.y = home.y
			placed[id] = [spot, wrapf(yaw, -PI, PI)]
			var turn := absf(rad_to_deg(angle_difference(yaw, pieces[id].yaw)))
			if spot.distance_to(home) < pieces[id].get("reach", 0.5) and turn <= pieces[id].get("turn", 30.0):
				placed[id] = [home, pieces[id].yaw]
		_:
			return
	case.push()


## Desenho: cada computador segue o caçador que carrega.
func draw(yaws: Dictionary) -> void:
	for id: String in pieces:
		var node: Node3D = pieces[id].node
		if carried.has(id):
			var hunter: Node3D = case.hunters[carried[id]]
			node.position = hunter.position + hunter.basis * CARRY + Vector3.UP * 0.25
			node.rotation.y = yaws.get(id, hunter.rotation.y)
		elif placed.has(id):
			node.position = placed[id][0]
			node.rotation.y = placed[id][1]


func save() -> Dictionary:
	return {"placed": placed.duplicate(true), "carried": carried.duplicate()}


func restore(state: Dictionary) -> void:
	placed = state.get("placed", {}).duplicate(true)
	carried = state.get("carried", {}).duplicate()
