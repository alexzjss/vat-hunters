## Cérebro do fantasma. Só o anfitrião executa; os clientes recebem a posição.
extends RefCounted

## LURK ronda a origem, STALK se aproxima, HUNT persegue e SEARCH vasculha o último rastro.
enum State { LURK, STALK, HUNT, SEARCH }

const HUNT_RANGE := 5.0
const LIGHT_LURE := 1.4
const STALK_PACE := 0.65
const WATCHED_PACE := 0.35
const LURK_SPEED := 0.8
const LURK_RADIUS := 3.0
const SEARCH_SECONDS := 6.0
const STOP_DISTANCE := 0.9
const HOVER := Vector3(0, 1.2, 0)

var state := State.LURK
var last_seen := Vector3.ZERO
var search_left := 0.0
var waypoint := 0


func reset() -> void:
	state = State.LURK
	search_left = 0.0


## Cada presa é {"at": pés do caçador, "lit": lanterna acesa, "watched": fantasma no facho}.
## Devolve a nova posição do fantasma, ainda sem ajuste ao relevo.
func advance(delta: float, at: Vector3, home: Vector3, preys: Array[Dictionary], reach: float, speed: float) -> Vector3:
	var target := {}
	var best := INF
	var watched := false
	for prey in preys:
		watched = watched or prey.watched
		var lure := LIGHT_LURE if prey.lit else 1.0
		var gap: float = prey.at.distance_to(at - HOVER)
		if gap < reach * lure and gap / lure < best:
			target = prey
			best = gap / lure
	var pace := speed * STALK_PACE * (WATCHED_PACE if watched else 1.0)
	if not target.is_empty():
		var gap: float = target.at.distance_to(at - HOVER)
		last_seen = target.at + HOVER
		if state != State.HUNT:
			state = State.HUNT if gap <= HUNT_RANGE else State.STALK
		if gap <= STOP_DISTANCE:
			return at
		return at.move_toward(last_seen, (speed if state == State.HUNT else pace) * delta)
	if state == State.STALK or state == State.HUNT:
		state = State.SEARCH
		search_left = SEARCH_SECONDS
	if state == State.SEARCH:
		search_left -= delta
		if search_left > 0.0 and _flat_distance(at, last_seen) > 0.2:
			return at.move_toward(last_seen, pace * delta)
		state = State.LURK
	var angle := waypoint * 2.4
	var goal := home + Vector3(cos(angle), 0, sin(angle)) * LURK_RADIUS
	if _flat_distance(at, goal) < 0.2:
		waypoint += 1
	return at.move_toward(goal, LURK_SPEED * delta)


func _flat_distance(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()
