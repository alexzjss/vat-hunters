## Por onde a Mulher de Branco anda: os sinais das duas primeiras etapas, a
## espreita da terceira e a perseguição dentro do casarão. Sem cena nem rede;
## quem usa é o anfitrião. Números *proposta*, sem calibrar em partida.
extends RefCounted

enum Mode { AWAY, SIGN, VOICE, STALK, CHASE }

const HOUSE := Rect2(-32.2, 5.8, 14.4, 18.4)
const UPSTAIRS := 1.6
const CHASE_SPEED := 2.7
const STALK_SPEED := 1.7
const REACH := 1.1
const CHASE_DAMAGE := 30
const STALK_DAMAGE := 15
const CHASE_REST := 6.0
const IRON_REST := 8.0
const SALT_RADIUS := 1.5
## Onde ela se deixa ver de longe na primeira etapa.
const SIGN_SPOTS: Array[Vector3] = [
	Vector3(2.0, 0, 56), Vector3(-19.5, 3.3, 15), Vector3(0, 0, -45), Vector3(-10, 0, 27), Vector3(3, 0, -112),
]
## Pontos do casarão por onde ela caminha, e as ligações entre eles.
const NODES: Array[Vector3] = [
	Vector3(-17, 0, 15), Vector3(-20, 0, 15), Vector3(-21.5, 0, 15), Vector3(-28.5, 0, 15), # 0-3 entrada e corredor
	Vector3(-21.5, 0, 11), Vector3(-24, 0, 10.5), Vector3(-28.5, 0, 10.5), # 4-6 sala e cozinha
	Vector3(-21.5, 0, 18), Vector3(-18.7, 0, 18.2), Vector3(-18.7, 0, 21), Vector3(-24.3, 3.3, 21), # 7-10 escada
	Vector3(-24.3, 3.3, 18), Vector3(-24.3, 3.3, 15), Vector3(-21.5, 3.3, 15), Vector3(-28.5, 3.3, 15), # 11-14
	Vector3(-28.5, 3.3, 10), Vector3(-21.5, 3.3, 10), Vector3(-28.5, 3.3, 19), # 15-17 banheiro e quartos
]
const LINKS := [[0, 1], [1, 2], [2, 3], [2, 4], [4, 5], [5, 6], [6, 3], [2, 7], [7, 8], [8, 9], [9, 10], [10, 11], [11, 12],
	[12, 13], [13, 14], [14, 15], [13, 16], [14, 17]]

var mode := Mode.AWAY
var position := Vector3.ZERO
## Segundos até a próxima aparição e quanto a atual ainda dura.
var wait := 20.0
var left := 0.0
var rng := RandomNumberGenerator.new()


func visible() -> bool:
	return mode == Mode.SIGN or mode == Mode.STALK or mode == Mode.CHASE


static func in_house(at: Vector3) -> bool:
	return HOUSE.has_point(Vector2(at.x, at.z))


## Some por um tempo: barra de ferro, golpe dado ou fim de uma aparição.
func repel(seconds: float) -> void:
	mode = Mode.AWAY
	wait = seconds
	left = 0.0


## `stage` é a etapa da ficha em aberto (1 a 3); `targets` são {id, at, back}
## (back é o lado das costas); `salts`, os círculos no chão. Devolve o id de
## quem ela tocou neste passo, ou 0.
func advance(delta: float, stage: int, chasing: bool, targets: Array, salts: Array, pace := 1.0) -> int:
	if targets.is_empty():
		return 0
	if chasing:
		return _chase(delta, targets, salts, pace)
	if mode == Mode.CHASE:
		repel(12.0)
	if mode == Mode.AWAY:
		wait -= delta
		if wait <= 0.0:
			_appear(stage, targets[rng.randi() % targets.size()])
		return 0
	left -= delta
	var nearest := _nearest(targets)
	var touched := 0
	if mode == Mode.STALK:
		_step(nearest.at, STALK_SPEED * pace * delta, salts)
		if position.distance_to(nearest.at) < REACH:
			touched = nearest.id
			left = 0.0
	elif mode == Mode.SIGN and position.distance_to(nearest.at) < 9.0:
		left = 0.0
	if left <= 0.0:
		repel(rng.randf_range(40.0, 55.0) if mode == Mode.STALK else rng.randf_range(20.0, 34.0))
	return touched


func _appear(stage: int, target: Dictionary) -> void:
	if stage <= 1:
		var far := SIGN_SPOTS.filter(func(spot: Vector3) -> bool:
			var gap := spot.distance_to(target.at)
			return gap > 14.0 and gap < 60.0)
		if far.is_empty():
			wait = 8.0
			return
		mode = Mode.SIGN
		position = far[rng.randi() % far.size()]
		left = 3.5
	elif stage == 2:
		mode = Mode.VOICE
		position = target.at + target.back * 4.0
		left = 0.5
	else:
		mode = Mode.STALK
		position = target.at + target.back * 8.0
		left = 6.0


func _chase(delta: float, targets: Array, salts: Array, pace: float) -> int:
	var inside := targets.filter(func(target: Dictionary) -> bool: return in_house(target.at))
	if mode != Mode.CHASE:
		if mode == Mode.AWAY and wait > 0.0 and wait <= CHASE_REST + IRON_REST:
			wait -= delta
			return 0
		if inside.is_empty():
			return 0
		mode = Mode.CHASE
		position = _farthest(inside[0].at)
		return 0
	if inside.is_empty():
		# Fora de casa ela espera na porta.
		_step(NODES[1], CHASE_SPEED * pace * delta, salts)
		return 0
	var prey := _nearest(inside)
	_step(_next_point(prey.at), CHASE_SPEED * pace * delta, salts)
	if position.distance_to(prey.at) < REACH:
		repel(CHASE_REST)
		return prey.id
	return 0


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
		if absf(circle.y - next.y) < UPSTAIRS and Vector2(next.x - circle.x, next.z - circle.z).length() < SALT_RADIUS \
				and next.distance_to(circle) < position.distance_to(circle):
			return
	position = next


static func closest_node(at: Vector3) -> int:
	var best := 0
	var score := INF
	for i in range(NODES.size()):
		# Andar errado pesa muito.
		var gap := Vector2(at.x - NODES[i].x, at.z - NODES[i].z).length() + absf(at.y - NODES[i].y) * 6.0
		if gap < score:
			score = gap
			best = i
	return best


## Próximo ponto do caminho até `goal`; direto quando já está no mesmo trecho.
func _next_point(goal: Vector3) -> Vector3:
	var from := closest_node(position)
	var to := closest_node(goal)
	if from == to:
		return goal
	# Busca em largura de trás para a frente: o pai de `from` é o próximo passo.
	var parent := {to: to}
	var queue := [to]
	while not queue.is_empty():
		var node: int = queue.pop_front()
		for link: Array in LINKS:
			if not node in link:
				continue
			var other: int = link[1] if link[0] == node else link[0]
			if not parent.has(other):
				parent[other] = node
				queue.append(other)
	var next: int = parent[from]
	# Já encostada no nó atual ou além dele, segue adiante.
	if position.distance_to(NODES[from]) > 0.15 and position.distance_to(NODES[next]) > NODES[from].distance_to(NODES[next]):
		return NODES[from]
	return NODES[next]


func _farthest(from: Vector3) -> Vector3:
	var best := NODES[0]
	for node: Vector3 in NODES:
		if node.distance_to(from) > best.distance_to(from):
			best = node
	return best
