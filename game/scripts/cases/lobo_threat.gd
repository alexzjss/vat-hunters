## A fera do Caso 6: espreita na vila e na mata, força as aberturas da igreja e,
## na caçada, os dois lobos no curtume. Sem cena nem rede; quem usa é o anfitrião.
## Números *proposta*, sem calibrar em partida.
extends RefCounted

const LoboMap := preload("res://scripts/cases/lobo_map.gd")

enum Mode { AWAY, SIGN, BREATH, STALK }

const STALK_SPEED := 2.3
const SIEGE_SPEED := 4.2
const HUNT_SPEED := 2.2
const CHARGE_SPEED := 4.6
const REACH := 1.25
const STALK_DAMAGE := 15
const SIEGE_DAMAGE := 25
const HUNT_DAMAGE := 30
const SALT_RADIUS := 1.5
## Sinais de longe na primeira etapa: fim de rua, beira da mata, curva de trilha.
const SIGN_SPOTS: Array[Vector3] = [
	Vector3(0, 0, -50), Vector3(0, 0, 14), Vector3(-6, 0, -48), Vector3(14, 0, -54), Vector3(-30, 0, -50),
	Vector3(28, 0, -72), Vector3(11, 0, -82), Vector3(8, 0, -130), Vector3(-30, 0, -76), Vector3(-52, 0, -94),
	Vector3(3, 0, -112), Vector3(34, 0, -84),
]

var mode := Mode.AWAY
var position := Vector3.ZERO
## Segundos até a próxima aparição e quanto a atual ainda dura.
var wait := 25.0
var left := 0.0
var rng := RandomNumberGenerator.new()


func visible() -> bool:
	return mode == Mode.SIGN or mode == Mode.STALK


func repel(seconds: float) -> void:
	mode = Mode.AWAY
	wait = seconds
	left = 0.0


## Dentro de casa ou da igreja a fera da espreita não entra.
static func indoors(at: Vector3) -> bool:
	var point := Vector2(at.x, at.z)
	for owner_id: String in LoboMap.HOUSES:
		var rect := Rect2((LoboMap.HOUSES[owner_id] as Vector2) - LoboMap.HOUSE_SIZE * 0.5, LoboMap.HOUSE_SIZE)
		if rect.has_point(point):
			return true
	return LoboMap.CHURCH.has_point(point) or LoboMap.CABIN.has_point(point)


## `stage` é a etapa da ficha em aberto (1 a 3); `targets` são {id, at, back};
## `salts`, os círculos no chão. Devolve o id de quem foi tocado, ou 0.
func stalk(delta: float, stage: int, targets: Array, salts: Array, pace := 1.0) -> int:
	if targets.is_empty():
		return 0
	if mode == Mode.AWAY:
		wait -= delta
		if wait <= 0.0:
			_appear(stage, targets[rng.randi() % targets.size()])
		return 0
	left -= delta
	var nearest := _nearest(targets)
	var touched := 0
	if mode == Mode.STALK:
		if not indoors(nearest.at):
			_step(nearest.at, STALK_SPEED * pace * delta, salts)
			if position.distance_to(nearest.at) < REACH:
				touched = nearest.id
				left = 0.0
	elif mode == Mode.SIGN and position.distance_to(nearest.at) < 10.0:
		left = 0.0
	if left <= 0.0:
		repel(rng.randf_range(45.0, 65.0) if mode == Mode.STALK else rng.randf_range(24.0, 40.0))
	return touched


func _appear(stage: int, target: Dictionary) -> void:
	if stage <= 1:
		var far := SIGN_SPOTS.filter(func(spot: Vector3) -> bool:
			var gap := spot.distance_to(target.at)
			return gap > 14.0 and gap < 50.0)
		if far.is_empty():
			wait = 8.0
			return
		mode = Mode.SIGN
		position = far[rng.randi() % far.size()]
		left = 3.5
	elif stage == 2:
		mode = Mode.BREATH
		position = target.at + target.back * 4.0
		left = 0.5
	else:
		mode = Mode.STALK
		position = target.at + target.back * 9.0
		left = 7.0


func _nearest(targets: Array) -> Dictionary:
	var best: Dictionary = targets[0]
	for target: Dictionary in targets:
		if position.distance_to(target.at) < position.distance_to(best.at):
			best = target
	return best


## Sal no chão barra o passo que entraria no círculo.
func _step(to: Vector3, length: float, salts: Array) -> void:
	var next := position.move_toward(to, length)
	for circle: Vector3 in salts:
		if Vector2(next.x - circle.x, next.z - circle.z).length() < SALT_RADIUS and next.distance_to(circle) < position.distance_to(circle):
			return
	position = next


# --- cerco ---

## Qual abertura a fera força agora, e se já chegou nela.
var opening := 0
var at_opening := false
var _path: Array[Vector3] = []
var _linger := 0.0


func start_siege() -> void:
	mode = Mode.STALK
	position = Vector3(0, 0, -36)
	opening = 0
	at_opening = false
	_path = [LoboMap.OPENINGS[0].outside]
	_linger = 0.0
	wait = 6.0


## Depois de um golpe, do giz ou do sal, ela larga a abertura e procura outra.
func leave_opening(pause := 0.0) -> void:
	var others := [0, 1, 2]
	others.erase(opening)
	var from := opening
	opening = others[rng.randi() % others.size()]
	at_opening = false
	_path = []
	# Entre lados opostos da igreja ela passa pelos dois cantos da frente.
	if from == 1:
		_path.append(LoboMap.CORNERS[0])
	elif from == 2:
		_path.append(LoboMap.CORNERS[1])
	if opening == 1:
		_path.append(LoboMap.CORNERS[0])
	elif opening == 2:
		_path.append(LoboMap.CORNERS[1])
	_path.append(LoboMap.OPENINGS[opening].outside)
	wait = pause


func siege(delta: float, pace: float) -> void:
	if wait > 0.0:
		wait -= delta
		return
	if not _path.is_empty():
		position = position.move_toward(_path[0], SIEGE_SPEED * pace * delta)
		if position.distance_to(_path[0]) < 0.05:
			_path.remove_at(0)
		return
	at_opening = true
	_linger += delta
	if _linger > 11.0:
		_linger = 0.0
		leave_opening()


# --- caçada ---

## Um lobo solto no curtume: ronda, investe, recua.
class Beast:
	extends RefCounted
	var position := Vector3.ZERO
	var goal := Vector3.ZERO
	var charging := false
	var stun := 0.0
	var rest := 0.0

	func _init(at: Vector3) -> void:
		position = at
		goal = at

	func advance(delta: float, targets: Array, salts: Array, rng: RandomNumberGenerator, pace: float) -> int:
		if stun > 0.0:
			stun -= delta
			return 0
		rest -= delta
		var yard: Rect2 = LoboMap.YARD.grow(-0.8)
		var prey := {}
		for target: Dictionary in targets:
			if LoboMap.YARD.grow(5.0).has_point(Vector2(target.at.x, target.at.z)):
				if prey.is_empty() or position.distance_to(target.at) < position.distance_to(prey.at):
					prey = target
		if not prey.is_empty() and rest <= 0.0:
			charging = true
		if charging and prey.is_empty():
			charging = false
		var to: Vector3 = prey.at if charging else goal
		if not charging and position.distance_to(goal) < 0.4:
			goal = Vector3(rng.randf_range(yard.position.x, yard.end.x), 0, rng.randf_range(yard.position.y, yard.end.y))
			to = goal
		to.y = 0.0
		to.x = clampf(to.x, yard.position.x, yard.end.x)
		to.z = clampf(to.z, yard.position.y, yard.end.y)
		var next := position.move_toward(to, (CHARGE_SPEED if charging else HUNT_SPEED) * pace * delta)
		for circle: Vector3 in salts:
			if Vector2(next.x - circle.x, next.z - circle.z).length() < SALT_RADIUS and next.distance_to(circle) < position.distance_to(circle):
				charging = false
				rest = 3.0
				return 0
		position = next
		if charging and position.distance_to(Vector3(prey.at.x, 0, prey.at.z)) < REACH:
			charging = false
			rest = rng.randf_range(5.0, 8.0)
			return prey.id
		return 0

	func stagger(seconds: float) -> void:
		stun = seconds
		charging = false
		rest = maxf(rest, seconds + 2.0)
