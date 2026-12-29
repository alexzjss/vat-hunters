## Cérebro do Cabeça-Crua (só no anfitrião). Ele é a ameaça da enfermeira: o que o
## move é calar quem faz barulho. Caça de três jeitos: ouve a água, fareja as
## pegadas molhadas no chão seco e tocaia no ralo. Parado, ninguém existe para ele.
## Não entra em sala acesa e passa de sala em sala pelos ralos.
extends RefCounted

const Map := preload("res://scripts/cases/hospital_map.gd")

## PROWL ronda · SEEK nada até um barulho · SNIFF segue pegadas · LURK espera no
## ralo · PEEK espia na borda da visão · HOLD afoga · REST dorme na banheira.
enum State { PROWL, SEEK, SNIFF, LURK, PEEK, HOLD, REST, STUNNED }
enum Cue { NONE, GURGLE, EMERGE, SCARE, HUSH }

const SPEED_STALK := 2.0
const SPEED_HUNT := 3.4
const SPEED_SNIFF := 1.3
const STRIKE_RANGE := 1.6
## Um barulho "denuncia" a presa por este tempo.
const HEARD_FRESH := 1.2
## Raiva: cada metro de alcance do barulho ouvido pesa isto; o silêncio a desfaz.
const RAGE_PER_METER := 1.0 / 160.0
const RAGE_DECAY := 1.0 / 45.0
## Calmo e em silêncio por este tempo, ele volta à banheira.
const CALM_RAGE := 0.12
const CALM_SECONDS := 30.0
## Tocaia: raio do ralo em que quem pisa é pego, mesmo em silêncio.
const LURK_REACH := 1.7
const LURK_SECONDS := 14.0
const SNIFF_REACH := 1.5
## Vulto: distâncias, ângulo em que conta como encarar e tempo encarando.
const PEEK_NEAR := 5.0
const PEEK_FAR := 11.0
const PEEK_STARE := 16.0
const PEEK_STARE_SECONDS := 0.3
const PEEK_FLEE := 4.0
const PEEK_SECONDS := 7.0

var state := State.PROWL
var cue := Cue.NONE
var aggression := 0
var room := Map.HALL
var travel := 0.0
var destination := Map.HALL
var target := Vector3.ZERO
var timer := 6.0
var stun_left := 0.0
var rage := 0.0
var quiet_for := 0.0
var clock := 0.0
var peek_wait := 14.0
var peek_seen := 0.0
## Para onde o vulto olha.
var watched := Vector3.ZERO
## Onde o vulto sumiu; o caso deixa a marca e zera.
var mark_at := Vector3.INF
var rng := RandomNumberGenerator.new()

## Solo e dificuldade: multiplica o passo.
var pace := 1.0

var _heard: Dictionary = {}
var _visited: Dictionary = {}
var _after_travel := State.PROWL
var _trail_born := 0.0


func setup(seed_value: int) -> void:
	rng.seed = seed_value + 11


## Dentro do cano ninguém o vê nem o acerta.
func hidden() -> bool:
	return travel > 0.0


func go(to: int, seconds := -1.0) -> void:
	if to < 0:
		return
	destination = to
	travel = seconds if seconds > 0.0 else rng.randf_range(1.4, 2.8)
	cue = Cue.GURGLE


## Solta o que estiver fazendo e some pelo ralo até outra sala escura.
func flee(lit: Array, seconds := -1.0) -> void:
	state = State.PROWL
	_after_travel = State.PROWL
	_heard.clear()
	timer = rng.randf_range(7.0, 13.0)
	go(dark_room(lit, room), seconds)


func stun(seconds: float) -> void:
	state = State.STUNNED
	stun_left = seconds
	travel = 0.0
	_heard.clear()


func hold() -> void:
	state = State.HOLD
	travel = 0.0


## Um barulho na água. Salas acesas abafam: ele não vai até lá. `id` 0 é um
## barulho que não denuncia ninguém (o tiro ecoa).
func hear(from: Vector3, at: Vector3, loudness: float, lit: Array, id := 0) -> void:
	var where := Map.room_of(at)
	if where < 0 or lit[where] or state in [State.STUNNED, State.HOLD]:
		return
	var distance := from.distance_to(at) + (0.0 if where == room else 6.0)
	if distance > loudness:
		return
	rage = minf(1.0, rage + loudness * RAGE_PER_METER)
	quiet_for = 0.0
	if id != 0:
		_heard[id] = clock
	if state != State.SEEK and not hidden():
		cue = Cue.HUSH
	state = State.SEEK
	target = at


## Sabe onde a presa está agora? Barulho recente, pisar no ralo da tocaia ou o
## fim de um rastro molhado.
func located(prey: Dictionary, at: Vector3) -> bool:
	if clock - float(_heard.get(prey.id, -100.0)) <= HEARD_FRESH:
		return true
	if state == State.LURK:
		return _flat(prey.at, Map.DRAINS[room]) <= LURK_REACH
	return state == State.SNIFF and bool(prey.get("dry", false)) and _flat(prey.at, at) <= SNIFF_REACH


func dark_room(lit: Array, avoid := -1) -> int:
	var choices: Array[int] = []
	for i in range(Map.ROOMS.size()):
		if not lit[i] and i != avoid and i != Map.RAMP:
			choices.append(i)
	return Map.POOL if choices.is_empty() else choices[rng.randi_range(0, choices.size() - 1)]


## preys: [{"at", "id", "dry", "ahead"}] só de quem está no escuro.
## prints: [{"at", "born"}] pegadas molhadas de caçadores.
## sightline(de, até) diz se há linha livre entre os pés da presa e um ponto.
func advance(delta: float, at: Vector3, preys: Array[Dictionary], lit: Array,
		prints: Array[Dictionary] = [], sightline := Callable()) -> Vector3:
	cue = Cue.NONE
	clock += delta
	quiet_for += delta
	rage = maxf(0.0, rage - RAGE_DECAY * delta)
	for prey in preys:
		var where := Map.room_of(prey.at)
		if where >= 0:
			_visited[where] = clock
	if travel > 0.0:
		travel -= delta
		if travel <= 0.0:
			room = destination
			state = _after_travel
			_after_travel = State.PROWL
			cue = Cue.EMERGE
			return Map.DRAINS[room]
		return at
	match state:
		State.STUNNED:
			stun_left -= delta
			if stun_left <= 0.0:
				flee(lit)
			return at
		State.HOLD:
			return at
	if lit[room]:
		flee(lit, 1.2)
		return at
	match state:
		State.SEEK:
			return _seek(delta, at, lit)
		State.SNIFF:
			return _sniff(delta, at, prints)
		State.LURK:
			timer -= delta
			if timer <= 0.0:
				flee(lit)
			return Map.DRAINS[room]
		State.PEEK:
			_peek(delta, at, preys, lit)
			return at
		State.REST:
			return at.move_toward(Map.DRAINS[Map.POOL], SPEED_STALK * pace * delta)
	return _prowl(delta, at, preys, lit, prints, sightline)


func _prowl(delta: float, at: Vector3, preys: Array[Dictionary], lit: Array,
		prints: Array[Dictionary], sightline: Callable) -> Vector3:
	if rage <= CALM_RAGE and quiet_for >= CALM_SECONDS:
		if room == Map.POOL:
			state = State.REST
		else:
			_after_travel = State.REST
			go(Map.POOL)
		return at
	var trail := _fresh_print(at, prints)
	if not trail.is_empty():
		state = State.SNIFF
		_trail_born = trail.born
		target = trail.at
		return at
	peek_wait -= delta
	if peek_wait <= 0.0 and sightline.is_valid():
		peek_wait = rng.randf_range(16.0, 30.0)
		var spot := _peek_spot(preys, lit, sightline)
		if not spot.is_empty():
			state = State.PEEK
			timer = PEEK_SECONDS
			peek_seen = 0.0
			room = spot.room
			watched = spot.watched
			cue = Cue.EMERGE
			return spot.at
	timer -= delta
	if timer <= 0.0:
		timer = rng.randf_range(7.0, 13.0)
		_after_wander(lit)
		if travel > 0.0:
			return at
	if target != Vector3.ZERO and Map.room_of(target) == room:
		return _walk(at, target, SPEED_STALK * delta)
	return at


## Sem pista nenhuma: tocaia onde passaram, ou um canto qualquer.
func _after_wander(lit: Array) -> void:
	var recent := -1
	var newest := -100.0
	for where: int in _visited:
		if not lit[where] and where != Map.RAMP and _visited[where] > newest:
			recent = where
			newest = _visited[where]
	if aggression > 0 and recent >= 0 and rng.randf() < 0.35 + rage * 0.3:
		timer = LURK_SECONDS
		if recent == room:
			state = State.LURK
		else:
			_after_travel = State.LURK
			go(recent)
		return
	var next := recent if recent >= 0 and rng.randf() < 0.5 else dark_room(lit)
	if next != room:
		go(next)
		target = Vector3.ZERO
	else:
		var rect := Map.ROOMS[room].grow(-1.5)
		target = Vector3(rng.randf_range(rect.position.x, rect.end.x), 0, rng.randf_range(rect.position.y, rect.end.y))


func _seek(delta: float, at: Vector3, lit: Array) -> Vector3:
	var where := Map.room_of(target)
	if where != room:
		if where >= 0 and not lit[where]:
			_after_travel = State.SEEK
			go(where)
		else:
			state = State.PROWL
		return at
	var speed := lerpf(SPEED_STALK, SPEED_HUNT, rage if aggression < 2 else 1.0)
	var next := _walk(at, target, speed * delta)
	# Chegou e não achou nada: fica um instante e desiste.
	if _flat(next, target) < 0.5 and quiet_for > 2.5:
		state = State.PROWL
		timer = rng.randf_range(2.0, 5.0)
		target = Vector3.ZERO
	return next


func _sniff(delta: float, at: Vector3, prints: Array[Dictionary]) -> Vector3:
	if _flat(at, target) < 0.25:
		var newer := {}
		for mark in prints:
			# A próxima pegada do mesmo rastro, não a mais nova de todas.
			if mark.born > _trail_born and Map.room_of(mark.at) == room and (newer.is_empty() or mark.born < newer.born):
				newer = mark
		if newer.is_empty():
			state = State.PROWL
			timer = rng.randf_range(2.0, 4.0)
			target = Vector3.ZERO
			return at
		_trail_born = newer.born
		target = newer.at
	return _walk(at, target, SPEED_SNIFF * delta)


## Só fareja o que está perto e ainda não seguiu.
func _fresh_print(at: Vector3, prints: Array[Dictionary]) -> Dictionary:
	var best := {}
	for mark in prints:
		if mark.born <= _trail_born or Map.room_of(mark.at) != room or _flat(mark.at, at) > 6.0:
			continue
		if best.is_empty() or mark.born < best.born:
			best = mark
	return best


func _peek(delta: float, at: Vector3, preys: Array[Dictionary], lit: Array) -> void:
	timer -= delta
	var seen := false
	var close := false
	for prey in preys:
		var offset: Vector3 = at - prey.at
		offset.y = 0.0
		if offset.length() < PEEK_FLEE:
			close = true
		if (prey.ahead as Vector3).angle_to(offset) < deg_to_rad(PEEK_STARE):
			seen = true
	peek_seen = peek_seen + delta if seen else 0.0
	if peek_seen >= PEEK_STARE_SECONDS or close or timer <= 0.0:
		mark_at = at
		flee(lit, 2.0)


## Um ponto na periferia de alguém: dentro do cone de visão, mas fora do centro.
func _peek_spot(preys: Array[Dictionary], lit: Array, sightline: Callable) -> Dictionary:
	for prey in preys:
		var ahead: Vector3 = prey.ahead
		for attempt in range(8):
			var side := 1.0 if attempt % 2 == 0 else -1.0
			var turned := ahead.rotated(Vector3.UP, side * rng.randf_range(deg_to_rad(26.0), deg_to_rad(48.0)))
			var spot: Vector3 = prey.at + turned * rng.randf_range(PEEK_NEAR, PEEK_FAR)
			var where := Map.room_of(spot)
			if where < 0 or where == Map.RAMP or lit[where] or not Map.ROOMS[where].grow(-0.6).has_point(Vector2(spot.x, spot.z)):
				continue
			spot.y = Map.floor_y(spot)
			if preys.any(func(other: Dictionary) -> bool: return _flat(other.at, spot) < PEEK_NEAR - 0.5):
				continue
			if sightline.call(prey.at, spot):
				return {"at": spot, "room": where, "watched": prey.at}
	return {}


func _walk(at: Vector3, to: Vector3, step: float) -> Vector3:
	step *= pace
	var rect := Map.ROOMS[room].grow(-0.45)
	var goal := Vector2(clampf(to.x, rect.position.x, rect.end.x), clampf(to.z, rect.position.y, rect.end.y))
	var moved := Vector2(at.x, at.z).move_toward(goal, step)
	var next := Vector3(moved.x, 0, moved.y)
	next.y = Map.floor_y(next)
	return next


static func _flat(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()
