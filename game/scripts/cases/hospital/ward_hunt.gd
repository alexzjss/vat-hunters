## O diretor da B4 com o jogo do Cabeça-Crua: de tempos em tempos ele joga uma rodada de estátua
## com o prédio inteiro; entre elas, caça só pelo som. Tudo aqui roda no anfitrião.
extends "res://scripts/ai/hunt_director.gd"

const WardStage := preload("res://scripts/cases/hospital/ward_stage.gd")
const WardBrain := preload("res://scripts/cases/hospital/ward_brain.gd")
const WardActs := preload("res://scripts/cases/hospital/ward_acts.gd")
const WardCaptivity := preload("res://scripts/cases/hospital/ward_captivity.gd")

## Ele só aceita a última rodada depois destas (decisão do Alex).
const LEAST := 4
## Quem dá corda na caixa o chama, com este respiro desde a rodada anterior.
const CALL_GAP := 12.0

enum Step { OFF, CALL, COUNT, STOP, HIDDEN }

const CALL_SECONDS := 3.4
const BEATS := 10
const COUNT_SECONDS := Vector2(12, 18)
const STOP_SECONDS := Vector2(8, 15)
## Quem corria tem este tempo para parar de fato.
const GRACE := 0.9
const CAUGHT_AFTER := 0.3
const HEARS := 30.0
## Girar a cabeça mais depressa que isto (rad/s) é se mexer.
const TWITCH := 2.6
const FIRST_ROUND := Vector2(40, 60)
const NEXT_ROUND := Vector2(35, 65)
const HIDDEN_SECONDS := 28.0
const BUBBLES := 2.4
const FOUND_REACH := 5.0
const FOUND_ANGLE := 24.0
const TRICKS := {1: [&"peek", &"skip"], 2: [&"peek", &"skip", &"provoke", &"swap"], 3: [&"peek", &"skip", &"provoke", &"swap"]}

## Começou ou acabou uma parte da rodada: passo, trapaça.
signal step_changed(step: int, trick: StringName)
## Alguém se mexeu na hora errada.
signal found(peer: int)
## Uma rodada valeu.
signal scored(total: int)

var step := Step.OFF
var trick := &""
var rounds := 0
## Rodadas que foram até o fim nesta noite; as interrompidas não contam.
var played := 0
var called := false
## O caso toma a criatura para a última rodada (ward_tubs.gd).
var finale := false
## Peer -> quem fez barulho com as mãos agora há pouco.
var loud: Dictionary = {}
## Lugares que fazem barulho sozinhos (Ivone, uma isca), no palco.
var decoys: Array[Vector3] = []
var round_log: Array = []
var _left := 0.0
var _beats: Array[float] = []
var _beat := 0
var _time := 0.0
var _peek := Vector2(-1, -1)
var _moved: Dictionary = {}
var _round_wait := 50.0
var _tense := false
var _used: Array[StringName] = []
var _since := 0.0
var _provoked := false
var _last_trick := &""
var _heard_at: Dictionary = {}
var _bubble := 0.0
var _voiced := 0
var _by_ear := false


func _init() -> void:
	brain = WardBrain.new()
	captivity = WardCaptivity.new()
	acts = WardActs.new()
	# Ele se levanta, vê a dupla, põe o dedo nos lábios e fica.
	brain.ending = [[&"rise", 3.0], [&"stare", 2.5], [&"hush", 5.0]]
	steps = {&"grate": 2, &"box": 3}


## A grade e a caixa mudam o ato na hora: é a dupla quem decide.
func report(what: StringName, peer := 0, at := Vector3.ZERO) -> void:
	super(what, peer, at)
	if not over and steps.has(what) and act < int(steps[what]):
		_advance(steps[what])


func here() -> WardStage:
	return stage as WardStage


func begin(which: int, conclusions: Dictionary = {}, _evidence: Array = []) -> void:
	super(which, conclusions, [])
	step = Step.OFF
	rounds = 0
	played = 0
	called = false
	_used.clear()
	_since = 0.0
	finale = false
	_voiced = 0
	_tense = false
	_round_wait = rng.randf_range(FIRST_ROUND.x, FIRST_ROUND.y)


func playing() -> bool:
	return step != Step.OFF


## Fora do prédio ninguém joga.
func _free() -> Array[Dictionary]:
	return super().filter(func(prey: Dictionary) -> bool: return not prey.get("away", false))


func tick(delta: float) -> void:
	for id: int in loud.keys():
		loud[id] -= delta
		if loud[id] <= 0.0:
			loud.erase(id)
	for prey in hunters:
		if float(prey.noise) >= 6.0 or loud.has(prey.id):
			_heard_at[prey.id] = clock
	if over:
		super(delta)
		return
	if truce and playing():
		_end_round(false)
	if playing() or finale:
		clock += delta
		act_clock += delta
		stage.tick(delta)
		captivity.tick(delta, hunters)
		if over:
			return
		if playing():
			if captivity.someone_inside():
				_end_round(false)
			else:
				_play(delta)
		if brain.hunting() or brain.state in [Brain.State.GRAB, Brain.State.RECOVER, Brain.State.HURT]:
			brain.tick(delta, hunters)
		return
	super(delta)
	if over or playing():
		return
	if not _pending.is_empty() and brain.state == Brain.State.LURK:
		# Não chegou a tempo: larga o plano em vez de insistir no mesmo.
		_pending = {}
		scares.missed(5.0)
	_since += delta
	if not _occupied():
		_round_wait -= delta
	if may_play():
		_begin_round()


## Ir armar um susto, sem ser visto, ele larga na hora para jogar.
func _occupied() -> bool:
	return brain.busy() and brain.state != Brain.State.GO


func may_play() -> bool:
	# Chamado pela caixa, ele vem mesmo no silêncio: foi a dupla quem pediu.
	var due := _since >= CALL_GAP if called else _round_wait <= 0.0 and not scares.quiet()
	return due and not (truce or finale or _occupied() or captivity.someone_inside() or _free().is_empty())


# --- a rodada ---

func _begin_round(which := &"?") -> void:
	rounds += 1
	called = false
	_pending = {}
	trick = _pick_trick() if which == &"?" else which
	_moved.clear()
	_provoked = false
	_time = 0.0
	brain.vanish()
	var near: Dictionary = _free()[rng.randi_range(0, _free().size() - 1)]
	round_log.append({"at": clock, "act": act, "trick": trick, "found": 0})
	if trick == &"swap":
		var hole := _hole(near)
		if hole.is_finite():
			brain.at = hole
			_bubble = 1.0
			_go(Step.HIDDEN, HIDDEN_SECONDS)
			return
		trick = &""
	brain.at = _counting_place(near)
	cue.emit(&"call", brain.at)
	_go(Step.CALL, CALL_SECONDS)


func _pick_trick() -> StringName:
	# A primeira é limpa. Até a quarta, cada uma traz uma trapaça que ainda não se viu;
	# daí em diante, trapaceia quando perde, e às vezes por gosto.
	if played < 1:
		return &""
	var fresh: Array = TRICKS[act].filter(func(one: StringName) -> bool: return not one in _used)
	if played < LEAST and not fresh.is_empty():
		_last_trick = fresh[rng.randi_range(0, fresh.size() - 1)]
		_used.append(_last_trick)
		return _last_trick
	if not _tense and rng.randf() < 0.45:
		return &""
	var able: Array = TRICKS[act].filter(func(one: StringName) -> bool: return one != _last_trick)
	_last_trick = able[rng.randi_range(0, able.size() - 1)]
	return _last_trick


func _go(to: int, seconds: float) -> void:
	step = to as Step
	_left = seconds
	_time = 0.0
	step_changed.emit(step, trick)


## Conta de rosto coberto, no escuro, a uma boa distância de quem escolheu.
func _counting_place(prey: Dictionary) -> Vector3:
	var best := here().dark_point(prey.at, func(spot: Vector3) -> bool:
		var gap := here().far(spot, prey.at)
		return gap > 9.0 and _free().all(func(other: Dictionary) -> bool: return here().far(spot, other.at) > 7.0) and rng.randf() < 0.5)
	return best if best.is_finite() else here().lair


func _hole(prey: Dictionary) -> Vector3:
	var fits := here().drains.filter(func(spot: Vector3) -> bool:
		return spot.distance_to(prey.at) > 6.0 and spot.distance_to(prey.at) < 28.0 and not here().lit_at(spot))
	return Vector3.INF if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]


func _play(delta: float) -> void:
	_left -= delta
	_time += delta
	match step:
		Step.CALL:
			if _left <= 0.0:
				_start_count()
		Step.COUNT:
			_count()
			var peeking := step == Step.COUNT and _peek.x >= 0.0 and _time > _peek.x and _time < _peek.y
			if step == Step.COUNT:
				brain.clip = &"cheat" if peeking else &"count"
			if peeking:
				_watch_still(delta)
		Step.STOP:
			if trick == &"provoke" and not _provoked and _time > 3.0:
				_provoke()
			if _time > GRACE:
				_watch_still(delta)
			if step == Step.STOP and _left <= 0.0:
				_tense = true
				cue.emit(&"angry", brain.at)
				_score()
				_end_round(false)
		Step.HIDDEN:
			_hide_and_seek(delta)


func _score() -> void:
	played += 1
	scored.emit(played)


func _start_count() -> void:
	_beats.clear()
	var beat := rng.randf_range(COUNT_SECONDS.x, COUNT_SECONDS.y) / BEATS
	var at := 0.3
	var twist := rng.randi_range(5, 7)
	_peek = Vector2(-1, -1)
	for i in range(BEATS):
		if trick == &"skip" and i >= 4 and i < 8:
			continue
		_beats.append(at)
		at += beat
		if trick == &"peek" and i == twist - 1:
			# A batida sai torta: duas coladas e um vazio. No vazio, ele espia.
			_beats.append(at - beat * 0.72)
			_peek = Vector2(at + 0.45, at + 0.45 + rng.randf_range(1.8, 2.6))
			at = _peek.y + 0.35
	_beat = 0
	_go(Step.COUNT, 999.0)
	brain.shown = true
	brain.clip = &"count"
	brain.yaw = rng.randf() * TAU


## O número cresce no tom da batida; uma vez por ato, com a voz.
func _count() -> void:
	if _beat >= _beats.size():
		if _time > _beats[-1] + 0.7:
			brain.clip = &"stare"
			brain.shown = false
			_go(Step.STOP, rng.randf_range(STOP_SECONDS.x, STOP_SECONDS.y))
		return
	if _time < _beats[_beat]:
		return
	var number := _beat + 1
	if trick == &"skip" and _beat >= 4:
		number = _beat + 5
	elif trick == &"peek" and _peek.x > 0.0 and _beats.size() == BEATS + 1 and _beats[_beat] > _peek.x:
		number = _beat
	if _voiced < act:
		cue.emit(StringName("say_%d" % clampi(number, 1, 10)), brain.at)
		if _beat == _beats.size() - 1:
			_voiced = act
	cue.emit(StringName("beat_%d" % clampi(number, 1, 10)), brain.at)
	_beat += 1
	# Quem chega perto dele enquanto conta o encontra: ele ri e foge.
	for prey in _free():
		if here().far(prey.at, brain.at) < 2.4:
			cue.emit(&"laugh", brain.at)
			_end_round(false)
			return


func moving(prey: Dictionary) -> bool:
	return bool(prey.moving) or loud.has(prey.id) or float(prey.get("turning", 0.0)) > TWITCH


func _watch_still(delta: float) -> void:
	for prey in _free():
		var heard: bool = moving(prey) or decoys.any(func(spot: Vector3) -> bool: return spot.distance_to(prey.at) < 5.0)
		_moved[prey.id] = maxf(0.0, float(_moved.get(prey.id, 0.0)) + (delta if heard else -delta * 0.5))
		if _moved[prey.id] >= CAUGHT_AFTER and here().far(prey.at, brain.at) < HEARS:
			_catch(prey)
			return


## Sopra na nuca de quem está mais quieto; em dupla, para o outro se mexer.
func _provoke() -> void:
	_provoked = true
	var prey: Dictionary = _free()[rng.randi_range(0, _free().size() - 1)]
	if here().lit_at(prey.at):
		return
	var behind: Vector3 = prey.at - prey.ahead * 0.9
	if stage.clear(prey.at, behind):
		brain.at = behind
	cue.emit(&"breath", brain.at)
	cue.emit(&"fall", prey.at + (prey.ahead as Vector3).cross(Vector3.UP) * 2.2)


## Trocou de papel: agora é ele quem se esconde, embaixo de um ralo, soltando bolhas.
func _hide_and_seek(delta: float) -> void:
	_bubble -= delta
	if _bubble <= 0.0:
		_bubble = BUBBLES
		cue.emit(&"bubbles", brain.at)
	for prey in _free():
		var to: Vector3 = brain.at - prey.at
		if prey.lit and to.length() < FOUND_REACH and (to.length() < 1.2 or (prey.ahead as Vector3).angle_to(to) < deg_to_rad(FOUND_ANGLE)) and stage.clear(prey.at, brain.at):
			cue.emit(&"startled", brain.at)
			round_log[-1]["won"] = true
			_tense = false
			_score()
			_end_round(false)
			_round_wait += 25.0
			hunt_wait = maxf(hunt_wait, 45.0)
			return
	if _left <= 0.0:
		# Ninguém o procurou: ele aparece atrás de quem estava mais perto.
		_catch(_closest(brain.at))


func _catch(prey: Dictionary) -> void:
	if prey.is_empty():
		_end_round(false)
		return
	round_log[-1].found = prey.id
	_tense = false
	_score()
	_end_round(true)
	found.emit(prey.id)
	cue.emit(&"laugh", prey.at)
	if here().lit_at(prey.at):
		return
	var visible := scares.may_be_seen(act)
	if act == 1:
		var face := _face_spot(prey)
		if not visible or not face.is_finite():
			scares.done({"id": StringName("round_%d" % rounds), "seen": false, "strong": true}, prey.at)
			return
		scares.done({"id": StringName("round_%d" % rounds), "seen": true, "strong": true}, face)
		brain.at = face
		brain.show({"clip": &"lunge", "seconds": 1.8, "close": true, "face": (prey.at - face).normalized(), "sure": true, "hold": 3.0})
		cue.emit(&"rage", face)
		return
	var from := _entrance(prey)
	if not visible or not from.is_finite():
		scares.hush()
		return
	scares.done({"id": &"hunt", "seen": true, "strong": false}, from)
	brain.at = from
	cue.emit(&"rage", from)
	brain.hunt(prey.id, _roared < act)
	_roared = act


func _face_spot(prey: Dictionary) -> Vector3:
	for reach: float in [2.6, 2.0, 1.6]:
		for turn: float in [0.0, 0.5, -0.5, 1.1, -1.1, 2.0, -2.0, PI]:
			var spot: Vector3 = prey.at + (prey.ahead as Vector3).rotated(Vector3.UP, turn) * reach
			if stage.clear(prey.at, spot) and not here().lit_at(spot):
				return spot
	return Vector3.INF


func _end_round(caught: bool) -> void:
	step = Step.OFF
	_since = 0.0
	brain.vanish()
	_round_wait = rng.randf_range(NEXT_ROUND.x, NEXT_ROUND.y)
	if not caught:
		scares.gap_left = maxf(scares.gap_left, 12.0)
	hunt_wait = maxf(hunt_wait, 14.0)
	step_changed.emit(step, trick)


# --- entre as rodadas ---

## Só investe contra quem ouviu.
func _favorite() -> Dictionary:
	if not _by_ear:
		return super()
	var best := {}
	var freshest := 2.5
	for prey in _free():
		var ago := clock - float(_heard_at.get(prey.id, -99.0))
		if ago < freshest and not here().lit_at(prey.at) and here().far(brain.at, prey.at) < 40.0:
			freshest = ago
			best = prey
	return best


func _try_hunt() -> bool:
	_by_ear = true
	var went := super()
	_by_ear = false
	return went


func _entrance(prey: Dictionary) -> Vector3:
	var best := Vector3.INF
	var score := INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var gap := spot.distance_to(prey.at)
		if gap < 5.0 or gap > 15.0 or here().lit_at(spot) or not stage.clear(prey.at, spot):
			continue
		var off := absf(gap - 8.0) + rng.randf() * 2.0
		if off < score:
			best = spot
			score = off
	return best


## Um ato pode ter ficado sem nenhum lugar escuro à vista: some um susto, não a noite.
func _on_arrived() -> void:
	if not _pending.is_empty() and here().lit_at(brain.at):
		_pending = {}
		scares.gap_left = 4.0
		return
	super()


## A dupla fez barulho com as mãos: tiro, isca, cadeado.
func heard(peer: int, seconds := 0.6) -> void:
	loud[peer] = maxf(float(loud.get(peer, 0.0)), seconds)
