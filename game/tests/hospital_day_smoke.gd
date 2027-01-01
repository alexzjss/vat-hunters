## O dia do Hospital São Lázaro pelo jogo de verdade: do chamado ao anoitecer, com passarela,
## porta, escadas, conversas, partida de estátua, canos, ferramentas, represa e quadro.
## --parte=A (chegada, conversas, jogo) ou B (canos, subsolo, represa, quadro); sem isso, tudo.
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/hospital_day_smoke.gd
##   dupla: ... -- --host   e, em outro processo (sem --fixed-fps),   ... -- --join
extends SceneTree

const Launcher := preload("res://scripts/cases/hospital/ward_launcher.gd")
const Case := preload("res://scripts/cases/hospital/ward_case.gd")
const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Texts := preload("res://scripts/cases/hospital/ward_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")

var launcher: Launcher
var case: Case
var map: Map
var world: Node3D
var me := 1
var failures := 0
var role := "solo"
## --seed=N repete um sorteio.
var dice := 0
var part := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 170000:
		print("HOSPITAL_DAY TEMPO ESGOTADO (%s)" % role)
		quit(2)
	return false


func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FALHA ") + what)
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func until(test: Callable, frames := 600) -> bool:
	for i in range(frames):
		if test.call():
			return true
		await physics_frame
	return false


func stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.global_position = at
	hunter.velocity = Vector3.ZERO
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()
	await steps(3 if role == "solo" else 14)


## De perto, por qualquer lado de onde se veja; anda até lá, olha e aperta [E].
func examine(id: String, reach := 1.5) -> void:
	var at: Vector3 = case.inv.spot(id)
	for i in range(8):
		var from := at + Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0)) * reach
		from.y = _floor(from, at.y)
		await stand(from, at)
		if case.target().get("id", "") == id:
			break
	var now := case.target()
	if now.get("id", "") != id:
		check("mira em %s (achou %s)" % [id, now], false)
		return
	case._interact()
	var proof: String = case.inv.points[id].get("evidence", "")
	check("examinar " + id, await until(func() -> bool: return proof.is_empty() or case.inv.found.has(proof), 60))
	case.hud.close_document()
	await steps(2)


## O piso logo abaixo do ponto, seja casa, neve ou mina.
func _floor(from: Vector3, near: float) -> float:
	var space: PhysicsDirectSpaceState3D = case.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, near + 1.1, from.z), Vector3(from.x, near - 4.0, from.z), 1)
	var hit := space.intersect_ray(ray)
	return (hit.position.y if not hit.is_empty() else near) + 0.03


func hold(item: String) -> void:
	if case.item_in_hand() != item:
		case._select_kit(case.Backpack.info(item).slot)
	await steps(2)
	if case.item_in_hand() != item:
		check(item + " na mão", false)


func pack(items: Array) -> void:
	var trunk: Transform3D = case.trunk_transform()
	var at := trunk.origin + trunk.basis.z * 1.35
	at.y = world.World.height_at(at.x, at.z) + 0.05
	await stand(at, trunk.origin)
	for item: String in items:
		var place: Dictionary = case.Backpack.find_place(case.inv.bags[me], item)
		case.inv.request(&"put", {"item": item, "x": place.get("x", 0), "y": place.get("y", 0), "r": place.get("r", 0)})
		check("mochila: " + item, await until(func() -> bool: return case.inv.has_item(me, item), 60))


func measure(id: String, from: Vector3, proof := "") -> void:
	await hold("thermometer")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	check("termômetro: " + id, await until(func() -> bool: return case.inv.found.has(proof if not proof.is_empty() else id), 200))
	case._set_aiming(false)


func shoot(id: String, from: Vector3) -> void:
	# Entre dois usos de ferramenta há um intervalo mínimo.
	await steps(20)
	await hold("camera")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	case._use_tool("camera")
	var origin: Vector3 = case.inv.eye(me)
	check("câmera: %s (enquadra %s, livre %s, covil %s, filme %d)" % [id, case.inv.camera.framed(origin, case.inv.aim(me)), case._clear_line(origin, case.inv.spot(id)), case.lair, case.inv.film[me]],
		await until(func() -> bool: return case.inv.found.has(id), 90))
	case._set_aiming(false)
	await steps(20)


func tape(id: String, from: Vector3) -> void:
	await hold("recorder")
	await stand(from, from + Vector3(0, 1.65, -3))
	case.inv.request(&"use", {"item": "recorder", "mode": "record"})
	await steps(5)
	await until(func() -> bool: return case.inv.recorder.left <= 0.0, 1100)
	await steps(20)
	case.inv.request(&"use", {"item": "recorder", "mode": "play"})
	check("gravador: " + id, await until(func() -> bool: return case.inv.found.has(id), 90))
	await steps(20)


func talk(who: String, asks: Array, shows: Array = []) -> void:
	var person: Node3D = map.people[who]
	var ahead: Vector3 = person.global_position - person.global_basis.z * 1.5
	ahead.y = person.global_position.y + 0.05
	await stand(ahead, case.inv.talk.at(who))
	if case.target().get("id", "") != who:
		check("mira em %s (achou %s)" % [who, case.target()], false)
		return
	case._interact()
	if not await until(func() -> bool: return case._talking == who, 60):
		check("conversa com " + who, false)
		return
	for entry: Array in [[asks, "ask"], [shows, "show"], [asks, "ask"]]:
		for id: String in entry[0]:
			case.inv.request(&"talk", {"do": entry[1], "resident": who, "topic": id, "evidence": id})
			await steps(2)
	case.inv.request(&"talk", {"do": "end", "resident": who})
	await until(func() -> bool: return case._talking == "", 60)


func _run() -> void:
	launcher = Launcher.new()
	launcher.name = "Hospital"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			dice = int(argument.get_slice("=", 1))
		if argument.begins_with("--parte="):
			part = argument.get_slice("=", 1)
	root.add_child(launcher)
	check("o mundo abriu", await until(func() -> bool: return launcher.run != null, 6000))
	print("abriu em %.1f s" % (Time.get_ticks_msec() / 1000.0))
	if launcher.run == null:
		quit(1)
		return
	world = launcher.world
	map = world.guest_of(Launcher.Guest.HOSPITAL).ward
	print("o hospital montou em %.1f s" % (map.built_in / 1000.0))
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		await _host()
	print("HOSPITAL_DAY ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _host() -> void:
	var run = launcher.run
	await steps(5)
	_two_ways()
	if role == "host":
		check("parceiro no mundo", await until(func() -> bool: return world.hunters.size() == 2 and run.campaign.peers.size() == 2, 3000))
		await steps(60)
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(5.0)
	await steps(3)
	check("chamado do hospital", run.campaign.state.call_case == Launcher.Guest.HOSPITAL)
	world.send_back(Launcher.Guest.HOSPITAL)
	await steps(2 if role == "solo" else 40)
	world.gather()
	await steps(20 if role == "solo" else 90)
	if dice > 0:
		run.campaign._rng.seed = dice
	check("a passarela oferece começar", run.offered() == "enter_case")
	run.campaign.enter_case()
	await steps(3)
	run._finish_scene()
	await steps(10)
	case = world.case
	check("caso aberto de dia", case != null and case.bench != null)
	print("sorteio: covil %s, susto %s" % [case.lair, case._scare])
	if case == null:
		return
	check("Prates fechado, Dalva aberta", case.inv.talk.moods.get("prates", 0) == 2 and case.inv.talk.moods.get("dalva", 0) == 0)
	if role == "host":
		await steps(240)
		await _short()
	else:
		await _arrive()
		if part != "B":
			await _shelter()
			await _statue()
		if part != "A":
			await _pipes()
			await _below()
			await _dam()
	await _finish()


## Nenhuma resposta depende de uma prova só, nem de um só lugar ou método.
func _two_ways() -> void:
	for key: String in Case.ANSWERS:
		var card: String = Case.ANSWERS[key] if key != "lair" else "lair"
		var ways := {}
		for id: String in Texts.CATALOG:
			if card in Texts.CATALOG[id].cards:
				ways[[Texts.CATALOG[id].place, Texts.CATALOG[id].tool]] = true
		check("dois caminhos para " + key, ways.size() >= 2)



## Anda pela mesma física do caçador, de ponto em ponto. Sem janela os comandos não valem.
func walk(points: Array, speed := 3.6) -> bool:
	var hunter: CharacterBody3D = case.local_hunter
	for point: Vector3 in points:
		var there: bool = await until(func() -> bool:
			var to := (point - hunter.global_position) * Vector3(1, 0, 1)
			if to.length() < 0.35:
				return true
			var way := to.normalized() * speed
			hunter.velocity = Vector3(way.x, hunter.velocity.y - 0.28, way.z)
			hunter.move_and_slide()
			return false, 1200)
		if not there:
			print("  parou em ", hunter.global_position, " indo a ", point, " (", map.room_at(hunter.global_position), ")")
			return false
	return true


func _arrive() -> void:
	await pack(["camera", "recorder", "thermometer", "emf"])
	# A cova: o EMF parado em cima, sem mexer.
	await hold("emf")
	var grave: Vector3 = map.grave_at()
	await stand(Vector3(grave.x - 0.2, _floor(grave, grave.y), grave.z + 0.9), grave)
	check("a cova está muda", await until(func() -> bool: return case.inv.found.has("grave"), 200) and case.emf_level <= 1)
	var walk_way := []
	for p: Vector2 in Map.WALK:
		walk_way.append(Vector3(p.x, 0, p.y))
	await stand(Vector3(897, world.World.height_at(897, -624) + 0.1, -624), Vector3(940, 42, -628))
	check("da beira à porta pela passarela", await walk(walk_way))
	check("sem cair na água (%.2f)" % case.local_hunter.global_position.y, case.local_hunter.global_position.y > 40.9)
	await cross("in")
	check("entrou na recepção", map.room_at(case.local_hunter.global_position) == "lobby")


func cross(way: String) -> void:
	if way == "in":
		await stand(Map.DOOR_OUT, Vector3(979, 42.3, -643.7))
	else:
		await stand(map.inn(1, 29.0, 0.05, 1.7), map.inn(1, 29.0, 1.3, 0.35))
	check("porta ao alcance: " + way, case.target() == {"do": "door", "id": way})
	case._interact()
	await until(func() -> bool: return (map.level_at(case.local_hunter.global_position) >= 0) == (way == "in"), 90)
	await steps(70)


func _shelter() -> void:
	# A pé, da recepção ao andar de cima, pela escada do fundo.
	var up := await walk([map.inn(1, 29.0, 0, 10.0), map.inn(1, 26.6, 0, 11.9), map.inn(1, 26.6, 0, 18.6), map.inn(1, 31.4, 0, 18.6), map.inn(2, 31.4, 0, 12.2), map.inn(2, 29.0, 0, 10.0)])
	check("escada até o abrigo (andar %d)" % map.level_at(case.local_hunter.global_position), up and map.level_at(case.local_hunter.global_position) == 2)
	await examine("list", 1.2)
	await talk("dalva", ["couto", "shelter", "hospital", "children", "osorio", "miguel"])
	check("Dalva contou a versão dela", case.inv.found.has("dalva_couto") and case.inv.found.has("dalva_miguel"))
	await talk("ivone", ["couto", "last_night"])
	check("desconfiada, Ivone não entrega a frase", not case.inv.found.has("ivone_last_night"))
	await examine("old_photo", 1.3)
	await talk("amadeu", ["boat", "truth"], ["old_photo"])
	check("Amadeu contou do braço", case.inv.found.has("amadeu_truth"))
	check("ele oferece ajuda", "help" in case.inv.talk.topics("amadeu"))
	await talk("rubens", ["warning", "couto", "that_night"])
	check("Rubens falou do rádio", case.inv.found.has("rubens_that_night"))
	await talk("neide", ["haunting", "boy", "light_man", "promise"], ["drawing"] if case.inv.found.has("drawing") else [])
	check("Neide falou do moço da luz", case.inv.found.has("neide_light_man"))
	await examine("drawing", 1.4)
	await examine("salt_line", 1.4)
	await examine("prints", 1.4)
	await tape("tape_ward", map.inn(2, 7.2, 0.05, 9.4))
	await tape("tape_bath", map.inn(2, 20.0, 0.05, 4.6))
	for id: String in ["cage", "domino", "album", "wheelchair"]:
		await examine(id, 1.3)


## Duas partidas com Lia: na primeira, mexer-se com ela olhando volta tudo.
func _statue() -> void:
	await talk("lia", ["friend", "man", "how", "dalva"])
	check("Lia contou da gente grande", case.inv.found.has("lia_dalva"))
	var lia: Node3D = map.people.lia
	await stand(lia.global_position - lia.global_basis.z * 1.5, case.inv.talk.at("lia"))
	case._interact()
	await until(func() -> bool: return case._talking == "lia", 60)
	frighten("voice")
	case.inv.request(&"talk", {"do": "ask", "resident": "lia", "topic": "play"})
	check("a partida começou", await until(func() -> bool: return case.game.running(), 90))
	var start_x: float = map.inn(2, 20.0, 0, 0).x
	check("todos na linha", await until(func() -> bool: return case.local_hunter.global_position.x > start_x, 120))
	var goal := map.inn(2, 4.4, 0, 10.6)
	await until(func() -> bool: return case.game.step == case.game.Step.LOOK, 600)
	# Um passo depois de ela virar, e só.
	await steps(45)
	for i in range(24):
		case.local_hunter.velocity = Vector3(-3.6, 0, 0)
		case.local_hunter.move_and_slide()
		await physics_frame
	check("quem se mexe volta", await until(func() -> bool: return case.local_hunter.global_position.x > start_x, 200))
	check("ganhou a primeira", await _play(goal, 1))
	check("susto: uma voz a mais", case._scare_done)
	check("ela ensina", await until(func() -> bool: return case.game.step == case.game.Step.LESSON, 60))
	check("e joga do jeito dele", await until(func() -> bool: return case.game.round_number == 2 and case.game.step == case.game.Step.COUNT, 2400))
	await until(func() -> bool: return case.local_hunter.global_position.x > start_x, 120)
	check("volta à linha", case.local_hunter.global_position.x > start_x)
	check("ganhou a segunda", await _play(goal, 2) and case.game.played)


## Anda só enquanto ela conta.
func _play(goal: Vector3, number: int) -> bool:
	var hunter: CharacterBody3D = case.local_hunter
	return await until(func() -> bool:
		if not case.game.running() or case.game.round_number != number or case.game.step == case.game.Step.LESSON:
			return true
		if case.game.step == case.game.Step.COUNT and case.game.left > 0.15:
			var way := ((goal - hunter.global_position) * Vector3(1, 0, 1)).normalized() * 3.2
			hunter.velocity = Vector3(way.x, 0, way.z)
			hunter.move_and_slide()
		return false, 6000)


## Troca o susto sorteado do dia por este.
func frighten(what: String) -> void:
	case._scare = what
	case._scare_done = false


func _pipes() -> void:
	frighten("answer")
	for id: String in Map.LAIRS:
		var at: Vector3 = map.pipe_at(id, 1)
		var from := at + Vector3(0, 0, -1.2 if Map.PIPES[id].y > 10.0 else 1.2)
		from.y = map.inn(1, 0, 0.05, 0).y
		await hold("emf")
		case._select_kit(0)
		await stand(from, at)
		check("cano ao alcance: " + id, case.target().get("do", "") == "knock")
		case._interact()
		await steps(420)
		check("só o do quarto soa abafado: " + id, case.inv.found.has("pipe") == (Map.LAIRS.find(id) >= Map.LAIRS.find(case.lair)))
	check("susto: o cano responde", case._scare_done)
	frighten("fingers")
	await examine("drain_20_look", 1.2)
	check("susto: dedos no ralo", await until(func() -> bool: return map.fingers.visible, 30))
	check("e se recolhem", await until(func() -> bool: return not map.fingers.visible, 300))
	var warm: Vector3 = map.pipe_at(case.lair, 1)
	await measure("heat_%s_1" % case.lair, Vector3(warm.x, map.inn(1, 0, 0.05, 0).y, warm.z + (-1.6 if Map.PIPES[case.lair].y > 10.0 else 1.6)), "warm_pipe")
	var drain: Vector2 = Map.DRAINS[case.lair]
	await hold("emf")
	await stand(map.inn(1, drain.x + 0.9, 0.05, drain.y), map.inn(1, drain.x, 0.1, drain.y))
	check("o ralo tem carga", await until(func() -> bool: return case.inv.found.has("drains"), 200))
	await tape("tape_room", map.inn(1, drain.x + 0.9, 0.05, drain.y))
	await examine("surgery", 1.2)
	await examine("notices", 1.6)
	await examine("kit", 1.3)
	check("o kit foi para a mochila", case.inv.has_item(me, "samples"))
	await examine("load_log", 1.2)
	await examine("clock", 1.8)
	await talk("prates", ["load", "what"], ["load_log"])
	check("Prates contou da corrente", case.inv.found.has("prates_load") and case.inv.found.has("prates_what"))
	check("e oferece o telefone", "help" in case.inv.talk.topics("prates"))


func _below() -> void:
	await stand(map.inn(1, 29.0, 0.05, 10.0), map.inn(1, 31.0, 1.0, 14.0))
	var down := await walk([map.inn(1, 31.4, 0, 12.0), map.inn(0, 31.4, 0, 18.6), map.inn(0, 26.6, 0, 18.6), map.inn(0, 26.6, 0, 12.2), map.inn(0, 29.6, 0, 10.4)])
	check("escada até o subsolo (andar %d)" % map.level_at(case.local_hunter.global_position), down and map.level_at(case.local_hunter.global_position) == 0)
	check("água na cintura, passo pesado", case.local_hunter.water_drag < 0.6)
	check("a grade segura", not await _slip(map.inn(0, 21.0, 0, 10.0)))
	await examine("plate", 1.2)
	await examine("bulbs", 1.2)
	var body := map.inn(0, Map.COUTO.x, 0.0, Map.COUTO.y)
	await shoot("anchor", body + Vector3(-0.4, 0.05, -1.7))
	await tape("tape_stairs", body + Vector3(-1.2, 0.05, -1.2))
	case._select_kit(0)
	await stand(body + Vector3(-0.1, 0.05, -1.4), body + Vector3(0, 1.3, -0.1))
	check("Couto ao alcance", case.target().get("do", "") == "body")
	case.act("body", "couto")
	for piece: String in case.inv.bodies.couto.parts:
		case.inv.request(&"exam", {"part": piece})
		await steps(3)
	case.bench.close()
	check("exame inteiro", ["corpse", "finger", "knot", "burnt", "request"].all(func(id: String) -> bool: return case.inv.found.has(id)))
	frighten("couto")
	await stand(body + Vector3(-0.4, 0.05, -1.3), body + Vector3(0, 1.2, 0))
	check("ninguém o vê mexer", map.couto.get_meta(&"rig").who == "couto")
	await stand(body + Vector3(-0.4, 0.05, -1.3), body + Vector3(-0.4, 1.6, -8))
	check("susto: o morto troca de pose", await until(func() -> bool: return map.couto.get_meta(&"rig").who == "couto_moved", 30))
	await hold("samples")
	for reagent: String in ["salt", "battery"]:
		await stand(body + Vector3(-0.4, 0.05, -1.3), case.inv.spot("shred"))
		check("fiapo ao alcance", case.target().get("do", "") == "collect")
		case.act("collect", "shred")
		await until(func() -> bool: return case.inv.samples.holding.has(me), 60)
		await steps(20)
		case.inv.request(&"use", {"item": "samples", "mode": reagent})
		await steps(20)
		check("só a pilha mexe com ele: " + reagent, case.inv.found.has("shred") == (reagent == "battery"))
	await stand(map.inn(2, 45.0, 0.05, 14.0), map.inn(2, 37.4, 1.5, 15.0))
	await talk("ivone", ["last_night", "alarm"], ["corpse", "request"])
	check("Ivone repetiu a frase e deu o despertador", case.inv.found.has("ivone_last_night") and "help" in case.inv.talk.topics("ivone"))
	await talk("dalva", ["favor", "song"], ["request", "tape_room"])
	check("Dalva pediu o favor", case.inv.found.has("dalva_favor"))


## Tenta passar por onde não se passa.
func _slip(to: Vector3) -> bool:
	await stand(map.inn(0, 26.0, 0.05, 10.0), to)
	var hunter: CharacterBody3D = case.local_hunter
	for i in range(150):
		hunter.velocity = Vector3(-3.6, 0, 0)
		hunter.move_and_slide()
		await physics_frame
	return hunter.global_position.x < map.inn(0, 24.0, 0, 0).x


func _dam() -> void:
	await cross("out")
	var wheel: Vector3 = case.wheel_at()
	var base: Transform3D = world.mark("represa_volante")
	await stand(base * Vector3(0.2, 0.1, 1.2), wheel)
	check("volante ao alcance", case.target().get("do", "") == "wheel")
	case._interact()
	check("sozinho leva 8 s", is_equal_approx(case._hold.get("need", 0.0), Case.WHEEL_ALONE))
	check("comporta fechada", await until(func() -> bool: return case.sluice_shut(), 700))
	await examine("gate_book", 1.0)
	check("a represa foi visitada", case.inv.visited.has("represa"))


## Em dupla, só o que depende da rede: um dentro e o outro fora, cano, corpo e volante.
func _short() -> void:
	await cross("in")
	check("dentro, o parceiro continua fora", map.level_at(_other().global_position) < 0)
	await talk("dalva", ["couto"])
	check("o parceiro acha a cova", await until(func() -> bool: return case.inv.found.has("grave"), 1500))
	check("o parceiro entrou", await until(func() -> bool: return map.level_at(_other().global_position) >= 0, 1500))
	check("a dupla não encerra o dia lá dentro", launcher.run.offered() == "")
	var at: Vector3 = map.pipe_at(case.lair, 2)
	await stand(Vector3(at.x, map.inn(2, 0, 0.05, 0).y, at.z + (-1.2 if Map.PIPES[case.lair].y > 10.0 else 1.2)), at)
	case._interact()
	check("o eco vale para os dois", await until(func() -> bool: return case.inv.found.has("pipe"), 600))
	check("o parceiro examinou Couto", await until(func() -> bool: return case.inv.found.has("corpse"), 1500))
	await cross("out")
	var base: Transform3D = world.mark("represa_volante")
	await stand(base * Vector3(0.6, 0.1, 1.2), case.wheel_at())
	check("o parceiro chegou ao volante", await until(func() -> bool: return _other().global_position.distance_to(case.wheel_at()) < Case.WHEEL_REACH, 1500))
	case._interact()
	check("a dois leva 4 s", is_equal_approx(case._hold.get("need", 0.0), Case.WHEEL_TOGETHER))
	check("comporta fechada", await until(func() -> bool: return case.sluice_shut(), 600))


func _other() -> Node3D:
	for id: int in case.hunters:
		if id != me:
			return case.hunters[id]
	return null


func _guest() -> void:
	check("caso aberto no parceiro", await until(func() -> bool: return world.case != null and world.case.bench != null, 6000))
	case = world.case
	if case == null:
		return
	await steps(120)
	check("fala de Dalva chegou", await until(func() -> bool: return case.inv.found.has("dalva_couto"), 2400))
	await pack(["emf"])
	await hold("emf")
	var grave: Vector3 = map.grave_at()
	await stand(Vector3(grave.x - 0.2, _floor(grave, grave.y), grave.z + 0.9), grave)
	check("a cova está muda", await until(func() -> bool: return case.inv.found.has("grave"), 300))
	case._select_kit(0)
	await cross("in")
	check("entrou", map.room_at(case.local_hunter.global_position) == "lobby")
	check("ouviu o cano do anfitrião", await until(func() -> bool: return case.inv.found.has("pipe"), 1500))
	var body := map.inn(0, Map.COUTO.x, 0.0, Map.COUTO.y)
	await stand(body + Vector3(-0.1, 0.05, -1.4), body + Vector3(0, 1.3, -0.1))
	case.act("body", "couto")
	case.inv.request(&"exam", {"part": "nails"})
	check("exame chegou", await until(func() -> bool: return case.inv.found.has("corpse"), 300))
	case.bench.close()
	await cross("out")
	var base: Transform3D = world.mark("represa_volante")
	await stand(base * Vector3(-0.6, 0.1, 1.2), case.wheel_at())
	check("comporta fechada nos dois", await until(func() -> bool: return case.sluice_shut(), 1500))
	check("a música conta dois", case.inv.points.tape_room.line.contains("dois moços"))
	check("anoiteceu nos dois", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.NIGHT, 3000))
	await steps(60)


func _finish() -> void:
	await pack([])
	var answers := Case.ANSWERS.duplicate()
	answers.lair = case.lair
	if role == "host":
		# O quadro só aceita respostas que alguma prova achada oferece.
		answers = {"how": answers.how}
	elif part == "A":
		answers = {"creature": "made", "who": "dalva", "why": "keep_down", "extra": "prates"}
	for key: String in answers:
		case.answer(key, answers[key])
		await steps(3)
	for key: String in answers:
		check("quadro: " + key, await until(func() -> bool: return case.inv.conclusion(key) == answers[key], 60))
	if role == "solo":
		print("provas achadas: %d de %d" % [case.inv.found.size(), Texts.CATALOG.size()])
	launcher.run.campaign.end_day()
	await steps(5)
	check("anoiteceu", launcher.run.campaign.phase == Campaign.Phase.NIGHT)
	check("as grades esperam a chave ou o corte", map.gates.visible and not case.night.state.gate)
	if part != "A":
		await steps(1900)
		check("a água baixou (%.2f)" % map.levels[0], is_equal_approx(map.levels[0], Map.WATER_LOW[0]))
	await steps(60)
