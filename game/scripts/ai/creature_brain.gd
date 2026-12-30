## Corpo e cabeça de uma criatura: sentidos, humor, deslocamento e caça. Só o
## anfitrião executa. Não desenha nada: quem desenha lê "at", "yaw", "shown" e "clip".
extends RefCounted

const Profile := preload("res://scripts/ai/creature_profile.gd")
const Stage := preload("res://scripts/ai/stage_props.gd")
const Habits := preload("res://scripts/ai/habits.gd")

## LURK anda sem ser vista · GO vai preparar um susto · SHOW aparece · HUNT caça ·
## WARN avisa o golpe · STRIKE golpeia · SEARCH procura quem se escondeu · AWAY sumida ·
## RECOVER termina o golpe que acertou · HURT sente o sal ou o ferro · GRAB leva alguém ·
## BANISH é o fim, em três partes · ROAR grita antes da primeira investida do ato ·
## KNOCK bate numa porta e espera.
enum State { LURK, GO, SHOW, HUNT, WARN, STRIKE, SEARCH, AWAY, RECOVER, HURT, GRAB, BANISH, ROAR, KNOCK }

signal sounded(kind: StringName, at: Vector3)
signal struck(peer: int)
signal hunt_over(caught: bool)
signal arrived()
signal show_over(witnessed: bool)
## Alguém enfim o viu: só agora a aparição conta e o relógio dela corre.
signal noticed()
## Parou diante de um esconderijo sem saber que há alguém dentro.
## O banimento terminou de ser visto.
signal gone()
signal passed(spot: int, touched: bool)

const LOST_SECONDS := 5.0
const GO_LIMIT := 9.0
## Quanto espera, parada, até alguém olhar.
const PATIENCE := 13.0
## Sem ser notada, faz um ruído a cada tanto para chamar o olhar.
const NUDGE := 3.5
const STRIKE_SECONDS := 0.5
const RECOVER_SECONDS := 1.3
const HURT_SECONDS := 1.7
## Depois da dor, recua de costas à vista, só no confronto.
const BACK_SECONDS := 1.3
const ROAR_SECONDS := 1.6
## A senha: três, pausa, uma. Bate com o clipe "knock".
const KNOCKS: Array[float] = [1.0, 1.42, 1.84, 2.95]
const ANSWER_SECONDS := 9.0
const GRAB_SECONDS := 2.6
## Contido, resiste, se desfaz.
var ending: Array = [[&"banish_held", 4.0], [&"banish_resist", 2.4], [&"banish_dissolve", 5.0]]
const DOOR_SECONDS := 0.7
const STRIKES: Array[StringName] = [&"strike", &"lunge", &"over"]
const SEARCH_SECONDS := 14.0
## Encarar: ângulo em que conta, e quanto tempo ela aguenta em cada ato.
const STARE_ANGLE := 12.0
const STARE_LIMIT: Array[float] = [0.5, 2.6, 99.0]

## Bateu e ninguém abriu, ou abriram (peer 0 se não se sabe quem).
signal answered(door: int, opened: bool)

var profile: Profile
var stage: Stage
var habits: Habits
var rng := RandomNumberGenerator.new()
var state := State.LURK
var at := Vector3.ZERO
var yaw := 0.0
var shown := false
var clip := &"idle"
var act := 1
var anger := 0.0
var fear := 0.0
var timer := 0.0
var goal := Vector3.ZERO
var target := 0
## Quem fica nela por mais tempo que o permitido não ganha o mesmo tempo de novo.
var stares := 0
var stared := 0.0
var speed_now := 0.0
## Último item que a feriu: ela passa a chegar por trás de quem o carrega.
var wary_of := &""

var _path := PackedVector3Array()
var _show: Dictionary = {}
var _paused := false
var _witnessed := false
var _patience := 0.0
var _nudge := 0.0
var _hunt_left := 0.0
var _lost := 0.0
var _last_seen := Vector3.ZERO
var _checking := -1
var _wander := 0.0
var _wards: Dictionary = {}
var _reviewed: Array[int] = []
var frozen := 0.0
var _away := 0.0
var _door := -1
var _knocking := false
var _beat := 0
var _part := 0
var _door_wait := 0.0


func mood() -> Profile.Mood:
	if fear > 0.4:
		return Profile.Mood.AFRAID
	if anger > 0.7:
		return Profile.Mood.FURIOUS
	return Profile.Mood.IRRITATED if anger > 0.3 else Profile.Mood.CURIOUS


func provoke(what: StringName, times := 1.0) -> void:
	anger = clampf(anger + float(profile.anger.get(what, 0.0)) * times, 0.0, 1.0)


## À espera de alguém olhar.
func unnoticed() -> bool:
	return state == State.SHOW and not _witnessed


func busy() -> bool:
	return state != State.LURK


## Anda até lá sem ser vista; "arrived" avisa, ou volta a LURK se demorar.
func go(to: Vector3) -> void:
	state = State.GO
	goal = to
	timer = GO_LIMIT
	_path.clear()


func show(of: Dictionary) -> void:
	state = State.SHOW
	_show = of
	_paused = false
	shown = true
	stared = 0.0
	timer = of.seconds
	_witnessed = of.get("sure", false)
	_patience = PATIENCE
	_nudge = NUDGE
	# Enquanto ninguém olha ela só está ali; o gesto começa quando é notada.
	clip = of.clip if _witnessed else rest_clip()
	_face(of.face)


func hunt(peer: int, roar := false) -> void:
	state = State.ROAR if roar else State.HUNT
	if roar:
		timer = ROAR_SECONDS
	target = peer
	shown = true
	clip = &"scream" if roar else chase_clip()
	_hunt_left = profile.hunt_seconds[act - 1]
	_lost = 0.0
	_checking = -1
	_reviewed.clear()
	_path.clear()


func hunting() -> bool:
	return state in [State.ROAR, State.HUNT, State.WARN, State.STRIKE, State.SEARCH]


func vanish(seconds := 0.0) -> void:
	shown = false
	clip = &"idle"
	_path.clear()
	state = State.AWAY if seconds > 0.0 else State.LURK
	timer = seconds


## Sal ou ferro. Devolve quanto tempo ela fica longe.
func repel(item: StringName) -> float:
	var again: int = _wards.get(item, 0)
	_wards[item] = again + 1
	habits.note(&"item", item)
	wary_of = item
	fear = 1.0
	provoke(&"hurt")
	var seconds := rng.randf_range(profile.ward_seconds.x, profile.ward_seconds.y) * pow(profile.ward_fade, again)
	var was_hunting := hunting()
	if shown:
		state = State.HURT
		timer = HURT_SECONDS
		clip = &"iron" if item == &"iron" else &"salt"
		_away = seconds
	else:
		vanish(seconds)
	goal = stage.lair
	if was_hunting:
		hunt_over.emit(false)
	return seconds


## Golpe que captura: segura, puxa e some com a presa.
func grab(face: Vector3) -> void:
	state = State.GRAB
	timer = GRAB_SECONDS
	shown = true
	clip = &"grab"
	_face(face)


func banish() -> void:
	state = State.BANISH
	shown = true
	_part = 0
	clip = ending[0][0]
	timer = ending[0][1]


## Parada, conforme o humor.
func rest_clip() -> StringName:
	match mood():
		Profile.Mood.CURIOUS:
			return &"still"
		Profile.Mood.AFRAID:
			return &"slump"
	return &"idle"


func chase_clip() -> StringName:
	return &"float" if act == 3 and mood() == Profile.Mood.FURIOUS else &"run"


func sees(prey: Dictionary) -> bool:
	if prey.hidden >= 0:
		return false
	var gap := at.distance_to(prey.at)
	return gap <= (profile.sight_lit if prey.lit else profile.sight_dark) and stage.clear(at, prey.at, false, true)


func seen_by(prey: Dictionary) -> bool:
	var offset: Vector3 = at - prey.at
	return shown and prey.free and (prey.ahead as Vector3).angle_to(Vector3(offset.x, 0, offset.z)) < deg_to_rad(38.0) and stage.clear(prey.at, at, false, true)


func _stared_at(preys: Array[Dictionary]) -> bool:
	return preys.any(func(prey: Dictionary) -> bool:
		var offset: Vector3 = at - prey.at
		return prey.free and (prey.ahead as Vector3).angle_to(Vector3(offset.x, 0, offset.z)) < deg_to_rad(STARE_ANGLE) and stage.clear(prey.at, at, false, true))


## O flash o prende no gesto em que está.
func freeze(seconds: float) -> void:
	frozen = seconds


## Vai para o lado de fora de uma porta e bate. Só se ouve.
func knock(door: int, side: Vector3) -> void:
	_door = door
	go(side)
	_knocking = true


func tick(delta: float, preys: Array[Dictionary]) -> void:
	speed_now = 0.0
	if frozen > 0.0:
		frozen -= delta
		return
	anger = maxf(0.0, anger - profile.anger_decay * delta)
	fear = maxf(0.0, fear - delta / 30.0)
	timer -= delta
	match state:
		State.LURK:
			_lurk(delta, preys)
		State.AWAY:
			_walk(stage.lair, profile.unseen_speed * delta)
			if timer <= 0.0:
				state = State.LURK
		State.RECOVER, State.GRAB:
			if timer <= 0.0:
				vanish()
		State.HURT:
			if timer <= -BACK_SECONDS or timer <= 0.0 and act < 3:
				vanish(_away)
			elif timer <= 0.0:
				clip = &"back"
				var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
				var behind := at - ahead * 0.9 * delta
				if stage.clear(at, at - ahead * 0.5):
					at = behind
		State.ROAR:
			for prey in preys:
				if prey.id == target:
					_face(prey.at - at)
			if timer <= 0.0:
				state = State.HUNT
				clip = chase_clip()
		State.KNOCK:
			_wait_at_door()
		State.BANISH:
			if timer <= 0.0:
				_part += 1
				if _part >= ending.size():
					vanish()
					gone.emit()
				else:
					clip = ending[_part][0]
					timer = ending[_part][1]
		State.GO:
			if at.distance_to(goal) < 0.15:
				if _knocking:
					_knocking = false
					state = State.KNOCK
					_beat = 0
					timer = 0.0
				else:
					state = State.LURK
					arrived.emit()
			elif timer <= 0.0:
				state = State.LURK
				_knocking = false
			else:
				_walk(goal, profile.unseen_speed * delta)
		State.SHOW:
			_perform(delta, preys)
		State.HUNT:
			_chase(delta, preys)
		State.WARN:
			_warn(preys)
		State.STRIKE:
			if timer <= 0.0:
				_land(preys)
		State.SEARCH:
			_search(delta, preys)


## Sem ser vista: segue de longe se está curiosa, ronda o que é dela se irritada,
## fica no covil se tem medo.
func _lurk(delta: float, preys: Array[Dictionary]) -> void:
	_wander -= delta
	if _wander <= 0.0 or _path.is_empty() and at.distance_to(goal) < 0.3:
		_wander = rng.randf_range(6.0, 12.0)
		_path.clear()
		var free := preys.filter(func(prey: Dictionary) -> bool: return prey.free)
		match mood():
			Profile.Mood.AFRAID:
				goal = stage.lair
			Profile.Mood.IRRITATED when not stage.guarded.is_empty():
				var room: Rect2 = stage.rooms[stage.guarded[rng.randi_range(0, stage.guarded.size() - 1)]].rect
				goal = Vector3(room.get_center().x, 0, room.get_center().y)
			_:
				if not free.is_empty():
					goal = _shadow(free[rng.randi_range(0, free.size() - 1)])
	if at.distance_to(goal) > 0.2:
		_walk(goal, profile.walk_speed * 2.6 * delta)


## Ponto da malha a uns 7 m de alguém, fora da vista dela.
func _shadow(prey: Dictionary) -> Vector3:
	var best := at
	var score := INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var off := absf(spot.distance_to(prey.at) - 7.0) + (4.0 if stage.clear(spot, prey.at) else 0.0)
		if off < score:
			best = spot
			score = off
	return best


func _perform(delta: float, preys: Array[Dictionary]) -> void:
	if not _witnessed:
		timer += delta
		_patience -= delta
		_nudge -= delta
		if _nudge <= 0.0:
			_nudge = NUDGE
			sounded.emit(&"nudge", at)
		if preys.any(seen_by):
			_witnessed = true
			clip = _show.clip
			noticed.emit()
		elif _patience <= 0.0:
			vanish()
			show_over.emit(false)
		return
	if _show.has("to"):
		if _show.has("pause") and not _paused and at.distance_to(_show.pause) < 0.12:
			_paused = true
			_show.wait = 2.2
			clip = &"idle"
		if float(_show.get("wait", 0.0)) > 0.0:
			_show.wait -= delta
			if _show.wait <= 0.0:
				clip = &"walk"
		else:
			_move(_show.to, float(_show.speed) * delta)
	var over := timer <= 0.0 or _show.has("to") and at.distance_to(_show.to) < 0.1
	if _stared_at(preys):
		stared += delta
		# Cada vez que é encarada aguenta um pouco mais.
		if act < 3 and stared >= STARE_LIMIT[act - 1] * (1.0 + 0.35 * stares) + float(_show.get("hold", 0.0)):
			stares += 1
			over = true
	if act == 1 and preys.any(func(prey: Dictionary) -> bool: return prey.free and at.distance_to(prey.at) < 3.0 and prey.hidden < 0):
		over = true
	if over:
		vanish()
		show_over.emit(true)


func _prey(preys: Array[Dictionary]) -> Dictionary:
	for prey in preys:
		if prey.id == target and prey.free:
			return prey
	return {}


func _chase(delta: float, preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	_hunt_left -= delta
	if prey.is_empty() or _hunt_left <= 0.0:
		_give_up()
		return
	if sees(prey):
		_lost = 0.0
		_last_seen = prey.at
	else:
		_lost += delta
		if prey.noise > 0.0 and at.distance_to(prey.at) < prey.noise and prey.hidden < 0:
			_last_seen = prey.at
			_lost = minf(_lost, 1.0)
		if prey.hidden >= 0 or _lost > LOST_SECONDS:
			_begin_search(prey)
			return
	var to := _last_seen
	if wary_of != &"" and habits.answer(&"item", wary_of) and at.distance_to(prey.at) > 4.0:
		# Aprendeu a temer o que ele carrega: tenta chegar por trás.
		var flank: Vector3 = prey.at - prey.ahead * 3.0
		if stage.clear(prey.at, flank):
			to = flank
	clip = chase_clip()
	_walk(to, profile.hunt_speed * delta)
	if at.distance_to(prey.at) <= profile.warn_range and stage.clear(at, prey.at):
		state = State.WARN
		timer = profile.warning[act - 1]
		clip = STRIKES[rng.randi_range(0, STRIKES.size() - 1)]
		_face(prey.at - at)
		sounded.emit(&"warn", at)


## Parada, com o braço recolhido. Quem sai do alcance escapa do golpe.
func _warn(preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	if prey.is_empty():
		_give_up()
		return
	_face(prey.at - at)
	if timer <= 0.0:
		state = State.STRIKE
		timer = STRIKE_SECONDS * 0.4
		sounded.emit(&"swing", at)


func _land(preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	if not prey.is_empty() and prey.hidden < 0:
		# O bote cobre um passo à frente.
		at = at.move_toward(prey.at, 0.8) if stage.clear(at, prey.at) else at
		if at.distance_to(prey.at) <= profile.strike_reach and stage.clear(at, prey.at):
			state = State.RECOVER
			timer = RECOVER_SECONDS
			struck.emit(target)
			hunt_over.emit(true)
			return
	state = State.HUNT
	clip = chase_clip()


func _begin_search(prey: Dictionary) -> void:
	state = State.SEARCH
	timer = SEARCH_SECONDS
	_checking = prey.hidden
	_paused = false


## Vai até onde perdeu a presa. Num esconderijo já conhecido ela confere, e no
## terceiro uso espera ali. Luz, movimento ou ter sido visto entrando denunciam.
func _search(delta: float, preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	if prey.is_empty() or timer <= 0.0:
		_give_up()
		return
	if prey.hidden < 0 and sees(prey):
		state = State.HUNT
		_lost = 0.0
		return
	if prey.hidden < 0 or _checking < 0:
		clip = &"creep"
		_walk(_last_seen, profile.walk_speed * 2.0 * delta)
		return
	var front: Vector3 = stage.hides[prey.hidden].front
	var given_away: bool = prey.lit or prey.moving or prey.get("watched", false)
	var knows: bool = habits.answer(&"hide", prey.hidden)
	if at.distance_to(front) > 0.25:
		clip = &"creep"
		_walk(front, profile.walk_speed * 1.9 * delta)
		return
	_face(stage.hides[prey.hidden].at - at)
	clip = &"idle"
	if knows and habits.times(&"hide", prey.hidden) > 2.5 and not _paused:
		# Espera ali, em silêncio, por mais tempo.
		_paused = true
		timer += 12.0
	if not (given_away or knows):
		# Não sabe de nada: para na frente, encosta a mão e segue.
		if not _paused:
			_paused = true
			timer = 4.2
			_show = {"hand": rng.randf() < 0.5}
			passed.emit(prey.hidden, _show.hand)
		elif _show.get("hand", false) and timer < 2.4:
			_show.hand = false
			sounded.emit(&"touch", stage.hides[prey.hidden].at)
	else:
		if not prey.hidden in _reviewed:
			_reviewed.append(prey.hidden)
			timer = maxf(timer, profile.warning[act - 1] + 0.2)
			_show = {"wait": profile.warning[act - 1]}
			sounded.emit(&"hand", stage.hides[prey.hidden].at)
		_show.wait -= delta
		if _show.wait <= 0.0:
			state = State.RECOVER
			timer = RECOVER_SECONDS
			clip = &"strike"
			struck.emit(target)
			hunt_over.emit(true)


func _wait_at_door() -> void:
	# "timer" desce de zero: o tempo desde que chegou à porta é -timer.
	var spent := -timer
	if _beat < KNOCKS.size() and spent >= KNOCKS[_beat]:
		_beat += 1
		sounded.emit(&"knock", stage.doors[_door].at)
	var open: bool = stage.doors[_door].open
	if open or spent > KNOCKS[-1] + ANSWER_SECONDS:
		state = State.LURK
		answered.emit(_door, open)


func _give_up() -> void:
	vanish()
	hunt_over.emit(false)


func _face(way: Vector3) -> void:
	if Vector2(way.x, way.z).length() > 0.01:
		yaw = atan2(-way.x, -way.z)


func _walk(to: Vector3, step: float) -> void:
	if _door_wait > 0.0:
		# Abrindo uma porta à vista de todos: leva um instante.
		_door_wait -= step / maxf(profile.hunt_speed, 0.1)
		clip = &"door"
		return
	if _path.is_empty() or _path[-1].distance_to(to) > 0.6:
		_path = stage.path(at, to)
	_path[-1] = Vector3(to.x, at.y, to.z)
	while _path.size() > 1 and at.distance_to(_path[0]) < 0.2:
		_path.remove_at(0)
	_move(_path[0], step)


func _move(to: Vector3, step: float) -> void:
	var before := at
	at = at.move_toward(Vector3(to.x, at.y, to.z), step)
	var door := stage.door_between(before, at)
	if door >= 0 and not stage.doors[door].open:
		# Porta fechada ela abre: o rangido tem causa.
		stage.set_door(door, true)
		if shown:
			_door_wait = DOOR_SECONDS
		sounded.emit(&"creak", stage.doors[door].at)
	speed_now = maxf(speed_now, step)
	_face(at - before)
