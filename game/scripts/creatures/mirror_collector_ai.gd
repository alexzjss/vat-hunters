extends RefCounted

enum State { LURKING, MANIFEST, TRAPPED, BANISHED }

const TELEPORT_MIN := 4.2
const TELEPORT_MAX := 7.8
const MANIFEST_SECONDS := 3.4
const CHASE_SPEED := 3.15
const DRIFT_RADIUS := 0.45
const ATTACK_RANGE := 1.35

var state := State.LURKING
var mirror_index := 0
var teleport_left := 2.0
var manifest_left := 0.0
var uv_hold := 0.0
var target := 0
var drift_phase := 0.0
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 417


func expose(seconds: float) -> void:
	if state == State.LURKING or state == State.MANIFEST:
		uv_hold = maxf(uv_hold, seconds)
		manifest_left = maxf(manifest_left, seconds)


func advance(delta: float, at: Vector3, mirrors: Array[Vector3], preys: Array[Dictionary], circle_center: Vector3, circle_radius: float, circle_ready: bool, aggression := 2) -> Vector3:
	if state == State.BANISHED or mirrors.is_empty():
		return at
	drift_phase += delta
	uv_hold = maxf(0.0, uv_hold - delta)
	if state == State.TRAPPED:
		return at
	if circle_ready and _inside_circle(at, circle_center, circle_radius):
		state = State.TRAPPED
		manifest_left = INF
		return at
	manifest_left = maxf(0.0, manifest_left - delta)
	teleport_left -= delta
	if teleport_left <= 0.0 and uv_hold <= 0.0:
		return _teleport(at, mirrors, circle_center, circle_radius, circle_ready)
	var nearest := _nearest_prey(at, preys)
	if nearest != 0 and aggression >= 1:
		state = State.MANIFEST
		target = nearest
		manifest_left = maxf(manifest_left, 1.2)
	if state == State.MANIFEST and target != 0 and manifest_left > 0.0:
		var prey := _prey(target, preys)
		if not prey.is_empty():
			var destination: Vector3 = prey.at
			destination.y = at.y
			if aggression >= 2:
				return at.move_toward(destination, CHASE_SPEED * delta)
			# Antes das provas finais ele só assusta: corta de lado e mantém distância,
			# sem avançar direto nem encostar no caçador.
			var offset := Vector3(at.x - prey.at.x, 0, at.z - prey.at.z)
			if offset.is_zero_approx():
				offset = Vector3.RIGHT
			var radial := offset.normalized()
			var tangent := radial.cross(Vector3.UP).normalized()
			var orbit_at: Vector3 = prey.at + radial * 3.6 + tangent * 1.4
			orbit_at.y = at.y
			return at.move_toward(orbit_at, CHASE_SPEED * 0.72 * delta)
	state = State.LURKING if manifest_left <= 0.0 else state
	var anchor: Vector3 = mirrors[mirror_index]
	var drift := Vector3(cos(drift_phase * 0.9), 0.0, sin(drift_phase * 1.17)) * DRIFT_RADIUS
	return at.move_toward(anchor + drift, 1.35 * delta)


func disperse() -> void:
	if state == State.TRAPPED or state == State.BANISHED:
		return
	uv_hold = 0.0
	manifest_left = 0.0
	target = 0
	state = State.LURKING
	teleport_left = minf(teleport_left, 0.05)


func trap_if_inside(at: Vector3, circle_center: Vector3, circle_radius: float) -> bool:
	if state != State.BANISHED and _inside_circle(at, circle_center, circle_radius):
		state = State.TRAPPED
		manifest_left = INF
		return true
	return false


func banish() -> void:
	state = State.BANISHED


func corporeal() -> bool:
	return state == State.TRAPPED or uv_hold > 0.0


func _teleport(at: Vector3, mirrors: Array[Vector3], circle_center: Vector3, circle_radius: float, circle_ready: bool) -> Vector3:
	var choices: Array[int] = []
	for i in range(mirrors.size()):
		if i != mirror_index:
			choices.append(i)
			if circle_ready and _inside_circle(mirrors[i], circle_center, circle_radius):
				choices.append(i)
				choices.append(i)
	if choices.is_empty():
		teleport_left = 1.0
		return at
	mirror_index = choices[rng.randi_range(0, choices.size() - 1)]
	teleport_left = rng.randf_range(TELEPORT_MIN, TELEPORT_MAX)
	var destination: Vector3 = mirrors[mirror_index]
	if circle_ready and _inside_circle(destination, circle_center, circle_radius):
		state = State.TRAPPED
		manifest_left = INF
	return destination


func _nearest_prey(at: Vector3, preys: Array[Dictionary]) -> int:
	var nearest := 0
	var gap := INF
	for prey in preys:
		var id := int(prey.get("id", 0))
		if id == 0:
			continue
		var distance := at.distance_to(prey.at)
		if distance < gap:
			nearest = id
			gap = distance
	return nearest if gap < 3.2 else 0


func _prey(id: int, preys: Array[Dictionary]) -> Dictionary:
	for prey in preys:
		if int(prey.get("id", 0)) == id:
			return prey
	return {}


func _inside_circle(at: Vector3, center: Vector3, radius: float) -> bool:
	var flat := Vector2(at.x - center.x, at.z - center.z)
	return flat.length() <= radius
