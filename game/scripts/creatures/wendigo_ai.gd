## Cérebro do Wendigo. Só o anfitrião executa. Três marcas: observa das copas,
## é atraído pelo calor (mas não atravessa o fogo) e, em caça, anda pelo chão
## seguindo a malha de navegação. As vozes imitadas ficam a cargo do caso.
extends RefCounted

enum State { CANOPY, HUNT, FLEE, STUNNED }
enum Cue { NONE, DROP, SCREECH, SNUFF }

const HUNT_SPEED := 3.7
const PROWL_SPEED := 2.2
const FLEE_SPEED := 6.4
const CANOPY_SPEED := 5.0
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
	timer -= delta
	match state:
		State.STUNNED:
			if timer <= 0.0:
				flee(at, 4.0)
			return Vector3(at.x, 0, at.z)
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
			return Vector3(at.x, 0, at.z)
		var wanted := _perch_near(heat.at if not heat.is_empty() else target)
		if timer <= 0.0:
			timer = rng.randf_range(5.0, 11.0)
			perch = wanted
			if aggression >= 2 or (aggression == 1 and rng.randf() < 0.45):
				drop()
				return Vector3(at.x, 0, at.z)
		return at.move_toward(perch, CANOPY_SPEED * pace * delta)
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
