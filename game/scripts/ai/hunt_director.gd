## Contrato da caçada (docs/PLANO_MUNDO_ABERTO.md, seção 3). Junta ritmo, criatura,
## hábitos e atos. O caso cria um, chama begin() ao anoitecer, atualiza "hunters" e
## chama tick() no anfitrião; report() conta o que a dupla fez.
extends RefCounted

const Profile := preload("res://scripts/ai/creature_profile.gd")
const Stage := preload("res://scripts/ai/stage_props.gd")
const Habits := preload("res://scripts/ai/habits.gd")
const ScareDirector := preload("res://scripts/ai/scare_director.gd")
const ScareActs := preload("res://scripts/ai/scare_acts.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Captivity := preload("res://scripts/ai/captivity.gd")

signal act_changed(act: int)
signal captured(peer: int)
signal banished()
## Acréscimos ao contrato.
signal wounded(peer: int, health: int)
signal night_lost()
signal cue(kind: StringName, at: Vector3)
## A lanterna deste jogador deve apagar por alguns segundos (o aviso já soou).
signal blackout(peer: int, seconds: float)
## Bateu numa porta. "opened": alguém abriu.
signal answered(door: int, opened: bool)

const ALONE_DISTANCE := 13.0
const CALM_SECONDS := 9.0
## Tempo mínimo entre o começo de um ato que fere e a primeira investida.
const FIRST_HUNT := Vector2(50, 100)
const NEXT_HUNT := Vector2(5, 40)
## Flash: até onde pega, em que ângulo, por quanto tempo prende e quanto irrita.
const FLASH_REACH := 11.0
const FLASH_ANGLE := 32.0
const FLASH_SECONDS := 2.0
const FLASH_ANGER := 0.25
## Apagão raro da lanterna, sempre avisado pelo som.
const BLACKOUTS := 2
const BLACKOUT_NOTICE := 1.2
const BLACKOUT_SECONDS := Vector2(1.0, 2.0)

## O que faz o ato avançar; o caso troca pelos acontecimentos dele.
var steps := {&"lair_found": 2, &"object_taken": 2, &"rite_started": 3}
## A dupla se trancou no carro: ele ronda, sem ferir.
var truce := false
var act := 1
var night := 1
var profile: Profile
var stage: Stage
var habits := Habits.new()
var scares := ScareDirector.new()
var acts := ScareActs.new()
var brain := Brain.new()
var captivity := Captivity.new()
## Outras criaturas da noite, postas com join().
var others: Array[Brain] = []
var rng := RandomNumberGenerator.new()
## Preenchido pelo caso: {id, at, ahead, lit, noise, hidden, moving, searching, touching, health, free}.
var hunters: Array[Dictionary] = []
var act_clock := 0.0
var clock := 0.0
var captures_in_act := 0
var bluffs := 0
var hunt_wait := 0.0
var over := false
var last := &""

var _pending: Dictionary = {}
## Aparição montada, à espera de alguém olhar.
var _waiting: Dictionary = {}
## Gestos que ele faz à vista no terceiro ato.
const OPENLY := {&"light_out": &"snuff", &"furniture_moved": &"push", &"object_returns": &"take",
	&"door_between": &"hold_door"}

var _late: Dictionary = {}
var _dark: Dictionary = {}
var _blackouts := 0
var _blackout_wait := 0.0
var _roared := 0
var _stolen := false
## Ato que as ações da dupla já pediram.
var _wanted := 1
var _calm: Dictionary = {}
var _rooms: Dictionary = {}
var _bluff_wait := 150.0
var _history: Dictionary = {}


func setup(of: Profile, place: Stage, seed_value: int) -> void:
	profile = of
	stage = place
	rng.seed = seed_value
	brain.profile = of
	brain.stage = place
	brain.habits = habits
	brain.rng.seed = seed_value + 1
	acts.stage = place
	acts.rng = rng
	brain.sounded.connect(func(kind: StringName, at: Vector3) -> void: cue.emit(kind, at))
	captivity.stage = place
	captivity.rng.seed = seed_value + 2
	captivity.sounded.connect(func(kind: StringName, at: Vector3) -> void: cue.emit(kind, at))
	captivity.lost.connect(func() -> void:
		over = true
		night_lost.emit())
	brain.answered.connect(func(door: int, opened: bool) -> void:
		answered.emit(door, opened)
		if not opened:
			brain.provoke(&"touched")
		elif act > 1 and not truce:
			# Abriram para ele: passagem, e quem está na porta fica exposto.
			var host := _closest(stage.doors[door].at)
			if not host.is_empty() and not captivity.someone_inside():
				brain.hunt(host.id))
	brain.gone.connect(func() -> void: banished.emit())
	brain.arrived.connect(_on_arrived)
	brain.struck.connect(_on_struck)
	brain.hunt_over.connect(_on_hunt_over)
	brain.noticed.connect(func() -> void:
		if not _waiting.is_empty():
			scares.done(_waiting.scare, _waiting.place)
			if _waiting.has("act"):
				_late = {"wait": 1.5, "act": _waiting.act, "sound": _waiting.sound}
			_waiting = {})
	brain.show_over.connect(func(witnessed: bool) -> void:
		# Ninguém viu: não gastou nada, e ele tenta outra coisa daqui a pouco.
		if not witnessed:
			_waiting = {}
			scares.gap_left = rng.randf_range(8.0, 20.0))
	# Durante a caçada, passar pelo esconderijo gasta o susto correspondente.
	brain.passed.connect(func(_spot: int, touched: bool) -> void:
		var id := &"hand_on_door" if touched else &"pass_by_gap"
		if not id in scares.used:
			scares.used.append(id))


## "conclusions" e "evidence" vêm do quadro. evidence: [{id, side, tool, place}];
## os cômodos revirados de dia viram os primeiros que ela ronda.
func begin(which: int, _conclusions: Dictionary = {}, evidence: Array = []) -> void:
	night = which
	act = 1
	act_clock = 0.0
	clock = 0.0
	captivity.begin(hunters.size() < 2)
	truce = false
	_blackouts = 0
	_blackout_wait = rng.randf_range(120, 300)
	_dark = {}
	_roared = 0
	_stolen = false
	captures_in_act = 0
	bluffs = 0
	over = false
	_wanted = 1
	_pending = {}
	_waiting = {}
	habits.new_night()
	for proof: Dictionary in evidence:
		if proof.get("place") is Vector3:
			var room := stage.room_of(proof.place)
			if room >= 0 and not room in stage.guarded:
				stage.guarded.append(room)
			brain.provoke(&"touched", 0.5)
	scares.begin(profile, rng.randi(), _history)
	hunt_wait = rng.randf_range(FIRST_HUNT.x, FIRST_HUNT.y)
	brain.act = 1
	brain.at = stage.lair
	others.clear()
	act_changed.emit(1)


func mood() -> Profile.Mood:
	return brain.mood()


## Frio em volta dela, de 0 a 1, para as ferramentas.
func chill_at(at: Vector3) -> float:
	return 0.0 if over else maxf(clampf(1.0 - at.distance_to(brain.at) / 9.0, 0.0, 1.0), captivity.chill_at(at))


func export_memory() -> Dictionary:
	return {"habits": habits.to_data(), "scares": scares.history()}


func import_memory(data: Dictionary) -> void:
	habits.from_data(data.get("habits", {}))
	_history = data.get("scares", {}).duplicate(true)


## "what": object_taken, object_touched, lair_found, rite_started, rite_done.
func report(what: StringName, _peer := 0, _at := Vector3.ZERO) -> void:
	if over:
		return
	match what:
		&"object_taken":
			brain.provoke(&"took")
		&"object_touched":
			brain.provoke(&"touched")
		&"rite_done":
			# banished() só sai quando a cena do banimento termina.
			over = true
			brain.banish()
			return
	if steps.has(what):
		_wanted = maxi(_wanted, steps[what])


## Sal ou ferro acertou. Devolve false se ela não estava ao alcance.
func ward(item: StringName, from: Vector3, reach: float) -> bool:
	var hurt := false
	for one: Brain in [brain] + others:
		if one.shown and one.at.distance_to(from) <= reach and stage.clear(from, one.at):
			one.repel(item)
			hurt = true
	if hurt:
		scares.hush()
	return hurt


## O flash da câmera. Congela por 2 s e depois irrita.
func flash(from: Vector3, ahead: Vector3) -> bool:
	var caught := false
	for one: Brain in [brain] + others:
		var toward := one.at - from
		if not one.shown or toward.length() > FLASH_REACH or one.state in [Brain.State.BANISH, Brain.State.GRAB] \
				or ahead.angle_to(Vector3(toward.x, 0, toward.z)) > deg_to_rad(FLASH_ANGLE) or not stage.clear(from, one.at, false, true):
			continue
		one.freeze(FLASH_SECONDS)
		one.anger = minf(1.0, one.anger + FLASH_ANGER)
		caught = true
	return caught


## Alguém saiu ou voltou no meio da noite. O caso já atualizou "hunters".
func party_changed() -> void:
	captivity.set_party(hunters.size())


## Bate numa porta com a senha e espera. Devolve false se está ocupado.
func knock(door: int) -> bool:
	if brain.busy() or over or door < 0 or door >= stage.doors.size() or stage.doors[door].open:
		return false
	var host := _closest(stage.doors[door].at)
	if host.is_empty():
		return false
	acts.stage = stage
	brain.knock(door, acts._door_side(door, host.at))
	return true


## O vento escancara portas e janelas de uma vez.
func gust(doors: Array) -> void:
	for door: int in doors:
		if not stage.doors[door].open:
			stage.set_door(door, true)
	if not doors.is_empty():
		cue.emit(&"gust", stage.doors[doors[0]].at)


## Um jogador entrou num esconderijo.
func hid(_peer: int, spot: int, at: Vector3) -> void:
	habits.note(&"hide", spot)
	for prey in hunters:
		if prey.id == _peer:
			prey.watched = brain.shown and brain.at.distance_to(at) < 14.0 and stage.clear(brain.at, stage.hides[spot].front)


func _advance(to: int) -> void:
	act = to
	act_clock = 0.0
	captures_in_act = 0
	brain.act = to
	scares.act_changed()
	hunt_wait = rng.randf_range(FIRST_HUNT.x, FIRST_HUNT.y)
	act_changed.emit(to)


func tick(delta: float) -> void:
	if over:
		for one: Brain in [brain] + others:
			if one.state in [Brain.State.BANISH, Brain.State.GRAB]:
				one.tick(delta, hunters)
		return
	clock += delta
	act_clock += delta
	if act < 3 and (act_clock >= profile.act_limit or _wanted > act and act_clock >= profile.act_least):
		_advance(act + 1)
	stage.tick(delta)
	captivity.tick(delta, hunters)
	if over:
		return
	_run_late(delta)
	_tick_blackout(delta)
	_watch(delta)
	# Durante a caçada o relógio dos sustos para: nada se sobrepõe.
	if not brain.hunting() and (brain.state != Brain.State.SHOW or brain.unnoticed()):
		scares.tick(delta)
		_bluff_wait -= delta
		hunt_wait -= delta
	acts.preys = hunters
	acts.at = brain.at
	brain.tick(delta, hunters)
	for one in others:
		one.act = act
		one.tick(delta, hunters)
	if brain.busy() or scares.quiet() or brain.mood() == Profile.Mood.AFRAID:
		return
	if _try_hunt():
		return
	if scares.ready():
		if not _stolen and act >= 2 and rng.randf() < 0.2 and _try_theft():
			return
		_try_scare()


## Aprende com o que a dupla repete e percebe invasão e barulho.
func _watch(delta: float) -> void:
	for prey in hunters:
		if not prey.free:
			continue
		var room := stage.room_of(prey.at)
		if _rooms.get(prey.id, room) != room:
			var door := -1
			var gap := 2.5
			for i in range(stage.doors.size()):
				var distance: float = (stage.doors[i].at as Vector3).distance_to(prey.at)
				if distance < gap:
					door = i
					gap = distance
			if door >= 0:
				habits.note(&"route", door)
		_rooms[prey.id] = room
		if room >= 0 and room in stage.guarded:
			brain.provoke(&"trespass", delta)
		if prey.noise >= profile.hear_run and brain.at.distance_to(prey.at) < prey.noise:
			brain.provoke(&"noise", delta)
		_calm[prey.id] = 0.0 if prey.moving or prey.searching else float(_calm.get(prey.id, 0.0)) + delta
		if _alone(prey):
			habits.note(&"alone", prey.id, delta / 60.0)


func _alone(prey: Dictionary) -> bool:
	return hunters.size() > 1 and hunters.all(func(other: Dictionary) -> bool:
		return other.id == prey.id or not other.free or (other.at as Vector3).distance_to(prey.at) > ALONE_DISTANCE)


func situation(prey: Dictionary) -> StringName:
	if prey.hidden >= 0:
		return &"hiding"
	if prey.touching >= 0:
		return &"touching"
	if _alone(prey) and rng.randf() < 0.5:
		return &"split"
	if prey.searching:
		return &"searching"
	return &"calm" if float(_calm.get(prey.id, 0.0)) >= CALM_SECONDS else &"moving"


func _free() -> Array[Dictionary]:
	return hunters.filter(func(prey: Dictionary) -> bool: return prey.free)


func _closest(at: Vector3) -> Dictionary:
	var best := {}
	var gap := INF
	for prey in _free():
		if (prey.at as Vector3).distance_to(at) < gap:
			gap = (prey.at as Vector3).distance_to(at)
			best = prey
	return best


func _tick_blackout(delta: float) -> void:
	if not _dark.is_empty():
		_dark.wait -= delta
		if _dark.wait <= 0.0:
			blackout.emit(_dark.peer, rng.randf_range(BLACKOUT_SECONDS.x, BLACKOUT_SECONDS.y))
			_dark = {}
		return
	_blackout_wait -= delta
	if _blackout_wait > 0.0 or _blackouts >= BLACKOUTS or brain.hunting() or scares.quiet():
		return
	for prey in _free():
		if prey.lit and prey.hidden < 0 and brain.at.distance_to(prey.at) < 6.0:
			_blackouts += 1
			_blackout_wait = rng.randf_range(240, 420)
			_dark = {"wait": BLACKOUT_NOTICE, "peer": prey.id}
			cue.emit(&"bulb", prey.at)
			return


## Prefere quem carrega algo dela, quem anda sozinho e quem ela já conhece assim.
func _favorite() -> Dictionary:
	var best := {}
	var most := -1.0
	for prey in _free():
		var score := rng.randf() * 0.6
		for thing in stage.own:
			if thing.holder == prey.id:
				score += 1.0
		if _alone(prey):
			score += 0.5
		if habits.strongest(&"alone") == str(prey.id):
			score += 0.3
		if score > most:
			most = score
			best = prey
	return best


## Uma vez por noite leva algo largado, nunca o essencial, para um lugar dela.
func _try_theft() -> bool:
	if _free().is_empty():
		return false
	for i in range(stage.loose.size()):
		var thing := stage.loose[i]
		if thing.essential or thing.get("stolen", false) or _free().any(func(prey: Dictionary) -> bool:
				return (prey.at as Vector3).distance_to(thing.at) < 5.0 or stage.clear(prey.at, thing.at)):
			continue
		_pending = {"scare": {"id": &"theft", "seen": false, "strong": false}, "prey": _free()[0].id, "plan": {"go": thing.at}, "thing": i}
		brain.go(thing.at)
		return true
	return false


## Ações do cenário que esperam o gesto dele chegar ao ponto certo.
func _run_late(delta: float) -> void:
	if _late.is_empty():
		return
	_late.wait -= delta
	if _late.wait <= 0.0:
		var job := _late
		_late = {}
		(job.act as Callable).call()
		if job.has("sound"):
			cue.emit(job.sound.kind, job.sound.at)


func _try_hunt() -> bool:
	if act == 1 or truce or hunt_wait > 0.0 or captivity.someone_inside() or not scares.may_be_seen(act) \
			or others.any(func(one: Brain) -> bool: return one.hunting()):
		return false
	var prey := _favorite()
	if prey.is_empty() or prey.hidden >= 0:
		return false
	var spot := _entrance(prey)
	if not spot.is_finite():
		hunt_wait = 4.0
		return false
	var mark := {"id": &"hunt", "seen": true, "strong": false}
	# Às vezes a investida é blefe: trava no último metro e some.
	if bluffs < profile.bluffs and _bluff_wait <= 0.0 and rng.randf() < 0.4:
		mark = {"id": &"bluff", "seen": true, "strong": true}
	_pending = {"scare": mark, "prey": prey.id, "plan": {"go": spot, "place": spot}}
	brain.go(spot)
	return true


## De onde investir: à vista, a uma distância que dá tempo de reagir.
func _entrance(prey: Dictionary) -> Vector3:
	var best := Vector3.INF
	var score := INF
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var gap := spot.distance_to(prey.at)
		if gap < 5.5 or gap > 15.0 or not stage.clear(prey.at, spot):
			continue
		var off := absf(gap - 8.0) + rng.randf() * 2.0
		if off < score:
			best = spot
			score = off
	return best


func _try_scare() -> void:
	var prey := _favorite()
	if prey.is_empty():
		return
	acts.habit_door = int(habits.strongest(&"route")) if habits.strongest(&"route") != "" else -1
	for scare in scares.choices(situation(prey), act, brain.mood()):
		var plan := acts.plan(scare.id, prey)
		if plan.is_empty() or not scares.fresh_place(scare.id, plan.get("place", plan.go)):
			continue
		# Respostas a hábitos contam no limite da noite.
		if scare.id == &"ahead_on_route" and not habits.answer(&"route", acts.habit_door):
			continue
		_pending = {"scare": scare, "prey": prey.id, "plan": plan}
		brain.go(plan.go)
		return
	scares.gap_left = 3.0


func _on_arrived() -> void:
	if _pending.is_empty():
		return
	var job := _pending
	_pending = {}
	var prey := {}
	for one in _free():
		if one.id == job.prey:
			prey = one
	if prey.is_empty():
		return
	last = job.scare.id
	if last == &"theft":
		_stolen = true
		var thing := stage.loose[job.thing]
		thing.at = stage.lair + Vector3(0.6, 0, 0.6)
		thing.stolen = true
		scares.done(job.scare, job.plan.go)
		stage.changed.emit(&"loose", job.thing)
		cue.emit(&"wood", job.plan.go)
		return
	if last == &"hunt" or last == &"bluff":
		if not stage.clear(brain.at, prey.at):
			hunt_wait = 3.0
			return
		scares.done(job.scare, brain.at)
		cue.emit(&"rage", brain.at)
		if last == &"hunt":
			# O grito abre a caçada só na primeira vez de cada ato.
			brain.hunt(prey.id, _roared < act)
			_roared = act
			return
		bluffs += 1
		_bluff_wait = 150.0
		hunt_wait = scares.silence_left + rng.randf_range(NEXT_HUNT.x, NEXT_HUNT.y)
		var way: Vector3 = (prey.at - brain.at) * Vector3(1, 0, 1)
		var reach := maxf(way.length() - 1.9, 0.5)
		brain.show({"clip": &"bluff", "seconds": 3.4, "face": way.normalized(), "sure": true, "to": brain.at + way.normalized() * (reach + 0.2), "speed": reach / 1.3})
		return
	# A cena mudou enquanto ela vinha? Então o plano não vale mais.
	var plan := acts.plan(last, prey)
	if plan.is_empty():
		scares.gap_left = 4.0
		return
	plan = job.plan
	# No confronto ele às vezes deixa que o vejam mexer no lugar.
	if act == 3 and OPENLY.has(last) and scares.may_be_seen(act) and rng.randf() < 0.6 and stage.clear(prey.at, brain.at):
		var spot: Vector3 = plan.sound.at
		_waiting = {"scare": job.scare.merged({"seen": true, "strong": true}, true), "place": plan.go,
			"act": plan.act, "sound": plan.sound}
		brain.show({"clip": OPENLY[last], "seconds": 3.0, "hold": 3.0, "face": Vector3(spot.x - brain.at.x + 0.01, 0, spot.z - brain.at.z)})
		return
	if plan.has("show"):
		_waiting = {"scare": job.scare, "place": plan.get("place", plan.go)}
	else:
		scares.done(job.scare, plan.get("place", plan.go))
	if plan.has("act"):
		(plan.act as Callable).call()
	if plan.has("sound"):
		cue.emit(plan.sound.kind, plan.sound.at)
	if plan.get("quiet", false):
		scares.hush()
	if plan.has("show"):
		brain.show(plan.show)


## Outra criatura na mesma noite. Chamar depois de begin(). O diretor só a move e conta
## os golpes e capturas dela; quando ela aparece ou investe é o caso que decide, com
## may_join() e hunt(). A pose dela o caso manda pela rede.
func join(of: Profile, at: Vector3, other := Brain.new()) -> Brain:
	other.profile = of
	other.stage = stage
	other.habits = habits
	other.rng.seed = rng.randi()
	other.at = at
	other.act = act
	other.sounded.connect(func(kind: StringName, where: Vector3) -> void: cue.emit(kind, where))
	other.struck.connect(_on_struck.bind(other))
	other.hunt_over.connect(_on_hunt_over)
	others.append(other)
	return other


## Uma investe de cada vez, e ninguém investe com alguém preso.
func may_join() -> bool:
	return act > 1 and not (over or truce or captivity.someone_inside() or brain.busy() \
		or others.any(func(one: Brain) -> bool: return one.hunting()))


func _on_struck(peer: int, by := brain) -> void:
	for prey in hunters:
		if prey.id != peer:
			continue
		if prey.health <= profile.capture_health and captures_in_act < profile.captures_per_act[act - 1]:
			captures_in_act += 1
			by.grab(prey.at - by.at)
			captured.emit(peer)
			captivity.take(prey, hunters)
		else:
			# Sem captura disponível neste ato, o golpe fere mas não derruba.
			prey.health = maxi(prey.health - by.profile.hit_damage, 5)
			wounded.emit(peer, prey.health)


func _on_hunt_over(_caught: bool) -> void:
	scares.hush()
	hunt_wait = scares.silence_left + rng.randf_range(NEXT_HUNT.x, NEXT_HUNT.y)
