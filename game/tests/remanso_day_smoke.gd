## O dia de Remanso Fundo pelo jogo de verdade: do chamado ao anoitecer, com as conversas, os três
## carros, a casa medida, a última viagem ao volante, os nomes em dois pedaços e o quadro.
## --seed=N repete um sorteio; --parte=A (portão, cidade, capela), B (casarão, serraria, água, estrada) ou C (o que abre com provas dadas).
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/remanso_day_smoke.gd
##   dupla: ... -- --host   e, em outro processo (sem --fixed-fps),   ... -- --join
extends SceneTree

const Launcher := preload("res://scripts/cases/remanso/fundo_launcher.gd")
const Case := preload("res://scripts/cases/remanso/fundo_case.gd")
const Map := preload("res://scripts/cases/remanso/fundo_map.gd")
const Texts := preload("res://scripts/cases/remanso/fundo_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")

var launcher: Launcher
var case: Case
var map: Map
var world: Node3D
var me := 1
var failures := 0
var role := "solo"
var dice := 0
var part := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 200000:
		print("REMANSO_DAY TEMPO ESGOTADO (%s)" % role)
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


func shoot(id: String, from: Vector3, proof := "") -> void:
	if proof.is_empty():
		proof = id
	# Entre dois usos de ferramenta há um intervalo mínimo.
	await steps(20)
	await hold("camera")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	case._use_tool("camera")
	var origin: Vector3 = case.inv.eye(me)
	check("câmera: %s (enquadra %s, livre %s, filme %d)" % [id, case.inv.camera.framed(origin, case.inv.aim(me)), case._clear_line(origin, case.inv.spot(id)), case.inv.film[me]],
		await until(func() -> bool: return case.inv.found.has(proof), 90))
	case._set_aiming(false)
	await steps(20)


func tape(id: String, from: Vector3) -> void:
	# Entre dois usos de ferramenta há um intervalo mínimo.
	await steps(20)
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


## Dá provas por encomenda, para a parte do teste que só quer o que elas abrem.
func give(ids: Array) -> void:
	for id: String in ids:
		case.inv.discover(id, me)
	await steps(3)


func heard(id: String) -> void:
	check("prova: " + id, case.inv.found.has(id))


func _run() -> void:
	launcher = Launcher.new()
	launcher.name = "Remanso"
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
	map = world.guest_of(Launcher.Guest.REMANSO).town
	print("o lugar montou em %.1f s" % (map.built_in / 1000.0))
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		await _host()
	print("REMANSO_DAY ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role, " ", part)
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
	check("chamado de Remanso Fundo", run.campaign.state.call_case == Launcher.Guest.REMANSO)
	world.send_back(Launcher.Guest.REMANSO)
	await steps(2 if role == "solo" else 40)
	world.gather()
	await steps(20 if role == "solo" else 90)
	if dice > 0:
		run.campaign._rng.seed = dice
	check("a cidade oferece começar", run.offered() == "enter_case")
	run.campaign.enter_case()
	await steps(3)
	run._finish_scene()
	await steps(10)
	case = world.case
	check("caso aberto de dia", case != null and case.bench != null)
	if case == null:
		return
	print("sorteio: covil %s, nomes %s, segundo pedaço %s, carros %s, susto %s" % [case.lair, case.pair, case.half_spot, case.cars, case._scare])
	check("seis moradores", map.people.size() == 6)
	if role == "host":
		await steps(240)
		await _short()
	else:
		await pack(["camera", "recorder", "thermometer", "emf"])
		if part in ["", "A"]:
			await _gate()
			await _town()
			await _chapel()
		if part in ["", "B"]:
			await _manor()
			await _mill()
			await _water()
			await _trip()
		if part in ["", "C"]:
			await _people()
	await _finish()


## Nenhuma resposta depende de uma prova só, nem de um só lugar e método.
func _two_ways() -> void:
	for key: String in Case.ANSWERS:
		var card: String = Case.ANSWERS[key] if key != "lair" else "lair"
		var ways := {}
		for id: String in Texts.CATALOG:
			if card in Texts.CATALOG[id].cards:
				ways[[Texts.CATALOG[id].place, Texts.CATALOG[id].tool]] = true
		check("dois caminhos para " + key, ways.size() >= 2)


func topics_open(who: String) -> Array:
	return case.inv.talk.topics(who)


## Mostra as provas dadas e depois pergunta tudo o que abriu.
func visit(who: String, shows: Array = []) -> void:
	await talk(who, topics_open(who), shows.filter(func(id: String) -> bool: return case.inv.found.has(id)))
	for again in range(2):
		await talk(who, topics_open(who))


func _gate() -> void:
	for id: String in ["valter_car", "wallet", "ring", "brushes"]:
		await examine(id, 1.35)
	await examine("footprints", 1.4)
	await tape("tape_gate", map.spot(Vector2(-147, -20), 0.1))


func _town() -> void:
	for id: String in ["wet_seat", "radio_off", "lipstick", "saint", "bust", "folder", "letters", "pattern", "scale", "visits", "report", "register", "map", "garage", "bill"]:
		await examine(id, 1.3)
	await tape("tape_yard", map.spot(Vector2(10.4, 1), 0.1))
	check("os nomes ainda não estão inteiros", not case.inv.found.has("names"))
	await examine("half", 1.2)
	await steps(5)
	heard("names")
	check("os nomes saem certos", case.inv.catalog.names.text.contains(case.pair[0] + case.pair[1]) and case.inv.catalog.names.text.contains(case.pair[2] + case.pair[3]))


func _chapel() -> void:
	await examine("note", 1.2)
	await silent("stones")
	await silent("mute_tomb")
	var face: Vector3 = case.inv.spot("mute_tomb")
	var from := face + Vector3(1.3, 0, 0)
	from.y = _floor(from, face.y)
	await shoot("coffin", from)


## O ponteiro parado: EMF na mão, ao lado, sem andar.
func silent(id: String) -> void:
	await hold("emf")
	var at: Vector3 = case.inv.spot(id)
	var from := at + Vector3(0, 0, 1.3) if id == "stones" else at + Vector3(1.2, 0, 0)
	from.y = _floor(from, at.y)
	await stand(from, at)
	check("EMF calado: " + id, await until(func() -> bool: return case.inv.found.has(id), 200))


func _manor() -> void:
	check("paredes ainda não pedem giz", not case.inv.found.has("window"))
	var back: Vector3 = case.inv.spot("windows")
	var out := map.at("manor", 0.55, 0.0, -8.2)
	out.y = _floor(out, out.y)
	await stand(out, back)
	check("as janelas dos fundos", case.target().get("id", "") == "windows")
	case._interact()
	await steps(5)
	await walk_in()
	await steps(5)
	heard("window")
	await measure("wall", map.at("manor", -0.6, 0.05, -1.1))
	for id: String in ["metronome", "tickets", "receipt", "heights", "iron_feet", "staged_room", "belt"]:
		await examine(id, 1.2)
	# Giz: a parede errada também serve, e a última vale.
	for id: String in ["dining", "corridor"]:
		var wall: Array = Map.WALLS[id]
		await stand(map.at("manor", wall[0], 0.05, float(wall[2]) + 1.1), map.at("manor", wall[0], wall[1], wall[2]))
		check("giz em " + id, case.target() == {"do": "chalk", "id": id})
		case.act("chalk", id)
		await steps(4)
		check("riscado em " + id, launcher.run.campaign.fact("chalk", "") == id and map._chalk != null)


## Anda de verdade: da soleira à sala de música, ao escritório e ao quarto de cima pela escada.
func walk_in() -> void:
	var hunter: Node3D = case.local_hunter
	for leg: Array in [[[0.8, 8.2], [0.8, 4.5], [1.3, 1.0], [1.3, -1.1], [-2.05, -1.1], [-2.05, -3.4]], [[-2.05, -1.1], [3.45, -1.1], [3.45, -3.2]], [[3.45, -1.1], [4.5, -1.1], [4.5, 1.0], [4.4, 5.2], [5.84, 5.3], [5.84, -0.5], [4.0, -0.7], [4.0, -2.4]]]:
		for p: Array in leg:
			var goal := map.at("manor", p[0], 0.0, p[1])
			if p == [0.8, 8.2]:
				goal.y = _floor(goal, goal.y) + 0.1
				await stand(goal, map.at("manor", 0.8, 1.6, 0.0))
				continue
			var left := 240
			while left > 0 and Vector2(hunter.global_position.x - goal.x, hunter.global_position.z - goal.z).length() > 0.25:
				var way := (goal - hunter.global_position) * Vector3(1, 0, 1)
				hunter.velocity = way.normalized() * 3.0 + Vector3(0, hunter.velocity.y - 0.3, 0)
				hunter.move_and_slide()
				left -= 1
				await physics_frame
			if left == 0:
				check("andar no casarão até %s (parou em %s)" % [p, map.in_manor(hunter.global_position)], false)
				return
	check("a escada leva ao andar de cima", map.in_manor(hunter.global_position).y > 2.7)


func walk(hunter: Node3D, goal: Vector3) -> bool:
	for i in range(700):
		var way := (goal - hunter.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return true
		hunter.velocity = way.normalized() * 3.0 + Vector3(0, hunter.velocity.y - 0.3, 0)
		hunter.move_and_slide()
		await physics_frame
	print("  parou a ", goal - hunter.global_position)
	return false


func _mill() -> void:
	for id: String in ["residue", "saw", "salt_line"]:
		await examine(id, 1.3)
	await measure("warm_bed", map.at("mill", 7.6, 0.05, -3.2))
	await tape("tape_mill", map.at("mill", 1.0, 0.05, 4.4))


func _water() -> void:
	await examine("thread", 1.2)
	var bank: Vector3 = case.inv.spot("thread")
	bank.y = _floor(bank, bank.y)
	var cold: Vector3 = case.inv.spot("cold_water")
	print("covil a %.1f m da margem; a água fica %.1f m abaixo dos pés" % [Vector2(bank.x - cold.x, bank.z - cold.z).length(), bank.y - cold.y])
	# Desce à beira andando, mede, e tem de conseguir voltar.
	await stand(bank, cold)
	var hunter: Node3D = case.local_hunter
	await stand(bank + (bank - cold).cross(Vector3.UP).normalized() * 0.9 * signf((bank - cold).cross(Vector3.UP).dot(map.spot(map.Paths.RAMPS[{"bridge": 2, "wheel": 3, "boat": 1}[case.lair]][0]) - bank)), cold)
	check("desce à água", await walk(hunter, bank.move_toward(Vector3(cold.x, bank.y, cold.z), 2.6)))
	await measure("cold_water", hunter.global_position)
	var ramp: Array = map.Paths.RAMPS[{"bridge": 2, "wheel": 3, "boat": 1}[case.lair]]
	check("e sobe de volta", await walk(hunter, map.spot(ramp[1])))
	await tape("tape_lair", bank + Vector3(0.8, 0, 0))
	var body: Vector3 = case.inv.spot("valter")
	var from := map.spot(Map.BODY + Vector2(-0.5, 1.2), 0.05)
	await stand(from, body)
	check("o corpo se examina (%s, corpo %.1f m abaixo dos olhos, livre %s)" % [case.target(), case.inv.eye(me).y - body.y, case._clear_line(case.inv.eye(me), body)], case.target() == {"do": "body", "id": "valter"})
	case.inv.request(&"exam", {"part": "valter"})
	check("exame: valter", await until(func() -> bool: return case.inv.found.has("valter"), 60))
	var lady: Vector3 = case.inv.spot("curve")
	var road := Map.trip(0).origin
	await shoot("curve", lady + (road - lady).normalized() * Vector3(6, 0, 6) + Vector3(0, _floor(road, road.y) - lady.y, 0))


## Ao volante, devagar, sobre as três marcas.
func _trip() -> void:
	world.seat_all_for_test(me) if world.has_method("seat_all_for_test") else world._next_seats([me, 0] as Array[int])
	await steps(20)
	check("ao volante", world.is_seated(me))
	for step in [0, 1, 2]:
		var pose := Map.trip(step)
		world.terrain.collide_around([pose.origin] as Array[Vector3], true)
		world.car.place(pose.translated(Vector3(0, 0.2, 0)))
		await steps(30)
		check("passou pela marca %d" % step, case.inv.taken.has("trip_%d" % step))
	heard("last_trip")
	world.empty_seats()
	await steps(5)
	world.send_back(Launcher.Guest.REMANSO)
	await steps(20)


func _people() -> void:
	var given := ["note", "stones", "names", "letters", "wet_seat", "folder", "report", "receipt", "coffin", "visits", "warm_bed", "valter", "staged_room", "tickets", "bill", "heights", "register"]
	if part == "C":
		# Primeiro sem nada: só o que se diz a quem chega.
		await visit("odete")
		heard("odete_keeper")
		check("as meninas ainda são segredo", not case.inv.found.has("odete_girls"))
		await give(given)
	for who: String in Map.HOMES:
		await visit(who, given.filter(func(id: String) -> bool: return Texts.RESIDENTS[who].proofs.has(id)))
		check("%s oferece ajuda" % who, case.inv.found.has("help_" + who))
	heard("complaint")
	heard("genesio_inside")
	for id: String in Texts.CATALOG:
		if String(id).get_slice("_", 0) in Map.HOMES.keys() and not case.inv.found.has(id):
			check("depoimento " + id, false)
	# O rádio, para quem emperra: Américo antes, Marina depois.
	world.gather()
	await steps(20)
	# No teste inteiro já se passou por todos os lugares: esquece um.
	case.inv.visited.erase("road")
	case._on_stuck()
	check("Américo cita um lugar", launcher.run.radio.speaking)
	launcher.run.radio.clear()
	case.inv.board.answers["extra"] = "vidal"
	case._on_stuck()
	check("desmascarado, quem chama é Marina", launcher.run.radio._queue.size() == 1 and launcher.run.radio._queue[0].who == "Marina" and not "{" in launcher.run.radio._queue[0].line)
	launcher.run.radio.clear()
	await _scares()


## Os três sustos raros, um de cada vez; no jogo sai no máximo um, e metade dos dias não tem nenhum.
func _scares() -> void:
	case._scare = "belt"
	case._scare_done = false
	await stand(map.at("store", 0, 0.05, 2), map.at("store", 0, 1.5, -2))
	await steps(5)
	check("o cinto do banco vazio se afivela sozinho", case._belt != null)
	world._next_seats([me, 0] as Array[int])
	await steps(600)
	check("e solta depois de visto", case._belt == null and case._scare_done)
	check("sentado, o retrovisor não a mostra", not map._lady.visible)
	case._scare = "mirror"
	case._scare_done = false
	await steps(3)
	check("no dia do susto, mostra", map._lady.visible)
	case._scare = "window"
	case._scare_done = false
	world.empty_seats()
	case.inv.taken["in_music"] = true
	case.local_hunter.camera.make_current()
	var out := map.at("manor", 0.55, 0.0, -22.0)
	out.y = _floor(out, out.y)
	# Aparece enquanto se olha para outro lado; quem se vira é que vê.
	await stand(out, out * 2.0 - map.at("manor", 0.55, 0.0, -6.1))
	await steps(5)
	check("há alguém na janela a mais", map._watcher.visible)
	await stand(out.lerp(map.at("manor", 0.55, 0.05, -6.1), 0.7), map.at("manor", 0.55, 1.6, -6.1))
	await steps(5)
	check("de perto, ninguém", not map._watcher.visible)
	case._scare = ""


func _finish() -> void:
	if role == "solo" and part.is_empty():
		var missing: Array = Texts.CATALOG.keys().filter(func(id: String) -> bool: return not case.inv.found.has(id))
		check("todas as provas se acham (%s)" % ", ".join(missing), missing.is_empty())
	var trunk: Transform3D = case.trunk_transform()
	var by := trunk.origin + trunk.basis.z * 1.35
	by.y = world.World.height_at(by.x, by.z) + 0.05
	await stand(by, trunk.origin)
	var answers: Dictionary = Case.ANSWERS.duplicate()
	answers.lair = case.lair
	for key: String in answers:
		case.inv.request(&"board", {"do": "answer", "key": key, "card": answers[key]})
	await steps(5)
	if role == "solo" and part.is_empty():
		for key: String in answers:
			if case.inv.conclusion(key) != answers[key]:
				print("  sem resposta: ", key, " ", answers[key], " tem ", case.inv.conclusion(key))
		check("o quadro aceita as sete respostas", answers.keys().all(func(key: String) -> bool: return case.inv.conclusion(key) == answers[key]))
	launcher.run.campaign.end_day()
	await steps(5)
	launcher.run._finish_scene()
	await steps(30)
	check("anoiteceu", launcher.run.campaign.phase == Campaign.Phase.NIGHT)


## Em dupla: o que um vê o outro recebe; cada um conta uma parte da casa.
func _short() -> void:
	await pack(["camera", "emf"])
	await examine("register", 1.3)
	check("o parceiro achou o outro pedaço", await until(func() -> bool: return case.inv.found.has("names"), 3000))
	await examine("windows", 2.0)
	await stand(map.at("manor", -4.0, 0.05, -4.0), map.at("manor", -4.0, 1.5, -6.0))
	check("os dois contaram as janelas", await until(func() -> bool: return case.inv.found.has("window"), 3000))
	check("o parceiro riscou a parede", await until(func() -> bool: return launcher.run.campaign.fact("chalk", "") == "office", 3000))
	await steps(60)


func _guest() -> void:
	check("caso chega ao convidado", await until(func() -> bool: return world.case != null and world.case.bench != null, 8000))
	case = world.case
	if case == null:
		return
	print("no convidado: covil %s, nomes %s, segundo pedaço %s" % [case.lair, case.pair, case.half_spot])
	check("recebeu o livro raspado", await until(func() -> bool: return case.inv.found.has("register"), 6000))
	await examine("half", 1.2)
	check("os nomes chegaram ao convidado", await until(func() -> bool: return case.inv.found.has("names"), 300))
	await stand(map.at("manor", 4.0, 0.05, -3.2), map.at("manor", 4.4, 1.5, -6.0))
	check("a casa medida chegou ao convidado", await until(func() -> bool: return case.inv.found.has("window"), 3000))
	await stand(map.at("manor", 3.5, 0.05, -4.0), map.at("manor", 2.4, 1.45, -4.0))
	check("giz no escritório", case.target() == {"do": "chalk", "id": "office"})
	case.act("chalk", "office")
	check("o risco aparece para o convidado", await until(func() -> bool: return map._chalk != null, 300))
	check("anoiteceu para o convidado", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.NIGHT, 3000))
	await steps(30)
