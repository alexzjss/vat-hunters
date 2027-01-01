## A cidade armada: moradores com lanterna e espingarda, em dois grupos, um por margem. Andam pelo
## lugar, gritam antes de atirar, perdem de vista quem some no escuro e baixam a arma diante da prova
## certa. Roda no anfitrião; a rede leva só `view()`.
extends RefCounted

const PortStage := preload("res://scripts/cases/porto/port_stage.gd")

enum Mood { PATROL, SHOUT, CHASE, SEEK, CALM, DOWN }

signal shouted(who: String, line: int)
signal fired(who: String, peer: int, hit: bool)

## Quem sai, em ordem, e de que lado do canal.
const ORDER := [["celso", 0], ["graca", 1], ["zeca", 0], ["donato", 1], ["evaristo", 0]]
const WALK := 1.15
const RUN := 3.1
const SIGHT_LIT := 24.0
const SIGHT_DARK := 7.5
const CONE := 62.0
## Do grito ao primeiro tiro.
const WARN := 1.5
const AGAIN := 4.6
const RANGE := 11.0
const LOSE := 5.0
const SEEK := 9.0
const DAMAGE := 26
## Ninguém corre atrás para sempre.
const TIRED := 22.0

var stage: PortStage
var rng := RandomNumberGenerator.new()
var people: Dictionary = {}
## Com alguém da dupla já preso, a cidade grita e persegue, mas não atira.
var soft := false
## Margem em que alguém convencido segura os outros.
var held_bank := {0: false, 1: false}


func add(who: String, bank: int) -> void:
	if people.has(who):
		return
	var spot := stage.spot_where(rng, func(at: Vector3) -> bool: return stage.bank(at) == bank and stage.room_of(at) < 0 and absf(at.x - stage.map.channel(at.z)) > 16.0)
	people[who] = {"at": spot, "yaw": 0.0, "moving": false, "mood": Mood.PATROL, "bank": bank, "goal": spot, "target": 0, "wait": 0.0, "lost": 0.0, "last": spot, "path": PackedVector3Array(), "again": 0.0}


func remove(who: String) -> void:
	people.erase(who)


func calm(who: String) -> void:
	if people.has(who):
		people[who].mood = Mood.CALM
		held_bank[int(people[who].bank)] = true
		for other: String in people:
			if people[other].bank == people[who].bank and people[other].mood != Mood.CALM:
				people[other].mood = Mood.PATROL
				people[other].target = 0


## Ferido: fica no chão um tempo.
func fell(who: String, seconds: float) -> void:
	if people.has(who):
		people[who].mood = Mood.DOWN
		people[who].wait = seconds


func sees(one: Dictionary, prey: Dictionary) -> bool:
	if not prey.free or prey.hidden >= 0 or prey.get("safe", false) or stage.bank(one.at) != stage.bank(prey.at):
		return false
	var way: Vector3 = prey.at - one.at
	var ahead := Vector3(-sin(one.yaw), 0, -cos(one.yaw))
	return way.length() < (SIGHT_LIT if prey.lit else SIGHT_DARK) and (way.length() < 2.0 or ahead.angle_to(way) < deg_to_rad(CONE)) and stage.clear(one.at, prey.at, false, true)


## Alguém da cidade está vendo este caçador agora? É o álibi.
func witnessed(prey: Dictionary) -> String:
	for who: String in people:
		if people[who].mood != Mood.DOWN and sees(people[who], prey):
			return who
	return ""


func tick(delta: float, hunters: Array[Dictionary]) -> void:
	for who: String in people:
		_step(who, people[who], delta, hunters)


func _step(who: String, one: Dictionary, delta: float, hunters: Array[Dictionary]) -> void:
	one.moving = false
	one.wait -= delta
	match int(one.mood):
		Mood.CALM:
			return
		Mood.DOWN:
			if one.wait <= 0.0:
				_rest(one)
		Mood.PATROL:
			if not held_bank[int(one.bank)]:
				for prey in hunters:
					if sees(one, prey):
						one.target = prey.id
						one.mood = Mood.SHOUT
						one.wait = WARN
						_face(one, prey.at)
						shouted.emit(who, 0)
						return
			if (one.at as Vector3).distance_to(one.goal) < 0.8:
				if one.wait > 0.0:
					return
				one.wait = rng.randf_range(2.0, 5.0)
				one.goal = _next(one)
			_walk(one, one.goal, WALK, delta)
		Mood.SHOUT, Mood.CHASE:
			var prey := _find(hunters, one.target)
			if prey.is_empty() or not prey.free or held_bank[int(one.bank)]:
				_rest(one)
				return
			if sees(one, prey):
				one.lost = 0.0
				one.last = prey.at
				_face(one, prey.at)
				var gap: float = (one.at as Vector3).distance_to(prey.at)
				one.ran = float(one.get("ran", 0.0)) + delta
				if one.ran > TIRED:
					one.mood = Mood.SEEK
					one.wait = SEEK
					one.ran = 0.0
					shouted.emit(who, 1)
					return
				if not soft and one.wait <= 0.0 and gap < RANGE and stage.clear(one.at, prey.at):
					one.mood = Mood.CHASE
					one.wait = AGAIN
					# Correndo de lado, erra-se; parado na luz, não.
					var chance := 0.85 - (0.4 if prey.moving else 0.0) - (0.2 if not prey.lit else 0.0) - gap * 0.02
					fired.emit(who, prey.id, rng.randf() < chance)
				elif one.mood == Mood.CHASE and gap > RANGE * 0.6:
					_walk(one, prey.at, RUN, delta)
				if one.wait <= 0.0:
					one.mood = Mood.CHASE
			else:
				one.lost += delta
				if one.mood == Mood.SHOUT and one.wait <= 0.0:
					one.mood = Mood.CHASE
				if one.mood == Mood.CHASE and stage.bank(one.last) == stage.bank(one.at):
					_walk(one, one.last, RUN, delta)
				if one.lost > LOSE:
					one.mood = Mood.SEEK
					one.wait = SEEK
					shouted.emit(who, 1)
		Mood.SEEK:
			for prey in hunters:
				if sees(one, prey):
					one.target = prey.id
					one.mood = Mood.CHASE
					one.wait = WARN
					shouted.emit(who, 0)
					return
			if one.wait <= 0.0:
				_rest(one)
				return
			if (one.at as Vector3).distance_to(one.last) < 1.0:
				one.last = _next(one, 9.0)
			_walk(one, one.last, WALK * 1.3, delta)


func _rest(one: Dictionary) -> void:
	one.mood = Mood.PATROL
	one.target = 0
	one.wait = 1.0
	one.goal = _next(one)


func _find(hunters: Array[Dictionary], id: int) -> Dictionary:
	for prey in hunters:
		if prey.id == id:
			return prey
	return {}


func _next(one: Dictionary, far := 26.0) -> Vector3:
	var spot := stage.spot_where(rng, func(at: Vector3) -> bool:
		var gap := at.distance_to(one.at)
		return gap > 3.0 and gap < far and stage.bank(at) == int(one.bank) and stage.room_of(at) < 0 and absf(at.x - stage.map.channel(at.z)) > 11.5)
	return spot if spot.is_finite() else one.at


func _face(one: Dictionary, to: Vector3) -> void:
	var way: Vector3 = to - one.at
	if way.length() > 0.05:
		one.yaw = atan2(-way.x, -way.z)


func _walk(one: Dictionary, to: Vector3, speed: float, delta: float) -> void:
	one.again -= delta
	if one.again <= 0.0 or (one.path as PackedVector3Array).is_empty():
		one.again = 0.5
		one.path = stage.path(one.at, to)
	# Numa variável: `as` devolve uma cópia, e tirar dela não encurtaria o caminho guardado.
	var steps: PackedVector3Array = one.path
	while steps.size() > 1 and (one.at as Vector3).distance_to(steps[0]) < 0.3:
		steps.remove_at(0)
	one.path = steps
	var next: Vector3 = (one.at as Vector3).move_toward(Vector3(one.path[0].x, 0, one.path[0].z), speed * delta)
	_face(one, next)
	one.at = next
	one.moving = true


func view() -> Array:
	var out := []
	for who: String in people:
		var one: Dictionary = people[who]
		out.append([who, one.at, one.yaw, one.moving, one.mood])
	return out
