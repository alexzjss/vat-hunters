extends SceneTree
## Simula noites inteiras com jogadores de mentira e confere as regras de ritmo,
## justiça e memória aprovadas (docs/secoes/B4.md). Não usa cena nem física.

const Stage := preload("res://scripts/ai/lab/lab_stage.gd")
const Ghost := preload("res://scripts/ai/profiles/ghost.gd")
const Director := preload("res://scripts/ai/hunt_director.gd")
const DayScare := preload("res://scripts/ai/day_scare.gd")
const Bot := preload("res://scripts/ai/lab/lab_bot.gd")
const STEP := 1.0 / 20.0

var failed := false
var totals := {}
var stats := {"nights": 0, "events": 0, "wounds": 0, "captures": 0, "lost": 0, "freed": 0, "rescued": 0, "expired": 0, "spotted": 0}


func _initialize() -> void:
	for players: int in [1, 2]:
		var seen: Array[int] = []
		for seed_value in range(12):
			seen.append(_night(players, seed_value, "-v" in OS.get_cmdline_user_args() and seed_value == 0))
		print("jogadores=%d vistas por noite: %s" % [players, seen])
	print(stats)
	# Jogadores que quase não reagem: exercita ferimento, captura e noite perdida.
	stats = {"nights": 0, "events": 0, "wounds": 0, "captures": 0, "lost": 0, "freed": 0, "rescued": 0, "expired": 0, "spotted": 0}
	for players: int in [1, 2]:
		for seed_value in range(8):
			_night(players, 100 + seed_value, false, 0.05)
	print("sem reação: ", stats)
	_check(stats.captures > 0, "Ninguém foi capturado mesmo sem reagir")
	_memory()
	_timeout()
	_partner_scare()
	_flash_and_knock()
	_party()
	_restless()
	_second_creature()
	_swapped_parts()
	_day()
	_captivity(true)
	_captivity(false)
	print("sustos usados: ", totals)
	for scare in Ghost.new().scares:
		if not totals.has(scare.id):
			print("  nunca saiu: ", scare.id)
	if not failed:
		print("AI_NIGHT_OK")
	quit(1 if failed else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)
		print("FALHOU: ", message)


func _night(players: int, seed_value: int, loud: bool, skill := 0.75) -> int:
	var stage := Stage.new()
	var director := Director.new()
	director.setup(Ghost.new(), stage, seed_value * 31 + players)
	var bots: Array[Bot] = []
	for i in range(players):
		var bot := Bot.new(i + 1, Vector3(-3 + i * 2, 0, 8), director, seed_value * 7 + i)
		bot.skill = skill
		director.cue.connect(bot.hears)
		bots.append(bot)
		director.hunters.append(bot.prey)
	var state := {"warned": -1.0, "acts": [], "wounds": 0, "captures": [], "lost": false, "won": false}
	director.act_changed.connect(func(act: int) -> void: state.acts.append([act, director.clock]))
	director.cue.connect(func(kind: StringName, _at: Vector3) -> void:
		if kind in [&"warn", &"hand"]:
			state.warned = director.clock)
	var fair := func(peer: int) -> void:
		var wait: float = director.clock - state.warned
		_check(director.act > 1, "Feriu no primeiro ato (semente %d)" % seed_value)
		_check(wait >= director.profile.warning[director.act - 1] - 0.11, "Golpe sem aviso: %.2f s no ato %d" % [wait, director.act])
		_check(director.brain.stage != null and peer > 0, "Golpe sem alvo")
	director.wounded.connect(func(peer: int, _health: int) -> void:
		state.wounds += 1
		fair.call(peer))
	director.captured.connect(func(peer: int) -> void:
		state.captures.append(director.act)
		fair.call(peer))
	director.captivity.freed.connect(func(_peer: int, rescued: bool) -> void:
		stats.freed += 1
		stats.rescued += int(rescued))
	director.captivity.expired.connect(func(_peer: int) -> void: stats.expired += 1)
	director.captivity.spotted.connect(func(_peer: int) -> void: stats.spotted += 1)
	director.night_lost.connect(func() -> void: state.lost = true)
	director.banished.connect(func() -> void: state.won = true)
	director.begin(1, {}, [{"id": "a", "side": "creature", "tool": "emf", "place": Vector3(4, 0, -3)}])
	var clock := 0.0
	while clock < 22.0 * 60.0 and not director.over:
		clock += STEP
		if clock > 6.5 * 60 and director.act == 1:
			director.report(&"object_taken", 1)
		if clock > 14.5 * 60 and director.act == 2:
			director.report(&"rite_started", 1)
		for bot in bots:
			bot.tick(STEP)
		director.tick(STEP)
		_check(director.brain.at.is_finite(), "Posição inválida")
	if clock >= 22.0 * 60.0:
		director.report(&"rite_done")
		_check(not state.won, "Banido antes de a cena terminar")
		for i in range(int(12.0 / STEP)):
			director.tick(STEP)
		_check(state.won, "O ritual não encerrou a noite")
	var seen := 0
	var used := {}
	var before := {}
	for line in director.scares.log_lines:
		seen += int(line.seen)
		totals[line.id] = int(totals.get(line.id, 0)) + 1
		if not line.id in [&"hunt", &"bluff"]:
			_check(not used.has(line.id), "Susto repetido na mesma noite: %s" % line.id)
			used[line.id] = true
		if not before.is_empty() and before.strong:
			_check(line.at - before.at >= 59.0, "Silêncio quebrado: %s %.0f s depois de %s" % [line.id, line.at - before.at, before.id])
		before = line
	_check(seen <= 9, "Vista demais: %d" % seen)
	# Com um preso na lembrança não há caçada, então a noite pode render menos.
	if state.captures.is_empty():
		_check(seen >= 6, "Vista de menos: %d (semente %d, %d jogadores), atos %s" % [seen, seed_value, players, director.scares.log_lines.filter(func(line: Dictionary) -> bool: return line.seen).map(func(line: Dictionary) -> String: return "%s %d" % [line.id, line.at / 60.0])])
	_check(state.captures.count(2) <= 1, "Mais de uma captura no ato 2")
	for id: StringName in director.scares.used:
		if not used.has(id):
			totals[id] = int(totals.get(id, 0)) + 1
	stats.wounds += state.wounds
	stats.captures += state.captures.size()
	stats.lost += int(state.lost)
	stats.events += director.scares.log_lines.size()
	stats.nights += 1
	if loud:
		for line in director.scares.log_lines:
			print("  %02d:%02d %s%s" % [int(line.at) / 60, int(line.at) % 60, line.id, " (vista)" if line.seen else ""])
		print("  atos %s feridas %d capturas %s perdida %s" % [state.acts, state.wounds, state.captures, state.lost])
	return seen


## Tudo o que aprendeu passa para a noite seguinte; um susto só volta em outro lugar.
func _memory() -> void:
	var stage := Stage.new()
	var one := Director.new()
	one.setup(Ghost.new(), stage, 5)
	one.begin(1)
	for i in range(3):
		one.habits.note(&"hide", 1)
	one.scares.done({"id": &"light_out", "seen": false, "strong": false}, Vector3(3, 0, 2))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(one.export_memory()))
	var two := Director.new()
	two.setup(Ghost.new(), stage, 6)
	two.import_memory(saved)
	two.begin(2)
	_check(two.habits.times(&"hide", 1) == 3.0, "O hábito não passou para a noite seguinte")
	_check(two.habits.answer(&"hide", 1), "Não reage a um esconderijo repetido")
	_check(not two.scares.fresh_place(&"light_out", Vector3(3.5, 0, 2)), "O susto voltou ao mesmo lugar")
	_check(two.scares.fresh_place(&"light_out", Vector3(-9, 0, 2)), "O susto não pode voltar em outro lugar")
	for i in range(3):
		two.habits.note(&"route", i)
		two.habits.note(&"route", i)
	var answers := 0
	for i in range(3):
		answers += int(two.habits.answer(&"route", i))
	_check(answers == 1, "Respondeu a mais de dois hábitos na mesma noite")


## Um vê o fantasma de pé atrás do outro.
func _partner_scare() -> void:
	var stage := Stage.new()
	var director := Director.new()
	director.setup(Ghost.new(), stage, 3)
	var looker := Bot.new(1, Vector3(9, 0, 9), director, 1).prey
	var victim := Bot.new(2, Vector3(9, 0, -3), director, 2).prey
	director.hunters.assign([looker, victim])
	director.acts.preys = director.hunters
	var plan := director.acts.plan(&"behind_partner", looker)
	_check(not plan.is_empty(), "Não consegue aparecer atrás do parceiro")
	if not plan.is_empty():
		_check((plan.go as Vector3).distance_to(victim.at) < 3.0, "Apareceu longe do parceiro")


func _scene(size: int, seed_value := 33) -> Director:
	var director := Director.new()
	director.setup(Ghost.new(), Stage.new(), seed_value)
	for i in range(size):
		director.hunters.append(Bot.new(i + 1, Vector3(9, 0, 7 - i * 12), director, i).prey)
	director.begin(1)
	return director


## O flash prende por 2 s e irrita; a senha na porta expõe quem abre.
func _flash_and_knock() -> void:
	var director := _scene(1)
	var brain := director.brain
	director._advance(2)
	brain.at = Vector3(9, 0, 2)
	brain.hunt(1)
	var before := brain.anger
	_check(not director.flash(Vector3(9, 0, 7), Vector3.BACK), "Flash pegou de costas")
	_check(director.flash(Vector3(9, 0, 7), Vector3.FORWARD), "Flash não pegou")
	var spot := brain.at
	for i in range(int(1.8 / STEP)):
		director.tick(STEP)
	_check(brain.at == spot and brain.anger > before, "O flash não prendeu ou não irritou")
	for i in range(int(1.5 / STEP)):
		director.tick(STEP)
	_check(brain.at != spot, "O flash prendeu demais")
	for opens: bool in [true, false]:
		director = _scene(1)
		brain = director.brain
		director._advance(2)
		director.stage.set_door(0, false)
		director.hunters[0].at = Vector3(-3, 0, 2)
		director.hunters[0].lit = false
		brain.at = Vector3(-3, 0, 8.5)
		var beats: Array[float] = []
		var result := []
		director.cue.connect(func(kind: StringName, _at: Vector3) -> void:
			if kind == &"knock":
				beats.append(director.clock))
		director.answered.connect(func(door: int, opened: bool) -> void: result.assign([door, opened]))
		_check(director.knock(0), "Não foi bater na porta")
		for i in range(int(20.0 / STEP)):
			director.tick(STEP)
			if opens and beats.size() == 4 and not director.stage.doors[0].open and result.is_empty():
				director.stage.set_door(0, true)
			if not result.is_empty():
				break
		_check(beats.size() == 4 and beats[3] - beats[2] > 0.9 and beats[1] - beats[0] < 0.6, "A senha saiu errada: %s" % [beats])
		_check(result == [0, opens], "Resposta errada à batida: %s" % [result])
		_check(brain.hunting() == opens, "Abrir devia expor quem está na porta")


## Parceiro que cai: segue como solo e ainda aguenta mais uma captura.
func _party() -> void:
	var director := _scene(2)
	var seen := {"lost": 0}
	director.night_lost.connect(func() -> void: seen.lost += 1)
	var jail := director.captivity
	jail.count = 2
	director.hunters.remove_at(1)
	director.party_changed()
	jail.take(director.hunters[0], director.hunters)
	_check(seen.lost == 0, "Quem ficou só perdeu na primeira captura")
	for i in range(int(40.0 / STEP)):
		jail.tick(STEP, director.hunters)
	_check(director.hunters[0].free, "Quem ficou só não se soltou")
	jail.take(director.hunters[0], director.hunters)
	_check(seen.lost == 1, "A segunda captura de quem ficou só devia perder a noite")
	# No carro, ele ronda mas não investe.
	director = _scene(1)
	director._advance(3)
	director.truce = true
	for i in range(int(400.0 / STEP)):
		director.tick(STEP)
		_check(not director.brain.hunting(), "Investiu contra a dupla trancada no carro")


## Quem só anda quase não olha para ele. Mesmo assim a noite não pode ficar parada:
## depois de uma aparição que ninguém nota, vem um susto que se percebe sem vê-lo.
func _restless() -> void:
	var longest := 0.0
	for seed_value in range(20):
		var director := _scene(1, seed_value * 17 + 3)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var me := director.hunters[0]
		var ids := director.stage.graph.get_point_ids()
		var way := PackedVector3Array()
		var wait := 0.0
		var last := 0.0
		var lines := 0
		for i in range(int(420.0 / STEP)):
			if wait > 0.0:
				wait -= STEP
				me.moving = false
				me.noise = 0.0
			elif way.is_empty():
				way = director.stage.path(me.at, director.stage.graph.get_point_position(ids[rng.randi_range(0, ids.size() - 1)]))
				wait = rng.randf_range(4.0, 14.0)
			else:
				var to: Vector3 = way[0] - me.at
				me.moving = true
				me.noise = 6.0
				me.ahead = to.normalized() if to.length() > 0.05 else me.ahead
				me.at = (me.at as Vector3).move_toward(way[0], 4.1 * STEP)
				if to.length() < 0.3:
					way.remove_at(0)
			director.tick(STEP)
			if director.scares.log_lines.size() > lines:
				lines = director.scares.log_lines.size()
				last = director.clock
			longest = maxf(longest, director.clock - last)
	print("maior intervalo sem susto, só andando: %.0f s" % longest)
	_check(longest <= 200.0, "A noite ficou parada por %.0f s" % longest)


## Duas criaturas: golpes e capturas da segunda contam no mesmo diretor, e só uma investe.
func _second_creature() -> void:
	var director := _scene(2)
	var tally := {"wounds": 0, "captures": 0}
	director.wounded.connect(func(_peer: int, _health: int) -> void: tally.wounds += 1)
	director.captured.connect(func(_peer: int) -> void: tally.captures += 1)
	var other := director.join(Ghost.new(), Vector3(9, 0, 1))
	_check(not director.may_join(), "A segunda investiria no primeiro ato")
	director._advance(3)
	director.hunt_wait = 1000.0
	director.scares.gap_left = 1000.0
	_check(director.may_join(), "A segunda não pôde investir no terceiro ato")
	for i in range(int(200.0 / STEP)):
		if other.state == Director.Brain.State.LURK and director.may_join():
			other.at = Vector3(9, 0, 1)
			other.hunt(1)
		director.tick(STEP)
		_check(not (other.hunting() and director.brain.hunting()), "As duas investiram juntas")
		if tally.captures > 0:
			break
	_check(tally.wounds >= 1 and tally.captures == 1 and director.captivity.count == 1, "Golpes da segunda não contaram: %s" % tally)
	_check(other.state == Director.Brain.State.GRAB and director.brain.state != Director.Brain.State.GRAB, "Quem agarrou não foi a segunda")
	_check(not director.may_join(), "Investiria com alguém preso")


## O caso troca cérebro e cativeiro por filhos deles, antes do setup.
class Pantry extends "res://scripts/ai/captivity.gd":
	const SPOT := Vector3(19, 0, 2)

	func _hide_body(_prey: Dictionary, _hunters: Array[Dictionary]) -> Vector3:
		return SPOT

	func _haunt(_one: Dictionary, _prey: Dictionary, _delta: float) -> void:
		pass


class Climber extends "res://scripts/ai/creature_brain.gd":
	var ticks := 0

	func _lurk(delta: float, preys: Array[Dictionary]) -> void:
		ticks += 1
		super(delta, preys)


func _swapped_parts() -> void:
	var director := Director.new()
	director.brain = Climber.new()
	director.captivity = Pantry.new()
	var stage := Stage.new()
	stage.memory_start = Pantry.SPOT
	director.setup(Ghost.new(), stage, 33)
	for i in range(2):
		director.hunters.append(Bot.new(i + 1, Vector3(9, 0, 7 - i * 12), director, i).prey)
	director.begin(1)
	for i in range(int(5.0 / STEP)):
		director.tick(STEP)
	_check((director.brain as Climber).ticks > 0, "O cérebro do caso não rodou")
	director.captivity.take(director.hunters[0], director.hunters)
	for i in range(int(3.0 / STEP)):
		director.captivity.tick(STEP, director.hunters)
	_check(director.hunters[0].at == Pantry.SPOT and director.captivity.held[1].body == Pantry.SPOT, "O preso não foi para a despensa")
	director.hunters[1].at = Pantry.SPOT
	director.captivity.hold(director.hunters[1], true)
	for i in range(int(3.5 / STEP)):
		director.captivity.tick(STEP, director.hunters)
	_check(director.hunters[0].free, "O resgate na despensa não funcionou")


## De dia: no máximo um susto, em cerca de metade dos dias, só pelo que importa.
func _day() -> void:
	var days := 0
	for seed_value in range(200):
		var stage := Stage.new()
		var day := DayScare.new()
		day.begin(stage, seed_value)
		var seen := {"count": 0}
		day.cue.connect(func(_kind: StringName, _at: Vector3) -> void: seen.count += 1)
		day.figure.connect(func(_at: Vector3, _face: Vector3, _seconds: float) -> void: seen.count += 1)
		var finder := {"at": Vector3(-3, 0, -2), "ahead": Vector3(0, 0, -1)}
		_check(not day.found(finder, Vector3(9, 0, 8)), "Susto de dia por algo sem importância")
		for i in range(8):
			finder.ahead = (finder.ahead as Vector3).rotated(Vector3.UP, 0.8)
			day.found(finder, Vector3(-3, 0, -3))
		_check(seen.count <= 1, "Mais de um susto no mesmo dia")
		days += seen.count
	_check(days > 60 and days < 130, "Sustos de dia fora da metade: %d em 200" % days)


## Captura do começo ao fim, com os prazos aprovados.
func _captivity(solo: bool) -> void:
	var stage := Stage.new()
	var director := Director.new()
	director.setup(Ghost.new(), stage, 21)
	var one := Bot.new(1, Vector3(-3, 0, 2), director, 1).prey
	var two := Bot.new(2, Vector3(9, 0, 7), director, 2).prey
	director.hunters.append(one)
	if not solo:
		director.hunters.append(two)
	director.begin(1)
	director._advance(3)
	var seen := {"lost": 0, "rescued": 0, "captured": 0, "expired": 0}
	director.captured.connect(func(_peer: int) -> void: seen.captured += 1)
	director.night_lost.connect(func() -> void: seen.lost += 1)
	director.captivity.freed.connect(func(_peer: int, rescued: bool) -> void: seen.rescued += int(rescued))
	director.captivity.expired.connect(func(_peer: int) -> void: seen.expired += 1)
	var jail := director.captivity
	var run := func(seconds: float) -> void:
		for i in range(int(seconds / STEP)):
			jail.tick(STEP, director.hunters)
	director._on_struck(1)
	_check(seen.captured == 0 and one.health == 60, "O primeiro golpe devia só ferir")
	director._on_struck(1)
	_check(seen.captured == 1 and not one.free, "O segundo golpe devia capturar")
	run.call(3.0)
	_check(jail.phase_of(1) == Director.Captivity.Phase.MEMORY, "Não entrou na lembrança")
	if solo:
		run.call(31.0)
		_check(one.free and one.health == 60 and seen.lost == 0, "O solo não se soltou ferido")
		director._on_struck(1)
		_check(seen.lost == 1, "A segunda captura no solo devia perder a noite")
		return
	var body: Vector3 = jail.held[1].body
	_check(body.distance_to(two.at) > 5.0, "Corpo escondido ao lado do parceiro")
	_check(director.chill_at(body) > 0.8, "O corpo não esfria o lugar")
	jail.hold(two, true)
	run.call(4.0)
	_check(not one.free, "Resgatou de longe")
	two.at = body
	jail.hold(two, true)
	run.call(1.5)
	jail.hold(two, false)
	run.call(2.0)
	_check(not one.free, "Resgatou sem segurar os 3 s")
	jail.hold(two, true)
	run.call(3.2)
	_check(one.free and seen.rescued == 1, "O resgate não soltou")
	one.health = 60
	director._on_struck(1)
	run.call(185.0)
	_check(jail.phase_of(1) == Director.Captivity.Phase.GONE and seen.expired == 1, "O prazo não terminou")
	_check(not jail.someone_inside() and seen.lost == 0, "O parceiro devia seguir sozinho")
	two.health = 60
	director._on_struck(2)
	_check(seen.lost == 1, "Os dois presos deviam perder a noite")


## Dupla parada: o ato avança sozinho.
func _timeout() -> void:
	var director := Director.new()
	director.setup(Ghost.new(), Stage.new(), 9)
	director.begin(1)
	for i in range(int(490.0 / STEP)):
		director.tick(STEP)
	_check(director.act == 2, "O ato não avançou pelo tempo de reserva")
