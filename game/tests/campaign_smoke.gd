## Regras da campanha, salvamento, luz, névoa e um ciclo inteiro no terreno de teste, em
## um processo: godot4 --headless --path game --script res://tests/campaign_smoke.gd
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const State := preload("res://scripts/campaign/campaign_state.gd")
const Save := preload("res://scripts/campaign/campaign_save.gd")
const DayCycle := preload("res://scripts/campaign/day_cycle.gd")
const NightMist := preload("res://scripts/campaign/night_mist.gd")
const Investigation := preload("res://scripts/investigation/investigation.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Link := preload("res://scripts/campaign/investigation_link.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")

const FARM := "case_01_peao_sem_nome"
const WOLF := "case_06_lobisomem"
const TOWN := "case_04_porto_amaro"

var game: Main
var _failed := false


func _initialize() -> void:
	Save.folder = "user://campaign_smoke_%d" % OS.get_process_id()
	create_timer(100.0).timeout.connect(func() -> void: _check(false, "tempo esgotado"))
	_run.call_deferred()


func _finalize() -> void:
	for file in DirAccess.get_files_at(Save.folder):
		DirAccess.remove_absolute(Save.folder.path_join(file))
	DirAccess.remove_absolute(Save.folder)


func _check(good: bool, what: String) -> bool:
	if not good and not _failed:
		_failed = true
		printerr("CAMPAIGN FAIL: ", what)
		quit(1)
	return good


func _run() -> void:
	for step: Callable in [_rules, _facts, _under_voice, _supplies, _board, _saves, _light, _mist, _cycle, _hunt, _departure, _folders]:
		await step.call()
		if _failed:
			return
	print("CAMPAIGN PASS: regras, salvamento, luz, névoa, ciclo completo, partida e pastas")
	quit(0)


func _made() -> Campaign:
	var campaign := Campaign.new()
	root.add_child(campaign)
	campaign.set_process(false)
	campaign.playable.assign([FARM, WOLF, TOWN])
	campaign.rewards = {FARM: ["item_a", "item_b"]}
	campaign.begin(Campaign.fresh(1))
	return campaign


func _to_night(campaign: Campaign) -> void:
	campaign.advance_road(campaign.state.call_at + 1.0)
	campaign.enter_case()
	campaign.end_day()


func _rules() -> void:
	var campaign := _made()
	var heard: Array[int] = []
	campaign.call_heard.connect(func(_id: String, index: int) -> void: heard.append(index))
	_check(campaign.state.call_at >= 60.0 and campaign.state.call_at <= 120.0, "o primeiro chamado vem em 1 a 2 min")
	campaign.enter_case()
	_check(campaign.phase == Campaign.Phase.ROAD, "sem chamado não se entra em caso")
	campaign.advance_road(campaign.state.call_at + 1.0)
	_check(campaign.state.call_case == FARM, "a Fazenda é a primeira")
	campaign.advance_road(Campaign.REPEAT_SECONDS + 1.0)
	campaign.advance_road(1.0)
	_check(heard == [0, 1], "o rádio repete uma vez por intervalo: %s" % [heard])
	_check(CallBook.note(FARM, 1).size() == 3 and CallBook.note(FARM, 2).size() == 4 and CallBook.note(FARM, 9).size() == 5, "o bilhete cresce com as referências")
	_check(CallBook.note(FARM, 1, true)[0] == "Faz. Vale Frio, de novo" and CallBook.broadcast(FARM, 5, true).size() == 1 and CallBook.broadcast(WOLF, 0, true).is_empty(), "o caso perdido tem outro chamado")
	_check(CallBook.broadcast(FARM, 7) == CallBook.broadcast(FARM, 2), "a última referência se repete")
	campaign.enter_case()
	_check(campaign.phase == Campaign.Phase.DAY and campaign.active_case == FARM, "entrou de dia na Fazenda")
	campaign.set_found(0.6)
	campaign.set_found(0.3)
	_check(is_equal_approx(campaign.state.found, 0.6) and is_equal_approx(campaign.day_hour(), 14.1), "a luz do dia não volta")
	campaign.state.memories[FARM] = {"rota": 2}
	for expected in [1, 2, 3]:
		_check(campaign.night == expected, "noite %d" % expected)
		campaign.end_day()
		campaign.lose_night()
		if expected < 3:
			_check(campaign.failures() == expected, "perda da noite %d" % expected)
		campaign.leave_dawn()
		if expected < 3:
			_check(campaign.phase == Campaign.Phase.DAY and is_equal_approx(campaign.state.found, 0.6), "a investigação continua")
			_check(is_equal_approx(campaign.day_hour(), 9.0), "cada dia nasce de manhã")
			_check(campaign.state.memories.has(FARM), "o que ela aprendeu passa entre noites")
	_check(campaign.phase == Campaign.Phase.ROAD and campaign.state.lost == [FARM], "na terceira falha o caso se perde")
	_check(campaign.fallen(FARM) == ["norberto", "olivia", "teresa"], "cada noite perde quem o caso escreveu: %s" % [campaign.fallen(FARM)])
	_check(not campaign.state.memories.has(FARM), "caso encerrado limpa a memória da criatura")
	_check(campaign.state.call_at >= 180.0 and campaign.state.call_at <= 360.0, "intervalo de 3 a 6 min")
	for i in range(30):
		_check(campaign.pick_case() in [WOLF, TOWN], "o caso perdido espera a vez de outro")
	_to_night(campaign)
	campaign.win_night()
	var second := campaign.active_case
	campaign.leave_dawn()
	var seen := {}
	for i in range(60):
		seen[campaign.pick_case()] = true
	_check(seen.has(FARM) and not seen.has(second) and seen.size() == 2, "depois de outro caso, o perdido volta ao sorteio")
	campaign.state.solved.assign([WOLF, TOWN])
	campaign.state.resting_case = FARM
	_check(campaign.pick_case() == FARM, "se só resta o perdido, ele volta")
	campaign.advance_road(400.0)
	campaign.enter_case()
	_check(campaign.night == 1, "o caso perdido recomeça com 3 noites")
	campaign.end_day()
	campaign.lose_night()
	campaign.leave_dawn()
	_check(campaign.fallen(FARM).size() == 3 and campaign.state.fresh_loss.is_empty(), "quem já morreu não morre de novo, nem é notícia")
	campaign.end_day()
	campaign.win_night({"segredo": "guardado"})
	_check(State.from_dict(campaign.state.to_dict()).endings[FARM].segredo == "guardado" and campaign.fallen(FARM).size() == 3, "o mundo lembra o final e os mortos")
	_check(campaign.state.lost.is_empty() and "item_a" in campaign.unlocked_items, "vencer tira da lista e dá o item")
	campaign.leave_dawn()
	campaign.advance_road(5000.0)
	_check(campaign.state.call_case.is_empty(), "sem casos, o rádio fica em silêncio")
	campaign.free()


func _facts() -> void:
	var campaign := _made()
	campaign.set_fact("salva", true)
	_check(campaign.state.facts.is_empty(), "sem caso aberto nada se anota")
	_to_night(campaign)
	campaign.set_fact("salva", true)
	campaign.lose_night()
	campaign.leave_dawn()
	var back: RefCounted = campaign.State.from_dict(campaign.state.to_dict())
	_check(campaign.fact("salva") == true and back.facts == {"salva": true}, "o que mudou na noite vale no dia seguinte e no arquivo")
	campaign.end_day()
	campaign.win_night()
	campaign.leave_dawn()
	_check(campaign.fact("salva", false) == false, "com o caso encerrado, some")
	campaign.queue_free()


## A segunda voz entra no meio da fala de cima, com legenda própria, e as duas acabam.
func _under_voice() -> void:
	var radio := preload("res://scripts/campaign/radio_calls.gd").new()
	root.add_child(radio)
	radio.say("Alguém", "Curta.")
	radio._queue.back().under = {"line": "Por baixo.", "at": 0.5, "voice": ""}
	radio._process(0.01)
	_check(radio._under_text.text == "" and radio._left >= 2.5, "a de cima começa só e espera a outra")
	radio._process(0.6)
	_check(radio._under_text.text == "Por baixo." and radio._subtitle.text.contains("Curta."), "as duas legendas juntas")
	for i in range(60):
		radio._process(0.1)
	_check(not radio.speaking and radio._under_text.text.is_empty(), "as duas acabam")
	radio.queue_free()


func _supplies() -> void:
	var campaign := _made()
	campaign.supply_floor = {FARM: {"cartuchos": 2, "sal": 1}}
	campaign.advance_road(200.0)
	campaign.enter_case()
	campaign.set_supply("cartuchos", 5)
	campaign.end_day()
	campaign.set_supply("cartuchos", 0)
	campaign.lose_night()
	campaign.leave_dawn()
	campaign.end_day()
	_check(campaign.state.supplies.cartuchos == 2 and campaign.state.supplies.sal == 1, "o gasto não volta, com piso")
	campaign.free()


## A investigação de verdade da B3, sem mapa: provas, virada do dia, estoque e salvamento.
func _board() -> void:
	var campaign := _made()
	var built: Array[Node] = []
	var make := func() -> Node:
		var inv: Node = Investigation.new()
		for id: String in ["a", "b", "c", "d"]:
			inv.catalog[id] = {"side": "creature", "tool": "", "place": "", "title": id, "text": id}
		root.add_child(inv)
		inv.set_physics_process(false)
		var body := Hunter.new()
		root.add_child(body)
		inv.setup({1: body}, ["camera"])
		built.append_array([inv, body])
		return inv
	campaign.advance_road(200.0)
	campaign.enter_case()
	var inv: Node = make.call()
	var link := Link.new()
	root.add_child(link)
	link.attach(inv, campaign)
	campaign.collect = link.store
	inv.discover("a", 1)
	inv.discover("b", 1)
	_check(is_equal_approx(campaign.state.found, 0.5), "as provas do quadro movem a luz: %.2f" % campaign.state.found)
	inv.film[1] = 3
	inv.film_spare = 2
	campaign.end_day()
	_check(inv.night and inv.film[1] == 3, "a noite usa o que sobrou")
	campaign.lose_night()
	campaign.leave_dawn()
	_check(not inv.night and inv.film[1] == inv.FILM_PER_DAY and inv.film_spare == 2, "o dia repõe o filme do dia; a reserva gasta não volta")
	inv.plant("perda", {"side": "case", "tool": "", "place": "", "title": "p", "text": "p"}, {"kind": "mark", "at": Vector3.ZERO, "evidence": "perda"})
	inv.discover("perda", 1)
	_check(campaign.state.found > 0.5 and campaign.day_hour() > 9.0, "a prova da perda também move a luz")
	campaign.slot = 2
	campaign.save()
	campaign.slot = -1
	link.free()
	var back: Node = make.call()
	campaign.state = Save.read(2)
	link = Link.new()
	root.add_child(link)
	link.attach(back, campaign)
	_check(back.found.has("a") and back.found.has("perda") and back.film_spare == 2, "o quadro volta do arquivo")
	var second := Hunter.new()
	root.add_child(second)
	built.append(second)
	link.join(555, second)
	back.trunk.erase("camera")
	back.bags[555]["camera"] = {"x": 0, "y": 0, "r": 0}
	link.leave(555)
	_check(back.trunk.has("camera") and not back.bags.has(555) and not back.auto_hint, "quem sai deixa a mochila no porta-malas")
	_check(link.conclusions().has("creature"), "as respostas do quadro saem para a caçada")
	var pair: Dictionary = back.save_state()
	pair.bags[777] = {"camera": {"x": 0, "y": 0, "r": 0}}
	pair.trunk.erase("camera")
	pair.film[777] = 1
	var settled: Dictionary = Link.settle(pair, [1, 888], back)
	_check(settled.trunk.has("camera") and not settled.bags.has(777) and settled.film[888] == back.FILM_PER_DAY, "o que era do parceiro ausente volta ao porta-malas")
	Save.erase(2)
	link.free()
	for node in built:
		node.free()
	campaign.free()


func _saves() -> void:
	var state := Campaign.fresh(1, {"solved": [WOLF], "items": ["x"]})
	state.phase = Campaign.Phase.DAY
	state.active_case = FARM
	state.found = 0.4
	state.blobs = {"world": {"car": Vector3(1, 2, 3)}}
	_check(Save.write(0, state), "gravou")
	var back := Save.read(0)
	_check(back != null and back.to_dict() == state.to_dict(), "voltou igual")
	state.found = 0.8
	Save.write(0, state)
	var file := FileAccess.open(Save.path(0), FileAccess.READ_WRITE)
	file.seek(90)
	file.store_8(file.get_position() % 7 + 200)
	file.close()
	back = Save.read(0)
	_check(back != null and is_equal_approx(back.found, 0.4), "arquivo estragado cai na cópia anterior")
	Save.write(0, state)
	_check(is_equal_approx(Save.read(0).found, 0.8) and FileAccess.file_exists(Save.path(0) + ".bak"), "o estragado não apaga a cópia boa")
	DirAccess.remove_absolute(Save.path(0) + ".bak")
	var broken := FileAccess.open(Save.path(0), FileAccess.WRITE)
	broken.store_string("lixo")
	broken.close()
	_check(Save.read(0) == null and Save.occupied(0), "pasta ilegível aparece como ocupada")
	Save.erase(0)
	_check(not Save.occupied(0) and Save.latest() == -1, "apagou")
	var newer := state.to_dict()
	newer.version = State.VERSION + 1
	_check(State.from_dict(newer) == null, "versão futura é recusada")
	for bad: Dictionary in [{"phase": 9}, {"night": 4}, {"solved": [3]}, {"found": "x"}, {"active_case": ""}]:
		var data := state.to_dict()
		data.merge(bad, true)
		_check(State.from_dict(data) == null, "dado inválido aceito: %s" % [bad])
	Save.record_win(FARM, ["item_a"] as Array[String])
	Save.record_win(FARM, ["item_a", "item_b"] as Array[String])
	_check(Save.partner_record() == {"solved": [FARM], "items": ["item_a", "item_b"]}, "registro do parceiro")


func _light() -> void:
	var cycle := DayCycle.new()
	root.add_child(cycle)
	var brightness := func(hour: float) -> float:
		cycle.hour = hour
		return cycle.environment.ambient_light_energy
	_check(brightness.call(13.0) > brightness.call(17.5) and brightness.call(17.5) > brightness.call(18.5) and brightness.call(18.5) > brightness.call(22.0), "a luz cai do meio do dia à noite")
	_check(brightness.call(28.5) < brightness.call(30.5) and is_equal_approx(cycle.hour, 6.5), "a madrugada clareia até o amanhecer")
	cycle.lost_nights = 0
	var clear := cycle.environment.fog_depth_end
	cycle.lost_nights = 2
	_check(cycle.environment.fog_depth_end < clear, "noite perdida fecha a névoa da manhã")
	cycle.hour = 22.0
	cycle.mist = 1.0
	_check(is_equal_approx(cycle.environment.fog_depth_end, NightMist.SIGHT), "a névoa que devolve deixa ver 2 m")
	cycle.free()


## Anda reto para fora, a pé e de carro, em várias direções: sempre se volta ao local.
func _mist() -> void:
	for speed: float in [4.2, 17.0]:
		for i in range(8):
			var mist := NightMist.new()
			mist.close(Vector3(-130, 0, 0), 32.0)
			var at := mist.center
			var heading := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0 + 0.1)
			var deepest := 0.0
			var returned := false
			for step in range(3000):
				heading = heading.rotated(Vector3.UP, mist.turn(1, at, heading))
				at = mist.hold_in(at + heading * speed / 60.0)
				deepest = maxf(deepest, mist.density(at))
				if deepest >= 1.0 and mist.density(at) == 0.0:
					returned = true
					break
			_check(returned, "a névoa não devolveu (direção %d, %.1f m/s)" % [i, speed])
	var mist := NightMist.new()
	mist.close(Vector3.ZERO, 32.0)
	var far := Vector3(6000, 0, 0)
	mist.rooms = [{"center": far, "radius": 40.0}]
	_check(mist.density(far) == 0.0 and mist.turn(9, far, Vector3.RIGHT) == 0.0 and mist.hold_in(far) == far, "num interior longe do mapa não há névoa")
	_check(mist.density(far + Vector3(60, 0, 0)) == 1.0, "fora dele há")
	var open := NightMist.new()
	_check(open.density(Vector3(999, 0, 0)) == 0.0 and open.hold_in(Vector3(999, 0, 0)).x == 999.0, "fora da caçada não há névoa")


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _until(condition: Callable, what: String, frames := 1500) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await physics_frame
	return _check(false, what)


## O jogo de verdade: cria, dirige, investiga, perde, sai, retoma e vence.
func _cycle() -> void:
	game = MainScene.instantiate() as Main
	game.test_ground = true
	game.cinematics = false
	root.add_child(game)
	await _frames(3)
	game._create_campaign(1, 1, false)
	var run := game.run
	_check(run != null and not game.lobby.visible and Save.occupied(1), "a campanha abriu e foi gravada")
	run.campaign.advance_road(200.0 / run.campaign.road_pace)
	_check(run.radio.speaking, "o rádio fala o chamado")
	_check(run.offered() == "", "longe do lugar não se começa")
	var world: Node = run.world
	world.local_person().position = world.VILLAGE.center
	_check(run.offered() == "enter_case", "o caso também começa na vila")
	run.campaign.state.phase = Campaign.Phase.DAY
	run.campaign.state.active_case = FARM
	world.local_person().set_meta(&"seat", 0)
	_check(run.offered() == "", "na vila não se encerra o dia")
	run.radio.clear()
	run.campaign.state.quiet = Campaign.STUCK_SECONDS
	run.campaign.advance_day(0.0)
	_check(run.campaign.state.nudges == 0, "longe do carro ninguém ouve o rádio")
	run.use_radios([world.local_person().global_position + Vector3(5, 0, 0)] as Array[Vector3])
	run.campaign.advance_day(0.0)
	_check(run.campaign.state.nudges == 1, "o rádio do caso também serve")
	run.use_radios([] as Array[Vector3])
	run.radio.clear()
	run.campaign.state.nudges = 0
	run.campaign.state.quiet = Campaign.STUCK_SECONDS
	world.local_person().position = world.car.position
	run.campaign.advance_day(0.0)
	_check(run.campaign.state.nudges == 1 and run.campaign.state.quiet == 0.0, "perto do carro o rádio ajuda e o tempo recomeça")
	var tips := [{"place": "venda", "line": "a"}, {"place": "igreja", "line": "b"}]
	_check(run.Sheets.nudge(tips, ["venda"]) == "b" and run.Sheets.nudge(tips, ["venda", "igreja"]) == "", "só cita lugar não visitado")
	world.local_person().set_meta(&"seat", -1)
	run.campaign.state.phase = Campaign.Phase.ROAD
	run.campaign.state.active_case = ""
	world._sit(true)
	_check(world.is_seated(1), "sentou ao volante")
	world.car.rotation.y = PI / 2.0
	for i in range(900):
		world.step(1.0 / 60.0, Vector2(0, -1))
		if world.car.position.x < -115.0:
			break
	await _frames(1)
	_check(run.offered() == "enter_case", "chegando, dá para começar")
	run.campaign.request_hold("enter_case", true)
	if not await _until(func() -> bool: return run.scene != null and run.scene.kind == "arrival", "a chegada não tocou"):
		return
	run._on_skip()
	_check(run.scene == null and is_equal_approx(run.cycle.hour, 9.0), "pulou para a manhã")
	world._sit(false)
	for i in [0, 1]:
		world.local_person().global_position = world._sites[FARM].clues[i].global_position
		world.use()
	_check(is_equal_approx(run.campaign.state.found, 0.4), "duas provas de cinco")
	_check(is_equal_approx(Save.read(1).found, 0.4), "as provas do dia ficam salvas")
	world.local_person().position = world.car.position + Vector3(2, 0, 0)
	_check(run.offered() == "", "fora do carro não se encerra o dia")
	world._sit(true)
	run.campaign.request_hold("end_day", true)
	if not await _until(func() -> bool: return run.scene != null and run.scene.kind == "dusk", "o anoitecer não tocou"):
		return
	run._on_skip()
	_check(run.cycle.is_dark() and run.mist.active, "é noite e a névoa fechou")
	await process_frame
	await process_frame
	_check(run.cycle.is_dark(), "pular o anoitecer não pode devolver o dia")
	_check(Save.read(1).phase == Campaign.Phase.NIGHT, "gravou no anoitecer")
	world.local_person().position = world._creature.position + Vector3(1, 0, 0)
	world._creature_rest = 0.0
	if not await _until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN, "cair não perdeu a noite"):
		return
	run._on_skip()
	_check(run.campaign.phase == Campaign.Phase.DAY and run.campaign.night == 2, "segundo dia")
	_check(run.radio.speaking and String(run.radio._queue[0].line).contains("Norberto"), "de manhã a Cida conta quem se foi")
	_check(not world._sites[FARM].folk[0].visible and world._sites[FARM].graves[0].visible, "alguém se perdeu")
	_check(world._sites[FARM].clues[5].visible and not world._sites[FARM].clues[6].visible, "a perda deixou uma prova nova")
	run.campaign.end_day()
	run._on_skip()
	game._leave_campaign()
	await _frames(3)
	_check(game.run == null and game.lobby.visible, "voltou ao menu")
	game._continue_campaign()
	await _frames(2)
	run = game.run
	_check(run.campaign.phase == Campaign.Phase.NIGHT and run.campaign.night == 2 and run.scene == null, "retoma ao anoitecer da mesma noite")
	run.world._sit(true)
	run.world.local_person().position = run.world.car.position
	run.campaign.request_hold("retreat", true)
	if not await _until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN, "recuar não encerrou a noite"):
		return
	run._on_skip()
	_check(run.campaign.night == 3, "recuar gasta a noite")
	run.campaign.end_day()
	run._on_skip()
	run.campaign.win_night()
	run._on_skip()
	_check(run.cycle.victory and run.campaign.phase == Campaign.Phase.DAWN, "o sol âmbar fica enquanto a dupla está no local")
	run.world.local_person().position = Vector3.ZERO
	if not await _until(func() -> bool: return run.campaign.phase == Campaign.Phase.ROAD, "sair do local não voltou à estrada"):
		return
	_check(run.campaign.state.solved == [FARM] and "sal_de_norberto" in run.campaign.unlocked_items, "caso vencido e item liberado")
	game._leave_campaign()
	await _frames(2)


## O diretor de verdade da B4, quando estiver na árvore: noite, memória, recuo e vitória.
func _hunt() -> void:
	const DIRECTOR := "res://scripts/ai/hunt_director.gd"
	if not ResourceLoader.exists(DIRECTOR):
		print("caçada da B4 fora da árvore: ligação não testada")
		return
	game._create_campaign(2, 0, false)
	var run := game.run
	run.campaign.advance_road(200.0)
	run.campaign.enter_case()
	run._on_skip()
	var director: RefCounted = load(DIRECTOR).new()
	director.setup(load("res://scripts/ai/profiles/ghost.gd").new(), load("res://scripts/ai/stage_props.gd").new(), 7)
	run.use_hunt(director)
	_check(director.over, "de dia a caçada não corre")
	run.campaign.end_day()
	_check(director.truce and not director.over, "na cena do anoitecer ela não fere")
	run._on_skip()
	await _frames(2)
	_check(not director.truce, "passada a cena, a caçada vale")
	director.habits.note(&"hide", 3, 5.0)
	run.world.local_person().position = run.world.car.position
	run.world._sit(true)
	run.campaign.request_hold("retreat", true)
	await _frames(20)
	_check(director.truce, "trancando o carro, ela só ronda")
	if not await _until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN, "o recuo não encerrou a noite"):
		return
	_check(director.over and Save.read(2).memories[FARM].habits.size() > 0, "recuar também guarda o que ela aprendeu")
	run._on_skip()
	var again: RefCounted = load(DIRECTOR).new()
	again.setup(load("res://scripts/ai/profiles/ghost.gd").new(), load("res://scripts/ai/stage_props.gd").new(), 8)
	run.use_hunt(again)
	_check(again.habits.times(&"hide", 3) > 0.0, "a noite seguinte lembra")
	run.campaign.end_day()
	run._on_skip()
	run.hunt.ending = func() -> Dictionary: return {"quem": "teresa"}
	again.banished.emit()
	_check(run.campaign.state.dawn == "victory" and run.campaign.state.endings[FARM].quem == "teresa", "banir vence a noite")
	game._leave_campaign()
	await _frames(2)
	Save.erase(2)


## A partida: no solo só um entra, em dupla os dois; pular cai direto na campanha.
func _departure() -> void:
	for alone: bool in [true, false]:
		game.lobby.depart_campaign(1 if alone else 0, alone, false)
		var stage: Control = game.lobby._backdrop
		var other: Node3D = stage._outdoors[1].holder if stage._outdoors.size() == 2 else null
		var before := 0.0
		for i in range(1200):
			if game.lobby.departure == null or game.lobby.departure._ended:
				break
			before = game.lobby.departure.elapsed
			await process_frame
		_check(before > (9.0 if alone else 16.0), "a partida acabou cedo: %.1f s" % before)
		if other != null:
			_check(other.visible == alone, "quem fica no solo continua à vista; em dupla, entra")
			if alone:
				_check(other.global_position.distance_to(stage._car.global_position) > 20.0, "quem fica devia ficar para trás")
		game.lobby.cancel_departure()
		await process_frame
	game.cinematics = true
	game._create_campaign(2, 1, false)
	_check(game.run == null and game.lobby.departure != null, "campanha nova começa pela partida")
	game._on_departure_skip()
	await _frames(2)
	_check(game.run != null and game.run.campaign.state.hunter == 1, "pular a partida abre a campanha")
	game._leave_campaign()
	await _frames(2)
	game.cinematics = false


func _folders() -> void:
	var list := game._folders()
	_check(list[0].is_empty() and list[1].solved == ["Fazenda Vale Frio"] and list[1].where == "Na estrada", "resumo da pasta: %s" % [list])
	game._create_campaign(1, 0, false)
	_check(game.run == null, "não se cria por cima de uma pasta ocupada")
	game._open_folders()
	_check(game.lobby.folders.visible and not game.lobby.board.visible, "as pastas aparecem no mapa")
	game.lobby.folders.erased.emit(1)
	_check(not Save.occupied(1), "apagar limpa a pasta")
	game._create_campaign(0, 0, true)
	_check(game.run.campaign.state.solved == [FARM] and game.run.campaign.unlocked_items == ["item_a", "item_b"], "os casos do parceiro entram")
	game._leave_campaign()
