## Um jogador de mentira para simular noites: revista cômodos, para, foge, se
## esconde e usa sal. Serve aos testes e ao modo automático da área de teste.
extends RefCounted

const Stage := preload("res://scripts/ai/stage_props.gd")
const Director := preload("res://scripts/ai/hunt_director.gd")
const WALK := 4.1
const RUN := 6.15

var prey: Dictionary
var director: Director
## Preenchido na área de teste em rede.
var sync: Node
var stage: Stage
var rng := RandomNumberGenerator.new()
var salt := 6
## 0 a 1: chance de reagir ao aviso do golpe.
var skill := 0.75
## Para e olha quando o vê, como faria uma pessoa.
var watches := false
## Vira-se por um instante para um barulho perto.
var heard_at := Vector3.INF
var heard_left := 0.0
var goal := Vector3.ZERO
var wait := 0.0
## Quanto demora para achar o corpo do parceiro.
var rescue_wait := 60.0
var _looking := 0.0
var _path := PackedVector3Array()
var _dodge := false
var _glance := 0.0
var _judged := false
var _hide := -1


func _init(id: int, at: Vector3, of: Director, seed_value: int) -> void:
	director = of
	stage = of.stage
	rng.seed = seed_value
	prey = {"id": id, "at": at, "ahead": Vector3.FORWARD, "lit": true, "noise": 0.0, "hidden": -1, "moving": false,
		"searching": false, "touching": -1, "health": 100, "free": true, "held": false}
	goal = at


func hears(kind: StringName, at: Vector3) -> void:
	if kind in [&"nudge", &"slam", &"drag", &"wood", &"voice", &"breath", &"rage"] and at.distance_to(prey.at) < 12.0:
		heard_at = Vector3(at.x, prey.at.y, at.z)
		heard_left = 2.2


func tick(delta: float) -> void:
	if not prey.free:
		if director.captivity.phase_of(prey.id) == Director.Captivity.Phase.MEMORY:
			# Na lembrança também se anda, longe da forma dele.
			prey.lit = false
			_search(delta)
			prey.touching = -1
		return
	if _rescue(delta):
		return
	var before: Vector3 = prey.at
	var brain := director.brain
	var chased: bool = brain.hunting() and brain.target == prey.id
	prey.touching = -1
	if chased:
		_flee(delta)
	else:
		_judged = false
		_glance = 0.0
		if prey.hidden >= 0:
			# Espera a poeira baixar antes de sair.
			wait -= delta
			if wait <= 0.0:
				prey.at = stage.hides[prey.hidden].front
				prey.hidden = -1
				prey.lit = true
			prey.moving = false
			prey.noise = 0.0
			return
		if rng.randf() < delta / 260.0:
			_hide_near()
		_search(delta)
		_handle_things(delta)
	var moved: Vector3 = prey.at - before
	heard_left -= delta
	if heard_left > 0.0 and not chased and prey.hidden < 0 and heard_at.distance_to(prey.at) > 0.5:
		prey.at = before
		prey.moving = false
		prey.noise = 0.0
		prey.ahead = (prey.ahead as Vector3).slerp((heard_at - (prey.at as Vector3)).normalized(), minf(1.0, 3.0 * delta)).normalized()
		return
	if watches and brain.shown and not chased and stage.clear(prey.at, brain.at, false, true) \
			and (prey.ahead as Vector3).angle_to(brain.at - prey.at) < deg_to_rad(70.0):
		# Reparou nele: para e vira devagar para olhar.
		prey.at = before
		prey.moving = false
		prey.noise = 0.0
		prey.ahead = (prey.ahead as Vector3).slerp(((brain.at - prey.at) as Vector3).normalized(), minf(1.0, 1.6 * delta)).normalized()
		return
	var speed := moved.length() / delta
	prey.moving = speed > 0.3
	prey.noise = 16.0 if speed > 5.0 else (6.0 if speed > 0.3 else 0.0)
	if speed > 0.3 and not (watches and brain.state == Director.Brain.State.WARN):
		prey.ahead = (prey.ahead as Vector3).slerp(moved.normalized(), minf(1.0, 8.0 * delta)).normalized() \
			if (prey.ahead as Vector3).dot(moved.normalized()) > -0.95 else moved.normalized()
	elif prey.searching:
		# Revista olhando para o cômodo, de um lado ao outro.
		var room := stage.room_of(prey.at)
		var center: Vector2 = (stage.rooms[room].rect as Rect2).get_center() if room >= 0 else Vector2(6, 1)
		var inward := Vector3(center.x - prey.at.x, 0, center.y - prey.at.z)
		if inward.length() > 0.6:
			var look := inward.normalized().rotated(Vector3.UP, sin(director.clock * 0.6 + prey.id) * 1.1)
			prey.ahead = (prey.ahead as Vector3).lerp(look, minf(1.0, 1.8 * delta)).normalized()


## Procura o corpo do parceiro pelo som e pelo frio.
func _rescue(delta: float) -> bool:
	for peer: int in director.captivity.held:
		var one: Dictionary = director.captivity.held[peer]
		if one.phase != Director.Captivity.Phase.MEMORY:
			continue
		_looking += delta
		if _looking < rescue_wait or prey.hidden >= 0:
			return false
		if (prey.at as Vector3).distance_to(one.body) < 1.2:
			director.captivity.hold(prey, true)
			if watches:
				var down: Vector3 = (one.body as Vector3) - prey.at - Vector3(0, 1.1, 0)
				prey.ahead = (prey.ahead as Vector3).lerp(down.normalized(), minf(1.0, 4.0 * delta)).normalized()
			prey.moving = false
			prey.noise = 0.0
		else:
			var before: Vector3 = prey.at
			_step(one.body, WALK * 0.8 * delta)
			prey.moving = true
			prey.noise = 6.0
			var way: Vector3 = prey.at - before
			if way.length() > 0.001:
				prey.ahead = way.normalized()
		return true
	_looking = 0.0
	return false


## Com medo, às vezes se esconde sem estar sendo caçado.
func _hide_near() -> void:
	for i in range(stage.hides.size()):
		if (stage.hides[i].front as Vector3).distance_to(prey.at) < 5.0 and stage.clear(prey.at, stage.hides[i].front):
			prey.hidden = i
			prey.at = stage.hides[i].at
			prey.lit = false
			wait = rng.randf_range(15.0, 50.0)
			director.hid(prey.id, i, prey.at)
			return


## Leva coisas do fantasma e larga em outro lugar.
func _handle_things(delta: float) -> void:
	for thing in stage.own:
		if thing.holder == prey.id:
			thing.at = prey.at
			if rng.randf() < delta / 50.0:
				thing.holder = 0
		elif prey.touching >= 0 and thing.holder == 0 and (thing.at as Vector3).distance_to(prey.at) < 1.2 and rng.randf() < delta / 25.0:
			thing.holder = prey.id
			director.report(&"object_taken", prey.id)


func _search(delta: float) -> void:
	if (prey.at as Vector3).distance_to(goal) < 0.3:
		if wait <= 0.0:
			prey.searching = rng.randf() < 0.7
			wait = rng.randf_range(4.0, 13.0)
		wait -= delta
		for thing in stage.own:
			if prey.searching and thing.holder == 0 and (thing.at as Vector3).distance_to(prey.at) < 1.2:
				prey.touching = 0
		if wait <= 0.0:
			var ids := stage.graph.get_point_ids()
			goal = stage.graph.get_point_position(ids[rng.randi_range(0, ids.size() - 1)])
			if rng.randf() < 0.3:
				goal = stage.own[rng.randi_range(0, stage.own.size() - 1)].at + Vector3(0.5, 0, 0.5)
			prey.searching = false
		return
	_step(goal, WALK * 0.7 * delta)


func _flee(delta: float) -> void:
	var brain := director.brain
	var gap: float = brain.at.distance_to(prey.at)
	if watches and prey.hidden < 0:
		_glance = _glance + delta
		# Olha de onde veio o grito antes de correr, e encara o braço erguido.
		if _glance < 1.3 or brain.state == Director.Brain.State.WARN:
			prey.ahead = (prey.ahead as Vector3).lerp((brain.at - (prey.at as Vector3)).normalized(), minf(1.0, 6.0 * delta)).normalized()
			if _glance < 1.3:
				return
	if brain.state == Director.Brain.State.WARN:
		if not _judged:
			_judged = true
			_dodge = rng.randf() < skill
		if _dodge and salt > 0 and rng.randf() < 0.02:
			salt -= 1
			director.ward(&"salt", prey.at, 4.0)
			return
		if not _dodge:
			return
	else:
		_judged = false
	if prey.hidden >= 0:
		wait = 6.0
		prey.moving = false
		prey.noise = 0.0
		return
	if _hide < 0 and gap > 6.0:
		for i in range(stage.hides.size()):
			if (stage.hides[i].front as Vector3).distance_to(prey.at) < 9.0 and rng.randf() < 0.01:
				_hide = i
	if _hide >= 0:
		if (prey.at as Vector3).distance_to(stage.hides[_hide].front) < 0.4:
			prey.hidden = _hide
			prey.at = stage.hides[_hide].at
			prey.lit = false
			director.hid(prey.id, _hide, prey.at)
			_hide = -1
			return
		_step(stage.hides[_hide].front, RUN * 0.8 * delta)
		return
	var best := goal
	var far := -INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var score: float = spot.distance_to(brain.at) - (prey.at as Vector3).distance_to(spot) * 0.6
		if score > far:
			far = score
			best = spot
	goal = best
	_step(goal, RUN * 0.8 * delta)


func _step(to: Vector3, step: float) -> void:
	if _path.is_empty() or _path[-1].distance_to(to) > 0.5:
		_path = stage.path(prey.at, to)
	_path[-1] = to
	while _path.size() > 1 and (prey.at as Vector3).distance_to(_path[0]) < 0.2:
		_path.remove_at(0)
	var next: Vector3 = (prey.at as Vector3).move_toward(_path[0], step)
	var door := stage.door_between(prey.at, next)
	if door >= 0 and not stage.doors[door].open:
		if stage.doors[door].held > 0.0:
			goal = prey.at
			_path.clear()
			return
		stage.set_door(door, true)
	prey.at = next
