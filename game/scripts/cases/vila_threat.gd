## Os cinco espantalhos do Caso 7: quatro que caçam e o quinto, Davi, que tenta
## ajudar. Sem cena nem rede; quem usa é o anfitrião. Nenhum deles se mexe
## enquanto alguém olha. Números *proposta*, sem calibrar em partida.
extends RefCounted

enum Mode { POSTED, WALK, STUNNED }
enum Ally { HIDDEN, GUARD, POINT, FREE }

const ENEMIES := 4
const SPEED := 2.3
const CLIMAX_SPEED := 1.5
## Distância (mínima, máxima) do ponto onde surge, por etapa.
const APPEARS := [Vector2(14, 22), Vector2(8, 12), Vector2(9, 14)]
## Até onde chega: espreita, susto e captura.
const REACH := [9.0, 2.2, 1.1]
## Quanto dura uma investida e o descanso entre elas.
const HUNT_SECONDS := 16.0
const REST := [Vector2(16, 26), Vector2(20, 30), Vector2(24, 36)]
const STUN_SECONDS := 9.0
const CLIMAX_STUN := 6.0
const SALT_RADIUS := 1.5
const STUCK_SECONDS := 4.0
const ALLY_REST := Vector2(22, 34)
const ALLY_STAY := 12.0
const ALLY_HURT_SECONDS := 90.0

var rng := RandomNumberGenerator.new()
## Um por inimigo: {home, at, mode, wait, left, stuck, prey}.
var walkers: Array[Dictionary] = []
var ally := Ally.HIDDEN
var ally_at := Vector3.ZERO
var ally_wait := 18.0
var ally_left := 0.0
var ally_point := Vector3.ZERO
## Recebe (ponto) e diz se algum caçador o está olhando.
var observed := func(_at: Vector3) -> bool: return false
## Recebe (de, até) e diz se há parede no meio.
var blocked := func(_from: Vector3, _to: Vector3) -> bool: return false


func setup(homes: Array, seed_value: int) -> void:
	rng.seed = seed_value
	walkers.clear()
	for i in range(ENEMIES):
		walkers.append({"home": homes[i], "at": homes[i], "mode": Mode.POSTED, "wait": 8.0 + i * 7.0, "left": 0.0,
			"stuck": 0.0, "prey": 0})


## Quantos andam ao mesmo tempo: nas duas primeiras etapas, um só.
static func active_limit(stage: int) -> int:
	return 1 if stage <= 2 else 2


func active() -> int:
	return walkers.filter(func(walker: Dictionary) -> bool: return walker.mode == Mode.WALK).size()


func stun(index: int, seconds := STUN_SECONDS) -> void:
	var walker := walkers[index]
	walker.mode = Mode.STUNNED
	walker.wait = seconds


func _send_home(walker: Dictionary, rest: float) -> void:
	walker.mode = Mode.POSTED
	walker.at = walker.home
	walker.wait = rest


## `targets` são {id, at, back, marked, dark}; `circles`, os círculos de sal e de
## fogo no chão (x, y, z, raio). Devolve {caught, scared}: os ids
## de quem foi alcançado neste passo.
func advance(delta: float, stage: int, targets: Array, salts: Array, pace := 1.0) -> Dictionary:
	var events := {"caught": 0, "scared": 0}
	if targets.is_empty():
		return events
	var tier := clampi(stage, 1, 3) - 1
	for walker in walkers:
		match walker.mode:
			Mode.STUNNED:
				walker.wait -= delta
				# Caído até ninguém estar olhando; aí volta para o poste.
				if walker.wait <= 0.0 and not observed.call(walker.at):
					_send_home(walker, _rest(tier))
			Mode.POSTED:
				walker.wait -= delta
				if walker.wait <= 0.0 and active() < active_limit(stage):
					_set_out(walker, tier, targets)
			Mode.WALK:
				_walk(walker, delta, tier, targets, salts, pace, events)
	return events


func _rest(tier: int) -> float:
	var span: Vector2 = REST[tier]
	return rng.randf_range(span.x, span.y)


## Os marcados (quem aceitou a oferta) são procurados primeiro; no escuro, por último.
func _pick(targets: Array) -> Dictionary:
	var marked := targets.filter(func(target: Dictionary) -> bool: return target.marked)
	var lit := targets.filter(func(target: Dictionary) -> bool: return not target.dark)
	var pool: Array = marked if not marked.is_empty() else (lit if not lit.is_empty() else targets)
	return pool[rng.randi() % pool.size()]


func _spot_near(target: Dictionary, span: Vector2) -> Vector3:
	var back: Vector3 = target.back
	for attempt in range(12):
		var turn := rng.randf_range(-1.2, 1.2) * (1.0 + attempt / 4.0)
		var at: Vector3 = target.at + back.rotated(Vector3.UP, turn) * rng.randf_range(span.x, span.y)
		at.y = 0.0
		if not observed.call(at) and not blocked.call(target.at, at):
			return at
	return Vector3.INF


func _set_out(walker: Dictionary, tier: int, targets: Array) -> void:
	var prey := _pick(targets)
	var at := _spot_near(prey, APPEARS[tier])
	if at == Vector3.INF or observed.call(walker.at):
		walker.wait = 3.0
		return
	walker.mode = Mode.WALK
	walker.at = at
	walker.prey = prey.id
	walker.left = HUNT_SECONDS
	walker.stuck = 0.0


func _walk(walker: Dictionary, delta: float, tier: int, targets: Array, salts: Array, pace: float, events: Dictionary) -> void:
	if observed.call(walker.at):
		return
	walker.left -= delta
	var prey: Dictionary = {}
	for target: Dictionary in targets:
		if target.id == walker.prey:
			prey = target
	if prey.is_empty() or walker.left <= 0.0:
		_send_home(walker, _rest(tier))
		return
	var gap: float = walker.at.distance_to(prey.at)
	if gap <= REACH[tier]:
		# Na espreita ele só fica ali, parado, até ser visto ou desistir.
		if tier == 0:
			return
		events["scared" if tier == 1 else "caught"] = prey.id
		_send_home(walker, _rest(tier))
		return
	var next := _step(walker.at, prey.at, SPEED * pace * delta, salts)
	if next == walker.at:
		walker.stuck += delta
		if walker.stuck >= STUCK_SECONDS:
			walker.wait = 0.0
			_set_out(walker, tier, targets)
		return
	walker.stuck = 0.0
	walker.at = next


## Um passo na direção de `to`, contornando parede e sem entrar no sal.
func _step(from: Vector3, to: Vector3, length: float, salts: Array) -> Vector3:
	var heading := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	for turn: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
		var next := from + heading.rotated(Vector3.UP, turn) * length
		if blocked.call(from, next + heading.rotated(Vector3.UP, turn) * 0.4):
			continue
		var salted := false
		for circle: Vector4 in salts:
			var center := Vector3(circle.x, circle.y, circle.z)
			if Vector2(next.x - circle.x, next.z - circle.z).length() < circle.w and next.distance_to(center) < from.distance_to(center):
				salted = true
		if not salted:
			return next
	return from


## No clímax todos vêm para as raízes em chamas. Devolve o índice da raiz
## alcançada, ou -1.
func advance_climax(delta: float, roots: Array, burning: Array, salts: Array, pace := 1.0) -> int:
	var reached := -1
	for walker in walkers:
		if walker.mode == Mode.STUNNED:
			walker.wait -= delta
			if walker.wait <= 0.0:
				walker.mode = Mode.WALK
			continue
		if walker.mode == Mode.POSTED:
			walker.wait -= delta
			if walker.wait <= 0.0:
				walker.mode = Mode.WALK
			continue
		if observed.call(walker.at):
			continue
		var goal := -1
		for i in range(roots.size()):
			if burning[i] and (goal < 0 or walker.at.distance_to(roots[i]) < walker.at.distance_to(roots[goal])):
				goal = i
		if goal < 0:
			continue
		if walker.at.distance_to(roots[goal]) < 1.0:
			reached = goal
			_send_home(walker, rng.randf_range(5.0, 9.0))
			continue
		walker.at = _step(walker.at, roots[goal], CLIMAX_SPEED * pace * delta, salts)
	return reached


## O cerco começa dos postes, um depois do outro.
func begin_climax(starts: Array) -> void:
	for i in range(walkers.size()):
		var walker := walkers[i]
		walker.mode = Mode.POSTED
		walker.at = starts[i]
		walker.wait = 2.0 + i * 3.5


# --- o aliado ---

func hurt_ally() -> void:
	ally = Ally.HIDDEN
	ally_wait = ALLY_HURT_SECONDS


## `clues` são os pontos das provas ainda não lidas. Devolve "guard", "point",
## "left" (foi embora de `ally_at`) ou "".
func advance_ally(delta: float, targets: Array, clues: Array) -> String:
	if ally == Ally.FREE or targets.is_empty():
		return ""
	if ally != Ally.HIDDEN:
		ally_left -= delta
		if ally_left <= 0.0 and not observed.call(ally_at):
			ally = Ally.HIDDEN
			ally_wait = rng.randf_range(ALLY_REST.x, ALLY_REST.y)
			return "left"
		return ""
	ally_wait -= delta
	if ally_wait > 0.0:
		return ""
	var target: Dictionary = targets[rng.randi() % targets.size()]
	# Se um dos outros está por perto, ele se põe no meio.
	for walker in walkers:
		if walker.mode != Mode.WALK or walker.at.distance_to(target.at) > 24.0:
			continue
		var between: Vector3 = target.at + (walker.at - target.at).limit_length(minf(5.0, walker.at.distance_to(target.at) * 0.5))
		if observed.call(between):
			continue
		ally = Ally.GUARD
		ally_at = between
		ally_point = target.at
		ally_left = ALLY_STAY * 0.6
		_send_home(walker, _rest(2))
		return "guard"
	var near := clues.filter(func(at: Vector3) -> bool:
		var gap := at.distance_to(target.at)
		return gap > 5.0 and gap < 32.0 and at.y < 2.0)
	if near.is_empty():
		ally_wait = 6.0
		return ""
	var clue: Vector3 = near[rng.randi() % near.size()]
	for attempt in range(8):
		var at := Vector3(clue.x, 0, clue.z) + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * 1.8
		if not observed.call(at) and not blocked.call(at + Vector3.UP, clue):
			ally = Ally.POINT
			ally_at = at
			ally_point = clue
			ally_left = ALLY_STAY
			return "point"
	ally_wait = 4.0
	return ""
