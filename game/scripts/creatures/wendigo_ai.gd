## Cérebro do Wendigo. Só o anfitrião executa. Três marcas: observa das copas,
## é atraído pelo calor (mas não atravessa o fogo) e, em caça, anda pelo chão
## seguindo a malha de navegação. As vozes imitadas ficam a cargo do caso.
extends RefCounted

enum State { CANOPY, HUNT, FLEE, STUNNED }
enum Cue { NONE, DROP, SCREECH, SNUFF }

const HUNT_SPEED := 3.7
const PROWL_SPEED := 2.2
const FLEE_SPEED := 6.4
## Salto entre copas: alcance, velocidade no ar e a parada agarrado no tronco.
const HOP_REACH := 11.0
const LEAP_SPEED := 11.0
const CLING_SECONDS := 0.35
## Do galho ao chão: duração do salto e o agachamento no pouso e antes de subir.
const DROP_SECONDS := 0.6
const CROUCH_SECONDS := 0.45
const HEAT_RANGE := 22.0
const SNUFF_SECONDS := 9.0
const STRIKE_RANGE := 1.55

var state := State.CANOPY
var cue := Cue.NONE
## 0: só observa · 1: desce de vez em quando · 2: caça sem parar.
var aggression := 0
var timer := 8.0
var hunt_left := 0.0
var snuff_clock := 0.0
## Índice da fogueira apagada neste passo, ou -1.
var snuffed := -1
var perch := Vector3.ZERO
var goal := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var perches: Array[Vector3] = []
var graph := AStar3D.new()
var canopy_graph := AStar3D.new()
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _leap_at := Vector3.INF
var _leap_clock := 0.0
var _leap_time := 0.0
var _cling := 0.0
var _leap_arc := 0.0
var _wound := false
## Agachado no chão: acabou de pousar ou vai saltar de volta.
var crouched := false


## Solo e dificuldade: multiplica o passo.
var pace := 1.0


func setup(points: Array, links: Array, canopy: Array, seed_value: int) -> void:
	rng.seed = seed_value + 7
	graph.clear()
	for i in range(points.size()):
		graph.add_point(i, points[i])
	for link: Array in links:
		graph.connect_points(link[0], link[1])
	perches.assign(canopy)
	perch = perches[0] if not perches.is_empty() else Vector3.ZERO
	_link_canopy()


## Liga cada poleiro aos que alcança num salto (e sempre aos três mais próximos).
func _link_canopy() -> void:
	canopy_graph.clear()
	for i in range(perches.size()):
		canopy_graph.add_point(i, perches[i])
	for i in range(perches.size()):
		var near: Array = range(perches.size())
		near.sort_custom(func(a: int, b: int) -> bool: return perches[i].distance_squared_to(perches[a]) < perches[i].distance_squared_to(perches[b]))
		for n in range(1, near.size()):
			if n <= 3 or perches[i].distance_to(perches[near[n]]) <= HOP_REACH:
				canopy_graph.connect_points(i, near[n])


## Nas copas ele não desliza: salta de tronco em tronco até o poleiro escolhido.
## Do chão, agacha e sobe num salto até o tronco mais próximo.
func _leap_along(at: Vector3, delta: float) -> Vector3:
	if _leap_time <= 0.0:
		var grounded := at.y < 2.0
		if grounded and not _wound:
			_wound = true
			_cling = CROUCH_SECONDS
		_cling -= delta
		if _cling > 0.0:
			crouched = grounded
			return at
		if canopy_graph.get_point_count() == 0 or (not grounded and at.distance_to(perch) < 0.1):
			return at
		var first := canopy_graph.get_closest_point(at)
		var next := canopy_graph.get_point_position(first)
		if not grounded:
			var path := canopy_graph.get_point_path(first, canopy_graph.get_closest_point(perch))
			next = perch
			if path.size() > 1:
				next = path[0] if at.distance_to(path[0]) > 2.0 and at.distance_to(path[1]) > HOP_REACH else path[1]
		_wound = false
		_jump(at, next, maxf(0.35, at.distance_to(next) / LEAP_SPEED) / pace,
			0.25 + at.distance_to(next) * 0.03)
	return _fly(delta)


func _jump(from: Vector3, to: Vector3, seconds: float, arc: float) -> void:
	_leap_from = from
	_leap_to = to
	_leap_at = from
	_leap_clock = 0.0
	_leap_time = seconds
	_leap_arc = arc


func _fly(delta: float) -> Vector3:
	_leap_clock += delta
	var t := minf(_leap_clock / _leap_time, 1.0)
	_leap_at = _leap_from.lerp(_leap_to, t) + Vector3.UP * sin(t * PI) * _leap_arc
	if t >= 1.0:
		_leap_time = 0.0
		_leap_at = _leap_to
		_cling = CLING_SECONDS if _leap_to.y > 2.0 else CROUCH_SECONDS
	return _leap_at


## Portas fechadas: cortam as ligações que as atravessam.
func set_barrier(z: float, open: bool) -> void:
	for id in graph.get_point_ids():
		for other in graph.get_point_connections(id):
			var a := graph.get_point_position(id)
			var b := graph.get_point_position(other)
			if (a.z - z) * (b.z - z) <= 0.0 and a.z != b.z:
				graph.set_point_disabled(id if a.z < z else other, not open)


func grounded_state() -> bool:
	return state != State.CANOPY


func flee(from: Vector3, seconds: float) -> void:
	state = State.FLEE
	timer = seconds
	var best := -1.0
	for id in graph.get_point_ids():
		var distance := graph.get_point_position(id).distance_to(from)
		if not graph.is_point_disabled(id) and distance > best and distance < 30.0:
			best = distance
			goal = graph.get_point_position(id)


func stun(seconds: float) -> void:
	state = State.STUNNED
	timer = seconds


func drop() -> void:
	if state == State.CANOPY:
		state = State.HUNT
		hunt_left = rng.randf_range(10.0, 16.0)
		cue = Cue.DROP


## preys: [{"at": Vector3}] · fires: [{"at": Vector3, "radius": float, "campfire": int}]
func advance(delta: float, at: Vector3, preys: Array[Dictionary], fires: Array[Dictionary]) -> Vector3:
	cue = Cue.NONE
	snuffed = -1
	crouched = false
	timer -= delta
	# Derrubado, levado pelo bote ou reposicionado: o salto em curso já não vale.
	if _leap_time > 0.0 and at.distance_to(_leap_at) > 0.5:
		_leap_time = 0.0
	match state:
		State.STUNNED:
			if timer <= 0.0:
				flee(at, 4.0)
			# Derrubado do galho, ele cai em vez de surgir no chão.
			return Vector3(at.x, move_toward(at.y, 0.0, 16.0 * delta), at.z)
		State.FLEE:
			if timer <= 0.0:
				state = State.CANOPY if aggression < 2 and at.z > -64.0 else State.HUNT
				timer = rng.randf_range(6.0, 12.0)
				hunt_left = rng.randf_range(10.0, 16.0)
				return at
			return _walk(at, goal, FLEE_SPEED * delta, fires)
	var prey := _nearest(at, preys)
	if prey.is_empty():
		return at
	var target: Vector3 = prey.at
	var heat := _heat(at, fires)
	if state == State.CANOPY:
		if target.z < -66.0:
			# Na mina não há copas: ele entra andando.
			state = State.HUNT
			hunt_left = 12.0
			return at
		var wanted := _perch_near(heat.at if not heat.is_empty() else target)
		if timer <= 0.0:
			timer = rng.randf_range(5.0, 11.0)
			perch = wanted
			if aggression >= 2 or (aggression == 1 and rng.randf() < 0.45):
				drop()
				return at
		return _leap_along(at, delta)
	# Desce saltando na direção da presa e se recompõe agachado.
	if _leap_time > 0.0:
		return _fly(delta)
	if at.y > 0.1:
		var toward := Vector3(target.x - at.x, 0, target.z - at.z).limit_length(2.5)
		_jump(at, Vector3(at.x, 0, at.z) + toward, DROP_SECONDS, 0.7)
		return _fly(delta)
	if _cling > 0.0:
		_cling -= delta
		crouched = true
		return at
	hunt_left -= delta
	if aggression < 2 and hunt_left <= 0.0:
		state = State.CANOPY
		timer = rng.randf_range(8.0, 15.0)
		perch = _perch_near(target)
		return at
	if not heat.is_empty():
		var edge: float = heat.radius + 0.6
		var flat := Vector3(at.x - heat.at.x, 0, at.z - heat.at.z)
		# Presa dentro da luz: ronda a borda e, se for fogueira, apaga.
		if target.distance_to(heat.at) < heat.radius:
			if flat.length() <= edge + 0.8 and int(heat.campfire) >= 0:
				snuff_clock += delta
				if snuff_clock >= SNUFF_SECONDS:
					snuff_clock = 0.0
					snuffed = heat.campfire
					cue = Cue.SNUFF
			var side := flat.normalized() if flat.length() > 0.1 else Vector3.RIGHT
			return _walk(at, heat.at + side.rotated(Vector3.UP, 0.5) * edge, PROWL_SPEED * delta, fires)
	snuff_clock = 0.0
	return _walk(at, target, (HUNT_SPEED if aggression >= 2 else PROWL_SPEED) * delta, fires)


## Calor que o atrai agora: o fogo mais próximo ao alcance.
func _heat(at: Vector3, fires: Array[Dictionary]) -> Dictionary:
	var best := {}
	var gap := HEAT_RANGE
	for fire in fires:
		var distance: float = at.distance_to(fire.at)
		if distance < gap:
			gap = distance
			best = fire
	return best


func _nearest(at: Vector3, preys: Array[Dictionary]) -> Dictionary:
	var best := {}
	var gap := INF
	for prey in preys:
		var distance: float = Vector2(at.x - prey.at.x, at.z - prey.at.z).length()
		if distance < gap:
			gap = distance
			best = prey
	return best


func _perch_near(target: Vector3) -> Vector3:
	var choices: Array[Vector3] = []
	for spot in perches:
		var distance := Vector2(spot.x - target.x, spot.z - target.z).length()
		if distance > 9.0 and distance < 24.0:
			choices.append(spot)
	if choices.is_empty():
		return perch
	return choices[rng.randi_range(0, choices.size() - 1)]


## Passo pela malha; não entra na luz de fogo aceso.
func _walk(at: Vector3, to: Vector3, step: float, fires: Array[Dictionary]) -> Vector3:
	step *= pace
	var flat := Vector3(at.x, 0, at.z)
	var end := Vector3(to.x, 0, to.z)
	var first := graph.get_closest_point(flat)
	var last := graph.get_closest_point(end)
	var next := end
	if first >= 0 and last >= 0 and first != last and flat.distance_to(end) > 4.0:
		var path := graph.get_point_path(first, last)
		var index := 0
		while index < path.size() - 1 and flat.distance_to(path[index]) < 1.2:
			index += 1
		if not path.is_empty():
			next = path[index]
	var moved := flat.move_toward(next, step)
	for fire in fires:
		var center := Vector3(fire.at.x, 0, fire.at.z)
		var reach: float = fire.radius
		if moved.distance_to(center) < reach and moved.distance_to(center) < flat.distance_to(center):
			var away := (flat - center).normalized()
			return center + away * maxf(reach, flat.distance_to(center))
	return moved
