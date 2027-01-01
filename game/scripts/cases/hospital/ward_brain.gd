## O cérebro da B4 com o que é do Cabeça-Crua: anda pelos canos, não entra em ala acesa e só
## persegue o que ouve. Quem para a tempo some para ele; quem para tarde, não.
extends "res://scripts/ai/creature_brain.gd"

const WardStage := preload("res://scripts/cases/hospital/ward_stage.gd")

## Parado há mais que isto, ninguém é ouvido.
const STILL := 0.5
## Parar com ele mais perto que isto já é tarde.
const TOO_LATE := 3.2
const SNIFF := [0.0, 8.0, 11.0]
## Longe de todos, ele sai por outro ralo.
const LEASH := 30.0
## Quanto a borda da luz gasta da perseguição.
const EDGE_COST := 4.0

## Tem a presa na mão: parar não adianta mais.
var grip := false
var _turn := 0.0


func _here() -> WardStage:
	return stage as WardStage


## Se há luz ou escada no caminho, ele vai pelos canos e já sai perto.
func go(to: Vector3) -> void:
	super(to)
	var last := at
	for point in stage.path(at, to):
		var blocked := WardStage.level_of(point) != WardStage.level_of(at)
		for k in range(1, 4):
			blocked = blocked or _here().lit_at(last.lerp(point, k / 3.0))
		if blocked:
			at = to
			return
		last = point


func tick(delta: float, preys: Array[Dictionary]) -> void:
	if _here().lit_at(at) and not state in [State.BANISH, State.GRAB, State.RECOVER]:
		# Acenderam a ala com ele dentro: some pelo ralo mais perto.
		var was := hunting()
		if shown:
			sounded.emit(&"flee", at)
		vanish(5.0)
		at = _here().dark_point(at)
		if was:
			hunt_over.emit(false)
	super(delta, preys)


## Na rodada perdida do primeiro ato ele chega ao rosto, e não some por estar perto.
func _perform(delta: float, preys: Array[Dictionary]) -> void:
	var real := act
	if _show.get("close", false):
		act = 3
	super(delta, preys)
	act = real


func _move(to: Vector3, step: float) -> void:
	var before := at
	var next := _here().step(at, to, step)
	if _here().lit_at(next):
		# Para na borda do escuro e espera ali.
		_hunt_left -= step / maxf(profile.hunt_speed, 0.1) * EDGE_COST
		if state == State.HUNT:
			clip = &"stare"
		_face(to - at)
		return
	at = next
	speed_now = maxf(speed_now, step)
	if before.distance_to(at) < 5.0:
		_face(at - before)


func _lurk(delta: float, preys: Array[Dictionary]) -> void:
	var free := preys.filter(func(prey: Dictionary) -> bool: return prey.free and not prey.get("away", false))
	if free.is_empty():
		return
	if free.all(func(prey: Dictionary) -> bool: return at.distance_to(prey.at) > LEASH):
		at = _shadow(free[rng.randi_range(0, free.size() - 1)])
		_path.clear()
		_wander = 0.0
	var known: Array[Dictionary] = []
	known.assign(free)
	super(delta, known)


## Perto, no escuro e fora da vista.
func _shadow(prey: Dictionary) -> Vector3:
	var best := at
	var score := INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		if _here().lit_at(spot):
			continue
		var off := absf(_here().far(spot, prey.at) - 9.0) + (5.0 if stage.clear(spot, prey.at) else 0.0)
		if off < score:
			best = spot
			score = off
	return best


# --- caçar pelo som ---

func hears(prey: Dictionary) -> bool:
	return prey.free and float(prey.get("still", 0.0)) < STILL and at.distance_to(prey.at) < maxf(float(prey.noise), 2.2)


func sees(prey: Dictionary) -> bool:
	return (grip or hears(prey)) and stage.clear(at, prey.at)


func hunt(peer: int, roar := false) -> void:
	super(peer, roar)
	grip = false


func _chase(delta: float, preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	if not prey.is_empty():
		var gap := at.distance_to(prey.at)
		if float(prey.get("still", 0.0)) < STILL:
			grip = gap < TOO_LATE and stage.clear(at, prey.at)
		elif not grip:
			_last_seen = prey.at
			_begin_search(prey)
			return
	super(delta, preys)


func _begin_search(prey: Dictionary) -> void:
	super(prey)
	timer = SNIFF[act - 1]
	_turn = rng.randf() * TAU
	sounded.emit(&"sniff", at)


## Procura em volta de quem está parado, a um passo, sem saber.
func _search(delta: float, preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	if prey.is_empty():
		_give_up()
		return
	if sees(prey) or float(prey.get("still", 0.0)) < STILL and at.distance_to(prey.at) < 2.6:
		state = State.HUNT
		grip = at.distance_to(prey.at) < TOO_LATE
		_lost = 0.0
		return
	if timer <= 0.0:
		sounded.emit(&"bored", at)
		_give_up()
		return
	clip = &"creep"
	_turn += delta * 0.55
	var ring := _last_seen + Vector3(cos(_turn), 0, sin(_turn)) * 1.5
	if at.distance_to(_last_seen) > 2.4 or not stage.clear(at, ring):
		ring = _last_seen
	if at.distance_to(_last_seen) > 1.3 or ring != _last_seen:
		_walk(ring, profile.walk_speed * 2.0 * delta)


func _give_up() -> void:
	grip = false
	super()


func chase_clip() -> StringName:
	return &"run"
