## Captura do fantasma: agarrão, lembrança, resgate e fim da noite. Só o anfitrião
## decide. O preso anda por uma versão morta do lugar, com outra forma dele à
## procura; o corpo fica escondido no mapa real, frio e audível para o parceiro.
extends RefCounted

const Stage := preload("res://scripts/ai/stage_props.gd")

enum Phase { GRAB, MEMORY, GONE }

signal entered(peer: int)
## A forma dele viu o preso: o prazo encolhe.
signal spotted(peer: int)
signal freed(peer: int, rescued: bool)
signal expired(peer: int)
signal lost()
signal sounded(kind: StringName, at: Vector3)
signal echo(peer: int, index: int)

const GRAB_SECONDS := 2.6
const LIMIT := 180.0
const SPOTTED_COST := 30.0
const SOLO_SECONDS := Vector2(22, 30)
const RESCUE_SECONDS := 3.0
const RESCUE_REACH := 1.8
const AFTER_HEALTH := 100
const SOLO_HEALTH := 60
const KNOCK_EVERY := Vector2(9, 15)
## A forma dele na lembrança.
const SHADE_SPEED := 1.5
const SHADE_SIGHT := 9.0
const SHADE_SECONDS := 0.8
const SHADE_CONE := 55.0
const ECHO_REACH := 3.2

var stage: Stage
var rng := RandomNumberGenerator.new()
var solo := true
## Capturas que perdem a noite: 2 no solo, 3 na dupla.
var limit := 2
## Capturas somadas na noite.
var count := 0
## peer -> {phase, left, body, rescue, rescuer, shade, shade_yaw, seen, knock, echoes}
var held: Dictionary = {}


func begin(alone: bool) -> void:
	solo = alone
	limit = 2 if alone else 3
	count = 0
	held.clear()


func phase_of(peer: int) -> int:
	return held[peer].phase if held.has(peer) else -1


## O parceiro caiu ou voltou no meio da noite. As capturas ficam, mas quem segue só
## sempre aguenta mais uma antes de perder.
func set_party(size: int) -> void:
	var alone := size < 2
	if alone == solo:
		return
	solo = alone
	limit = maxi(2, count + 2) if alone else maxi(3, count + 1)
	if alone:
		for one: Dictionary in held.values():
			if one.phase == Phase.MEMORY:
				one.left = minf(one.left, SOLO_SECONDS.y)
			elif one.phase == Phase.GONE:
				one.phase = Phase.MEMORY
				one.left = SOLO_SECONDS.x


## Alguém agora na lembrança? Enquanto houver, o parceiro só é assombrado.
func someone_inside() -> bool:
	return held.values().any(func(one: Dictionary) -> bool: return one.phase != Phase.GONE)


func take(prey: Dictionary, hunters: Array[Dictionary]) -> void:
	count += 1
	prey.free = false
	prey.held = true
	prey.hidden = -1
	held[prey.id] = {"phase": Phase.GRAB, "left": GRAB_SECONDS, "body": _hide_body(prey, hunters), "rescue": 0.0, "rescuer": 0,
		"shade": stage.lair, "shade_yaw": 0.0, "seen": 0.0, "knock": 4.0, "echoes": [], "goal": stage.lair}
	var all_held := hunters.all(func(other: Dictionary) -> bool: return not other.free)
	if count >= limit or not solo and all_held:
		lost.emit()


## Canto longe do parceiro e fora da vista de todos.
func _hide_body(prey: Dictionary, hunters: Array[Dictionary]) -> Vector3:
	var best := stage.lair
	var most := -INF
	var places: Array = [stage.body_spots]
	if stage.body_spots.is_empty():
		places = stage.rooms.map(func(room: Dictionary) -> Array: return room.corners)
	for corners: Array in places:
		for corner: Vector3 in corners:
			var score := rng.randf() * 4.0
			for other in hunters:
				var gap := corner.distance_to(other.at)
				score += minf(gap, 14.0)
				if stage.clear(other.at, corner):
					score -= 8.0
			if corner.distance_to(prey.at) < 5.0:
				score -= 6.0
			if score > most:
				most = score
				best = corner
	return best


## Frio do corpo escondido, para o parceiro seguir.
func chill_at(at: Vector3) -> float:
	var most := 0.0
	for one: Dictionary in held.values():
		if one.phase == Phase.MEMORY:
			most = maxf(most, 1.0 - at.distance_to(one.body) / 8.0)
	return clampf(most, 0.0, 1.0)


## O parceiro segura ou solta o botão junto do corpo.
func hold(rescuer: Dictionary, on: bool) -> void:
	for one: Dictionary in held.values():
		if one.phase == Phase.MEMORY and (not on or (one.body as Vector3).distance_to(rescuer.at) <= RESCUE_REACH):
			one.rescuer = rescuer.id if on else 0
			if not on:
				one.rescue = 0.0


func tick(delta: float, hunters: Array[Dictionary]) -> void:
	for peer: int in held.keys():
		var one: Dictionary = held[peer]
		var prey := {}
		var rescuer := {}
		for other in hunters:
			if other.id == peer:
				prey = other
			if other.id == one.rescuer and other.free:
				rescuer = other
		if prey.is_empty():
			held.erase(peer)
			continue
		if one.phase == Phase.GONE:
			continue
		one.left -= delta
		if one.phase == Phase.GRAB:
			if one.left <= 0.0:
				one.phase = Phase.MEMORY
				one.left = rng.randf_range(SOLO_SECONDS.x, SOLO_SECONDS.y) if solo else LIMIT
				if stage.memory_start.is_finite():
					prey.at = stage.memory_start
				one.shade = _far_from(prey.at)
				one.goal = one.shade
				entered.emit(peer)
			continue
		if not rescuer.is_empty() and (one.body as Vector3).distance_to(rescuer.at) <= RESCUE_REACH:
			one.rescue += delta
			if one.rescue >= RESCUE_SECONDS:
				_release(prey, one.body, AFTER_HEALTH, true)
				continue
		else:
			one.rescue = 0.0
			one.rescuer = 0
		if one.left <= 0.0:
			if solo:
				_release(prey, _far_from(prey.at), SOLO_HEALTH, false)
			else:
				one.phase = Phase.GONE
				prey.held = false
				expired.emit(peer)
			continue
		_knock(one, delta)
		_haunt(one, prey, delta)
		for i in range(stage.echoes.size()):
			if not i in one.echoes and (stage.echoes[i].at as Vector3).distance_to(prey.at) < ECHO_REACH:
				one.echoes.append(i)
				echo.emit(peer, i)


func _release(prey: Dictionary, at: Vector3, health: int, rescued: bool) -> void:
	held.erase(prey.id)
	prey.at = at
	prey.health = health
	prey.free = true
	prey.held = false
	freed.emit(prey.id, rescued)


## O corpo respira e bate: é o som que o parceiro segue.
func _knock(one: Dictionary, delta: float) -> void:
	one.knock -= delta
	if one.knock <= 0.0 and not solo:
		one.knock = rng.randf_range(KNOCK_EVERY.x, KNOCK_EVERY.y)
		sounded.emit(&"body", one.body)


## A forma dele ronda a lembrança e procura o preso.
func _haunt(one: Dictionary, prey: Dictionary, delta: float) -> void:
	var at: Vector3 = one.shade
	if at.distance_to(one.goal) < 0.3:
		one.goal = _near(prey.at) if rng.randf() < 0.5 else _any()
	var steps := stage.path(at, one.goal)
	var next := at.move_toward(Vector3(steps[0].x, at.y, steps[0].z), SHADE_SPEED * delta)
	var way := next - at
	if way.length() > 0.0001:
		one.shade_yaw = atan2(-way.x, -way.z)
	one.shade = next
	var offset: Vector3 = prey.at - next
	var ahead := Vector3(-sin(one.shade_yaw), 0, -cos(one.shade_yaw))
	var visible: bool = offset.length() < SHADE_SIGHT and stage.clear(next, prey.at) \
		and (offset.length() < 1.5 or ahead.angle_to(Vector3(offset.x, 0, offset.z)) < deg_to_rad(SHADE_CONE))
	one.seen = one.seen + delta if visible else maxf(0.0, one.seen - delta)
	if one.seen >= SHADE_SECONDS:
		one.seen = 0.0
		if not solo:
			one.left = maxf(one.left - SPOTTED_COST, 1.0)
		one.shade = _far_from(prey.at)
		one.goal = one.shade
		spotted.emit(prey.id)


func _far_from(at: Vector3) -> Vector3:
	var best := stage.lair
	var most := -INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var score := minf(spot.distance_to(at), 16.0) + rng.randf() * 3.0 - (6.0 if stage.clear(at, spot) else 0.0)
		if score > most:
			most = score
			best = spot
	return best


func _near(at: Vector3) -> Vector3:
	var best := stage.lair
	var gap := INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		if spot.distance_to(at) < gap:
			gap = spot.distance_to(at)
			best = spot
	return best


func _any() -> Vector3:
	var ids := stage.graph.get_point_ids()
	return stage.graph.get_point_position(ids[rng.randi_range(0, ids.size() - 1)])
